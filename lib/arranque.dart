import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'nucleo/tema.dart';
import 'proveedores/borrador_proveedor.dart';
import 'proveedores/citas_proveedor.dart';
import 'proveedores/sesion_proveedor.dart';
import 'proveedores/tecnicos_proveedor.dart';
import 'proveedores/tema_proveedor.dart';
import 'servicios/preferencias.dart';

class _Dependencias {
  final Preferencias preferencias;
  final TecnicosProveedor tecnicos;

  const _Dependencias(this.preferencias, this.tecnicos);
}

class ArranqueTecniCita extends StatefulWidget {
  const ArranqueTecniCita({super.key});

  @override
  State<ArranqueTecniCita> createState() => _ArranqueTecniCitaState();
}

class _ArranqueTecniCitaState extends State<ArranqueTecniCita> {
  _Dependencias? _dependencias;
  Object? _error;
  StackTrace? _traza;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    try {
      await initializeDateFormatting('es');
      final preferencias = await Preferencias.abrir();
      final tecnicos = TecnicosProveedor();
      await tecnicos.cargar();
      if (!mounted) {
        return;
      }
      setState(() {
        _error = null;
        _traza = null;
        _dependencias = _Dependencias(preferencias, tecnicos);
      });
      tecnicos.actualizarUbicacion();
    } catch (error, traza) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _traza = traza;
      });
    }
  }

  void _reintentar() {
    setState(() {
      _error = null;
      _traza = null;
    });
    _iniciar();
  }

  @override
  Widget build(BuildContext context) {
    final dependencias = _dependencias;
    if (dependencias != null) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => TemaProveedor(dependencias.preferencias),
          ),
          ChangeNotifierProvider(
            create: (_) => SesionProveedor(dependencias.preferencias),
          ),
          ChangeNotifierProvider(
            create: (_) => BorradorProveedor(dependencias.preferencias),
          ),
          ChangeNotifierProvider.value(value: dependencias.tecnicos),
          ChangeNotifierProxyProvider<SesionProveedor, CitasProveedor>(
            create: (_) => CitasProveedor(),
            update: (_, sesion, citas) {
              final proveedor = citas ?? CitasProveedor();
              proveedor.usarUsuario(sesion.usuario);
              return proveedor;
            },
          ),
        ],
        child: const AppTecniCita(),
      );
    }

    Widget contenido = const _PantallaCarga();
    if (_error != null) {
      contenido = _PantallaErrorArranque(
        error: _error!,
        traza: _traza,
        alReintentar: _reintentar,
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TemaApp.claro(),
      home: contenido,
    );
  }
}

class _PantallaCarga extends StatelessWidget {
  const _PantallaCarga();

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: esquema.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/icono/logo.png', fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'TecniCita',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PantallaErrorArranque extends StatelessWidget {
  const _PantallaErrorArranque({
    required this.error,
    required this.traza,
    required this.alReintentar,
  });

  final Object error;
  final StackTrace? traza;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: esquema.error),
            const SizedBox(height: 16),
            Text(
              'No se pudo iniciar TecniCita',
              style: texto.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Toma una captura de esta pantalla y compártela con el equipo.',
              style: texto.bodyMedium,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: esquema.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SelectableText(
                '$error\n\n${traza ?? ''}',
                style: TextStyle(
                  fontSize: 12,
                  fontFamily: 'monospace',
                  color: esquema.onErrorContainer,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: alReintentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
