import 'package:flutter/foundation.dart';

import '../datos/repositorio_tecnicos.dart';
import '../modelos/tecnico.dart';
import '../modelos/tipos.dart';
import '../servicios/distancia.dart';
import '../servicios/sincronizador.dart';
import '../servicios/ubicacion.dart';

class TecnicosProveedor extends ChangeNotifier {
  TecnicosProveedor(this._repositorio, this._sincronizador) {
    _sincronizador.version.addListener(cargar);
  }

  final RepositorioTecnicos _repositorio;
  final Sincronizador _sincronizador;
  final ServicioUbicacion _servicioUbicacion = const ServicioUbicacion();

  List<Tecnico> _tecnicos = [];
  PosicionUsuario _posicion = PosicionUsuario.plazaPiura;
  bool _cargando = false;

  List<Tecnico> get tecnicos => _tecnicos;
  PosicionUsuario get posicion => _posicion;
  bool get cargando => _cargando;

  Future<void> cargar() async {
    _cargando = _tecnicos.isEmpty;
    notifyListeners();
    try {
      _tecnicos = await _repositorio.listar();
    } catch (_) {
      // Se conserva lo que ya se mostraba.
    }
    _cargando = false;
    notifyListeners();
  }

  void vaciarLocal() {
    _tecnicos = [];
    notifyListeners();
  }

  @override
  void dispose() {
    _sincronizador.version.removeListener(cargar);
    super.dispose();
  }

  Future<void> actualizarUbicacion() async {
    _posicion = await _servicioUbicacion.obtener();
    notifyListeners();
  }

  Tecnico? buscarPorId(String id) {
    for (final tecnico in _tecnicos) {
      if (tecnico.id == id) {
        return tecnico;
      }
    }
    return null;
  }

  List<TecnicoCercano> cercanos({TipoServicio? servicio}) {
    final resultado = <TecnicoCercano>[];
    for (final tecnico in _tecnicos) {
      if (servicio != null && tecnico.servicio != servicio) {
        continue;
      }
      final km = Distancia.haversineKm(
        _posicion.latitud,
        _posicion.longitud,
        tecnico.latitud,
        tecnico.longitud,
      );
      resultado.add(TecnicoCercano(tecnico, km));
    }
    resultado.sort((a, b) => a.distanciaKm.compareTo(b.distanciaKm));
    return resultado;
  }
}
