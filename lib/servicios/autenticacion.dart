import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../modelos/tipos.dart';
import '../modelos/usuario.dart';

class ErrorAutenticacion implements Exception {
  const ErrorAutenticacion(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Traduce los errores de Supabase Auth. El orden importa: primero lo que
/// se reconoce por TIPO o CÓDIGO y solo al final por texto, porque los
/// errores de red incluyen la URL de la petición (`...grant_type=password`)
/// y no deben confundirse con errores de contraseña.
String traducirErrorAuth(AuthException e) {
  const sinConexion = 'Sin conexión. Conéctate a internet para entrar';
  if (e is AuthRetryableFetchException) {
    return sinConexion;
  }
  final codigo = e is AuthApiException ? (e.code ?? '') : '';
  final texto = e.message.toLowerCase();

  switch (codigo) {
    case 'invalid_credentials':
      return 'Correo o contraseña incorrectos';
    case 'user_already_exists':
    case 'email_exists':
      return 'Ese correo ya tiene una cuenta';
    case 'email_not_confirmed':
      return 'Confirma tu correo antes de iniciar sesión';
    case 'weak_password':
      return 'La contraseña es muy débil. Usa al menos 6 caracteres';
    case 'over_request_rate_limit':
    case 'over_email_send_rate_limit':
      return 'Demasiados intentos. Espera un momento y vuelve a probar';
    case 'signup_disabled':
      return 'El registro de cuentas está desactivado';
  }
  if (e is AuthWeakPasswordException) {
    return 'La contraseña es muy débil. Usa al menos 6 caracteres';
  }
  if (texto.contains('invalid login')) {
    return 'Correo o contraseña incorrectos';
  }
  if (texto.contains('already registered') || texto.contains('already been')) {
    return 'Ese correo ya tiene una cuenta';
  }
  if (texto.contains('email not confirmed')) {
    return 'Confirma tu correo antes de iniciar sesión';
  }
  if (texto.contains('rate limit') || e.statusCode == '429') {
    return 'Demasiados intentos. Espera un momento y vuelve a probar';
  }
  if (texto.contains('socketexception') ||
      texto.contains('clientexception') ||
      texto.contains('failed host lookup') ||
      texto.contains('network is unreachable') ||
      texto.contains('connection')) {
    return sinConexion;
  }
  if (texto.contains('should be at least') ||
      texto.contains('least 6 characters')) {
    return 'La contraseña debe tener al menos 6 caracteres';
  }
  return e.message;
}

/// Registro e inicio de sesión con Supabase Auth.
///
/// Supabase guarda la sesión cifrada en el teléfono, así que al reabrir la app
/// SIN internet el usuario sigue dentro (se lee de `currentSession`, sin red).
class ServicioAutenticacion {
  ServicioAutenticacion([SupabaseClient? cliente])
    : _auth = (cliente ?? Supabase.instance.client).auth;

  final GoTrueClient _auth;

  /// Usuario de la sesión guardada, o `null` si no hay ninguna.
  Usuario? restaurar() {
    final usuario = _auth.currentSession?.user;
    if (usuario == null) {
      return null;
    }
    return _aUsuario(usuario);
  }

  /// Emite cuando la sesión se cerró desde fuera (cuenta revocada, etc.).
  Stream<void> get alCerrarseSesion {
    return _auth.onAuthStateChange
        .where((cambio) => cambio.event == AuthChangeEvent.signedOut)
        .map((_) {});
  }

  Future<Usuario> iniciarSesion(String correo, String clave) async {
    try {
      final respuesta = await _auth.signInWithPassword(
        email: correo.trim(),
        password: clave,
      );
      final usuario = respuesta.user;
      if (usuario == null) {
        throw const ErrorAutenticacion('No se pudo iniciar sesión');
      }
      return _aUsuario(usuario);
    } on AuthException catch (e) {
      throw ErrorAutenticacion(traducirErrorAuth(e));
    } on ErrorAutenticacion {
      rethrow;
    } catch (e) {
      throw ErrorAutenticacion(_traducirGenerico(e));
    }
  }

  Future<Usuario> registrar({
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
    try {
      final respuesta = await _auth.signUp(
        email: correo.trim(),
        password: clave,
        data: {
          'nombre': nombre.trim(),
          'rol': rol.name,
          'telefono': telefono.trim(),
          if (rol == RolUsuario.tecnico) ...{
            'servicio': (servicio ?? TipoServicio.electricidad).name,
            'descripcion': descripcion.trim(),
            'latitud': ?latitud,
            'longitud': ?longitud,
          },
        },
      );
      if (respuesta.session == null) {
        throw const ErrorAutenticacion(
          'Cuenta creada. Revisa tu correo para confirmarla y luego inicia sesión.',
        );
      }
      return _aUsuario(respuesta.user!);
    } on AuthException catch (e) {
      throw ErrorAutenticacion(traducirErrorAuth(e));
    } on ErrorAutenticacion {
      rethrow;
    } catch (e) {
      throw ErrorAutenticacion(_traducirGenerico(e));
    }
  }

  Future<void> cerrarSesion() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Sin red: igual se borra la sesión local.
      await _auth.signOut(scope: SignOutScope.local);
    }
  }

  Usuario _aUsuario(User usuario) {
    final meta = usuario.userMetadata ?? const <String, dynamic>{};
    final correo = usuario.email ?? '';
    final nombre = (meta['nombre'] as String?)?.trim();
    return Usuario(
      id: usuario.id,
      nombre: (nombre == null || nombre.isEmpty)
          ? correo.split('@').first
          : nombre,
      correo: correo,
      rol: rolDesdeClave(meta['rol'] as String?),
      telefono: (meta['telefono'] as String?) ?? '',
    );
  }

  String _traducirGenerico(Object e) {
    final texto = e.toString();
    if (texto.contains('SocketException') ||
        texto.contains('ClientException') ||
        texto.contains('Failed host lookup')) {
      return 'Sin conexión. Conéctate a internet para entrar';
    }
    return 'Ocurrió un error inesperado. Intenta de nuevo';
  }
}
