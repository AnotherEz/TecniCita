import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../pantallas/caparazon_navegacion.dart';
import '../pantallas/pantalla_ajustes.dart';
import '../pantallas/pantalla_citas.dart';
import '../pantallas/pantalla_detalle.dart';
import '../pantallas/pantalla_formulario.dart';
import '../pantallas/pantalla_inicio.dart';
import '../pantallas/pantalla_login.dart';
import '../pantallas/pantalla_perfil.dart';
import '../proveedores/sesion_proveedor.dart';

class Rutas {
  static final GlobalKey<NavigatorState> _claveRaiz =
      GlobalKey<NavigatorState>();

  static GoRouter crear(SesionProveedor sesion) {
    return GoRouter(
      navigatorKey: _claveRaiz,
      initialLocation: '/inicio',
      refreshListenable: sesion,
      redirect: (context, estado) {
        final enLogin = estado.matchedLocation == '/login';
        if (!sesion.haIniciado && !enLogin) {
          return '/login';
        }
        if (sesion.haIniciado && enLogin) {
          return '/inicio';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, estado) => const PantallaLogin(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, estado, shell) =>
              CaparazonNavegacion(shell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/inicio',
                  builder: (context, estado) => const PantallaInicio(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/citas',
                  builder: (context, estado) => const PantallaCitas(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/ajustes',
                  builder: (context, estado) => const PantallaAjustes(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/citas/nueva',
          parentNavigatorKey: _claveRaiz,
          builder: (context, estado) {
            final tecnico = estado.uri.queryParameters['tecnico'];
            return PantallaFormulario(tecnicoInicial: tecnico);
          },
        ),
        GoRoute(
          path: '/citas/:id',
          parentNavigatorKey: _claveRaiz,
          builder: (context, estado) {
            final id = estado.pathParameters['id']!;
            return PantallaDetalle(citaId: id);
          },
        ),
        GoRoute(
          path: '/citas/:id/editar',
          parentNavigatorKey: _claveRaiz,
          builder: (context, estado) {
            final id = estado.pathParameters['id']!;
            return PantallaFormulario(citaId: id);
          },
        ),
        GoRoute(
          path: '/perfil',
          parentNavigatorKey: _claveRaiz,
          builder: (context, estado) => const PantallaPerfil(),
        ),
      ],
    );
  }
}
