import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../modelos/tecnico.dart';
import '../modelos/tipos.dart';
import '../modelos/usuario.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tecnicos_proveedor.dart';
import '../widgets/presionable.dart';
import '../widgets/tarjeta_equipo.dart';

class PantallaLogin extends StatefulWidget {
  const PantallaLogin({super.key});

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

class _PantallaLoginState extends State<PantallaLogin> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  RolUsuario _rol = RolUsuario.cliente;
  int? _tecnicoId;
  bool _entrando = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formulario.currentState!.validate()) {
      return;
    }
    setState(() => _entrando = true);
    final sesion = context.read<SesionProveedor>();
    final tecnicos = context.read<TecnicosProveedor>();
    Usuario usuario;
    if (_rol == RolUsuario.cliente) {
      usuario = Usuario(nombre: _nombre.text.trim(), rol: RolUsuario.cliente);
    } else {
      final tecnico = tecnicos.buscarPorId(_tecnicoId!)!;
      usuario = Usuario(
        nombre: tecnico.nombre,
        rol: RolUsuario.tecnico,
        tecnicoId: tecnico.id,
      );
    }
    await sesion.iniciar(usuario);
  }

  VoidCallback? _accionEntrar() {
    if (_entrando) {
      return null;
    }
    return _entrar;
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final tecnicos = context.watch<TecnicosProveedor>().tecnicos;
    final margen = Responsivo.margenHorizontal(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              _Cabecera(esquema: esquema),
              ContenidoCentrado(
                anchoMaximo: 480,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(margen, 24, margen, 32),
                  child: Form(
                    key: _formulario,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Ingresa como',
                          style: texto.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<RolUsuario>(
                          showSelectedIcon: false,
                          style: SegmentedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          segments: const [
                            ButtonSegment(
                              value: RolUsuario.cliente,
                              icon: Icon(Icons.person_rounded),
                              label: Text('Cliente'),
                            ),
                            ButtonSegment(
                              value: RolUsuario.tecnico,
                              icon: Icon(Icons.build_rounded),
                              label: Text('Técnico'),
                            ),
                          ],
                          selected: {_rol},
                          onSelectionChanged: (seleccion) {
                            setState(() => _rol = seleccion.first);
                          },
                        ),
                        const SizedBox(height: 18),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: _campoSegunRol(tecnicos),
                        ),
                        const SizedBox(height: 22),
                        Presionable(
                          child: FilledButton(
                            onPressed: _accionEntrar(),
                            child: const Text('Entrar'),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.cloud_off_rounded,
                              size: 16,
                              color: esquema.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Funciona sin internet: tus datos quedan en este dispositivo.',
                                textAlign: TextAlign.center,
                                style: texto.bodySmall?.copyWith(
                                  color: esquema.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        const TarjetaEquipo(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _campoSegunRol(List<Tecnico> tecnicos) {
    if (_rol == RolUsuario.cliente) {
      return TextFormField(
        key: const ValueKey('campo_nombre'),
        controller: _nombre,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(
          labelText: 'Tu nombre',
          prefixIcon: Icon(Icons.badge_outlined),
        ),
        validator: (valor) {
          if (valor == null || valor.trim().length < 3) {
            return 'Escribe al menos 3 letras';
          }
          return null;
        },
        onFieldSubmitted: (_) => _entrar(),
      );
    }
    return DropdownButtonFormField<int>(
      key: const ValueKey('campo_tecnico'),
      initialValue: _tecnicoId,
      isExpanded: true,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: const InputDecoration(
        labelText: 'Selecciona tu perfil de técnico',
        prefixIcon: Icon(Icons.engineering_outlined),
      ),
      items: [
        for (final tecnico in tecnicos)
          DropdownMenuItem<int>(
            value: tecnico.id,
            child: Text(
              '${tecnico.nombre} · ${tecnico.servicio.etiqueta}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      validator: (valor) {
        if (valor == null) {
          return 'Elige tu perfil para continuar';
        }
        return null;
      },
      onChanged: (valor) => setState(() => _tecnicoId = valor),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.esquema});

  final ColorScheme esquema;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [esquema.primary, const Color(0xFF2F6FE4)],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          child: Column(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(
                    'assets/icono/logo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'TecniCita',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Técnicos de confianza en tu casa:\nelectricidad, gasfitería y PC.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
