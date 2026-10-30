import 'package:flutter/foundation.dart';

import '../datos/repositorio_citas.dart';
import '../modelos/cita.dart';
import '../modelos/tipos.dart';
import '../modelos/usuario.dart';

class CitasProveedor extends ChangeNotifier {
  final RepositorioCitas _repositorio = const RepositorioCitas();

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
    final mismoNombre = _usuario?.nombre == usuario?.nombre;
    final mismoRol = _usuario?.rol == usuario?.rol;
    final mismoTecnico = _usuario?.tecnicoId == usuario?.tecnicoId;
    if (mismoNombre && mismoRol && mismoTecnico) {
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
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      if (usuario.esCliente) {
        _todas = await _repositorio.listar(clienteNombre: usuario.nombre);
      } else {
        _todas = await _repositorio.listar(tecnicoId: usuario.tecnicoId);
      }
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

  Cita? buscarPorId(int id) {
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

  Future<void> crear(Cita cita) async {
    await _repositorio.insertar(cita);
    await cargar();
  }

  Future<void> actualizar(Cita cita) async {
    await _repositorio.actualizar(cita);
    await cargar();
  }

  Future<void> cambiarEstado(Cita cita, EstadoCita estado) async {
    await actualizar(cita.copiarCon(estado: estado));
  }

  Future<void> eliminar(int id) async {
    await _repositorio.eliminar(id);
    await cargar();
  }

  bool _mismoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
