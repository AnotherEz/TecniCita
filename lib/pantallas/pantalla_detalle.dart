import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../modelos/cita.dart';
import '../modelos/tipos.dart';
import '../nucleo/formato.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/citas_proveedor.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tecnicos_proveedor.dart';
import '../widgets/chip_estado.dart';
import '../widgets/estado_vacio.dart';
import '../widgets/foto_cita.dart';
import '../widgets/mapa_cita.dart';
import '../widgets/presionable.dart';

class PantallaDetalle extends StatelessWidget {
  const PantallaDetalle({super.key, required this.citaId});

  final String citaId;

  Future<void> _cambiarEstado(
    BuildContext context,
    Cita cita,
    EstadoCita estado,
    String mensaje,
  ) async {
    final citas = context.read<CitasProveedor>();
    final mensajero = ScaffoldMessenger.of(context);
    await citas.cambiarEstado(cita, estado);
    mensajero.showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _eliminar(BuildContext context, Cita cita) async {
    final citas = context.read<CitasProveedor>();
    final navegador = GoRouter.of(context);
    final mensajero = ScaffoldMessenger.of(context);
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('¿Eliminar esta cita?'),
        content: const Text(
          'Se borrará de tu cuenta y de todos tus dispositivos. No se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(contexto).colorScheme.error,
              foregroundColor: Theme.of(contexto).colorScheme.onError,
              minimumSize: const Size(48, 44),
            ),
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado != true) {
      return;
    }
    await citas.eliminar(cita.id);
    navegador.pop();
    mensajero.showSnackBar(const SnackBar(content: Text('Cita eliminada')));
  }

  @override
  Widget build(BuildContext context) {
    final cita = context.watch<CitasProveedor>().buscarPorId(citaId);
    final usuario = context.watch<SesionProveedor>().usuario;
    final tecnicos = context.watch<TecnicosProveedor>();

    if (cita == null || usuario == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EstadoVacio(
          icono: Icons.search_off_rounded,
          titulo: 'No encontramos esta cita',
          mensaje: 'Es posible que ya haya sido eliminada.',
        ),
      );
    }

    final tecnico = tecnicos.buscarPorId(cita.tecnicoId);
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final margen = Responsivo.margenHorizontal(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de la cita')),
      body: ContenidoCentrado(
        anchoMaximo: 720,
        child: ListView(
          padding: EdgeInsets.fromLTRB(margen, 8, margen, 32),
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: esquema.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    cita.servicio.icono,
                    color: esquema.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cita.servicio.etiqueta,
                        style: texto.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ChipEstado(estado: cita.estado),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (cita.pendiente) ...[
              const _AvisoPendiente(),
              const SizedBox(height: 16),
            ],
            if (cita.tieneFoto) ...[
              FotoCita(ruta: cita.fotoRuta, url: cita.fotoUrl, alto: 220),
              const SizedBox(height: 20),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _Dato(
                      icono: Icons.event_rounded,
                      titulo: 'Fecha y hora',
                      valor:
                          '${Formato.fechaLarga(cita.fechaHora)} · ${Formato.hora(cita.fechaHora)}',
                    ),
                    const Divider(height: 24),
                    _Dato(
                      icono: Icons.location_on_outlined,
                      titulo: 'Dirección',
                      valor: cita.direccion,
                    ),
                    const Divider(height: 24),
                    _Dato(
                      icono: Icons.person_outline_rounded,
                      titulo: 'Cliente',
                      valor: cita.clienteNombre,
                    ),
                    const Divider(height: 24),
                    _Dato(
                      icono: Icons.engineering_outlined,
                      titulo: 'Técnico',
                      valor: _textoTecnico(tecnico?.nombre, tecnico?.telefono),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            MapaCita(latitud: cita.latitud, longitud: cita.longitud),
            const SizedBox(height: 16),
            Text(
              'Descripción del desperfecto',
              style: texto.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(cita.descripcion, style: texto.bodyLarge),
            const SizedBox(height: 28),
            ..._acciones(context, cita, usuario.esCliente, tecnico?.telefono),
          ],
        ),
      ),
    );
  }

  Future<void> _llamar(String telefono) async {
    final limpio = telefono.replaceAll(RegExp(r'[^0-9+]'), '');
    await launchUrl(Uri(scheme: 'tel', path: limpio));
  }

  Future<void> _abrirRuta(double latitud, double longitud) async {
    final destino = Uri.parse('geo:$latitud,$longitud?q=$latitud,$longitud');
    if (!await launchUrl(destino)) {
      await launchUrl(
        Uri.parse(
          'https://www.google.com/maps/dir/?api=1&destination=$latitud,$longitud',
        ),
        mode: LaunchMode.externalApplication,
      );
    }
  }

  Future<void> _calificar(BuildContext context, Cita cita) async {
    final citas = context.read<CitasProveedor>();
    final mensajero = ScaffoldMessenger.of(context);
    final resultado = await showDialog<(int, String)>(
      context: context,
      builder: (_) => const _DialogoCalificar(),
    );
    if (resultado == null) {
      return;
    }
    try {
      await citas.calificar(
        cita,
        puntaje: resultado.$1,
        comentario: resultado.$2,
      );
      mensajero.showSnackBar(
        const SnackBar(content: Text('¡Gracias por calificar!')),
      );
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text(
            'Necesitas conexión para calificar. Intenta más tarde.',
          ),
        ),
      );
    }
  }

  String _textoTecnico(String? nombre, String? telefono) {
    if (nombre == null) {
      return 'Sin asignar';
    }
    return '$nombre · $telefono';
  }

  List<Widget> _acciones(
    BuildContext context,
    Cita cita,
    bool esCliente,
    String? telefonoTecnico,
  ) {
    final esquema = Theme.of(context).colorScheme;
    final acciones = <Widget>[];

    if (telefonoTecnico != null && telefonoTecnico.isNotEmpty) {
      acciones.add(
        OutlinedButton.icon(
          onPressed: () => _llamar(telefonoTecnico),
          icon: const Icon(Icons.call_rounded),
          label: Text(esCliente ? 'Llamar al técnico' : 'Llamar'),
        ),
      );
      acciones.add(const SizedBox(height: 12));
    }
    acciones.add(
      OutlinedButton.icon(
        onPressed: () => _abrirRuta(cita.latitud, cita.longitud),
        icon: const Icon(Icons.directions_rounded),
        label: const Text('Cómo llegar'),
      ),
    );
    acciones.add(const SizedBox(height: 12));

    if (esCliente) {
      if (cita.estado == EstadoCita.completada &&
          !context.read<CitasProveedor>().estaCalificada(cita.id)) {
        acciones.add(
          Presionable(
            child: FilledButton.icon(
              onPressed: () => _calificar(context, cita),
              icon: const Icon(Icons.star_rounded),
              label: const Text('Calificar al técnico'),
            ),
          ),
        );
        acciones.add(const SizedBox(height: 12));
      }
      if (cita.estado == EstadoCita.pendiente) {
        acciones.add(
          Presionable(
            child: FilledButton.icon(
              onPressed: () => context.push('/citas/${cita.id}/editar'),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar cita'),
            ),
          ),
        );
        acciones.add(const SizedBox(height: 12));
      }
      if (cita.esActiva) {
        acciones.add(
          Presionable(
            child: OutlinedButton.icon(
              onPressed: () => _cambiarEstado(
                context,
                cita,
                EstadoCita.cancelada,
                'Cita cancelada',
              ),
              icon: const Icon(Icons.event_busy_rounded),
              label: const Text('Cancelar cita'),
            ),
          ),
        );
        acciones.add(const SizedBox(height: 12));
      }
      acciones.add(
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: esquema.error,
            minimumSize: const Size(48, 48),
          ),
          onPressed: () => _eliminar(context, cita),
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Eliminar cita'),
        ),
      );
      return acciones;
    }

    if (cita.estado == EstadoCita.pendiente) {
      acciones.add(
        Presionable(
          child: FilledButton.icon(
            onPressed: () => _cambiarEstado(
              context,
              cita,
              EstadoCita.confirmada,
              'Cita confirmada',
            ),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Confirmar cita'),
          ),
        ),
      );
      acciones.add(const SizedBox(height: 12));
      acciones.add(
        Presionable(
          child: OutlinedButton.icon(
            onPressed: () => _cambiarEstado(
              context,
              cita,
              EstadoCita.cancelada,
              'Cita rechazada',
            ),
            icon: const Icon(Icons.close_rounded),
            label: const Text('Rechazar'),
          ),
        ),
      );
    }
    if (cita.estado == EstadoCita.confirmada) {
      acciones.add(
        Presionable(
          child: FilledButton.icon(
            onPressed: () => _cambiarEstado(
              context,
              cita,
              EstadoCita.completada,
              'Trabajo marcado como completado',
            ),
            icon: const Icon(Icons.task_alt_rounded),
            label: const Text('Marcar como completada'),
          ),
        ),
      );
    }
    return acciones;
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.titulo, required this.valor});

  final IconData icono;
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 22, color: esquema.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: texto.bodySmall?.copyWith(
                  color: esquema.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                valor,
                style: texto.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AvisoPendiente extends StatelessWidget {
  const _AvisoPendiente();

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: esquema.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_upload_outlined, color: esquema.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Guardada en tu teléfono. Se sincronizará cuando haya conexión.',
              style: TextStyle(color: esquema.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogoCalificar extends StatefulWidget {
  const _DialogoCalificar();

  @override
  State<_DialogoCalificar> createState() => _DialogoCalificarState();
}

class _DialogoCalificarState extends State<_DialogoCalificar> {
  int _puntaje = 5;
  final _comentario = TextEditingController();

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Califica el servicio'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i',
                  onPressed: () => setState(() => _puntaje = i),
                  icon: Icon(
                    i <= _puntaje
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: const Color(0xFFF59E0B),
                    size: 34,
                  ),
                ),
            ],
          ),
          TextField(
            controller: _comentario,
            maxLength: 140,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Comentario (opcional)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, (_puntaje, _comentario.text.trim())),
          child: const Text('Enviar'),
        ),
      ],
    );
  }
}
