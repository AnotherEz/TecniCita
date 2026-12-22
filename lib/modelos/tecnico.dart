import 'tipos.dart';

class Tecnico {
  final String id;
  final String nombre;
  final TipoServicio servicio;
  final String descripcion;
  final double latitud;
  final double longitud;
  final double calificacion;
  final int resenas;
  final int trabajos;
  final String telefono;

  const Tecnico({
    required this.id,
    required this.nombre,
    required this.servicio,
    this.descripcion = '',
    required this.latitud,
    required this.longitud,
    required this.calificacion,
    this.resenas = 0,
    required this.trabajos,
    required this.telefono,
  });

  bool get esNuevo => resenas == 0;

  /// Fila de la tabla local `tecnicos` (SQLite).
  Map<String, Object?> aMapa() {
    return {
      'id': id,
      'nombre': nombre,
      'servicio': servicio.name,
      'descripcion': descripcion,
      'latitud': latitud,
      'longitud': longitud,
      'calificacion': calificacion,
      'resenas': resenas,
      'trabajos': trabajos,
      'telefono': telefono,
    };
  }

  factory Tecnico.desdeMapa(Map<String, Object?> mapa) {
    return Tecnico(
      id: mapa['id'] as String,
      nombre: mapa['nombre'] as String,
      servicio: servicioDesdeClave(mapa['servicio'] as String?),
      descripcion: (mapa['descripcion'] as String?) ?? '',
      latitud: (mapa['latitud'] as num).toDouble(),
      longitud: (mapa['longitud'] as num).toDouble(),
      calificacion: (mapa['calificacion'] as num).toDouble(),
      resenas: (mapa['resenas'] as num?)?.toInt() ?? 0,
      trabajos: (mapa['trabajos'] as num).toInt(),
      telefono: (mapa['telefono'] as String?) ?? '',
    );
  }

  /// Respuesta JSON de PostgREST (misma forma que la fila local).
  factory Tecnico.desdeJson(Map<String, dynamic> json) {
    return Tecnico.desdeMapa(Map<String, Object?>.from(json));
  }
}

class TecnicoCercano {
  final Tecnico tecnico;
  final double distanciaKm;

  const TecnicoCercano(this.tecnico, this.distanciaKm);
}
