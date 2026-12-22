import 'package:sqflite/sqflite.dart';

import '../modelos/tecnico.dart';
import 'base_datos.dart';

class RepositorioTecnicos {
  RepositorioTecnicos([Future<Database> Function()? abrir])
    : _abrir = abrir ?? BaseDatos.instancia.obtener;

  final Future<Database> Function() _abrir;

  Future<List<Tecnico>> listar() async {
    final db = await _abrir();
    final filas = await db.query(BaseDatos.tablaTecnicos, orderBy: 'nombre');
    return filas.map(Tecnico.desdeMapa).toList();
  }

  /// Reemplaza el catálogo local por el que llegó del servidor.
  Future<void> reemplazar(List<Tecnico> tecnicos) async {
    final db = await _abrir();
    await db.transaction((txn) async {
      await txn.delete(BaseDatos.tablaTecnicos);
      final lote = txn.batch();
      for (final tecnico in tecnicos) {
        lote.insert(BaseDatos.tablaTecnicos, tecnico.aMapa());
      }
      await lote.commit(noResult: true);
    });
  }

  Future<void> vaciar() async {
    final db = await _abrir();
    await db.delete(BaseDatos.tablaTecnicos);
  }
}
