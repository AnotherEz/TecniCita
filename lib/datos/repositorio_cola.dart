import 'package:sqflite/sqflite.dart';

import 'base_datos.dart';

enum AccionCola { crear, actualizar, eliminar }

class OperacionCola {
  final String citaId;
  final AccionCola accion;
  final int intentos;
  final String? ultimoError;

  /// Momento en que se encoló (cambia cada vez que la operación se reescribe).
  final int creadaEn;

  const OperacionCola({
    required this.citaId,
    required this.accion,
    this.intentos = 0,
    this.ultimoError,
    this.creadaEn = 0,
  });
}

/// Cola de cambios hechos sin conexión (patrón "outbox").
///
/// Guarda solo QUÉ hay que hacer con cada cita; el contenido se lee de la fila
/// local en el momento de enviar, así siempre se manda la última versión.
class RepositorioCola {
  RepositorioCola([Future<Database> Function()? abrir])
    : _abrir = abrir ?? BaseDatos.instancia.obtener;

  final Future<Database> Function() _abrir;

  /// Registra una operación fusionándola con la que ya hubiera para la cita:
  ///
  /// | pendiente | nueva      | resultado                                   |
  /// |-----------|------------|---------------------------------------------|
  /// | crear     | actualizar | crear (el servidor aún no la conoce)        |
  /// | crear     | eliminar   | nada (la cita nunca llegó al servidor)      |
  /// | actualizar| actualizar | actualizar                                  |
  /// | actualizar| eliminar   | eliminar                                    |
  /// | eliminar  | cualquiera | eliminar                                    |
  Future<void> encolar(String citaId, AccionCola nueva) async {
    final db = await _abrir();
    await db.transaction((txn) async {
      final filas = await txn.query(
        BaseDatos.tablaCola,
        where: 'cita_id = ?',
        whereArgs: [citaId],
        limit: 1,
      );
      AccionCola? resultado = nueva;
      if (filas.isNotEmpty) {
        final previa = AccionCola.values.byName(
          filas.first['accion'] as String,
        );
        resultado = fusionar(previa, nueva);
      }
      if (resultado == null) {
        await txn.delete(
          BaseDatos.tablaCola,
          where: 'cita_id = ?',
          whereArgs: [citaId],
        );
        return;
      }
      await txn.insert(BaseDatos.tablaCola, {
        'cita_id': citaId,
        'accion': resultado.name,
        'intentos': 0,
        'ultimo_error': null,
        'creada_en': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// Regla de fusión (pública para poder probarla).
  static AccionCola? fusionar(AccionCola previa, AccionCola nueva) {
    switch (previa) {
      case AccionCola.crear:
        if (nueva == AccionCola.eliminar) {
          return null;
        }
        return AccionCola.crear;
      case AccionCola.actualizar:
        return nueva;
      case AccionCola.eliminar:
        return AccionCola.eliminar;
    }
  }

  Future<List<OperacionCola>> pendientes() async {
    final db = await _abrir();
    final filas = await db.query(BaseDatos.tablaCola, orderBy: 'creada_en ASC');
    return filas
        .map(
          (f) => OperacionCola(
            citaId: f['cita_id'] as String,
            accion: AccionCola.values.byName(f['accion'] as String),
            intentos: f['intentos'] as int,
            ultimoError: f['ultimo_error'] as String?,
            creadaEn: f['creada_en'] as int,
          ),
        )
        .toList();
  }

  Future<int> contar() async {
    final db = await _abrir();
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM ${BaseDatos.tablaCola}',
    );
    return (r.first['n'] as int?) ?? 0;
  }

  Future<void> quitar(String citaId) async {
    final db = await _abrir();
    await db.delete(
      BaseDatos.tablaCola,
      where: 'cita_id = ?',
      whereArgs: [citaId],
    );
  }

  /// Una cita que acaba de crearse en el servidor y se editó mientras tanto:
  /// lo que queda por hacer es una actualización, no otra creación.
  Future<void> convertirCrearEnActualizar(String citaId) async {
    final db = await _abrir();
    await db.update(
      BaseDatos.tablaCola,
      {'accion': AccionCola.actualizar.name},
      where: 'cita_id = ? AND accion = ?',
      whereArgs: [citaId, AccionCola.crear.name],
    );
  }

  Future<void> registrarFallo(String citaId, String mensaje) async {
    final db = await _abrir();
    await db.rawUpdate(
      'UPDATE ${BaseDatos.tablaCola} SET intentos = intentos + 1, '
      'ultimo_error = ? WHERE cita_id = ?',
      [mensaje, citaId],
    );
  }

  Future<void> vaciar() async {
    final db = await _abrir();
    await db.delete(BaseDatos.tablaCola);
  }
}
