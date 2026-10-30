import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modelos/tipos.dart';
import '../nucleo/formato.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/borrador_proveedor.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tema_proveedor.dart';
import '../widgets/tarjeta_equipo.dart';

class PantallaAjustes extends StatelessWidget {
  const PantallaAjustes({super.key});

  Future<void> _cerrarSesion(BuildContext context) async {
    final sesion = context.read<SesionProveedor>();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Tus citas seguirán guardadas en este dispositivo.',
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

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SesionProveedor>().usuario;
    final tema = context.watch<TemaProveedor>();
    final ciclo = context.watch<BorradorProveedor>();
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
                subtitle: Text(usuario.rol.etiqueta),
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
                  const ListTile(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Icon(Icons.cloud_off_rounded),
                    title: Text('Funciona sin internet'),
                    subtitle: Text(
                      'Citas en SQLite y ajustes en preferencias locales',
                    ),
                  ),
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
