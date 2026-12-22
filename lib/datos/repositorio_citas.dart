import 'package:sqflite/sqflite.dart';

import '../modelos/cita.dart';
import 'base_datos.dart';

/// Acceso a las citas guardadas en el teléfono (caché local).
class RepositorioCitas {
  RepositorioCitas([Future<Database> Function()? abrir])
    : _abrir = abrir ?? BaseDatos.instancia.obtener;

  final Future<Database> Function() _abrir;

  Future<List<Cita>> listarDe({
    required String usuarioId,
    required bool esCliente,
  }) async {
    final db = await _abrir();
    final filas = await db.query(
      BaseDatos.tablaCitas,
      where: esCliente ? 'cliente_id = ?' : 'tecnico_id = ?',
      whereArgs: [usuarioId],
      orderBy: 'fecha_hora ASC',
    );
    return filas.map(Cita.desdeMapa).toList();
  }

  Future<Cita?> obtener(String id) async {
    final db = await _abrir();
    final filas = await db.query(
      BaseDatos.tablaCitas,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (filas.isEmpty) {
      return null;
    }
    return Cita.desdeMapa(filas.first);
  }

  /// Inserta o reemplaza la fila completa.
  Future<void> guardar(Cita cita) async {
    final db = await _abrir();
    await db.insert(
      BaseDatos.tablaCitas,
      cita.aMapa(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> eliminar(String id) async {
    final db = await _abrir();
    await db.delete(BaseDatos.tablaCitas, where: 'id = ?', whereArgs: [id]);
  }

  /// Vacía las citas (al cerrar sesión, para no mezclar cuentas).
  Future<void> vaciar() async {
    final db = await _abrir();
    await db.delete(BaseDatos.tablaCitas);
  }

  /// Aplica lo que dice el servidor sin pisar los cambios locales pendientes.
  ///
  /// - Las citas del servidor reemplazan a las locales que no tienen cambios.
  /// - Las locales ya sincronizadas que el servidor no devuelve se borran
  ///   (alguien las eliminó en otro dispositivo).
  /// - Las locales con cambios pendientes se conservan intactas.
  Future<void> aplicarServidor(List<Cita> remotas) async {
    final db = await _abrir();
    await db.transaction((txn) async {
      final pendientes = await txn.query(
        BaseDatos.tablaCitas,
        columns: ['id'],
        where: 'pendiente = 1',
      );
      final idsPendientes = {for (final f in pendientes) f['id'] as String};
      final idsRemotos = <String>{};
      for (final remota in remotas) {
        idsRemotos.add(remota.id);
        if (idsPendientes.contains(remota.id)) {
          continue;
        }
        final previa = await txn.query(
          BaseDatos.tablaCitas,
          columns: ['foto_ruta'],
          where: 'id = ?',
          whereArgs: [remota.id],
          limit: 1,
        );
        final fotoLocal = previa.isEmpty
            ? null
            : previa.first['foto_ruta'] as String?;
        final conFoto = remota.fotoUrl != null && fotoLocal != null
            ? remota.copiarCon(fotoRuta: fotoLocal)
            : remota;
        await txn.insert(
          BaseDatos.tablaCitas,
          conFoto.aMapa(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      final locales = await txn.query(
        BaseDatos.tablaCitas,
        columns: ['id'],
        where: 'pendiente = 0',
      );
      for (final fila in locales) {
        final id = fila['id'] as String;
        if (!idsRemotos.contains(id)) {
          await txn.delete(
            BaseDatos.tablaCitas,
            where: 'id = ?',
            whereArgs: [id],
          );
        }
      }
    });
  }
}
