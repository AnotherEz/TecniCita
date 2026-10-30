import 'dart:math' as matematica;

class Distancia {
  static const double _radioTierraKm = 6371.0;

  static double haversineKm(
    double latitudA,
    double longitudA,
    double latitudB,
    double longitudB,
  ) {
    final difLatitud = _aRadianes(latitudB - latitudA);
    final difLongitud = _aRadianes(longitudB - longitudA);
    final a =
        matematica.pow(matematica.sin(difLatitud / 2), 2) +
        matematica.cos(_aRadianes(latitudA)) *
            matematica.cos(_aRadianes(latitudB)) *
            matematica.pow(matematica.sin(difLongitud / 2), 2);
    final c = 2 * matematica.atan2(matematica.sqrt(a), matematica.sqrt(1 - a));
    return _radioTierraKm * c;
  }

  static double _aRadianes(double grados) {
    return grados * matematica.pi / 180;
  }

  static String formatear(double km) {
    if (km < 1) {
      return '${(km * 1000).round()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }
}
