import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../modelos/tipos.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tecnicos_proveedor.dart';
import '../servicios/autenticacion.dart';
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
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  final _telefono = TextEditingController();
  final _descripcion = TextEditingController();

  bool _crearCuenta = false;
  RolUsuario _rol = RolUsuario.cliente;
  TipoServicio _servicio = TipoServicio.electricidad;
  bool _verClave = false;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _clave.dispose();
    _telefono.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) {
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    final sesion = context.read<SesionProveedor>();
    final tecnicos = context.read<TecnicosProveedor>();
    try {
      if (_crearCuenta) {
        double? latitud;
        double? longitud;
        if (_rol == RolUsuario.tecnico) {
          await tecnicos.actualizarUbicacion();
          if (tecnicos.posicion.esReal) {
            latitud = tecnicos.posicion.latitud;
            longitud = tecnicos.posicion.longitud;
          }
        }
        await sesion.registrar(
          correo: _correo.text,
          clave: _clave.text,
          nombre: _nombre.text,
          rol: _rol,
          telefono: _telefono.text,
          servicio: _servicio,
          descripcion: _descripcion.text,
          latitud: latitud,
          longitud: longitud,
        );
      } else {
        await sesion.iniciarSesion(_correo.text, _clave.text);
      }
    } on ErrorAutenticacion catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _enviando = false;
        _error = e.mensaje;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _enviando = false;
        _error = 'Ocurrió un error inesperado. Intenta de nuevo';
      });
    }
  }

  VoidCallback? _accionEnviar() {
    if (_enviando) {
      return null;
    }
    return _enviar;
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final margen = Responsivo.margenHorizontal(context);
    final esTecnico = _crearCuenta && _rol == RolUsuario.tecnico;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          style: SegmentedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          segments: const [
                            ButtonSegment(
                              value: false,
                              label: Text('Iniciar sesión'),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text('Crear cuenta'),
                            ),
                          ],
                          selected: {_crearCuenta},
                          onSelectionChanged: (seleccion) {
                            setState(() {
                              _crearCuenta = seleccion.first;
                              _error = null;
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 200),
                          alignment: Alignment.topCenter,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_crearCuenta) ..._camposRegistro(esTecnico),
                            ],
                          ),
                        ),
                        TextFormField(
                          controller: _correo,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.alternate_email_rounded),
                          ),
                          validator: (valor) {
                            final correo = valor?.trim() ?? '';
                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(correo)) {
                              return 'Escribe un correo válido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _clave,
                          obscureText: !_verClave,
                          textInputAction: _crearCuenta
                              ? TextInputAction.next
                              : TextInputAction.done,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _verClave ? 'Ocultar' : 'Mostrar',
                              onPressed: () =>
                                  setState(() => _verClave = !_verClave),
                              icon: Icon(
                                _verClave
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (valor) {
                            if (valor == null || valor.length < 6) {
                              return 'Mínimo 6 caracteres';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) {
                            if (!_crearCuenta) {
                              _enviar();
                            }
                          },
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: esquema.errorContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: esquema.onErrorContainer,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: TextStyle(
                                      color: esquema.onErrorContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        Presionable(
                          child: FilledButton(
                            onPressed: _accionEnviar(),
                            child: _enviando
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Text(
                                    _crearCuenta ? 'Crear cuenta' : 'Entrar',
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.sync_rounded,
                              size: 16,
                              color: esquema.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Tus citas se sincronizan entre todos tus dispositivos y funcionan sin internet.',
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

  List<Widget> _camposRegistro(bool esTecnico) {
    return [
      Text(
        'Quiero registrarme como',
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 10),
      SegmentedButton<RolUsuario>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(minimumSize: const Size(48, 48)),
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
      const SizedBox(height: 16),
      TextFormField(
        controller: _nombre,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(
          labelText: 'Nombre completo',
          prefixIcon: Icon(Icons.badge_outlined),
        ),
        validator: (valor) {
          if (valor == null || valor.trim().length < 3) {
            return 'Escribe al menos 3 letras';
          }
          return null;
        },
      ),
      const SizedBox(height: 14),
      TextFormField(
        controller: _telefono,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(
          labelText: 'Teléfono',
          prefixIcon: Icon(Icons.phone_outlined),
        ),
        validator: (valor) {
          final digitos = (valor ?? '').replaceAll(RegExp(r'\D'), '');
          if (digitos.length < 9) {
            return 'Escribe un teléfono de 9 dígitos';
          }
          return null;
        },
      ),
      const SizedBox(height: 14),
      if (esTecnico) ...[
        DropdownButtonFormField<TipoServicio>(
          initialValue: _servicio,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Tu especialidad',
            prefixIcon: Icon(Icons.engineering_outlined),
          ),
          items: [
            for (final servicio in TipoServicio.values)
              DropdownMenuItem(value: servicio, child: Text(servicio.etiqueta)),
          ],
          onChanged: (valor) {
            if (valor != null) {
              setState(() => _servicio = valor);
            }
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _descripcion,
          maxLength: 120,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Qué trabajos haces',
            prefixIcon: Icon(Icons.notes_rounded),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            'Usaremos tu ubicación actual para que los clientes cercanos te encuentren.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ];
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
