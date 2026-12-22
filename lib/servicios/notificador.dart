import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Avisos del sistema (barra de notificaciones del teléfono).
abstract class Notificador {
  Future<void> iniciar();
  Future<void> mostrar(String titulo, String cuerpo);
}

class NotificadorLocal implements Notificador {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _listo = false;
  int _contador = 0;

  static const AndroidNotificationDetails _canal = AndroidNotificationDetails(
    'citas',
    'Citas',
    channelDescription: 'Cambios en tus citas con técnicos',
    importance: Importance.high,
    priority: Priority.high,
  );

  @override
  Future<void> iniciar() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      // Android 13+: permiso de notificaciones en tiempo de ejecución.
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      _listo = true;
    } catch (e) {
      debugPrint('Notificaciones no disponibles: $e');
    }
  }

  @override
  Future<void> mostrar(String titulo, String cuerpo) async {
    if (!_listo) {
      return;
    }
    try {
      await _plugin.show(
        id: _contador++,
        title: titulo,
        body: cuerpo,
        notificationDetails: const NotificationDetails(android: _canal),
      );
    } catch (e) {
      debugPrint('No se pudo mostrar la notificación: $e');
    }
  }
}
