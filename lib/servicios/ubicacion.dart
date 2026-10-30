import 'package:geolocator/geolocator.dart';

class PosicionUsuario {
  final double latitud;
  final double longitud;
  final bool esReal;

  const PosicionUsuario({
    required this.latitud,
    required this.longitud,
    required this.esReal,
  });

  static const PosicionUsuario plazaPiura = PosicionUsuario(
    latitud: -5.1945,
    longitud: -80.6328,
    esReal: false,
  );
}

class ServicioUbicacion {
  const ServicioUbicacion();

  Future<PosicionUsuario> obtener() async {
    try {
      final activo = await Geolocator.isLocationServiceEnabled();
      if (!activo) {
        return PosicionUsuario.plazaPiura;
      }
      LocationPermission permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        return PosicionUsuario.plazaPiura;
      }
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return PosicionUsuario(
        latitud: posicion.latitude,
        longitud: posicion.longitude,
        esReal: true,
      );
    } catch (_) {
      return PosicionUsuario.plazaPiura;
    }
  }
}
