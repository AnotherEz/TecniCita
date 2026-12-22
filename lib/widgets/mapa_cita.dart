import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Mapa pequeño (OpenStreetMap) con un marcador. Sin conexión muestra el
/// fondo vacío: la dirección en texto sigue disponible en la pantalla.
class MapaCita extends StatelessWidget {
  const MapaCita({
    super.key,
    required this.latitud,
    required this.longitud,
    this.alto = 180,
    this.color,
  });

  final double latitud;
  final double longitud;
  final double alto;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final punto = LatLng(latitud, longitud);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: alto,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: punto,
            initialZoom: 15,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'pe.edu.unp.tecnicita',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: punto,
                  width: 44,
                  height: 44,
                  alignment: Alignment.topCenter,
                  child: Icon(
                    Icons.location_on_rounded,
                    size: 44,
                    color: color ?? esquema.error,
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
}
