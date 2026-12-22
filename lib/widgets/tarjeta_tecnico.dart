import 'package:flutter/material.dart';

import '../modelos/tecnico.dart';
import '../modelos/tipos.dart';
import '../servicios/distancia.dart';
import 'presionable.dart';

class TarjetaTecnico extends StatelessWidget {
  const TarjetaTecnico({
    super.key,
    required this.cercano,
    required this.alAgendar,
    this.esElMasCercano = false,
  });

  final TecnicoCercano cercano;
  final VoidCallback alAgendar;
  final bool esElMasCercano;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final tecnico = cercano.tecnico;
    return Presionable(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alAgendar,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: tecnico.servicio.color.withValues(
                    alpha: 0.12,
                  ),
                  child: Icon(
                    tecnico.servicio.icono,
                    color: tecnico.servicio.color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              tecnico.nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: texto.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (esElMasCercano) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: esquema.tertiary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Más cercano',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: esquema.onTertiary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        tecnico.servicio.etiqueta,
                        style: texto.bodySmall?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFD97706),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            tecnico.esNuevo
                                ? 'Nuevo'
                                : tecnico.calificacion.toStringAsFixed(1),
                            style: texto.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.near_me_rounded,
                            size: 15,
                            color: esquema.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            Distancia.formatear(cercano.distanciaKm),
                            style: texto.bodySmall?.copyWith(
                              color: esquema.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: esquema.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
