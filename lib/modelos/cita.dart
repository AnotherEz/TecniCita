import 'tipos.dart';

class Cita {
  final String id;
  final String clienteId;
  final String clienteNombre;
  final String tecnicoId;
  final TipoServicio servicio;
  final String descripcion;
  final DateTime fechaHora;
  final EstadoCita estado;

  /// Foto guardada en el teléfono (puede existir antes de subirse).
  final String? fotoRuta;

  /// Foto ya subida a Supabase Storage.
  final String? fotoUrl;
  final double latitud;
  final double longitud;
  final String direccion;
  final DateTime actualizadaEn;

  /// `true` mientras la cita tenga cambios que aún no llegaron al servidor.
  final bool pendiente;

  const Cita({
    required this.id,
    required this.clienteId,
    required this.clienteNombre,
    required this.tecnicoId,
    required this.servicio,
    required this.descripcion,
    required this.fechaHora,
    required this.estado,
    this.fotoRuta,
    this.fotoUrl,
    required this.latitud,
    required this.longitud,
    required this.direccion,
    required this.actualizadaEn,
    this.pendiente = false,
  });

  bool get esActiva {
    return estado == EstadoCita.pendiente || estado == EstadoCita.confirmada;
  }

  bool get tieneFoto => fotoRuta != null || fotoUrl != null;

  Cita copiarCon({
    String? tecnicoId,
    TipoServicio? servicio,
    String? descripcion,
    DateTime? fechaHora,
    EstadoCita? estado,
    String? fotoRuta,
    String? fotoUrl,
    bool quitarFoto = false,
    double? latitud,
    double? longitud,
    String? direccion,
    DateTime? actualizadaEn,
    bool? pendiente,
  }) {
    String? ruta = this.fotoRuta;
    String? url = this.fotoUrl;
    if (quitarFoto) {
      ruta = null;
      url = null;
    } else {
      if (fotoRuta != null && fotoRuta != this.fotoRuta) {
        // Foto nueva: la URL anterior ya no corresponde.
        ruta = fotoRuta;
        url = null;
      }
      if (fotoUrl != null) {
        url = fotoUrl;
      }
    }
    return Cita(
      id: id,
      clienteId: clienteId,
      clienteNombre: clienteNombre,
      tecnicoId: tecnicoId ?? this.tecnicoId,
      servicio: servicio ?? this.servicio,
      descripcion: descripcion ?? this.descripcion,
      fechaHora: fechaHora ?? this.fechaHora,
      estado: estado ?? this.estado,
      fotoRuta: ruta,
      fotoUrl: url,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      direccion: direccion ?? this.direccion,
      actualizadaEn: actualizadaEn ?? this.actualizadaEn,
      pendiente: pendiente ?? this.pendiente,
    );
  }

  /// Fila de la tabla local `citas` (SQLite).
  Map<String, Object?> aMapa() {
    return {
      'id': id,
      'cliente_id': clienteId,
      'cliente_nombre': clienteNombre,
      'tecnico_id': tecnicoId,
      'servicio': servicio.name,
      'descripcion': descripcion,
      'fecha_hora': fechaHora.millisecondsSinceEpoch,
      'estado': estado.name,
      'foto_ruta': fotoRuta,
      'foto_url': fotoUrl,
      'latitud': latitud,
      'longitud': longitud,
      'direccion': direccion,
      'actualizada_en': actualizadaEn.millisecondsSinceEpoch,
      'pendiente': pendiente ? 1 : 0,
    };
  }

  factory Cita.desdeMapa(Map<String, Object?> mapa) {
    return Cita(
      id: mapa['id'] as String,
      clienteId: mapa['cliente_id'] as String,
      clienteNombre: mapa['cliente_nombre'] as String,
      tecnicoId: mapa['tecnico_id'] as String,
      servicio: servicioDesdeClave(mapa['servicio'] as String?),
      descripcion: mapa['descripcion'] as String,
      fechaHora: DateTime.fromMillisecondsSinceEpoch(mapa['fecha_hora'] as int),
      estado: estadoDesdeClave(mapa['estado'] as String?),
      fotoRuta: mapa['foto_ruta'] as String?,
      fotoUrl: mapa['foto_url'] as String?,
      latitud: (mapa['latitud'] as num).toDouble(),
      longitud: (mapa['longitud'] as num).toDouble(),
      direccion: mapa['direccion'] as String,
      actualizadaEn: DateTime.fromMillisecondsSinceEpoch(
        mapa['actualizada_en'] as int,
      ),
      pendiente: (mapa['pendiente'] as int? ?? 0) == 1,
    );
  }

  /// Cuerpo JSON para insertar la cita en Supabase.
  Map<String, Object?> aJsonCrear() {
    return {
      'id': id,
      'cliente_id': clienteId,
      'cliente_nombre': clienteNombre,
      'tecnico_id': tecnicoId,
      'servicio': servicio.name,
      'descripcion': descripcion,
      'fecha_hora': fechaHora.toUtc().toIso8601String(),
      'estado': EstadoCita.pendiente.name,
      'foto_url': fotoUrl,
      'latitud': latitud,
      'longitud': longitud,
      'direccion': direccion,
    };
  }

  /// Campos que cada rol puede cambiar al actualizar.
  Map<String, Object?> aJsonActualizar({required bool esCliente}) {
    if (!esCliente) {
      return {'estado': estado.name};
    }
    return {
      'tecnico_id': tecnicoId,
      'servicio': servicio.name,
      'descripcion': descripcion,
      'fecha_hora': fechaHora.toUtc().toIso8601String(),
      'estado': estado.name,
      'foto_url': fotoUrl,
      'latitud': latitud,
      'longitud': longitud,
      'direccion': direccion,
    };
  }

  /// Respuesta de PostgREST convertida a [Cita] ya sincronizada.
  factory Cita.desdeJson(Map<String, dynamic> json) {
    return Cita(
      id: json['id'] as String,
      clienteId: json['cliente_id'] as String,
      clienteNombre: json['cliente_nombre'] as String,
      tecnicoId: json['tecnico_id'] as String,
      servicio: servicioDesdeClave(json['servicio'] as String?),
      descripcion: json['descripcion'] as String,
      fechaHora: DateTime.parse(json['fecha_hora'] as String).toLocal(),
      estado: estadoDesdeClave(json['estado'] as String?),
      fotoUrl: json['foto_url'] as String?,
      latitud: (json['latitud'] as num).toDouble(),
      longitud: (json['longitud'] as num).toDouble(),
      direccion: json['direccion'] as String,
      actualizadaEn: DateTime.parse(json['actualizado_en'] as String).toLocal(),
    );
  }
}
