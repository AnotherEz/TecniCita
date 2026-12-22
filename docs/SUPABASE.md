# Preparar Supabase para TecniCita

Tiempo estimado: 5 minutos. Todo se hace desde el panel web, sin instalar nada.

## 1. Crear el proyecto
1. Entra a <https://supabase.com> → **New project**.
2. Elige un nombre (por ejemplo `tecnicita`), una contraseña de base de datos y la región más cercana (São Paulo).
3. Espera a que termine de crearse.

## 2. Crear las tablas, reglas y seguridad
1. Menú **SQL Editor** → **New query**.
2. Pega todo el contenido de [`supabase/schema.sql`](../supabase/schema.sql) → **Run**. Debe terminar con *Success*.
   El script es idempotente: si lo ejecutas de nuevo no rompe nada.
3. (Opcional, recomendado para la demo) Pega y ejecuta [`supabase/seed_demo.sql`](../supabase/seed_demo.sql).
   Crea 7 técnicos que ya pueden iniciar sesión con contraseña `Tecnicita2026`
   (`carlos@tecnicita.pe`, `luis@…`, `marco@…`, `jorge@…`, `andrea@…`, `diego@…`, `rosa@…`).

## 3. Permitir el registro directo
**Authentication → Sign In / Providers → Email** → desactiva **Confirm email**.
(Si lo dejas activo, la app avisa "revisa tu correo" y el usuario debe confirmar antes de entrar.)

## 4. Copiar las claves
**Project Settings → API**:
- **Project URL** → `SUPABASE_URL`
- **anon public** → `SUPABASE_ANON_KEY`

La clave `anon` es pública por diseño. Lo que protege los datos son las políticas RLS del script.
**Nunca** pongas la clave `service_role` en la app.

## 5. Verificar que Realtime y Storage quedaron activos
- **Database → Replication**: `citas` y `tecnicos` deben figurar en la publicación `supabase_realtime`.
- **Storage**: debe existir el bucket público `fotos-citas`.

## 6. Conectar la app
- Compilando: `flutter run --dart-define-from-file=env.json` (copia `env.example.json` a `env.json`).
- O sin recompilar: abre el APK y pega la URL y la clave en la pantalla "Conecta TecniCita a Supabase".

## Probar la sincronización entre dispositivos
1. Instala el APK en dos teléfonos (o un teléfono y un emulador).
2. En el primero crea una cuenta **Cliente**; en el segundo entra como técnico (por ejemplo `carlos@tecnicita.pe`).
3. El cliente agenda una cita con Carlos: aparece en segundos en el teléfono del técnico, con notificación.
4. El técnico la confirma: el cliente ve el cambio y recibe la notificación.
5. Prueba del modo avión: activa el modo avión en el cliente, agenda otra cita (queda "pendiente de sincronizar") y
   desactívalo: la cita se envía sola.
