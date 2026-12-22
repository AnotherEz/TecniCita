import 'tipos.dart';

class Usuario {
  final String id;
  final String nombre;
  final String correo;
  final RolUsuario rol;
  final String telefono;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    this.telefono = '',
  });

  bool get esCliente => rol == RolUsuario.cliente;
  bool get esTecnico => rol == RolUsuario.tecnico;

  /// El id del técnico es el mismo id de su cuenta.
  String? get tecnicoId => esTecnico ? id : null;

  Map<String, Object?> aMapa() {
    return {
      'id': id,
      'nombre': nombre,
      'correo': correo,
      'rol': rol.name,
      'telefono': telefono,
    };
  }

  factory Usuario.desdeMapa(Map<String, dynamic> mapa) {
    return Usuario(
      id: mapa['id'] as String,
      nombre: mapa['nombre'] as String,
      correo: (mapa['correo'] as String?) ?? '',
      rol: rolDesdeClave(mapa['rol'] as String?),
      telefono: (mapa['telefono'] as String?) ?? '',
    );
  }
}

class BorradorCita {
  final int servicio;
  final String? tecnicoId;
  final String descripcion;
  final String direccion;
  final int? fechaMillis;
  final String? fotoRuta;

  const BorradorCita({
    required this.servicio,
    this.tecnicoId,
    this.descripcion = '',
    this.direccion = '',
    this.fechaMillis,
    this.fotoRuta,
  });

  bool get estaVacio {
    return descripcion.trim().isEmpty &&
        direccion.trim().isEmpty &&
        fotoRuta == null &&
        tecnicoId == null;
  }

  Map<String, Object?> aMapa() {
    return {
      'servicio': servicio,
      'tecnicoId': tecnicoId,
      'descripcion': descripcion,
      'direccion': direccion,
      'fechaMillis': fechaMillis,
      'fotoRuta': fotoRuta,
    };
  }

  factory BorradorCita.desdeMapa(Map<String, dynamic> mapa) {
    return BorradorCita(
      servicio: mapa['servicio'] as int,
      tecnicoId: mapa['tecnicoId'] as String?,
      descripcion: (mapa['descripcion'] as String?) ?? '',
      direccion: (mapa['direccion'] as String?) ?? '',
      fechaMillis: mapa['fechaMillis'] as int?,
      fotoRuta: mapa['fotoRuta'] as String?,
    );
  }
}
