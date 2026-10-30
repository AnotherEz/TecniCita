import 'package:flutter/material.dart';

class Responsivo {
  static const double anchoTablet = 720;
  static const double anchoEscritorio = 1100;

  static bool esAncho(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= anchoTablet;
  }

  static double margenHorizontal(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    if (ancho >= anchoEscritorio) {
      return 32;
    }
    if (ancho >= anchoTablet) {
      return 24;
    }
    return 16;
  }
}

class ContenidoCentrado extends StatelessWidget {
  const ContenidoCentrado({
    super.key,
    required this.child,
    this.anchoMaximo = 1080,
  });

  final Widget child;
  final double anchoMaximo;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: anchoMaximo),
        child: child,
      ),
    );
  }
}
