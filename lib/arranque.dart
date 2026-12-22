import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'datos/base_datos.dart';
import 'datos/fuente_remota.dart';
import 'datos/repositorio_citas.dart';
import 'datos/repositorio_cola.dart';
import 'datos/repositorio_tecnicos.dart';
import 'nucleo/config_supabase.dart';
import 'nucleo/tema.dart';
import 'proveedores/borrador_proveedor.dart';
import 'proveedores/citas_proveedor.dart';
import 'proveedores/sesion_proveedor.dart';
import 'proveedores/tecnicos_proveedor.dart';
import 'proveedores/tema_proveedor.dart';
import 'servicios/autenticacion.dart';
import 'servicios/notificador.dart';
import 'servicios/preferencias.dart';
import 'servicios/sincronizador.dart';

/// Todo lo que se crea una sola vez al abrir la app.
class _Dependencias {
  final Preferencias preferencias;
  final Sincronizador sincronizador;
  final SesionProveedor sesion;
  final CitasProveedor citas;
  final TecnicosProveedor tecnicos;
  final Notificador notificador;

  const _Dependencias({
    required this.preferencias,
    required this.sincronizador,
    required this.sesion,
    required this.citas,
    required this.tecnicos,
    required this.notificador,
  });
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

      // Primero lo compilado (--dart-define); si falta, lo escrito en el teléfono.
      var url = ConfigSupabase.url;
      var clave = ConfigSupabase.claveAnonima;
      if (!ConfigSupabase.estaConfigurado) {
        final guardada = preferencias.leerSupabase();
        if (guardada != null) {
          url = guardada.$1;
          clave = guardada.$2;
        }
      }
      if (!url.startsWith('http') || clave.isEmpty) {
        if (!mounted) {
          return;
        }
        setState(() {
          _error = _SinConfiguracion(preferencias);
          _traza = null;
        });
        return;
      }
      await Supabase.initialize(url: url, anonKey: clave);

      final notificador = NotificadorLocal();
      unawaited(notificador.iniciar());

      final repoCitas = RepositorioCitas();
      final repoTecnicos = RepositorioTecnicos();
      final repoCola = RepositorioCola();
      final remota = FuenteSupabase();
      final sincronizador = Sincronizador(
        remota: remota,
        citas: repoCitas,
        tecnicos: repoTecnicos,
        cola: repoCola,
        notificador: notificador,
        conexion: Connectivity().onConnectivityChanged.map(
          (tipos) => tipos.any((t) => t != ConnectivityResult.none),
        ),
      );
      final tecnicos = TecnicosProveedor(repoTecnicos, sincronizador);
      final citas = CitasProveedor(
        repoCitas,
        repoCola,
        sincronizador,
        remota,
        preferencias,
      );
      final sesion = SesionProveedor(
        ServicioAutenticacion(),
        alCerrar: () async {
          await sincronizador.detener();
          await repoCola.vaciar();
          await repoCitas.vaciar();
          await repoTecnicos.vaciar();
          await preferencias.borrarBorrador();
          tecnicos.vaciarLocal();
        },
      );

      void enlazarSesion() {
        final usuario = sesion.usuario;
        citas.usarUsuario(usuario);
        if (usuario != null) {
          unawaited(sincronizador.iniciar(usuario));
        } else {
          unawaited(sincronizador.detener());
        }
      }

      sesion.addListener(enlazarSesion);
      await tecnicos.cargar();
      if (!mounted) {
        return;
      }
      setState(() {
        _error = null;
        _traza = null;
        _dependencias = _Dependencias(
          preferencias: preferencias,
          sincronizador: sincronizador,
          sesion: sesion,
          citas: citas,
          tecnicos: tecnicos,
          notificador: notificador,
        );
      });
      enlazarSesion();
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
  void dispose() {
    BaseDatos.instancia.cerrar();
    super.dispose();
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
            create: (_) => BorradorProveedor(dependencias.preferencias),
          ),
          ChangeNotifierProvider.value(value: dependencias.sesion),
          ChangeNotifierProvider.value(value: dependencias.sincronizador),
          ChangeNotifierProvider.value(value: dependencias.tecnicos),
          ChangeNotifierProvider.value(value: dependencias.citas),
        ],
        child: const AppTecniCita(),
      );
    }

    Widget contenido = const _PantallaCarga();
    if (_error is _SinConfiguracion) {
      contenido = _PantallaSinConfiguracion(
        preferencias: (_error as _SinConfiguracion).preferencias,
        alGuardar: _reintentar,
      );
    } else if (_error != null) {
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

class _SinConfiguracion {
  const _SinConfiguracion(this.preferencias);

  final Preferencias preferencias;
}

/// Pantalla para pegar la URL y la clave `anon` de Supabase cuando el APK se
/// compiló sin ellas. Se guardan en el teléfono y no hace falta recompilar.
class _PantallaSinConfiguracion extends StatefulWidget {
  const _PantallaSinConfiguracion({
    required this.preferencias,
    required this.alGuardar,
  });

  final Preferencias preferencias;
  final VoidCallback alGuardar;

  @override
  State<_PantallaSinConfiguracion> createState() =>
      _PantallaSinConfiguracionState();
}

class _PantallaSinConfiguracionState extends State<_PantallaSinConfiguracion> {
  final _formulario = GlobalKey<FormState>();
  final _url = TextEditingController();
  final _clave = TextEditingController();

  @override
  void dispose() {
    _url.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) {
      return;
    }
    await widget.preferencias.guardarSupabase(
      _url.text.trim().replaceAll(RegExp(r'/+$'), ''),
      _clave.text.trim(),
    );
    widget.alGuardar();
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(Icons.cloud_sync_rounded, size: 48, color: esquema.primary),
              const SizedBox(height: 16),
              Text(
                'Conecta TecniCita a Supabase',
                style: texto.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pega la URL y la clave "anon public" de tu proyecto '
                '(Supabase → Project Settings → API). Se guardan en este '
                'teléfono y solo hace falta una vez.',
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _url,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Project URL',
                  hintText: 'https://xxxx.supabase.co',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
                validator: (valor) {
                  final url = valor?.trim() ?? '';
                  if (!url.startsWith('https://') || !url.contains('.')) {
                    return 'Debe empezar con https://';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _clave,
                autocorrect: false,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Clave anon public',
                  prefixIcon: Icon(Icons.key_rounded),
                ),
                validator: (valor) {
                  if ((valor?.trim().length ?? 0) < 20) {
                    return 'Pega la clave completa';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _guardar,
                child: const Text('Guardar y continuar'),
              ),
            ],
          ),
        ),
      ),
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
