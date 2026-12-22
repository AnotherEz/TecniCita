import 'package:flutter_test/flutter_test.dart';
import 'package:gotrue/gotrue.dart';
import 'package:tecnicita/servicios/autenticacion.dart';

void main() {
  // El mensaje real de un error de red incluye la URL con "grant_type=password".
  const urlLogin = 'https://x.supabase.co/auth/v1/token?grant_type=password';

  String traducir(AuthException e) => traducirErrorAuth(e);

  test('un error de red no se confunde con un error de contraseña', () {
    final e = AuthRetryableFetchException(
      message:
          'ClientException with SocketException: Failed host lookup, uri=$urlLogin',
    );
    expect(traducir(e), contains('Sin conexión'));
  });

  test('un texto de red con la URL tampoco', () {
    final e = AuthException('Failed host lookup: uri=$urlLogin');
    expect(traducir(e), contains('Sin conexión'));
  });

  test('credenciales inválidas por código', () {
    final e = AuthApiException(
      'Invalid login credentials',
      statusCode: '400',
      code: 'invalid_credentials',
    );
    expect(traducir(e), 'Correo o contraseña incorrectos');
  });

  test('correo repetido en el registro', () {
    final e = AuthApiException(
      'User already registered',
      statusCode: '422',
      code: 'user_already_exists',
    );
    expect(traducir(e), 'Ese correo ya tiene una cuenta');
  });

  test('un mensaje desconocido se muestra tal cual, sin disfrazarlo', () {
    expect(
      traducir(AuthException('Algo raro del servidor')),
      'Algo raro del servidor',
    );
  });
}
