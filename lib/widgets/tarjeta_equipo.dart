import 'package:flutter/material.dart';

import '../nucleo/equipo.dart';

class TarjetaEquipo extends StatelessWidget {
  const TarjetaEquipo({super.key});

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.groups_rounded, size: 20, color: esquema.primary),
                const SizedBox(width: 8),
                Text(
                  'Equipo de desarrollo',
                  style: texto.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final nombre in Equipo.integrantes)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: esquema.primary.withValues(alpha: 0.12),
                      child: Text(
                        Equipo.iniciales(nombre),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: esquema.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(nombre, style: texto.bodyMedium)),
                  ],
                ),
              ),
            const Divider(height: 20),
            Text(
              '${Equipo.curso} · ${Equipo.escuela}',
              style: texto.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
            ),
            Text(
              Equipo.universidad,
              style: texto.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
