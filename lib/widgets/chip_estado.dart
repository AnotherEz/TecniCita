import 'package:flutter/material.dart';

import '../modelos/tipos.dart';

class _ParColores {
  final Color fondo;
  final Color texto;

  const _ParColores(this.fondo, this.texto);
}

class ChipEstado extends StatelessWidget {
  const ChipEstado({super.key, required this.estado});

  final EstadoCita estado;

  _ParColores _colores(bool oscuro) {
    switch (estado) {
      case EstadoCita.pendiente:
        if (oscuro) {
          return const _ParColores(Color(0xFF4A3300), Color(0xFFFCD34D));
        }
        return const _ParColores(Color(0xFFFEF3C7), Color(0xFF92400E));
      case EstadoCita.confirmada:
        if (oscuro) {
          return const _ParColores(Color(0xFF14315F), Color(0xFF93C5FD));
        }
        return const _ParColores(Color(0xFFDBEAFE), Color(0xFF1E40AF));
      case EstadoCita.completada:
        if (oscuro) {
          return const _ParColores(Color(0xFF0F3D2A), Color(0xFF6EE7B7));
        }
        return const _ParColores(Color(0xFFD1FAE5), Color(0xFF065F46));
      case EstadoCita.cancelada:
        if (oscuro) {
          return const _ParColores(Color(0xFF4A1D1D), Color(0xFFFCA5A5));
        }
        return const _ParColores(Color(0xFFFEE2E2), Color(0xFF991B1B));
    }
  }

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final colores = _colores(oscuro);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colores.fondo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(estado.icono, size: 15, color: colores.texto),
          const SizedBox(width: 5),
          Text(
            estado.etiqueta,
            style: TextStyle(
              color: colores.texto,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
