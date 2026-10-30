# TecniCita — guía para el video y la sustentación

Duración objetivo: 5 minutos (máximo del PDF). Se graba con la app abierta en el teléfono.

## 1. Qué es

App móvil Flutter para conectar clientes con técnicos independientes de la ciudad (electricidad, gasfitería y reparación de PC). Funciona sin internet: todo se guarda en el dispositivo.

## 2. Qué puede hacer

| Función | Cómo se ve |
|---|---|
| Entrar como **Cliente** o **Técnico** | Pantalla de login. La sesión se guarda y no pide entrar otra vez al reabrir. |
| Ver técnicos cercanos | En Inicio, ordenados por distancia con el GPS. El más cercano lleva la etiqueta "Más cercano". Se filtran por servicio. |
| Agendar una cita | Formulario con servicio, técnico, fecha y hora, dirección, descripción, foto y ubicación. |
| Foto del desperfecto | Cámara o galería. La imagen se copia al almacenamiento de la app. |
| Ver y buscar citas | Lista con búsqueda, filtro por estado y calendario por semana con marcas en los días con citas. |
| Editar una cita | Solo mientras esté pendiente. |
| Cancelar o eliminar una cita | Cancelar la deja en historial; eliminar la borra de la base de datos. |
| Gestionar citas como técnico | Confirmar, rechazar y marcar como completada. |
| Modo oscuro | Se guarda en preferencias y se mantiene al reabrir. |
| Recuperar un borrador | Si sales del formulario o la app pasa a segundo plano, al volver recupera lo escrito. |

## 3. Qué NO puede hacer (decirlo con honestidad en la sustentación)

- **No tiene servidor ni sincronización.** Es un prototipo offline: las citas de un teléfono no aparecen en otro.
- **El login es local y sin contraseña.** El cliente se identifica solo por su nombre. Dos clientes con el mismo nombre verían las mismas citas.
- **Los 7 técnicos son datos de ejemplo** cargados al crear la base de datos. La app no permite registrar técnicos nuevos.
- **No muestra un mapa.** Calcula la distancia con la fórmula de Haversine; si no hay GPS usa el centro de Piura como referencia.
- **No evita que dos clientes reserven al mismo técnico a la misma hora.**
- **No tiene pagos, chat ni notificaciones.**
- **No corre en web.** SQLite se usa solo en Android.

## 4. Cómo cumple el PDF (para responder preguntas del docente)

| Requisito | Dónde está |
|---|---|
| 3+ pantallas con parámetros | `lib/nucleo/rutas.dart`: login, inicio, citas, detalle, formulario y ajustes. Se pasa `/citas/:id` y `?tecnico=ID`. |
| Ciclo de vida | `lib/app.dart` (`WidgetsBindingObserver`) y `lib/proveedores/borrador_proveedor.dart` guardan el borrador al pasar a segundo plano. Se ve en Ajustes. |
| Árbol de widgets y reutilización | `lib/widgets/` (tarjetas, chips, estado vacío, animación escalonada). |
| Gestión de estado | Provider con `ChangeNotifier` en `lib/proveedores/`. La lógica está separada de las pantallas. |
| SharedPreferences | `lib/servicios/preferencias.dart`: sesión, modo oscuro, borrador y última pausa. |
| SQLite con CRUD | `lib/datos/` con sqflite y `async/await`: crear, leer, actualizar y eliminar citas. |
| Arquitectura modular | Capas `modelos`, `datos`, `servicios`, `proveedores`, `pantallas`, `widgets`. |

## 5. Guion de 5 minutos

**0:00 – 0:30 · Presentación.** Nombre del proyecto, curso, tema 4 y los cuatro integrantes (están en la pantalla de login).

**0:30 – 1:15 · Arquitectura.** Mostrar la estructura de carpetas. Explicar en una frase cada capa y que Provider separa la lógica de las pantallas.

**1:15 – 2:00 · Roles e inicio.** Entrar como cliente. Mostrar el Home, el resumen de citas y los técnicos ordenados por distancia con el filtro por servicio.

**2:00 – 3:15 · Crear una cita.** Tocar un técnico (así se pasa el parámetro a la ruta). Enviar el formulario vacío para mostrar las validaciones. Llenar fecha, dirección y descripción, tomar una foto y guardar.

**3:15 – 4:00 · Lista y CRUD.** Ir a Citas: búsqueda, filtro por estado y calendario. Abrir el detalle, editar la cita y luego eliminar una.

**4:00 – 4:30 · Técnico, modo oscuro y ciclo de vida.** Cerrar sesión y entrar como técnico: confirmar y completar una cita. Activar el modo oscuro. Empezar un formulario, mandar la app a segundo plano y volver para mostrar el borrador recuperado.

**4:30 – 5:00 · Persistencia.** Cerrar la app por completo y abrirla: la sesión, el modo oscuro y las citas siguen ahí. Cierre y agradecimiento.

## 6. Antes de grabar

- Instala el APK limpio (desinstala el anterior) para que la base de datos empiece vacía.
- Concede el permiso de ubicación y de cámara cuando los pida.
- Haz un ensayo completo del flujo: crear, editar, eliminar, cambiar de rol y volver a abrir la app.
