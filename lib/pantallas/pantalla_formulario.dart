import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as ruta;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../modelos/cita.dart';
import '../modelos/tipos.dart';
import '../modelos/usuario.dart';
import '../nucleo/formato.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/borrador_proveedor.dart';
import '../proveedores/citas_proveedor.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tecnicos_proveedor.dart';
import '../servicios/distancia.dart';
import '../widgets/estado_vacio.dart';
import '../widgets/foto_cita.dart';
import '../widgets/presionable.dart';

class PantallaFormulario extends StatefulWidget {
  const PantallaFormulario({super.key, this.citaId, this.tecnicoInicial});

  final String? citaId;
  final String? tecnicoInicial;

  @override
  State<PantallaFormulario> createState() => _PantallaFormularioState();
}

class _PantallaFormularioState extends State<PantallaFormulario> {
  final _formulario = GlobalKey<FormState>();
  final _descripcion = TextEditingController();
  final _direccion = TextEditingController();
  final _selector = ImagePicker();

  bool _iniciado = false;
  bool _guardando = false;
  Cita? _original;
  TipoServicio _servicio = TipoServicio.electricidad;
  String? _tecnicoId;
  DateTime? _fecha;
  String? _fotoRuta;
  String? _fotoUrl;
  double _latitud = 0;
  double _longitud = 0;
  bool _ubicacionReal = false;

  bool get _esEdicion => widget.citaId != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciado) {
      return;
    }
    _iniciado = true;
    final tecnicos = context.read<TecnicosProveedor>();
    _latitud = tecnicos.posicion.latitud;
    _longitud = tecnicos.posicion.longitud;
    _ubicacionReal = tecnicos.posicion.esReal;

    if (_esEdicion) {
      _cargarEdicion();
    } else {
      _cargarNuevo();
    }
    _descripcion.addListener(_reportarBorrador);
    _direccion.addListener(_reportarBorrador);
  }

  void _cargarEdicion() {
    final cita = context.read<CitasProveedor>().buscarPorId(widget.citaId!);
    if (cita == null) {
      return;
    }
    _original = cita;
    _servicio = cita.servicio;
    _tecnicoId = cita.tecnicoId;
    _fecha = cita.fechaHora;
    _fotoRuta = cita.fotoRuta;
    _fotoUrl = cita.fotoUrl;
    _latitud = cita.latitud;
    _longitud = cita.longitud;
    _descripcion.text = cita.descripcion;
    _direccion.text = cita.direccion;
  }

  void _cargarNuevo() {
    final tecnicos = context.read<TecnicosProveedor>();
    final inicial = widget.tecnicoInicial;
    if (inicial != null) {
      final tecnico = tecnicos.buscarPorId(inicial);
      if (tecnico != null) {
        _servicio = tecnico.servicio;
        _tecnicoId = tecnico.id;
      }
      return;
    }
    final borrador = context.read<BorradorProveedor>().tomarGuardado();
    if (borrador == null) {
      return;
    }
    _servicio = TipoServicio.values[borrador.servicio];
    _tecnicoId = borrador.tecnicoId;
    _descripcion.text = borrador.descripcion;
    _direccion.text = borrador.direccion;
    _fotoRuta = borrador.fotoRuta;
    if (borrador.fechaMillis != null) {
      _fecha = DateTime.fromMillisecondsSinceEpoch(borrador.fechaMillis!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Recuperamos tu borrador anterior'),
          action: SnackBarAction(
            label: 'Descartar',
            onPressed: _descartarBorrador,
          ),
        ),
      );
    });
  }

  void _descartarBorrador() {
    context.read<BorradorProveedor>().descartar();
    setState(() {
      _descripcion.clear();
      _direccion.clear();
      _fotoRuta = null;
      _fotoUrl = null;
      _fecha = null;
      _tecnicoId = null;
    });
  }

  void _reportarBorrador() {
    if (_esEdicion) {
      return;
    }
    context.read<BorradorProveedor>().actualizar(
      BorradorCita(
        servicio: _servicio.index,
        tecnicoId: _tecnicoId,
        descripcion: _descripcion.text,
        direccion: _direccion.text,
        fechaMillis: _fecha?.millisecondsSinceEpoch,
        fotoRuta: _fotoRuta,
      ),
    );
  }

  @override
  void dispose() {
    _descripcion.dispose();
    _direccion.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final ahora = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fecha ?? ahora,
      firstDate: DateTime(ahora.year, ahora.month, ahora.day),
      lastDate: ahora.add(const Duration(days: 365)),
      locale: const Locale('es'),
    );
    if (fecha == null || !mounted) {
      return;
    }
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _fecha ?? ahora.add(const Duration(hours: 1)),
      ),
    );
    if (hora == null) {
      return;
    }
    setState(() {
      _fecha = DateTime(
        fecha.year,
        fecha.month,
        fecha.day,
        hora.hour,
        hora.minute,
      );
    });
    _reportarBorrador();
  }

  Future<void> _elegirFoto() async {
    final origen = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (contexto) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(contexto, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(contexto, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (origen == null) {
      return;
    }
    try {
      final archivo = await _selector.pickImage(
        source: origen,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (archivo == null) {
        return;
      }
      final destino = await _guardarCopiaLocal(archivo);
      if (!mounted) {
        return;
      }
      setState(() {
        _fotoRuta = destino;
        _fotoUrl = null;
      });
      _reportarBorrador();
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo acceder a la cámara o galería'),
        ),
      );
    }
  }

  Future<String> _guardarCopiaLocal(XFile archivo) async {
    if (kIsWeb) {
      return archivo.path;
    }
    final carpeta = await getApplicationDocumentsDirectory();
    final nombre =
        'desperfecto_${DateTime.now().millisecondsSinceEpoch}${ruta.extension(archivo.path)}';
    final copia = await File(archivo.path)
        .copy(ruta.join(carpeta.path, nombre));
    return copia.path;
  }

  Future<void> _usarUbicacion() async {
    final tecnicos = context.read<TecnicosProveedor>();
    await tecnicos.actualizarUbicacion();
    if (!mounted) {
      return;
    }
    setState(() {
      _latitud = tecnicos.posicion.latitud;
      _longitud = tecnicos.posicion.longitud;
      _ubicacionReal = tecnicos.posicion.esReal;
    });
  }

  Future<void> _guardar(Usuario usuario) async {
    if (!_formulario.currentState!.validate()) {
      return;
    }
    setState(() => _guardando = true);
    final citas = context.read<CitasProveedor>();
    final borradores = context.read<BorradorProveedor>();
    final navegador = GoRouter.of(context);
    final mensajero = ScaffoldMessenger.of(context);
    try {
      String mensaje;
      if (_original != null) {
        await citas.actualizar(
          _original!.copiarCon(
            tecnicoId: _tecnicoId,
            servicio: _servicio,
            descripcion: _descripcion.text.trim(),
            direccion: _direccion.text.trim(),
            fechaHora: _fecha,
            fotoRuta: _fotoRuta,
            quitarFoto: _fotoRuta == null && _fotoUrl == null,
            latitud: _latitud,
            longitud: _longitud,
          ),
        );
        mensaje = 'Cita actualizada';
      } else {
        final resultado = await citas.crear(
          tecnicoId: _tecnicoId!,
          servicio: _servicio,
          descripcion: _descripcion.text.trim(),
          fechaHora: _fecha!,
          latitud: _latitud,
          longitud: _longitud,
          direccion: _direccion.text.trim(),
          fotoRuta: _fotoRuta,
        );
        if (resultado == ResultadoCrear.horarioOcupado) {
          if (!mounted) {
            return;
          }
          setState(() => _guardando = false);
          await showDialog<void>(
            context: context,
            builder: (contexto) => AlertDialog(
              icon: const Icon(Icons.event_busy_rounded),
              title: const Text('Horario no disponible'),
              content: const Text(
                'Ese técnico ya tiene otra cita a esa hora. '
                'Elige otra hora u otro técnico.',
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(contexto),
                  child: const Text('Entendido'),
                ),
              ],
            ),
          );
          return;
        }
        if (resultado == ResultadoCrear.rechazada) {
          // El servidor la descartó por un motivo que no es el horario: se
          // conserva el formulario para que pueda corregir y reintentar.
          setState(() => _guardando = false);
          mensajero.showSnackBar(
            const SnackBar(
              content: Text(
                'El servidor no aceptó la cita. Revisa los datos e intenta '
                'otra vez.',
              ),
            ),
          );
          return;
        }
        await borradores.descartar();
        switch (resultado) {
          case ResultadoCrear.enviada:
            mensaje = 'Cita agendada y sincronizada';
          case ResultadoCrear.guardadaSinConexion:
            mensaje = 'Cita guardada. Se enviará cuando haya conexión';
          default:
            mensaje = 'Cita guardada en tu teléfono';
        }
      }
      navegador.pop();
      mensajero.showSnackBar(SnackBar(content: Text(mensaje)));
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _guardando = false);
      mensajero.showSnackBar(
        const SnackBar(content: Text('No se pudo guardar. Intenta otra vez.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SesionProveedor>().usuario;
    if (usuario == null) {
      return const SizedBox.shrink();
    }
    final bloqueada =
        _esEdicion &&
        (_original == null || _original!.estado != EstadoCita.pendiente);
    if (bloqueada) {
      return Scaffold(
        appBar: AppBar(),
        body: const EstadoVacio(
          icono: Icons.lock_outline_rounded,
          titulo: 'Esta cita ya no se puede editar',
          mensaje: 'Solo las citas pendientes admiten cambios.',
        ),
      );
    }

    final tecnicos = context.watch<TecnicosProveedor>();
    final cercanos = tecnicos.cercanos(servicio: _servicio);
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final margen = Responsivo.margenHorizontal(context);
    String titulo = 'Nueva cita';
    if (_esEdicion) {
      titulo = 'Editar cita';
    }

    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: ContenidoCentrado(
        anchoMaximo: 640,
        child: Form(
          key: _formulario,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(margen, 8, margen, 32),
            children: [
              Text(
                'Servicio',
                style: texto.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final servicio in TipoServicio.values)
                    ChoiceChip(
                      avatar: Icon(servicio.icono, size: 18),
                      label: Text(servicio.etiqueta),
                      selected: _servicio == servicio,
                      onSelected: (_) {
                        setState(() {
                          _servicio = servicio;
                          _tecnicoId = null;
                        });
                        _reportarBorrador();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                key: ValueKey('tec_${_servicio.index}_$_tecnicoId'),
                initialValue: _tecnicoId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Técnico',
                  prefixIcon: Icon(Icons.engineering_outlined),
                ),
                items: [
                  for (final cercano in cercanos)
                    DropdownMenuItem<String>(
                      value: cercano.tecnico.id,
                      child: Text(
                        '${cercano.tecnico.nombre} · ${Distancia.formatear(cercano.distanciaKm)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                validator: (valor) {
                  if (valor == null) {
                    return 'Elige un técnico';
                  }
                  return null;
                },
                onChanged: (valor) {
                  setState(() => _tecnicoId = valor);
                  _reportarBorrador();
                },
              ),
              const SizedBox(height: 16),
              FormField<DateTime>(
                key: ValueKey('fecha_${_fecha?.millisecondsSinceEpoch}'),
                initialValue: _fecha,
                validator: (valor) {
                  if (valor == null) {
                    return 'Elige fecha y hora';
                  }
                  if (!_esEdicion && valor.isBefore(DateTime.now())) {
                    return 'La fecha debe ser a futuro';
                  }
                  return null;
                },
                builder: (campo) {
                  String etiqueta = 'Toca para elegir';
                  if (_fecha != null) {
                    etiqueta =
                        '${Formato.fechaLarga(_fecha!)} · ${Formato.hora(_fecha!)}';
                  }
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _elegirFecha,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Fecha y hora',
                        prefixIcon: const Icon(Icons.event_rounded),
                        errorText: campo.errorText,
                      ),
                      child: Text(etiqueta, style: texto.bodyLarge),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _direccion,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: const InputDecoration(
                  labelText: 'Dirección',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (valor) {
                  if (valor == null || valor.trim().length < 5) {
                    return 'Indica una dirección de al menos 5 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _usarUbicacion,
                  icon: const Icon(Icons.my_location_rounded),
                  label: Text(_textoUbicacion()),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descripcion,
                minLines: 3,
                maxLines: 5,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: const InputDecoration(
                  labelText: 'Describe el desperfecto',
                  alignLabelWithHint: true,
                ),
                validator: (valor) {
                  if (valor == null || valor.trim().length < 10) {
                    return 'Cuéntanos un poco más (mínimo 10 caracteres)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Foto del desperfecto',
                style: texto.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (_fotoRuta != null || _fotoUrl != null) ...[
                Stack(
                  children: [
                    FotoCita(ruta: _fotoRuta, url: _fotoUrl, alto: 200),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton.filledTonal(
                        tooltip: 'Quitar foto',
                        onPressed: () {
                          setState(() {
                            _fotoRuta = null;
                            _fotoUrl = null;
                          });
                          _reportarBorrador();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: _elegirFoto,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(_textoBotonFoto()),
              ),
              const SizedBox(height: 28),
              Presionable(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: esquema.tertiary,
                    foregroundColor: esquema.onTertiary,
                  ),
                  onPressed: _accionGuardar(usuario),
                  child: _contenidoBoton(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  VoidCallback? _accionGuardar(Usuario usuario) {
    if (_guardando) {
      return null;
    }
    return () => _guardar(usuario);
  }

  Widget _contenidoBoton() {
    if (_guardando) {
      return const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      );
    }
    if (_esEdicion) {
      return const Text('Guardar cambios');
    }
    return const Text('Agendar cita');
  }

  String _textoBotonFoto() {
    if (_fotoRuta == null && _fotoUrl == null) {
      return 'Agregar foto';
    }
    return 'Cambiar foto';
  }

  String _textoUbicacion() {
    if (_ubicacionReal) {
      return 'Ubicación fijada (${_latitud.toStringAsFixed(4)}, ${_longitud.toStringAsFixed(4)})';
    }
    return 'Usar mi ubicación actual';
  }
}
