# TecniCita

> Conecta clientes con técnicos de confianza (electricidad, gasfitería y reparación de PC) en Piura.
> App móvil **Flutter + Supabase**, con sincronización entre dispositivos y funcionamiento **offline-first**.

**Universidad Nacional de Piura** · Facultad de Ingeniería Industrial · Escuela Profesional de Ingeniería Informática
**Asignatura:** Tecnología y Desarrollo Móvil (Semestre 2026-II) · **Docente:** Ing. Henry Mitchell Taype Cruzado

| Integrantes |
|---|
| Fernandez Flores, Edinson Eduardo |
| Sullon Ramos, Nancy Yanet |
| Madrid Guerrero, Marco Javier |
| Castillo Garcia, Eduardo Francisco |

🎥 Video: _(pendiente: enlace de YouTube)_ · 📦 APK firmado: [sección Releases](https://github.com/AnotherEz/TecniCita/releases)

---

## Capturas de la app

<p align="center">
  <img src="capturas/01-login.jpg" width="230" alt="Inicio de sesión y registro">
  &nbsp;
  <img src="capturas/02-nueva-cita.jpg" width="230" alt="Nueva cita con GPS y foto">
  &nbsp;
  <img src="capturas/03-mis-citas.jpg" width="230" alt="Mis citas">
</p>
<p align="center"><em>Inicio de sesión · Nueva cita (ubicación GPS fijada y foto) · Mis citas.
Capturadas en un Samsung Galaxy S23.</em></p>

---

## 1. Problema y propuesta de valor

Conseguir un técnico confiable y cercano depende hoy del boca a boca: no se sabe quién está disponible, cuánto
demora en llegar ni si el horario se cruza con otro cliente. TecniCita permite:

- **Clientes:** ver técnicos ordenados por distancia (lista o mapa), agendar una cita con foto del desperfecto y
  ubicación GPS, seguir su estado en tiempo real y calificar el servicio.
- **Técnicos:** registrarse con su especialidad y ubicación, recibir solicitudes al instante, confirmarlas,
  rechazarlas o marcarlas como completadas.

La diferencia con una agenda local es que **todo se sincroniza entre dispositivos** y **sigue funcionando sin
internet** (el celular guarda los cambios y los envía cuando vuelve la conexión).

## 2. Funcionalidades (MVP)

| Módulo | Cliente | Técnico |
|---|---|---|
| Cuenta | Registro e inicio de sesión (correo y contraseña) | Registro con especialidad, teléfono y ubicación |
| Inicio | Técnicos cercanos (lista o mapa), filtro por servicio, resumen de citas | Resumen de solicitudes y próximas citas |
| Citas | Crear, editar (solo pendientes), cancelar y eliminar. Búsqueda, filtros y calendario | Confirmar, rechazar y completar |
| Cámara | Foto del desperfecto (cámara o galería), subida a Storage | Ve la foto del cliente |
| GPS | Ubicación de la cita y distancia a cada técnico | Actualiza dónde trabaja |
| Mapa | Técnicos cercanos y ubicación de la cita (OpenStreetMap) | Ubicación del cliente y "Cómo llegar" |
| Sincronización | Estado visible, cola offline, reintentos automáticos | Igual |
| Notificaciones | Cita confirmada, completada o cancelada | Nueva solicitud, cita cancelada |
| Reseñas | Calificación 1–5 y comentario al completarse | El promedio se actualiza solo |
| Preferencias | Modo oscuro, borrador de cita que se recupera al volver | Igual |

**Reglas de negocio validadas en el servidor:** un técnico no puede tener dos citas activas que se crucen
(1 hora por cita); el cliente solo edita citas pendientes; el técnico solo cambia el estado, con transiciones
válidas; las calificaciones y el contador de trabajos no se pueden falsificar desde la app.

**Límites declarados del alcance actual:** no hay pagos ni chat; el login exige internet la primera vez (después la
sesión queda guardada y se puede abrir sin conexión); calificar necesita conexión; los mapas necesitan internet para
descargar las losetas (la dirección en texto siempre está disponible).

## 3. Arquitectura

```mermaid
flowchart LR
  subgraph Teléfono
    UI[Pantallas<br/>go_router] --> P[Proveedores<br/>Provider / ChangeNotifier]
    P --> R[Repositorios<br/>SQLite]
    P --> S[Sincronizador]
    S --> R
    S --> C[(Cola de cambios<br/>outbox)]
    R --- DB[(SQLite)]
    C --- DB
  end
  S <-->|REST / JSON| API[Supabase PostgREST]
  S <-->|WebSocket| RT[Supabase Realtime]
  P --> A[Supabase Auth]
  S -->|fotos| ST[Supabase Storage]
  API --- PG[(PostgreSQL + RLS)]
  RT --- PG
  ST --- PG
```

**Capas** (carpeta `lib/`):

| Carpeta | Responsabilidad |
|---|---|
| `pantallas/`, `widgets/` | Presentación (UI responsiva, modo oscuro, animaciones) |
| `proveedores/` | Estado y lógica de pantalla (Provider) |
| `modelos/` | Entidades del dominio y (de)serialización JSON/SQLite |
| `datos/` | SQLite (`base_datos`, repositorios, cola) y contrato con el servidor (`fuente_remota`) |
| `servicios/` | Sincronizador, autenticación, notificaciones, GPS, preferencias |
| `nucleo/` | Rutas, tema, formato y configuración |

### Estrategia offline-first

1. La app **siempre lee y escribe en SQLite**: nunca espera a la red para mostrar algo.
2. Cada cambio local deja una operación en la **cola** (`crear`, `actualizar`, `eliminar`). Varias ediciones de una
   misma cita se fusionan en una sola operación (por ejemplo, crear y luego eliminar sin conexión no envía nada).
3. Cuando hay red, el **Sincronizador** envía la cola (subiendo antes la foto a Storage) y luego **trae** el estado del
   servidor, sin pisar lo que todavía está pendiente.
4. **Supabase Realtime** avisa cuando otro dispositivo cambia una cita, y se vuelve a sincronizar al instante.
5. Resolución de conflictos: **el servidor manda**. Si rechaza un cambio (horario ocupado, estado no permitido), la
   app avisa al usuario y adopta la versión del servidor. Los envíos son idempotentes (ids UUID generados en el
   teléfono), así que reintentar no duplica citas.

### Modelo de datos (PostgreSQL)

`perfiles` · `tecnicos` · `citas` · `resenas`, con **RLS** activado en todas: cada usuario solo ve sus citas; los
técnicos son visibles para todos los usuarios autenticados. Detalle completo en [`supabase/schema.sql`](supabase/schema.sql).

## 4. Stack tecnológico

Flutter 3 · Dart · Provider · go_router · SQLite (`sqflite`) · SharedPreferences · Supabase (Auth, PostgREST,
Realtime, Storage) · `geolocator` · `image_picker` · `flutter_map` (OpenStreetMap) · `connectivity_plus` ·
`flutter_local_notifications`.

## 5. Cómo ejecutarlo

### Requisitos
Flutter 3.x, Android SDK (API 24+) y una cuenta gratuita de [Supabase](https://supabase.com).

### Paso 1 · Preparar Supabase (una sola vez)
En resumen:
1. Crea un proyecto en Supabase.
2. En **SQL Editor**, ejecuta `supabase/schema.sql` y, opcionalmente, `supabase/seed_demo.sql` (7 técnicos de prueba).
3. En **Authentication → Providers → Email**, desactiva *Confirm email* para que el registro entre directo.

### Paso 2 · Compilar
```bash
git clone https://github.com/AnotherEz/TecniCita.git
cd TecniCita
flutter pub get
cp env.example.json env.json      # y completa SUPABASE_URL y SUPABASE_ANON_KEY
flutter run --dart-define-from-file=env.json
```

Si compilas sin `env.json`, la app pide la URL y la clave la primera vez que se abre y las guarda en el teléfono.

### Generar el APK
```bash
flutter build apk --release --dart-define-from-file=env.json
# build/app/outputs/flutter-apk/app-release.apk
```
El APK se firma con el keystore definido en `android/key.properties` (no se sube al repositorio). Sin ese archivo,
usa la firma de depuración.

### Pruebas
```bash
flutter test      # 30 pruebas: cola offline, sincronización, conflictos, notificaciones, errores de login y modelos
flutter analyze
```

## 6. Estructura del repositorio

```
lib/            código de la app (capas descritas arriba)
test/           pruebas unitarias y de sincronización (con un servidor falso en memoria)
supabase/       schema.sql (tablas, RLS, triggers, Realtime, Storage) y seed_demo.sql
capturas/       imágenes de la app usadas en este README
android/        proyecto Android
```

## 7. Pruebas

- **Automáticas (30, pasan con `flutter test`):** reglas de fusión de la cola, envío con y sin conexión, subida de
  foto antes de crear la cita, la cita se reserva aunque el servidor rechace la foto, choque de horarios entre dos
  clientes, envío inmediato al volver la red, confirmación de un técnico que llega al cliente con notificación,
  borrados hechos en otro dispositivo, rechazo permanente del servidor, traducción de errores de autenticación y
  serialización de modelos. Usan un servidor falso en memoria que imita las reglas de Supabase.
- **Servidor real (Supabase):** 24 verificaciones de reglas con dos cuentas (reserva, choque de horario, permisos por
  rol, contador de trabajos, reseñas, subida de fotos y bloqueo de carpetas ajenas).
- **Dispositivo físico (Samsung Galaxy S23, Android):** inicio de sesión, ubicación por GPS, cámara real, cita con foto
  que llega a Supabase y que el técnico ve en su cuenta, y cita creada en modo avión que queda guardada en el teléfono
  con el aviso de cambios pendientes.
- **Prueba manual con dos dispositivos:**
  1. Instala el APK en dos teléfonos: en uno crea una cuenta *Cliente* y en el otro entra como técnico
     (por ejemplo `carlos@tecnicita.pe`, si cargaste `seed_demo.sql`).
  2. El cliente agenda una cita con ese técnico: aparece en segundos en el teléfono del técnico, con notificación.
  3. El técnico la confirma: el cliente ve el cambio y recibe la notificación.
  4. Modo avión: actívalo en el cliente y agenda otra cita (queda pendiente de sincronizar); al desactivarlo, la cita
     se envía sola.

## 8. Mejoras futuras

Notificaciones push con la app cerrada (FCM), chat cliente-técnico, pagos, disponibilidad horaria por técnico,
calificación sin conexión y versión iOS.
