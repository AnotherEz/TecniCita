import 'dart:async';

import 'package:flutter/foundation.dart';

import '../modelos/tipos.dart';
import '../modelos/usuario.dart';
import '../servicios/autenticacion.dart';

class SesionProveedor extends ChangeNotifier {
  SesionProveedor(this._auth, {this.alCerrar}) : _usuario = _auth.restaurar() {
    _suscripcion = _auth.alCerrarseSesion.listen((_) {
      if (_usuario != null) {
        _usuario = null;
        alCerrar?.call();
        notifyListeners();
      }
    });
  }

  final ServicioAutenticacion _auth;

  /// Limpia datos locales y detiene la sincronización.
  final Future<void> Function()? alCerrar;
  late final StreamSubscription<void> _suscripcion;
  Usuario? _usuario;

  Usuario? get usuario => _usuario;
  bool get haIniciado => _usuario != null;

  Future<void> iniciarSesion(String correo, String clave) async {
    _usuario = await _auth.iniciarSesion(correo, clave);
    notifyListeners();
  }

  Future<void> registrar({
    required String correo,
    required String clave,
    required String nombre,
    required RolUsuario rol,
    String telefono = '',
    TipoServicio? servicio,
    String descripcion = '',
    double? latitud,
    double? longitud,
  }) async {
    _usuario = await _auth.registrar(
      correo: correo,
      clave: clave,
      nombre: nombre,
      rol: rol,
      telefono: telefono,
      servicio: servicio,
      descripcion: descripcion,
      latitud: latitud,
      longitud: longitud,
    );
    notifyListeners();
  }

  Future<void> cerrar() async {
    await alCerrar?.call();
    await _auth.cerrarSesion();
    _usuario = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}
