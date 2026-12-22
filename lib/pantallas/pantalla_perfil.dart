import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modelos/usuario.dart';
import '../nucleo/formato.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tecnicos_proveedor.dart';

class PantallaPerfil extends StatelessWidget {
  const PantallaPerfil({super.key});

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SesionProveedor>().usuario;
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final margen = Responsivo.margenHorizontal(context);

    if (usuario == null) {
      return const SizedBox.shrink();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        centerTitle: false,
      ),
      body: ContenidoCentrado(
        anchoMaximo: 600,
        child: ListView(
          padding: EdgeInsets.fromLTRB(margen, 16, margen, 32),
          children: [
            // Avatar y nombre
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: esquema.primary,
                    foregroundColor: esquema.onPrimary,
                    child: Text(
                      usuario.nombre.substring(0, 1).toUpperCase(),
                      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    usuario.nombre,
                    style: texto.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: esquema.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      usuario.rol.etiqueta,
                      style: TextStyle(
                        color: esquema.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Información de contacto
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.email_outlined, color: esquema.onSurfaceVariant),
                    title: const Text('Correo'),
                    subtitle: Text(usuario.correo),
                  ),
                  if (usuario.telefono.isNotEmpty) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.phone_outlined, color: esquema.onSurfaceVariant),
                      title: const Text('Teléfono'),
                      subtitle: Text(usuario.telefono),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Información adicional según rol
            if (usuario.esTecnico) _PerfilTecnico(usuario: usuario),
          ],
        ),
      ),
    );
  }
}

class _PerfilTecnico extends StatelessWidget {
  const _PerfilTecnico({required this.usuario});

  final Usuario usuario;

  @override
  Widget build(BuildContext context) {
    final tecnicos = context.watch<TecnicosProveedor>();
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final tecnicoActual = tecnicos.buscarPorId(usuario.id);

    if (tecnicoActual == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Información del técnico',
          style: texto.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.build_rounded, color: esquema.onSurfaceVariant),
                title: const Text('Especialidad'),
                subtitle: Text(tecnicoActual.tecnico.especialidad.etiqueta),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.star_rounded, color: const Color(0xFFD97706)),
                title: const Text('Calificación promedio'),
                subtitle: Text(
                  tecnicoActual.tecnico.promedio > 0
                      ? '${tecnicoActual.tecnico.promedio.toStringAsFixed(1)} / 5.0'
                      : 'Sin calificaciones aún',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.check_circle_rounded, color: esquema.onSurfaceVariant),
                title: const Text('Trabajos completados'),
                subtitle: Text('${tecnicoActual.tecnico.contador}'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
