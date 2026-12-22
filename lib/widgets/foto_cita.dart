import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Muestra la foto de una cita: primero la copia local (funciona sin red) y,
/// si no existe en este teléfono, la que está en Supabase Storage.
class FotoCita extends StatelessWidget {
  const FotoCita({
    super.key,
    this.ruta,
    this.url,
    this.alto = 180,
    this.ancho = double.infinity,
    this.radio = 16,
  });

  final String? ruta;
  final String? url;
  final double alto;
  final double ancho;
  final double radio;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final marcador = Container(
      height: alto,
      width: ancho,
      color: esquema.surfaceContainerHighest,
      child: Icon(Icons.broken_image_outlined, color: esquema.onSurfaceVariant),
    );

    Widget red() {
      final direccion = url;
      if (direccion == null) {
        return marcador;
      }
      return Image.network(
        direccion,
        height: alto,
        width: ancho,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => marcador,
        loadingBuilder: (_, hijo, progreso) {
          if (progreso == null) {
            return hijo;
          }
          return SizedBox(
            height: alto,
            width: ancho,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    }

    Widget imagen;
    final local = ruta;
    if (local == null) {
      imagen = red();
    } else if (kIsWeb) {
      imagen = Image.network(
        local,
        height: alto,
        width: ancho,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => marcador,
      );
    } else {
      imagen = Image.file(
        File(local),
        height: alto,
        width: ancho,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => red(),
      );
    }
    return ClipRRect(borderRadius: BorderRadius.circular(radio), child: imagen);
  }
}
