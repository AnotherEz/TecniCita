import 'package:flutter/material.dart';

import '../servicios/preferencias.dart';

class TemaProveedor extends ChangeNotifier {
  TemaProveedor(this._preferencias) : _modo = _preferencias.leerModo();

  final Preferencias _preferencias;
  ThemeMode _modo;

  ThemeMode get modo => _modo;
  bool get esOscuro => _modo == ThemeMode.dark;

  Future<void> cambiarOscuro(bool oscuro) async {
    if (oscuro) {
      _modo = ThemeMode.dark;
    } else {
      _modo = ThemeMode.light;
    }
    notifyListeners();
    await _preferencias.guardarModo(_modo);
  }
}
