import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class FotoCita extends StatelessWidget {
  const FotoCita({
    super.key,
    required this.ruta,
    this.alto = 180,
    this.ancho = double.infinity,
    this.radio = 16,
  });

  final String ruta;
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
    Widget imagen;
    if (kIsWeb) {
      imagen = Image.network(
        ruta,
        height: alto,
        width: ancho,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => marcador,
      );
    } else {
      imagen = Image.file(
        File(ruta),
        height: alto,
        width: ancho,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => marcador,
      );
    }
    return ClipRRect(borderRadius: BorderRadius.circular(radio), child: imagen);
  }
}
