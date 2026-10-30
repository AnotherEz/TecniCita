import 'tipos.dart';

class Cita {
  final int? id;
  final String clienteNombre;
  final int tecnicoId;
  final TipoServicio servicio;
  final String descripcion;
  final DateTime fechaHora;
  final EstadoCita estado;
  final String? fotoRuta;
  final double latitud;
  final double longitud;
  final String direccion;

  const Cita({
    this.id,
    required this.clienteNombre,
    required this.tecnicoId,
    required this.servicio,
    required this.descripcion,
    required this.fechaHora,
    required this.estado,
    this.fotoRuta,
    required this.latitud,
    required this.longitud,
    required this.direccion,
  });

  bool get esActiva {
    return estado == EstadoCita.pendiente || estado == EstadoCita.confirmada;
  }

  Cita copiarCon({
    int? tecnicoId,
    TipoServicio? servicio,
    String? descripcion,
    DateTime? fechaHora,
    EstadoCita? estado,
    String? fotoRuta,
    bool quitarFoto = false,
    double? latitud,
    double? longitud,
    String? direccion,
  }) {
    String? foto = this.fotoRuta;
    if (quitarFoto) {
      foto = null;
    } else if (fotoRuta != null) {
      foto = fotoRuta;
    }
    return Cita(
      id: id,
      clienteNombre: clienteNombre,
      tecnicoId: tecnicoId ?? this.tecnicoId,
      servicio: servicio ?? this.servicio,
      descripcion: descripcion ?? this.descripcion,
      fechaHora: fechaHora ?? this.fechaHora,
      estado: estado ?? this.estado,
      fotoRuta: foto,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      direccion: direccion ?? this.direccion,
    );
  }

  Map<String, Object?> aMapa() {
    return {
      'id': id,
      'cliente_nombre': clienteNombre,
      'tecnico_id': tecnicoId,
      'servicio': servicio.index,
      'descripcion': descripcion,
      'fecha_hora': fechaHora.millisecondsSinceEpoch,
      'estado': estado.index,
      'foto_ruta': fotoRuta,
      'latitud': latitud,
      'longitud': longitud,
      'direccion': direccion,
    };
  }

  factory Cita.desdeMapa(Map<String, Object?> mapa) {
    return Cita(
      id: mapa['id'] as int,
      clienteNombre: mapa['cliente_nombre'] as String,
      tecnicoId: mapa['tecnico_id'] as int,
      servicio: TipoServicio.values[mapa['servicio'] as int],
      descripcion: mapa['descripcion'] as String,
      fechaHora: DateTime.fromMillisecondsSinceEpoch(mapa['fecha_hora'] as int),
      estado: EstadoCita.values[mapa['estado'] as int],
      fotoRuta: mapa['foto_ruta'] as String?,
      latitud: (mapa['latitud'] as num).toDouble(),
      longitud: (mapa['longitud'] as num).toDouble(),
      direccion: mapa['direccion'] as String,
    );
  }
}
