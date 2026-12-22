# TecniCita — guion del video documental (10 a 15 minutos)

Requisitos del PDF: 1080p 16:9, audio limpio, público o no listado, y **cada integrante aparece, dice su nombre
completo y explica la parte que desarrolló o probó**. Reparto sugerido entre los 4 integrantes marcado con ◆.

## Descripción de YouTube (copiar y completar)

```
Universidad Nacional de Piura — Facultad de Ingeniería Industrial — Escuela Profesional de Ingeniería Informática
Asignatura: Tecnología y Desarrollo Móvil (Semestre 2026-II) — Docente: Ing. Henry Mitchell Taype Cruzado
Grupo N.° ___ — Aplicación: TecniCita
Integrantes:
- Fernandez Flores, Edinson Eduardo
- Suyon Ramos, Nancy Yanet
- Madrid Guerrero, Marco Javier
- Castillo Garcia, Eduardo Francisco
Repositorio: https://github.com/AnotherEz/TecniCita
APK (Releases): https://github.com/AnotherEz/TecniCita/releases

00:00 Introducción
01:00 Alcance y beneficios
02:00 Arquitectura y stack
03:30 Persistencia local, API y hardware
06:00 Repositorio GitHub
07:00 Demostración en vivo
11:00 Pruebas, lecciones y mejoras
12:30 Cierre
```

## Bloques (los 7 que exige el PDF)

| # | Min | Qué mostrar | Responsable |
|---|---|---|---|
| 1 | 00:00–01:00 | Lámina UNP, nombre, integrantes. Problema: contratar un técnico depende del boca a boca. Usuarios: clientes y técnicos. Propuesta: cercanía + agenda sincronizada + funciona sin internet | ◆ 1 |
| 2 | 01:00–02:00 | Mapa de funcionalidades (tabla del README §2), roles cliente/técnico, límites declarados (sin pagos ni chat) y beneficios | ◆ 2 |
| 3 | 02:00–03:30 | Diagrama de arquitectura (README §3), Flutter + Provider + go_router, Supabase (Auth, Postgres con RLS, Realtime, Storage). Recorrer `lib/` en el IDE | ◆ 3 |
| 4 | 03:30–06:00 | **Persistencia y offline:** `base_datos.dart`, `repositorio_cola.dart` (tabla de fusión) y `sincronizador.dart`. **API/JSON:** `fuente_remota.dart` y `cita.dart` (`aJsonCrear`, `desdeJson`). **Seguridad:** `schema.sql` (RLS, trigger de transiciones, restricción de horarios). **Hardware:** GPS (`ubicacion.dart`), cámara (`pantalla_formulario.dart`), notificaciones, permisos en tiempo de ejecución | ◆ 4 y ◆ 3 |
| 5 | 06:00–07:00 | GitHub en vivo: URL visible, commits por integrante, ramas, README, Releases con el APK | ◆ 1 |
| 6 | 07:00–11:00 | **Demo en dos teléfonos** (ver abajo) | ◆ 2 y ◆ 4 |
| 7 | 11:00–12:30 | `flutter test` (22 pruebas en verde), dificultades superadas, conclusiones, hoja de ruta | ◆ todos |

## Demo en vivo (bloque 6) — dos dispositivos, 4 minutos

Preparación: APK limpio en ambos (desinstalar versión anterior), Supabase con `seed_demo.sql`, permisos de
ubicación, cámara y notificaciones concedidos.

1. **Registro y login.** Teléfono A: crear cuenta de *Cliente*. Teléfono B: iniciar sesión como `carlos@tecnicita.pe`
   (técnico). Mostrar que la contraseña es obligatoria y los errores claros.
2. **Técnicos cercanos.** En A: lista ordenada por distancia con GPS y alternar a **Mapa**; tocar un marcador.
3. **Agendar con cámara.** En A: elegir a Carlos, fecha y hora, dirección, tomar una foto del desperfecto, guardar.
   Mostrar las validaciones con el formulario vacío.
4. **Sincronización.** En B: la solicitud aparece sola, con notificación y la foto. Confirmarla. En A: cambia a
   *Confirmada* y llega la notificación.
5. **Modo avión.** En A: activar modo avión → aparece la franja "Sin conexión". Crear otra cita y editar una: queda con
   el icono de nube ("pendiente de sincronizar"). Desactivar el modo avión: la franja desaparece y la cita llega a B.
6. **Conflicto de horario.** Crear otra cita con Carlos a la misma hora: el servidor la rechaza y la app lo explica.
7. **Cierre del ciclo.** En B: marcar *Completada*. En A: calificar al técnico con estrellas. En Ajustes de A: ver el
   estado de sincronización y la hora de la última.

## Preguntas probables del docente (para que cada integrante se prepare)

- *¿Qué pasa si dos teléfonos editan la misma cita?* El servidor manda; el cliente solo edita pendientes y el técnico
  solo cambia el estado (trigger `citas_preparar`).
- *¿Cómo evitan duplicar una cita si se corta internet a mitad del envío?* Los ids son UUID creados en el teléfono y el
  insert es idempotente: un duplicado (23505) se toma como ya enviado.
- *¿Dónde se guarda la sesión sin internet?* Supabase la guarda en el teléfono; al abrir se lee sin red.
- *¿Por qué la clave anon puede estar en la app?* Es pública; la seguridad real son las políticas RLS.
- *¿Qué es la cola (outbox)?* Una tabla SQLite con una fila por cita y la acción pendiente; se vacía al confirmarse.
- *¿Cómo se resuelve "crear y eliminar sin conexión"?* Se anulan entre sí y no se envía nada.
