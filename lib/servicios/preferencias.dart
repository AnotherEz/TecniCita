import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/usuario.dart';

class Preferencias {
  Preferencias(this._prefs);

  final SharedPreferences _prefs;

  static const String _claveModo = 'modo_tema';
  static const String _claveBorrador = 'borrador_cita';
  static const String _clavePausa = 'ultima_pausa';
  static const String _claveCalificadas = 'citas_calificadas';
  static const String _claveSupabaseUrl = 'supabase_url';
  static const String _claveSupabaseClave = 'supabase_clave';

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

  /// Ids de citas que este usuario ya calificó (para no ofrecerlo de nuevo).
  Set<String> leerCalificadas() {
    return (_prefs.getStringList(_claveCalificadas) ?? const <String>[])
        .toSet();
  }

  Future<void> marcarCalificada(String citaId) async {
    final actuales = leerCalificadas()..add(citaId);
    await _prefs.setStringList(_claveCalificadas, actuales.toList());
  }

  /// Conexión a Supabase escrita en el propio teléfono (si el APK se compiló
  /// sin las claves).
  (String, String)? leerSupabase() {
    final url = _prefs.getString(_claveSupabaseUrl);
    final clave = _prefs.getString(_claveSupabaseClave);
    if (url == null || clave == null) {
      return null;
    }
    return (url, clave);
  }

  Future<void> guardarSupabase(String url, String clave) async {
    await _prefs.setString(_claveSupabaseUrl, url);
    await _prefs.setString(_claveSupabaseClave, clave);
  }
}
