import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/tipos.dart';
import '../modelos/usuario.dart';

class Preferencias {
  Preferencias(this._prefs);

  final SharedPreferences _prefs;

  static const String _claveModo = 'modo_tema';
  static const String _claveNombre = 'sesion_nombre';
  static const String _claveRol = 'sesion_rol';
  static const String _claveTecnico = 'sesion_tecnico_id';
  static const String _claveBorrador = 'borrador_cita';
  static const String _clavePausa = 'ultima_pausa';

  static Future<Preferencias> abrir() async {
    final prefs = await SharedPreferences.getInstance();
    return Preferencias(prefs);
  }

  ThemeMode leerModo() {
    final indice = _prefs.getInt(_claveModo);
    if (indice == null) {
      return ThemeMode.light;
    }
    return ThemeMode.values[indice];
  }

  Future<void> guardarModo(ThemeMode modo) async {
    await _prefs.setInt(_claveModo, modo.index);
  }

  Usuario? leerSesion() {
    final nombre = _prefs.getString(_claveNombre);
    final rol = _prefs.getInt(_claveRol);
    if (nombre == null || rol == null) {
      return null;
    }
    return Usuario(
      nombre: nombre,
      rol: RolUsuario.values[rol],
      tecnicoId: _prefs.getInt(_claveTecnico),
    );
  }

  Future<void> guardarSesion(Usuario usuario) async {
    await _prefs.setString(_claveNombre, usuario.nombre);
    await _prefs.setInt(_claveRol, usuario.rol.index);
    if (usuario.tecnicoId != null) {
      await _prefs.setInt(_claveTecnico, usuario.tecnicoId!);
    } else {
      await _prefs.remove(_claveTecnico);
    }
  }

  Future<void> borrarSesion() async {
    await _prefs.remove(_claveNombre);
    await _prefs.remove(_claveRol);
    await _prefs.remove(_claveTecnico);
  }

  BorradorCita? leerBorrador() {
    final texto = _prefs.getString(_claveBorrador);
    if (texto == null) {
      return null;
    }
    try {
      final mapa = jsonDecode(texto) as Map<String, dynamic>;
      return BorradorCita.desdeMapa(mapa);
    } catch (_) {
      return null;
    }
  }

  Future<void> guardarBorrador(BorradorCita borrador) async {
    await _prefs.setString(_claveBorrador, jsonEncode(borrador.aMapa()));
  }

  Future<void> borrarBorrador() async {
    await _prefs.remove(_claveBorrador);
  }

  DateTime? leerUltimaPausa() {
    final millis = _prefs.getInt(_clavePausa);
    if (millis == null) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> guardarUltimaPausa(DateTime momento) async {
    await _prefs.setInt(_clavePausa, momento.millisecondsSinceEpoch);
  }
}
