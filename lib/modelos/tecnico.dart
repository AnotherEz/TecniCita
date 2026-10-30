import 'tipos.dart';

class Tecnico {
  final int id;
  final String nombre;
  final TipoServicio servicio;
  final double latitud;
  final double longitud;
  final double calificacion;
  final int trabajos;
  final String telefono;

  const Tecnico({
    required this.id,
    required this.nombre,
    required this.servicio,
    required this.latitud,
    required this.longitud,
    required this.calificacion,
    required this.trabajos,
    required this.telefono,
  });

  Map<String, Object?> aMapa() {
    return {
      'id': id,
      'nombre': nombre,
      'servicio': servicio.index,
      'latitud': latitud,
      'longitud': longitud,
      'calificacion': calificacion,
      'trabajos': trabajos,
      'telefono': telefono,
    };
  }

  factory Tecnico.desdeMapa(Map<String, Object?> mapa) {
    return Tecnico(
      id: mapa['id'] as int,
      nombre: mapa['nombre'] as String,
      servicio: TipoServicio.values[mapa['servicio'] as int],
      latitud: (mapa['latitud'] as num).toDouble(),
      longitud: (mapa['longitud'] as num).toDouble(),
      calificacion: (mapa['calificacion'] as num).toDouble(),
      trabajos: mapa['trabajos'] as int,
      telefono: mapa['telefono'] as String,
    );
  }
}

class TecnicoCercano {
  final Tecnico tecnico;
  final double distanciaKm;

  const TecnicoCercano(this.tecnico, this.distanciaKm);
}
