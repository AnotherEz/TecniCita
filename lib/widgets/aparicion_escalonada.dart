import 'dart:async';

import 'package:flutter/material.dart';

import '../nucleo/tema.dart';

class AparicionEscalonada extends StatefulWidget {
  const AparicionEscalonada({
    super.key,
    required this.indice,
    required this.child,
  });

  final int indice;
  final Widget child;

  @override
  State<AparicionEscalonada> createState() => _AparicionEscalonadaState();
}

class _AparicionEscalonadaState extends State<AparicionEscalonada>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controlador;
  late final Animation<double> _curva;
  Timer? _espera;

  @override
  void initState() {
    super.initState();
    _controlador = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _curva = CurvedAnimation(parent: _controlador, curve: TemaApp.salidaSuave);
    final posicion = widget.indice.clamp(0, 8);
    _espera = Timer(Duration(milliseconds: posicion * 40), () {
      if (mounted) {
        _controlador.forward();
      }
    });
  }

  @override
  void dispose() {
    _espera?.cancel();
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _curva,
      child: widget.child,
      builder: (context, hijo) {
        return Opacity(
          opacity: _curva.value,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - _curva.value)),
            child: hijo,
          ),
        );
      },
    );
  }
}
