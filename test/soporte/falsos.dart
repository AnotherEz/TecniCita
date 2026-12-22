import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tecnicita/datos/base_datos.dart';
import 'package:tecnicita/datos/fuente_remota.dart';
import 'package:tecnicita/modelos/cita.dart';
import 'package:tecnicita/modelos/tecnico.dart';
import 'package:tecnicita/modelos/tipos.dart';
import 'package:tecnicita/modelos/usuario.dart';
import 'package:tecnicita/servicios/notificador.dart';

/// Servidor en memoria que imita las reglas de Supabase que usa la app.
class ServidorFalso {
  final Map<String, Cita> citas = {};
  final List<Tecnico> tecnicos = [];
  bool sinRed = false;
  int subidasDeFoto = 0;

  /// Simula la política de seguridad de Storage rechazando las fotos.
  bool rechazaFotos = false;
}

class FuenteFalsa implements FuenteRemota {
  FuenteFalsa(this.servidor, this.usuarioId);

  final ServidorFalso servidor;
  final String usuarioId;

  void _red() {
    if (servidor.sinRed) {
      throw const ErrorRed();
    }
  }

  @override
  Future<List<Tecnico>> listarTecnicos() async {
    _red();
    return List.of(servidor.tecnicos);
  }

  @override
  Future<List<Cita>> listarCitas() async {
    _red();
    return servidor.citas.values
        .where((c) => c.clienteId == usuarioId || c.tecnicoId == usuarioId)
        .toList();
  }

  @override
  Future<void> crearCita(Cita cita) async {
    _red();
    if (servidor.citas.containsKey(cita.id)) {
      return;
    }
    // Regla del servidor: una hora por técnico.
    for (final otra in servidor.citas.values) {
      if (otra.tecnicoId == cita.tecnicoId &&
          otra.esActiva &&
          otra.fechaHora.difference(cita.fechaHora).abs() <
              const Duration(hours: 1)) {
        throw const ConflictoHorario();
      }
    }
    servidor.citas[cita.id] = cita.copiarCon(
      estado: EstadoCita.pendiente,
      pendiente: false,
    );
  }

  @override
  Future<void> actualizarCita(Cita cita, {required bool esCliente}) async {
    _red();
    final actual = servidor.citas[cita.id];
    if (actual == null) {
      throw const ErrorRemoto('La cita ya no existe o no tienes permiso');
    }
    if (!esCliente) {
      servidor.citas[cita.id] = actual.copiarCon(estado: cita.estado);
      return;
    }
    if (cita.estado == EstadoCita.cancelada ||
        actual.estado == EstadoCita.pendiente) {
      servidor.citas[cita.id] = cita.copiarCon(pendiente: false);
    } else {
      throw const ErrorRemoto('Solo se puede editar una cita pendiente');
    }
  }

  @override
  Future<void> eliminarCita(String id) async {
    _red();
    servidor.citas.remove(id);
  }

  @override
  Future<String> subirFoto({
    required String clienteId,
    required String citaId,
    required String archivo,
  }) async {
    _red();
    if (servidor.rechazaFotos) {
      throw const ErrorRemoto(
        'No se pudo subir la foto: new row violates row-level security policy',
      );
    }
    servidor.subidasDeFoto++;
    return 'https://ejemplo.test/$clienteId/$citaId.jpg';
  }

  @override
  Future<void> crearResena({
    required String citaId,
    required String clienteId,
    required String tecnicoId,
    required int puntaje,
    required String comentario,
  }) async {
    _red();
  }

  @override
  Future<void> actualizarTecnico(
    String id, {
    double? latitud,
    double? longitud,
    String? telefono,
    String? descripcion,
  }) async {
    _red();
  }

  @override
  Future<void> Function() suscribirCambios(
    String usuarioId,
    void Function() alCambiar,
  ) {
    return () async {};
  }
}

class NotificadorFalso implements Notificador {
  final List<String> mensajes = [];

  @override
  Future<void> iniciar() async {}

  @override
  Future<void> mostrar(String titulo, String cuerpo) async {
    mensajes.add(cuerpo);
  }
}

const cliente = Usuario(
  id: 'cliente-1',
  nombre: 'Ana Torres',
  correo: 'ana@correo.pe',
  rol: RolUsuario.cliente,
);

const tecnicoUsuario = Usuario(
  id: 'tecnico-1',
  nombre: 'Carlos Ramírez',
  correo: 'carlos@tecnicita.pe',
  rol: RolUsuario.tecnico,
);

const tecnicoFicha = Tecnico(
  id: 'tecnico-1',
  nombre: 'Carlos Ramírez',
  servicio: TipoServicio.electricidad,
  latitud: -5.189,
  longitud: -80.625,
  calificacion: 4.8,
  resenas: 10,
  trabajos: 124,
  telefono: '987111222',
);

Cita citaDePrueba({
  String id = 'cita-1',
  String tecnicoId = 'tecnico-1',
  DateTime? fechaHora,
  EstadoCita estado = EstadoCita.pendiente,
  bool pendiente = true,
  String? fotoRuta,
}) {
  return Cita(
    id: id,
    clienteId: cliente.id,
    clienteNombre: cliente.nombre,
    tecnicoId: tecnicoId,
    servicio: TipoServicio.electricidad,
    descripcion: 'No hay luz en la cocina desde ayer',
    fechaHora: fechaHora ?? DateTime(2030, 5, 10, 10),
    estado: estado,
    fotoRuta: fotoRuta,
    latitud: -5.19,
    longitud: -80.63,
    direccion: 'Av. Grau 123, Piura',
    actualizadaEn: DateTime(2030, 1, 1),
    pendiente: pendiente,
  );
}

Future<Database> abrirBaseEnMemoria() async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  return BaseDatos.abrirEn(inMemoryDatabasePath);
}
