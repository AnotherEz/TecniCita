import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../modelos/cita.dart';
import '../modelos/tecnico.dart';

/// Error al hablar con el servidor.
class ErrorRemoto implements Exception {
  const ErrorRemoto(this.mensaje, {this.reintentable = false});

  final String mensaje;

  /// `true` si conviene volver a intentar más tarde (por ejemplo, sin red).
  final bool reintentable;

  @override
  String toString() => mensaje;
}

/// No hay red o el servidor no respondió: la operación se queda en la cola.
class ErrorRed extends ErrorRemoto {
  const ErrorRed([super.mensaje = 'Sin conexión con el servidor'])
    : super(reintentable: true);
}

/// El técnico ya tiene otra cita activa que se cruza con esa hora.
class ConflictoHorario extends ErrorRemoto {
  const ConflictoHorario()
    : super('Ese técnico ya tiene una cita en ese horario');
}

/// Contrato con el servidor. Existe para poder probar la sincronización con
/// una implementación falsa, sin internet.
abstract class FuenteRemota {
  Future<List<Tecnico>> listarTecnicos();
  Future<List<Cita>> listarCitas();
  Future<void> crearCita(Cita cita);
  Future<void> actualizarCita(Cita cita, {required bool esCliente});
  Future<void> eliminarCita(String id);
  Future<String> subirFoto({
    required String clienteId,
    required String citaId,
    required String archivo,
  });
  Future<void> crearResena({
    required String citaId,
    required String clienteId,
    required String tecnicoId,
    required int puntaje,
    required String comentario,
  });
  Future<void> actualizarTecnico(
    String id, {
    double? latitud,
    double? longitud,
    String? telefono,
    String? descripcion,
  });

  /// Avisa cuando cambian citas o técnicos en el servidor (Realtime).
  /// Devuelve la función para cancelar la suscripción.
  Future<void> Function() suscribirCambios(
    String usuarioId,
    void Function() alCambiar,
  );
}

class FuenteSupabase implements FuenteRemota {
  FuenteSupabase([SupabaseClient? cliente])
    : _cliente = cliente ?? Supabase.instance.client;

  final SupabaseClient _cliente;

  static const String _bucket = 'fotos-citas';
  static const Duration _espera = Duration(seconds: 15);

  Future<T> _proteger<T>(Future<T> Function() operacion) async {
    try {
      return await operacion().timeout(_espera);
    } on TimeoutException {
      throw const ErrorRed('El servidor tardó demasiado en responder');
    } on SocketException {
      throw const ErrorRed();
    } on HttpException {
      throw const ErrorRed();
    } on PostgrestException catch (e) {
      throw _traducir(e);
    } on StorageException catch (e) {
      final codigo = int.tryParse(e.statusCode ?? '');
      if (codigo != null && codigo >= 400 && codigo < 500) {
        throw ErrorRemoto('No se pudo subir la foto: ${e.message}');
      }
      throw ErrorRed(e.message);
    } on AuthException catch (e) {
      throw ErrorRemoto(e.message, reintentable: true);
    } on ErrorRemoto {
      rethrow;
    } catch (e) {
      // ClientException (http), errores de DNS, etc.
      final texto = e.toString();
      if (texto.contains('ClientException') ||
          texto.contains('SocketException') ||
          texto.contains('Failed host lookup') ||
          texto.contains('Connection')) {
        throw const ErrorRed();
      }
      rethrow;
    }
  }

  ErrorRemoto _traducir(PostgrestException e) {
    final codigo = e.code ?? '';
    if (codigo == '23P01') {
      return const ConflictoHorario();
    }
    if (codigo.startsWith('23') ||
        codigo.startsWith('42') ||
        codigo.startsWith('P0') ||
        codigo.startsWith('PGRST1')) {
      return ErrorRemoto(e.message);
    }
    return ErrorRemoto(e.message, reintentable: true);
  }

  @override
  Future<List<Tecnico>> listarTecnicos() {
    return _proteger(() async {
      final filas = await _cliente.from('tecnicos').select().order('nombre');
      return filas.map<Tecnico>(Tecnico.desdeJson).toList();
    });
  }

  @override
  Future<List<Cita>> listarCitas() {
    return _proteger(() async {
      final filas = await _cliente
          .from('citas')
          .select()
          .order('fecha_hora', ascending: true);
      return filas.map<Cita>(Cita.desdeJson).toList();
    });
  }

  @override
  Future<void> crearCita(Cita cita) {
    return _proteger(() async {
      try {
        await _cliente.from('citas').insert(cita.aJsonCrear());
      } on PostgrestException catch (e) {
        // 23505 = la cita ya existe: un envío anterior llegó pero se perdió
        // la respuesta. Se considera hecho (la operación es idempotente).
        if (e.code == '23505') {
          return;
        }
        rethrow;
      }
    });
  }

  @override
  Future<void> actualizarCita(Cita cita, {required bool esCliente}) {
    return _proteger(() async {
      final filas = await _cliente
          .from('citas')
          .update(cita.aJsonActualizar(esCliente: esCliente))
          .eq('id', cita.id)
          .select('id');
      if (filas.isEmpty) {
        throw const ErrorRemoto('La cita ya no existe o no tienes permiso');
      }
    });
  }

  @override
  Future<void> eliminarCita(String id) {
    return _proteger(() async {
      await _cliente.from('citas').delete().eq('id', id);
    });
  }

  @override
  Future<String> subirFoto({
    required String clienteId,
    required String citaId,
    required String archivo,
  }) {
    return _proteger(() async {
      final marca = DateTime.now().millisecondsSinceEpoch;
      final ruta = '$clienteId/$citaId-$marca.jpg';
      await _cliente.storage
          .from(_bucket)
          .upload(
            ruta,
            File(archivo),
            // Sin upsert: la ruta es única (lleva marca de tiempo) y el upsert
            // exige además permiso de lectura sobre storage.objects.
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      return _cliente.storage.from(_bucket).getPublicUrl(ruta);
    });
  }

  @override
  Future<void> crearResena({
    required String citaId,
    required String clienteId,
    required String tecnicoId,
    required int puntaje,
    required String comentario,
  }) {
    return _proteger(() async {
      await _cliente.from('resenas').insert({
        'cita_id': citaId,
        'cliente_id': clienteId,
        'tecnico_id': tecnicoId,
        'puntaje': puntaje,
        'comentario': comentario,
      });
    });
  }

  @override
  Future<void> actualizarTecnico(
    String id, {
    double? latitud,
    double? longitud,
    String? telefono,
    String? descripcion,
  }) {
    return _proteger(() async {
      final cambios = <String, Object?>{
        'latitud': ?latitud,
        'longitud': ?longitud,
        'telefono': ?telefono,
        'descripcion': ?descripcion,
      };
      if (cambios.isEmpty) {
        return;
      }
      await _cliente.from('tecnicos').update(cambios).eq('id', id);
    });
  }

  @override
  Future<void> Function() suscribirCambios(
    String usuarioId,
    void Function() alCambiar,
  ) {
    final canal = _cliente
        .channel('cambios-$usuarioId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'citas',
          callback: (_) => alCambiar(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tecnicos',
          callback: (_) => alCambiar(),
        )
        .subscribe();
    return () async {
      await _cliente.removeChannel(canal);
    };
  }
}
