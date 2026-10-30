import 'package:flutter/widgets.dart';

import '../modelos/usuario.dart';
import '../servicios/preferencias.dart';

class BorradorProveedor extends ChangeNotifier {
  BorradorProveedor(this._preferencias)
    : _guardado = _preferencias.leerBorrador(),
      _ultimaPausa = _preferencias.leerUltimaPausa();

  final Preferencias _preferencias;

  BorradorCita? _guardado;
  BorradorCita? _enEdicion;
  AppLifecycleState _estadoActual = AppLifecycleState.resumed;
  DateTime? _ultimaPausa;

  BorradorCita? get guardado => _guardado;
  AppLifecycleState get estadoActual => _estadoActual;
  DateTime? get ultimaPausa => _ultimaPausa;

  void actualizar(BorradorCita borrador) {
    _enEdicion = borrador;
  }

  Future<void> alCambiarCiclo(AppLifecycleState estado) async {
    _estadoActual = estado;
    final saleDePrimerPlano =
        estado == AppLifecycleState.paused ||
        estado == AppLifecycleState.inactive ||
        estado == AppLifecycleState.hidden;
    if (saleDePrimerPlano) {
      _ultimaPausa = DateTime.now();
      await _preferencias.guardarUltimaPausa(_ultimaPausa!);
      await persistir();
    }
    notifyListeners();
  }

  Future<void> persistir() async {
    final borrador = _enEdicion;
    if (borrador == null || borrador.estaVacio) {
      return;
    }
    _guardado = borrador;
    await _preferencias.guardarBorrador(borrador);
  }

  BorradorCita? tomarGuardado() {
    final borrador = _guardado;
    if (borrador == null || borrador.estaVacio) {
      return null;
    }
    return borrador;
  }

  Future<void> descartar() async {
    _enEdicion = null;
    _guardado = null;
    await _preferencias.borrarBorrador();
  }
}
