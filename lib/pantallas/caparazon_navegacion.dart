import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../nucleo/responsivo.dart';
import '../servicios/sincronizador.dart';
import '../widgets/banner_sincronizacion.dart';

class CaparazonNavegacion extends StatefulWidget {
  const CaparazonNavegacion({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  State<CaparazonNavegacion> createState() => _CaparazonNavegacionState();
}

class _CaparazonNavegacionState extends State<CaparazonNavegacion> {
  StreamSubscription<String>? _avisos;

  StatefulNavigationShell get shell => widget.shell;

  @override
  void initState() {
    super.initState();
    // Conflictos o rechazos del servidor mientras se sincronizaba.
    _avisos = context.read<Sincronizador>().avisos.listen((mensaje) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje), duration: const Duration(seconds: 6)),
      );
    });
  }

  @override
  void dispose() {
    _avisos?.cancel();
    super.dispose();
  }

  static const _destinos = [
    _Destino('Inicio', Icons.home_outlined, Icons.home_rounded),
    _Destino('Citas', Icons.event_note_outlined, Icons.event_note_rounded),
    _Destino('Ajustes', Icons.settings_outlined, Icons.settings_rounded),
  ];

  void _ir(int indice) {
    shell.goBranch(indice, initialLocation: indice == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    if (Responsivo.esAncho(context)) {
      final extendido =
          MediaQuery.sizeOf(context).width >= Responsivo.anchoEscritorio;
      NavigationRailLabelType etiquetas = NavigationRailLabelType.all;
      if (extendido) {
        etiquetas = NavigationRailLabelType.none;
      }
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: extendido,
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _ir,
              labelType: etiquetas,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Icon(Icons.home_repair_service_rounded, size: 30),
              ),
              destinations: [
                for (final destino in _destinos)
                  NavigationRailDestination(
                    icon: Icon(destino.icono),
                    selectedIcon: Icon(destino.iconoActivo),
                    label: Text(destino.etiqueta),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  const BannerSincronizacion(),
                  Expanded(child: shell),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: Column(
        children: [
          const BannerSincronizacion(),
          Expanded(child: shell),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _ir,
        destinations: [
          for (final destino in _destinos)
            NavigationDestination(
              icon: Icon(destino.icono),
              selectedIcon: Icon(destino.iconoActivo),
              label: destino.etiqueta,
            ),
        ],
      ),
    );
  }
}

class _Destino {
  final String etiqueta;
  final IconData icono;
  final IconData iconoActivo;

  const _Destino(this.etiqueta, this.icono, this.iconoActivo);
}
