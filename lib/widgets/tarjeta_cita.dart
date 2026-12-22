import 'package:flutter/material.dart';

import '../modelos/cita.dart';
import '../modelos/tipos.dart';
import '../nucleo/formato.dart';
import 'chip_estado.dart';
import 'presionable.dart';

class TarjetaCita extends StatelessWidget {
  const TarjetaCita({
    super.key,
    required this.cita,
    required this.nombreTecnico,
    required this.alTocar,
    this.menu,
  });

  final Cita cita;
  final String nombreTecnico;
  final VoidCallback alTocar;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    return Presionable(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: cita.servicio.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        cita.servicio.icono,
                        color: cita.servicio.color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cita.servicio.etiqueta,
                            style: texto.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            nombreTecnico,
                            style: texto.bodySmall?.copyWith(
                              color: esquema.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ?menu,
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  cita.descripcion,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: texto.bodyMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChipEstado(estado: cita.estado),
                    if (cita.pendiente)
                      Tooltip(
                        message: 'Pendiente de sincronizar',
                        child: Icon(
                          Icons.cloud_upload_outlined,
                          size: 18,
                          color: esquema.tertiary,
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.event_rounded,
                          size: 16,
                          color: esquema.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          Formato.fechaHora(cita.fechaHora),
                          style: texto.bodySmall?.copyWith(
                            color: esquema.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
