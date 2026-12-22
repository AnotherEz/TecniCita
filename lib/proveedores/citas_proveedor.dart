import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../datos/fuente_remota.dart';
import '../datos/repositorio_citas.dart';
import '../datos/repositorio_cola.dart';
import '../modelos/cita.dart';
import '../modelos/tipos.dart';
import '../modelos/usuario.dart';
import '../servicios/preferencias.dart';
import '../servicios/sincronizador.dart';

/// Resultado de reservar una cita.
enum ResultadoCrear {
  /// Guardada y ya confirmada por el servidor.
  enviada,

  /// Guardada en el teléfono; se enviará cuando haya conexión.
  guardadaSinConexion,

  /// El servidor la rechazó: el técnico ya tiene otra cita a esa hora.
  horarioOcupado,

  /// El servidor la rechazó por otro motivo.
  rechazada,
}

class CitasProveedor extends ChangeNotifier {
  CitasProveedor(
    this._repositorio,
    this._cola,
    this._sincronizador,
    this._remota,
    this._preferencias,
  ) {
    _sincronizador.version.addListener(cargar);
  }

  final RepositorioCitas _repositorio;
  final RepositorioCola _cola;
  final Sincronizador _sincronizador;
  final FuenteRemota _remota;
  final Preferencias _preferencias;
  static const Uuid _uuid = Uuid();

  Usuario? _usuario;
  List<Cita> _todas = [];
  EstadoCita? _filtroEstado;
  String _busqueda = '';
  DateTime? _diaSeleccionado;
  bool _cargando = false;
  String? _error;

  List<Cita> get todas => _todas;
  EstadoCita? get filtroEstado => _filtroEstado;
  DateTime? get diaSeleccionado => _diaSeleccionado;
  bool get cargando => _cargando;
  String? get error => _error;

  void usarUsuario(Usuario? usuario) {
    if (_usuario?.id == usuario?.id) {
      return;
    }
    _usuario = usuario;
    _todas = [];
    _filtroEstado = null;
    _busqueda = '';
    _diaSeleccionado = null;
    if (usuario != null) {
      Future.microtask(cargar);
    }
  }

  Future<void> cargar() async {
    final usuario = _usuario;
    if (usuario == null) {
      return;
    }
    _cargando = _todas.isEmpty;
    _error = null;
    notifyListeners();
    try {
      _todas = await _repositorio.listarDe(
        usuarioId: usuario.id,
        esCliente: usuario.esCliente,
      );
    } catch (e) {
      _error = 'No se pudieron leer las citas guardadas.';
    }
    _cargando = false;
    notifyListeners();
  }

  List<Cita> get visibles {
    final texto = _busqueda.trim().toLowerCase();
    return _todas.where((cita) {
      if (_filtroEstado != null && cita.estado != _filtroEstado) {
        return false;
      }
      if (_diaSeleccionado != null &&
          !_mismoDia(cita.fechaHora, _diaSeleccionado!)) {
        return false;
      }
      if (texto.isEmpty) {
        return true;
      }
      return cita.descripcion.toLowerCase().contains(texto) ||
          cita.direccion.toLowerCase().contains(texto) ||
          cita.servicio.etiqueta.toLowerCase().contains(texto);
    }).toList();
  }

  List<Cita> get proximas {
    final ahora = DateTime.now().subtract(const Duration(hours: 2));
    final lista = _todas
        .where((cita) => cita.esActiva && cita.fechaHora.isAfter(ahora))
        .toList();
    lista.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    return lista;
  }

  int contar(EstadoCita estado) {
    return _todas.where((cita) => cita.estado == estado).length;
  }

  Cita? buscarPorId(String id) {
    for (final cita in _todas) {
      if (cita.id == id) {
        return cita;
      }
    }
    return null;
  }

  bool tieneMarca(DateTime dia) {
    return _todas.any((cita) => _mismoDia(cita.fechaHora, dia));
  }

  void filtrarPorEstado(EstadoCita? estado) {
    _filtroEstado = estado;
    notifyListeners();
  }

  void buscar(String texto) {
    _busqueda = texto;
    notifyListeners();
  }

  void seleccionarDia(DateTime? dia) {
    _diaSeleccionado = dia;
    notifyListeners();
  }

  /// Reserva una cita: se guarda en SQLite al instante y se encola para el
  /// servidor. Si hay red se espera la respuesta para avisar de conflictos.
  Future<ResultadoCrear> crear({
    required String tecnicoId,
    required TipoServicio servicio,
    required String descripcion,
    required DateTime fechaHora,
    required double latitud,
    required double longitud,
    required String direccion,
    String? fotoRuta,
  }) async {
    final usuario = _usuario!;
    final cita = Cita(
      id: _uuid.v4(),
      clienteId: usuario.id,
      clienteNombre: usuario.nombre,
      tecnicoId: tecnicoId,
      servicio: servicio,
      descripcion: descripcion,
      fechaHora: fechaHora,
      estado: EstadoCita.pendiente,
      fotoRuta: fotoRuta,
      latitud: latitud,
      longitud: longitud,
      direccion: direccion,
      actualizadaEn: DateTime.now(),
      pendiente: true,
    );
    await _repositorio.guardar(cita);
    await _cola.encolar(cita.id, AccionCola.crear);
    await cargar();
    await _sincronizador.alCambiarLocal();
    await _esperarEnvio();

    final guardada = await _repositorio.obtener(cita.id);
    if (guardada == null) {
      await cargar();
      return _sincronizador.descartadaPorHorario(cita.id)
          ? ResultadoCrear.horarioOcupado
          : ResultadoCrear.rechazada;
    }
    if (guardada.pendiente) {
      return _sincronizador.estado == EstadoSync.error
          ? ResultadoCrear.rechazada
          : ResultadoCrear.guardadaSinConexion;
    }
    return ResultadoCrear.enviada;
  }

  Future<void> actualizar(Cita cita) async {
    final modificada = cita.copiarCon(
      actualizadaEn: DateTime.now(),
      pendiente: true,
    );
    await _repositorio.guardar(modificada);
    await _cola.encolar(cita.id, AccionCola.actualizar);
    await cargar();
    await _sincronizador.alCambiarLocal();
  }

  Future<void> cambiarEstado(Cita cita, EstadoCita estado) async {
    await actualizar(cita.copiarCon(estado: estado));
  }

  Future<void> eliminar(String id) async {
    await _repositorio.eliminar(id);
    await _cola.encolar(id, AccionCola.eliminar);
    await cargar();
    await _sincronizador.alCambiarLocal();
  }

  bool estaCalificada(String citaId) {
    return _preferencias.leerCalificadas().contains(citaId);
  }

  /// La reseña necesita conexión: es una acción puntual que sube al servidor
  /// y recalcula la calificación del técnico.
  Future<void> calificar(
    Cita cita, {
    required int puntaje,
    required String comentario,
  }) async {
    try {
      await _remota.crearResena(
        citaId: cita.id,
        clienteId: cita.clienteId,
        tecnicoId: cita.tecnicoId,
        puntaje: puntaje,
        comentario: comentario,
      );
    } on ErrorRemoto catch (e) {
      final repetida =
          e.mensaje.contains('duplicate') || e.mensaje.contains('resenas_pkey');
      if (!repetida) {
        rethrow;
      }
    }
    await _preferencias.marcarCalificada(cita.id);
    notifyListeners();
    unawaited(_sincronizador.sincronizar());
  }

  Future<void> _esperarEnvio() async {
    try {
      await _sincronizador.sincronizar().timeout(const Duration(seconds: 12));
    } catch (_) {
      // Si tarda demasiado se queda en cola y sigue en segundo plano.
    }
  }

  @override
  void dispose() {
    _sincronizador.version.removeListener(cargar);
    super.dispose();
  }

  bool _mismoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
