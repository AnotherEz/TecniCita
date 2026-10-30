import 'package:flutter/foundation.dart';

import '../modelos/usuario.dart';
import '../servicios/preferencias.dart';

class SesionProveedor extends ChangeNotifier {
  SesionProveedor(this._preferencias) : _usuario = _preferencias.leerSesion();

  final Preferencias _preferencias;
  Usuario? _usuario;

  Usuario? get usuario => _usuario;
  bool get haIniciado => _usuario != null;

  Future<void> iniciar(Usuario usuario) async {
    _usuario = usuario;
    notifyListeners();
    await _preferencias.guardarSesion(usuario);
  }

  Future<void> cerrar() async {
    _usuario = null;
    notifyListeners();
    await _preferencias.borrarSesion();
  }
}
