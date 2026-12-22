import 'package:flutter/material.dart';

enum EstadoCita { pendiente, confirmada, completada, cancelada }

extension EstadoCitaTexto on EstadoCita {
  String get etiqueta {
    switch (this) {
      case EstadoCita.pendiente:
        return 'Pendiente';
      case EstadoCita.confirmada:
        return 'Confirmada';
      case EstadoCita.completada:
        return 'Completada';
      case EstadoCita.cancelada:
        return 'Cancelada';
    }
  }

  IconData get icono {
    switch (this) {
      case EstadoCita.pendiente:
        return Icons.schedule_rounded;
      case EstadoCita.confirmada:
        return Icons.event_available_rounded;
      case EstadoCita.completada:
        return Icons.task_alt_rounded;
      case EstadoCita.cancelada:
        return Icons.event_busy_rounded;
    }
  }
}

enum TipoServicio { electricidad, gasfiteria, computo }

extension TipoServicioTexto on TipoServicio {
  String get etiqueta {
    switch (this) {
      case TipoServicio.electricidad:
        return 'Electricidad';
      case TipoServicio.gasfiteria:
        return 'Gasfitería';
      case TipoServicio.computo:
        return 'Reparación de PC';
    }
  }

  Color get color {
    switch (this) {
      case TipoServicio.electricidad:
        return const Color(0xFFD97706);
      case TipoServicio.gasfiteria:
        return const Color(0xFF0284C7);
      case TipoServicio.computo:
        return const Color(0xFF7C3AED);
    }
  }

  IconData get icono {
    switch (this) {
      case TipoServicio.electricidad:
        return Icons.bolt_rounded;
      case TipoServicio.gasfiteria:
        return Icons.plumbing_rounded;
      case TipoServicio.computo:
        return Icons.computer_rounded;
    }
  }
}

enum RolUsuario { cliente, tecnico }

extension RolUsuarioTexto on RolUsuario {
  String get etiqueta {
    switch (this) {
      case RolUsuario.cliente:
        return 'Cliente';
      case RolUsuario.tecnico:
        return 'Técnico';
    }
  }
}

TipoServicio servicioDesdeClave(String? clave) {
  return TipoServicio.values.firstWhere(
    (valor) => valor.name == clave,
    orElse: () => TipoServicio.electricidad,
  );
}

EstadoCita estadoDesdeClave(String? clave) {
  return EstadoCita.values.firstWhere(
    (valor) => valor.name == clave,
    orElse: () => EstadoCita.pendiente,
  );
}

RolUsuario rolDesdeClave(String? clave) {
  return RolUsuario.values.firstWhere(
    (valor) => valor.name == clave,
    orElse: () => RolUsuario.cliente,
  );
}

/// Estado de la sincronización con Supabase que ve el usuario.
enum EstadoSync { sincronizado, sincronizando, sinConexion, error }
