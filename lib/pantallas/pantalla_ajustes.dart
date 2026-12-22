import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modelos/tipos.dart';
import '../nucleo/formato.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/borrador_proveedor.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tecnicos_proveedor.dart';
import '../proveedores/tema_proveedor.dart';
import '../servicios/sincronizador.dart';
import '../widgets/tarjeta_equipo.dart';

class PantallaAjustes extends StatelessWidget {
  const PantallaAjustes({super.key});

  Future<void> _cerrarSesion(BuildContext context) async {
    final sesion = context.read<SesionProveedor>();
    final sync = context.read<Sincronizador>();
    // Antes de salir se intenta enviar lo pendiente para no perderlo.
    await sync.sincronizar();
    if (!context.mounted) {
      return;
    }
    final pendientes = sync.pendientes;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: Text(
        pendientes > 0
            ? 'Tienes $pendientes '
                '${pendientes == 1 ? 'cambio pendiente' : 'cambios pendientes'} '
                'sin sincronizar por falta de conexión. Si cierras sesión '
                'ahora, se perderán.'
            : 'Tus citas están guardadas en tu cuenta y volverán a '
                'aparecer cuando inicies sesión.',
      ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 44)),
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmado == true) {
      await sesion.cerrar();
    }
  }

  Future<void> _actualizarUbicacion(BuildContext context) async {
    final tecnicos = context.read<TecnicosProveedor>();
    final sync = context.read<Sincronizador>();
    final mensajero = ScaffoldMessenger.of(context);
    await tecnicos.actualizarUbicacion();
    final posicion = tecnicos.posicion;
    if (!posicion.esReal) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('No pudimos obtener tu ubicación. Activa el GPS.'),
        ),
      );
      return;
    }
    try {
      await sync.actualizarUbicacionTecnico(
        posicion.latitud,
        posicion.longitud,
      );
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('Ubicación actualizada para tus clientes'),
        ),
      );
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('Necesitas conexión para actualizar tu ubicación'),
        ),
      );
    }
  }

  String _textoSync(Sincronizador sync) {
    switch (sync.estado) {
      case EstadoSync.sincronizando:
        return 'Sincronizando…';
      case EstadoSync.sinConexion:
        return 'Sin conexión · ${sync.pendientes} cambio(s) por enviar';
      case EstadoSync.error:
        return 'Error: ${sync.ultimoError ?? 'intenta de nuevo'}';
      case EstadoSync.sincronizado:
        final ultima = sync.ultimaSync;
        final cuando = ultima == null ? 'aún no' : Formato.fechaHora(ultima);
        return 'Al día · última sincronización: $cuando';
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SesionProveedor>().usuario;
    final tema = context.watch<TemaProveedor>();
    final ciclo = context.watch<BorradorProveedor>();
    final sync = context.watch<Sincronizador>();
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final margen = Responsivo.margenHorizontal(context);
    if (usuario == null) {
      return const SizedBox.shrink();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ContenidoCentrado(
        anchoMaximo: 720,
        child: ListView(
          padding: EdgeInsets.fromLTRB(margen, 8, margen, 32),
          children: [
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  radius: 24,
                  backgroundColor: esquema.primary,
                  foregroundColor: esquema.onPrimary,
                  child: Text(usuario.nombre.substring(0, 1).toUpperCase()),
                ),
                title: Text(
                  usuario.nombre,
                  style: texto.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text('${usuario.rol.etiqueta} · ${usuario.correo}'),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Modo oscuro'),
                    subtitle: const Text('Se recuerda aunque cierres la app'),
                    value: tema.esOscuro,
                    onChanged: tema.cambiarOscuro,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: const Icon(Icons.sync_alt_rounded),
                    title: const Text('Ciclo de vida de la app'),
                    subtitle: Text(_textoCiclo(ciclo)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: sync.sincronizando
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Icon(Icons.cloud_sync_outlined),
                    title: const Text('Sincronización'),
                    subtitle: Text(_textoSync(sync)),
                    trailing: IconButton(
                      tooltip: 'Sincronizar ahora',
                      onPressed: sync.sincronizando ? null : sync.sincronizar,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ),
                  if (usuario.esTecnico) ...[
                    const Divider(height: 1),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      leading: const Icon(Icons.my_location_rounded),
                      title: const Text('Actualizar mi ubicación'),
                      subtitle: const Text(
                        'Los clientes te ven según donde trabajas ahora',
                      ),
                      onTap: () => _actualizarUbicacion(context),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            const TarjetaEquipo(),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: esquema.error),
              onPressed: () => _cerrarSesion(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }

  String _textoCiclo(BorradorProveedor ciclo) {
    final pausa = ciclo.ultimaPausa;
    final estado = ciclo.estadoActual.name;
    if (pausa == null) {
      return 'Estado actual: $estado. Aún no pasó a segundo plano.';
    }
    return 'Estado actual: $estado. Último segundo plano: ${Formato.fechaHora(pausa)}';
  }
}
