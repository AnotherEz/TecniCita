/// Datos de conexión a Supabase.
///
/// No se escriben en el código: se inyectan al compilar con
/// `--dart-define-from-file=env.json` (ver README). La clave `anon` es pública
/// por diseño; lo que protege los datos son las políticas RLS de `supabase/schema.sql`.
class ConfigSupabase {
  const ConfigSupabase._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String claveAnonima = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static bool get estaConfigurado {
    return url.startsWith('http') && claveAnonima.isNotEmpty;
  }
}
