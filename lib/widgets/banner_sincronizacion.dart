import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modelos/tipos.dart';
import '../servicios/sincronizador.dart';

/// Franja que aparece solo cuando algo requiere atención: sin conexión,
/// cambios por enviar o un error del servidor. Si todo está al día, no se ve.
class BannerSincronizacion extends StatelessWidget {
  const BannerSincronizacion({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<Sincronizador>();
    final esquema = Theme.of(context).colorScheme;

    IconData? icono;
    String? mensaje;
    Color fondo = esquema.secondaryContainer;
    Color frente = esquema.onSecondaryContainer;

    switch (sync.estado) {
      case EstadoSync.sinConexion:
        icono = Icons.cloud_off_rounded;
        mensaje = sync.pendientes > 0
            ? 'Sin conexión · ${sync.pendientes} cambio(s) por enviar'
            : 'Sin conexión · trabajando con datos guardados';
        fondo = esquema.tertiaryContainer;
        frente = esquema.onTertiaryContainer;
      case EstadoSync.error:
        icono = Icons.sync_problem_rounded;
        mensaje = 'No se pudo sincronizar. Reintentaremos en un momento';
        fondo = esquema.errorContainer;
        frente = esquema.onErrorContainer;
      case EstadoSync.sincronizando:
        if (sync.pendientes > 0) {
          icono = Icons.cloud_sync_rounded;
          mensaje = 'Enviando ${sync.pendientes} cambio(s)…';
        }
      case EstadoSync.sincronizado:
        if (sync.pendientes > 0) {
          icono = Icons.cloud_upload_outlined;
          mensaje = '${sync.pendientes} cambio(s) por enviar';
        }
    }

    final visible = icono != null && mensaje != null;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: visible
          ? Material(
              color: fondo,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(icono, size: 18, color: frente),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          mensaje,
                          style: TextStyle(
                            color: frente,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
