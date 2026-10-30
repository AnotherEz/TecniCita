import 'tipos.dart';

class Usuario {
  final String nombre;
  final RolUsuario rol;
  final int? tecnicoId;

  const Usuario({required this.nombre, required this.rol, this.tecnicoId});

  bool get esCliente => rol == RolUsuario.cliente;
  bool get esTecnico => rol == RolUsuario.tecnico;
}

class BorradorCita {
  final int servicio;
  final int? tecnicoId;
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
      tecnicoId: mapa['tecnicoId'] as int?,
      descripcion: (mapa['descripcion'] as String?) ?? '',
      direccion: (mapa['direccion'] as String?) ?? '',
      fechaMillis: mapa['fechaMillis'] as int?,
      fotoRuta: mapa['fotoRuta'] as String?,
    );
  }
}
