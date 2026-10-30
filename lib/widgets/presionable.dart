import 'package:flutter/material.dart';

class Presionable extends StatefulWidget {
  const Presionable({super.key, required this.child, this.escala = 0.97});

  final Widget child;
  final double escala;

  @override
  State<Presionable> createState() => _PresionableState();
}

class _PresionableState extends State<Presionable> {
  bool _presionado = false;

  void _cambiar(bool valor) {
    if (_presionado == valor) {
      return;
    }
    setState(() => _presionado = valor);
  }

  @override
  Widget build(BuildContext context) {
    double escala = 1;
    if (_presionado) {
      escala = widget.escala;
    }
    return Listener(
      onPointerDown: (_) => _cambiar(true),
      onPointerUp: (_) => _cambiar(false),
      onPointerCancel: (_) => _cambiar(false),
      child: AnimatedScale(
        scale: escala,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
