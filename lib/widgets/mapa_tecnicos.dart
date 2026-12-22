import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../modelos/tecnico.dart';
import '../modelos/tipos.dart';
import '../servicios/distancia.dart';

/// Mapa con la posición del cliente y los técnicos cercanos.
/// Tocar un técnico abre una ficha con el botón para agendar.
class MapaTecnicos extends StatelessWidget {
  const MapaTecnicos({
    super.key,
    required this.cercanos,
    required this.latitud,
    required this.longitud,
    required this.alAgendar,
    this.alto = 340,
  });

  final List<TecnicoCercano> cercanos;
  final double latitud;
  final double longitud;
  final void Function(Tecnico tecnico) alAgendar;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final yo = LatLng(latitud, longitud);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: alto,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: yo,
            initialZoom: 12.5,
            minZoom: 4,
            maxZoom: 18,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'pe.edu.unp.tecnicita',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: yo,
                  width: 26,
                  height: 26,
                  child: Container(
                    decoration: BoxDecoration(
                      color: esquema.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Color(0x55000000), blurRadius: 6),
                      ],
                    ),
                  ),
                ),
                for (final cercano in cercanos)
                  Marker(
                    point: LatLng(
                      cercano.tecnico.latitud,
                      cercano.tecnico.longitud,
                    ),
                    width: 44,
                    height: 44,
                    child: GestureDetector(
                      onTap: () => _mostrarFicha(context, cercano),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cercano.tecnico.servicio.color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: const [
                            BoxShadow(color: Color(0x55000000), blurRadius: 6),
                          ],
                        ),
                        child: Icon(
                          cercano.tecnico.servicio.icono,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SimpleAttributionWidget(source: Text('© OpenStreetMap')),
          ],
        ),
      ),
    );
  }

  void _mostrarFicha(BuildContext context, TecnicoCercano cercano) {
    final tecnico = cercano.tecnico;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (contexto) {
        final texto = Theme.of(contexto).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tecnico.nombre,
                  style: texto.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${tecnico.servicio.etiqueta} · '
                  '${Distancia.formatear(cercano.distanciaKm)} · '
                  '${tecnico.esNuevo ? 'Nuevo' : '★ ${tecnico.calificacion.toStringAsFixed(1)}'}',
                ),
                if (tecnico.descripcion.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(tecnico.descripcion),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(contexto);
                    alAgendar(tecnico);
                  },
                  icon: const Icon(Icons.event_available_rounded),
                  label: const Text('Agendar con este técnico'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
