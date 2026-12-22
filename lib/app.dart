import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'nucleo/rutas.dart';
import 'nucleo/tema.dart';
import 'proveedores/borrador_proveedor.dart';
import 'proveedores/sesion_proveedor.dart';
import 'proveedores/tema_proveedor.dart';
import 'servicios/sincronizador.dart';

class AppTecniCita extends StatefulWidget {
  const AppTecniCita({super.key});

  @override
  State<AppTecniCita> createState() => _AppTecniCitaState();
}

class _AppTecniCitaState extends State<AppTecniCita>
    with WidgetsBindingObserver {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _router = Rutas.crear(context.read<SesionProveedor>());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context.read<BorradorProveedor>().alCambiarCiclo(state);
    if (state == AppLifecycleState.resumed) {
      // Al volver a primer plano (p. ej. tras desbloquear) se pone al día.
      unawaited(context.read<Sincronizador>().sincronizar());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<TemaProveedor>();
    return MaterialApp.router(
      title: 'TecniCita',
      debugShowCheckedModeBanner: false,
      theme: TemaApp.claro(),
      darkTheme: TemaApp.oscuro(),
      themeMode: tema.modo,
      routerConfig: _router,
      builder: (context, hijo) {
        SystemUiOverlayStyle estilo = SystemUiOverlayStyle.dark;
        if (Theme.of(context).brightness == Brightness.dark) {
          estilo = SystemUiOverlayStyle.light;
        }
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: estilo.copyWith(statusBarColor: Colors.transparent),
          child: hijo ?? const SizedBox.shrink(),
        );
      },
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
