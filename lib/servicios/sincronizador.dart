import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../datos/fuente_remota.dart';
import '../datos/repositorio_citas.dart';
import '../datos/repositorio_cola.dart';
import '../datos/repositorio_tecnicos.dart';
import '../modelos/cita.dart';
import '../modelos/tipos.dart';
import '../modelos/usuario.dart';
import 'notificador.dart';

/// Mantiene el teléfono y Supabase al día (estrategia offline-first).
///
/// 1. La app siempre lee y escribe en SQLite: funciona sin red.
/// 2. Cada cambio local deja una operación en la cola (`RepositorioCola`).
/// 3. Al haber red se ENVÍA la cola (push) y luego se TRAE el estado del
///    servidor (pull). Supabase Realtime avisa cuando otro dispositivo cambia
///    algo para volver a traer.
class Sincronizador extends ChangeNotifier {
  Sincronizador({
    required FuenteRemota remota,
    RepositorioCitas? citas,
    RepositorioTecnicos? tecnicos,
    RepositorioCola? cola,
    Notificador? notificador,
    Stream<bool>? conexion,
    this.intervaloReintento = const Duration(seconds: 45),
  }) : _remota = remota,
       _conexion = conexion,
       _citas = citas ?? RepositorioCitas(),
       _tecnicos = tecnicos ?? RepositorioTecnicos(),
       _cola = cola ?? RepositorioCola(),
       _notificador = notificador;

  final FuenteRemota _remota;
  final RepositorioCitas _citas;
  final RepositorioTecnicos _tecnicos;
  final RepositorioCola _cola;
  final Notificador? _notificador;
  final Duration intervaloReintento;

  /// Emite `true` cuando el teléfono recupera internet (no es obligatorio).
  final Stream<bool>? _conexion;
  StreamSubscription<bool>? _escuchaConexion;

  Usuario? _usuario;
  EstadoSync _estado = EstadoSync.sincronizado;
  int _pendientes = 0;
  DateTime? _ultimaSync;
  String? _ultimoError;
  bool _ejecutando = false;
  bool _repetir = false;
  bool _primerTraer = true;
  bool _cerrado = false;
  Timer? _reintento;
  Timer? _rebote;
  Future<void> Function()? _cancelarRealtime;

  /// Sube cada vez que la sincronización cambió datos locales.
  final ValueNotifier<int> version = ValueNotifier<int>(0);

  final StreamController<String> _avisos = StreamController<String>.broadcast();

  /// Mensajes para mostrar al usuario (conflictos, rechazos del servidor).
  Stream<String> get avisos => _avisos.stream;

  /// Citas descartadas porque el servidor dijo que el horario estaba ocupado.
  final Set<String> _descartadasPorHorario = {};

  /// ¿El servidor descartó esa cita por choque de horario? (y no por otra cosa)
  bool descartadaPorHorario(String citaId) =>
      _descartadasPorHorario.contains(citaId);

  EstadoSync get estado => _estado;
  int get pendientes => _pendientes;
  DateTime? get ultimaSync => _ultimaSync;
  String? get ultimoError => _ultimoError;
  bool get sincronizando => _estado == EstadoSync.sincronizando;

  Future<void> iniciar(Usuario usuario) async {
    if (_usuario?.id == usuario.id) {
      return;
    }
    await detener();
    _cerrado = false;
    _usuario = usuario;
    _primerTraer = true;
    _pendientes = await _cola.contar();
    _reintento = Timer.periodic(intervaloReintento, (_) {
      if (_pendientes > 0 || _estado != EstadoSync.sincronizado) {
        sincronizar();
      }
    });
    // Al volver la red se sincroniza AL INSTANTE, sin esperar el reintento.
    _escuchaConexion = _conexion?.listen((hayRed) {
      if (hayRed && _usuario != null) {
        sincronizar();
      }
    });
    try {
      _cancelarRealtime = _remota.suscribirCambios(
        usuario.id,
        _alCambiarRemoto,
      );
    } catch (e) {
      debugPrint('Realtime no disponible: $e');
    }
    notifyListeners();
    unawaited(sincronizar());
  }

  Future<void> detener() async {
    _cerrado = true;
    _usuario = null;
    _reintento?.cancel();
    _rebote?.cancel();
    await _escuchaConexion?.cancel();
    _escuchaConexion = null;
    final cancelar = _cancelarRealtime;
    _cancelarRealtime = null;
    if (cancelar != null) {
      try {
        await cancelar();
      } catch (_) {}
    }
    _pendientes = 0;
    _estado = EstadoSync.sincronizado;
    _ultimoError = null;
    notifyListeners();
  }

  /// El técnico fija dónde trabaja (necesita conexión: es un dato del servidor).
  Future<void> actualizarUbicacionTecnico(
    double latitud,
    double longitud,
  ) async {
    final usuario = _usuario;
    if (usuario == null || !usuario.esTecnico) {
      return;
    }
    await _remota.actualizarTecnico(
      usuario.id,
      latitud: latitud,
      longitud: longitud,
    );
    await sincronizar();
  }

  void _alCambiarRemoto() {
    _rebote?.cancel();
    _rebote = Timer(const Duration(milliseconds: 400), sincronizar);
  }

  /// Avisa que hay cambios locales nuevos; intenta enviarlos ya.
  Future<void> alCambiarLocal() async {
    _pendientes = await _cola.contar();
    notifyListeners();
    unawaited(sincronizar());
  }

  Completer<void>? _fin;

  /// Ejecuta un ciclo completo (enviar + traer). Si ya hay uno en marcha, pide
  /// otro al terminar y espera a que acabe toda la cadena.
  Future<void> sincronizar() {
    if (_usuario == null) {
      return Future.value();
    }
    if (_ejecutando) {
      _repetir = true;
      return _fin!.future;
    }
    _ejecutando = true;
    final fin = _fin = Completer<void>();
    () async {
      try {
        do {
          _repetir = false;
          final usuario = _usuario;
          if (usuario == null) {
            break;
          }
          await _ciclo(usuario);
        } while (_repetir && !_cerrado);
      } finally {
        _ejecutando = false;
        fin.complete();
      }
    }();
    return fin.future;
  }

  Future<void> _ciclo(Usuario usuario) async {
    _estado = EstadoSync.sincronizando;
    notifyListeners();
    try {
      await _empujar(usuario);
      await _traer(usuario);
      _estado = EstadoSync.sincronizado;
      _ultimoError = null;
      _ultimaSync = DateTime.now();
    } on ErrorRed {
      _estado = EstadoSync.sinConexion;
    } on ErrorRemoto catch (e) {
      _estado = EstadoSync.error;
      _ultimoError = e.mensaje;
    } catch (e) {
      _estado = EstadoSync.error;
      _ultimoError = e.toString();
    } finally {
      if (!_cerrado) {
        _pendientes = await _cola.contar();
        version.value++;
        notifyListeners();
      }
    }
  }

  // ---------------------------------------------------------------- PUSH

  Future<void> _empujar(Usuario usuario) async {
    final operaciones = await _cola.pendientes();
    for (final operacion in operaciones) {
      try {
        await _enviar(operacion, usuario);
        await _alTerminarEnvio(operacion);
      } on ErrorRed {
        rethrow; // se detiene todo: sin red no tiene sentido seguir
      } on ConflictoHorario {
        if (operacion.accion == AccionCola.crear) {
          _descartadasPorHorario.add(operacion.citaId);
        }
        await _resolverRechazo(
          operacion,
          'El horario ya no estaba disponible: esa cita no se pudo reservar.',
          descartarLocal: operacion.accion == AccionCola.crear,
        );
      } on ErrorRemoto catch (e) {
        if (e.reintentable && operacion.intentos < 5) {
          await _cola.registrarFallo(operacion.citaId, e.mensaje);
          continue;
        }
        await _resolverRechazo(
          operacion,
          'El servidor rechazó un cambio: ${e.mensaje}',
          descartarLocal: operacion.accion == AccionCola.crear,
        );
      }
    }
  }

  Future<void> _enviar(OperacionCola operacion, Usuario usuario) async {
    if (operacion.accion == AccionCola.eliminar) {
      await _remota.eliminarCita(operacion.citaId);
      return;
    }
    var cita = await _citas.obtener(operacion.citaId);
    if (cita == null) {
      return; // ya no existe localmente: nada que enviar
    }
    cita = await _subirFotoSiHaceFalta(cita);
    if (operacion.accion == AccionCola.crear) {
      await _remota.crearCita(cita);
    } else {
      await _remota.actualizarCita(cita, esCliente: usuario.esCliente);
    }
  }

  /// Cierra una operación enviada con éxito, cuidando que el usuario no haya
  /// tocado la cita mientras viajaba la petición.
  Future<void> _alTerminarEnvio(OperacionCola enviada) async {
    final id = enviada.citaId;
    final vigente = (await _cola.pendientes())
        .where((o) => o.citaId == id)
        .firstOrNull;

    if (vigente == null) {
      // La fusión borró la entrada: se creó y se eliminó durante el envío.
      // El servidor sí la tiene, así que hay que borrarla allí también.
      if (enviada.accion == AccionCola.crear) {
        await _cola.encolar(id, AccionCola.eliminar);
      }
      return;
    }
    if (vigente.creadaEn == enviada.creadaEn) {
      await _cola.quitar(id);
      final local = await _citas.obtener(id);
      if (local != null) {
        await _citas.guardar(local.copiarCon(pendiente: false));
      }
      return;
    }
    // Cambió mientras se enviaba: lo nuevo queda en la cola.
    if (enviada.accion == AccionCola.crear) {
      await _cola.convertirCrearEnActualizar(id);
    }
  }

  Future<Cita> _subirFotoSiHaceFalta(Cita cita) async {
    final ruta = cita.fotoRuta;
    if (ruta == null || cita.fotoUrl != null) {
      return cita;
    }
    if (!await File(ruta).exists()) {
      return cita;
    }
    final String url;
    try {
      url = await _remota.subirFoto(
        clienteId: cita.clienteId,
        citaId: cita.id,
        archivo: ruta,
      );
    } on ErrorRed {
      rethrow; // sin red: se reintenta todo más tarde
    } on ErrorRemoto catch (e) {
      // Una foto que el servidor no acepta no debe tirar la cita entera:
      // se reserva sin ella y se avisa.
      _avisos.add('La cita se envió sin la foto: ${e.mensaje}');
      return cita.copiarCon(fotoRuta: null, quitarFoto: true);
    }
    // Se guarda la URL sobre la fila ACTUAL para no pisar ediciones recientes.
    final actual = await _citas.obtener(cita.id);
    if (actual != null) {
      await _citas.guardar(actual.copiarCon(fotoUrl: url));
    }
    return cita.copiarCon(fotoUrl: url);
  }

  Future<void> _resolverRechazo(
    OperacionCola operacion,
    String mensaje, {
    required bool descartarLocal,
  }) async {
    await _cola.quitar(operacion.citaId);
    final local = await _citas.obtener(operacion.citaId);
    if (local != null) {
      if (descartarLocal) {
        await _citas.eliminar(local.id);
      } else {
        // Se marca como sincronizada: el pull siguiente la reemplaza por la
        // versión del servidor (el servidor manda).
        await _citas.guardar(local.copiarCon(pendiente: false));
      }
    }
    _avisos.add(mensaje);
    await _notificador?.mostrar('TecniCita', mensaje);
  }

  // ---------------------------------------------------------------- PULL

  Future<void> _traer(Usuario usuario) async {
    final tecnicos = await _remota.listarTecnicos();
    await _tecnicos.reemplazar(tecnicos);

    final antes = {
      for (final c in await _citas.listarDe(
        usuarioId: usuario.id,
        esCliente: usuario.esCliente,
      ))
        c.id: c,
    };
    final remotas = await _remota.listarCitas();
    await _citas.aplicarServidor(remotas);

    if (_primerTraer) {
      _primerTraer = false;
      return;
    }
    for (final remota in remotas) {
      final previa = antes[remota.id];
      final aviso = _textoAviso(usuario, previa, remota);
      if (aviso != null) {
        await _notificador?.mostrar('TecniCita', aviso);
      }
    }
  }

  String? _textoAviso(Usuario usuario, Cita? previa, Cita remota) {
    if (previa == null) {
      if (usuario.esTecnico && remota.estado == EstadoCita.pendiente) {
        return 'Nueva solicitud de ${remota.clienteNombre}: '
            '${remota.servicio.etiqueta}';
      }
      return null;
    }
    if (previa.pendiente || previa.estado == remota.estado) {
      return null;
    }
    final servicio = remota.servicio.etiqueta;
    switch (remota.estado) {
      case EstadoCita.confirmada:
        return 'Tu cita de $servicio fue confirmada';
      case EstadoCita.completada:
        return 'Tu cita de $servicio fue completada';
      case EstadoCita.cancelada:
        return usuario.esCliente
            ? 'Tu cita de $servicio fue cancelada por el técnico'
            : '${remota.clienteNombre} canceló la cita de $servicio';
      case EstadoCita.pendiente:
        return null;
    }
  }

  @override
  void dispose() {
    _cerrado = true;
    _reintento?.cancel();
    _rebote?.cancel();
    _avisos.close();
    version.dispose();
    super.dispose();
  }
}
