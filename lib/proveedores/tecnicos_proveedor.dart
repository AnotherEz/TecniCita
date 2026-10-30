import 'package:flutter/foundation.dart';

import '../datos/repositorio_tecnicos.dart';
import '../modelos/tecnico.dart';
import '../modelos/tipos.dart';
import '../servicios/distancia.dart';
import '../servicios/ubicacion.dart';

class TecnicosProveedor extends ChangeNotifier {
  final RepositorioTecnicos _repositorio = const RepositorioTecnicos();
  final ServicioUbicacion _servicioUbicacion = const ServicioUbicacion();

  List<Tecnico> _tecnicos = [];
  PosicionUsuario _posicion = PosicionUsuario.plazaPiura;
  bool _cargando = false;

  List<Tecnico> get tecnicos => _tecnicos;
  PosicionUsuario get posicion => _posicion;
  bool get cargando => _cargando;

  Future<void> cargar() async {
    _cargando = true;
    notifyListeners();
    _tecnicos = await _repositorio.listar();
    _cargando = false;
    notifyListeners();
  }

  Future<void> actualizarUbicacion() async {
    _posicion = await _servicioUbicacion.obtener();
    notifyListeners();
  }

  Tecnico? buscarPorId(int id) {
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
