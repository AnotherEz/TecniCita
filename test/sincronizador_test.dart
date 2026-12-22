import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tecnicita/datos/repositorio_citas.dart';
import 'package:tecnicita/datos/repositorio_cola.dart';
import 'package:tecnicita/datos/repositorio_tecnicos.dart';
import 'package:tecnicita/modelos/tipos.dart';
import 'package:tecnicita/modelos/usuario.dart';
import 'package:tecnicita/servicios/sincronizador.dart';

import 'soporte/falsos.dart';

void main() {
  late Database db;
  late RepositorioCitas citas;
  late RepositorioTecnicos tecnicos;
  late RepositorioCola cola;
  late ServidorFalso servidor;
  late NotificadorFalso notificador;
  final creados = <Sincronizador>[];

  Sincronizador crear(Usuario usuario) {
    final sync = Sincronizador(
      remota: FuenteFalsa(servidor, usuario.id),
      citas: citas,
      tecnicos: tecnicos,
      cola: cola,
      notificador: notificador,
      intervaloReintento: const Duration(hours: 1),
    );
    creados.add(sync);
    return sync;
  }

  /// Lo mismo que hace CitasProveedor al crear: fila local + cola.
  Future<void> reservar(Sincronizador sync, {String id = 'cita-1'}) async {
    await citas.guardar(citaDePrueba(id: id));
    await cola.encolar(id, AccionCola.crear);
    await sync.alCambiarLocal();
    await sync.sincronizar();
  }

  setUp(() async {
    db = await abrirBaseEnMemoria();
    citas = RepositorioCitas(() async => db);
    tecnicos = RepositorioTecnicos(() async => db);
    cola = RepositorioCola(() async => db);
    servidor = ServidorFalso()..tecnicos.add(tecnicoFicha);
    notificador = NotificadorFalso();
  });

  tearDown(() async {
    for (final sync in creados) {
      await sync.detener();
    }
    creados.clear();
    await db.close();
  });

  test('con conexión la cita llega al servidor y queda sincronizada', () async {
    final sync = crear(cliente);
    await sync.iniciar(cliente);
    await reservar(sync);

    expect(servidor.citas.containsKey('cita-1'), isTrue);
    expect(await cola.contar(), 0);
    expect((await citas.obtener('cita-1'))!.pendiente, isFalse);
    expect(sync.estado, EstadoSync.sincronizado);
  });

  test('sin conexión la cita se guarda y se envía al volver la red', () async {
    servidor.sinRed = true;
    final sync = crear(cliente);
    await sync.iniciar(cliente);
    await reservar(sync);

    expect(servidor.citas, isEmpty);
    expect(await cola.contar(), 1);
    expect((await citas.obtener('cita-1'))!.pendiente, isTrue);
    expect(sync.estado, EstadoSync.sinConexion);
    expect(sync.pendientes, 1);

    servidor.sinRed = false; // vuelve el internet
    await sync.sincronizar();

    expect(servidor.citas.containsKey('cita-1'), isTrue);
    expect(await cola.contar(), 0);
    expect(sync.estado, EstadoSync.sincronizado);
    expect(sync.pendientes, 0);
  });

  test('la foto se sube a Storage antes de crear la cita', () async {
    final archivo = File('${Directory.systemTemp.path}/foto_prueba.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    addTearDown(archivo.deleteSync);

    final sync = crear(cliente);
    await sync.iniciar(cliente);
    await citas.guardar(citaDePrueba(fotoRuta: archivo.path));
    await cola.encolar('cita-1', AccionCola.crear);
    await sync.sincronizar();

    expect(servidor.subidasDeFoto, 1);
    expect(servidor.citas['cita-1']!.fotoUrl, contains('ejemplo.test'));
  });

  test(
    'al volver la red se envía al instante, sin esperar el reintento',
    () async {
      final red = StreamController<bool>.broadcast();
      addTearDown(red.close);
      final sync = Sincronizador(
        remota: FuenteFalsa(servidor, cliente.id),
        citas: citas,
        tecnicos: tecnicos,
        cola: cola,
        notificador: notificador,
        conexion: red.stream,
        intervaloReintento: const Duration(hours: 1), // nunca dispara aquí
      );
      creados.add(sync);

      servidor.sinRed = true;
      await sync.iniciar(cliente);
      await reservar(sync);
      expect(servidor.citas, isEmpty);
      expect(await cola.contar(), 1);

      servidor.sinRed = false;
      red.add(true); // el teléfono recupera internet
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await sync.sincronizar(); // espera a que termine el ciclo en curso

      expect(servidor.citas.containsKey('cita-1'), isTrue);
      expect(await cola.contar(), 0);
    },
  );

  test('si el servidor rechaza la foto, la cita igual se reserva', () async {
    servidor.rechazaFotos = true;
    final archivo = File('${Directory.systemTemp.path}/foto_rechazada.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    addTearDown(archivo.deleteSync);

    final sync = crear(cliente);
    await sync.iniciar(cliente);
    final avisos = <String>[];
    sync.avisos.listen(avisos.add);
    await citas.guardar(citaDePrueba(fotoRuta: archivo.path));
    await cola.encolar('cita-1', AccionCola.crear);
    await sync.sincronizar();
    await Future<void>.delayed(Duration.zero);

    expect(servidor.citas.containsKey('cita-1'), isTrue); // no se pierde
    expect(servidor.citas['cita-1']!.fotoUrl, isNull);
    expect(await citas.obtener('cita-1'), isNotNull);
    expect(await cola.contar(), 0);
    expect(avisos.single, contains('sin la foto'));
    expect(sync.descartadaPorHorario('cita-1'), isFalse);
  });

  test(
    'solo un choque real de horario se marca como horario ocupado',
    () async {
      servidor.citas['otra'] = citaDePrueba(id: 'otra', pendiente: false);
      final sync = crear(cliente);
      await sync.iniciar(cliente);
      await reservar(sync, id: 'cita-2');

      expect(sync.descartadaPorHorario('cita-2'), isTrue);
      expect(sync.descartadaPorHorario('cita-1'), isFalse);
    },
  );

  test(
    'dos clientes no pueden reservar al mismo técnico a la misma hora',
    () async {
      // Otro cliente ya tiene el horario.
      servidor.citas['otra'] = citaDePrueba(id: 'otra', pendiente: false);

      final sync = crear(cliente);
      await sync.iniciar(cliente);
      final avisos = <String>[];
      sync.avisos.listen(avisos.add);
      await reservar(sync, id: 'cita-2');
      await Future<void>.delayed(Duration.zero);

      expect(servidor.citas.containsKey('cita-2'), isFalse);
      expect(await citas.obtener('cita-2'), isNull); // se descarta lo local
      expect(await cola.contar(), 0);
      expect(avisos.single, contains('horario'));
    },
  );

  test(
    'el técnico confirma y el cliente lo ve y recibe una notificación',
    () async {
      // 1. El cliente reserva desde su teléfono.
      final syncCliente = crear(cliente);
      await syncCliente.iniciar(cliente);
      await reservar(syncCliente);
      notificador.mensajes.clear();

      // 2. El técnico, en otro dispositivo, confirma la cita.
      final servidorDelTecnico = FuenteFalsa(servidor, tecnicoUsuario.id);
      final citaServidor = servidor.citas['cita-1']!;
      await servidorDelTecnico.actualizarCita(
        citaServidor.copiarCon(estado: EstadoCita.confirmada),
        esCliente: false,
      );

      // 3. El teléfono del cliente sincroniza (Realtime o reintento).
      await syncCliente.sincronizar();

      expect((await citas.obtener('cita-1'))!.estado, EstadoCita.confirmada);
      expect(notificador.mensajes.single, contains('confirmada'));
    },
  );

  test('el técnico recibe la solicitud nueva de un cliente', () async {
    servidor.citas['cita-1'] = citaDePrueba(pendiente: false);

    final sync = crear(tecnicoUsuario);
    await sync.iniciar(tecnicoUsuario);
    await sync.sincronizar();
    // El primer traer no avisa (es la carga inicial): llega una nueva después.
    servidor.citas['cita-2'] = citaDePrueba(
      id: 'cita-2',
      fechaHora: DateTime(2030, 5, 11, 10),
      pendiente: false,
    );
    await sync.sincronizar();

    final lista = await citas.listarDe(
      usuarioId: 'tecnico-1',
      esCliente: false,
    );
    expect(lista.length, 2);
    expect(notificador.mensajes.single, contains('Nueva solicitud'));
  });

  test('un cambio de estado hecho sin conexión se envía después', () async {
    servidor.citas['cita-1'] = citaDePrueba(pendiente: false);
    final sync = crear(tecnicoUsuario);
    await sync.iniciar(tecnicoUsuario);
    await sync.sincronizar();

    servidor.sinRed = true;
    final local = (await citas.obtener('cita-1'))!;
    await citas.guardar(
      local.copiarCon(estado: EstadoCita.confirmada, pendiente: true),
    );
    await cola.encolar('cita-1', AccionCola.actualizar);
    await sync.alCambiarLocal();
    await sync.sincronizar();
    expect(servidor.citas['cita-1']!.estado, EstadoCita.pendiente);

    servidor.sinRed = false;
    await sync.sincronizar();
    expect(servidor.citas['cita-1']!.estado, EstadoCita.confirmada);
  });

  test('eliminar sin conexión borra en el servidor al reconectar', () async {
    servidor.citas['cita-1'] = citaDePrueba(pendiente: false);
    final sync = crear(cliente);
    await sync.iniciar(cliente);
    await sync.sincronizar();

    servidor.sinRed = true;
    await citas.eliminar('cita-1');
    await cola.encolar('cita-1', AccionCola.eliminar);
    await sync.alCambiarLocal();
    await sync.sincronizar();
    expect(servidor.citas.containsKey('cita-1'), isTrue);

    servidor.sinRed = false;
    await sync.sincronizar();
    expect(servidor.citas, isEmpty);
    expect(await citas.obtener('cita-1'), isNull);
  });

  test(
    'lo borrado en otro dispositivo desaparece, y lo pendiente se conserva',
    () async {
      servidor.citas['a'] = citaDePrueba(id: 'a', pendiente: false);
      final sync = crear(cliente);
      await sync.iniciar(cliente);
      await sync.sincronizar();
      expect(await citas.obtener('a'), isNotNull);

      // Se borra en el servidor y hay una cita local sin enviar.
      servidor.citas.remove('a');
      servidor.sinRed = true;
      await citas.guardar(
        citaDePrueba(id: 'b', fechaHora: DateTime(2030, 6, 1)),
      );
      await cola.encolar('b', AccionCola.crear);
      servidor.sinRed = false;
      // Se simula el traer sin enviar: aplicarServidor no debe tocar 'b'.
      await citas.aplicarServidor(const []);

      expect(await citas.obtener('a'), isNull);
      expect(await citas.obtener('b'), isNotNull);
    },
  );

  test(
    'un rechazo permanente del servidor no se reintenta para siempre',
    () async {
      servidor.citas['cita-1'] = citaDePrueba(
        estado: EstadoCita.completada,
        pendiente: false,
      );
      final sync = crear(cliente);
      await sync.iniciar(cliente);
      await sync.sincronizar();
      final avisos = <String>[];
      sync.avisos.listen(avisos.add);

      // El cliente intenta editar una cita que ya no está pendiente.
      final local = (await citas.obtener('cita-1'))!;
      await citas.guardar(
        local.copiarCon(descripcion: 'Texto nuevo', pendiente: true),
      );
      await cola.encolar('cita-1', AccionCola.actualizar);
      await sync.sincronizar();
      await Future<void>.delayed(Duration.zero);

      expect(await cola.contar(), 0);
      expect(avisos.single, contains('rechazó'));
      // El servidor manda: la descripción vuelve a la original.
      expect(
        (await citas.obtener('cita-1'))!.descripcion,
        isNot('Texto nuevo'),
      );
    },
  );
}
