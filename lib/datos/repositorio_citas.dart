import '../modelos/cita.dart';
import 'base_datos.dart';

class RepositorioCitas {
  const RepositorioCitas();

  Future<List<Cita>> listar({String? clienteNombre, int? tecnicoId}) async {
    final db = await BaseDatos.instancia.obtener();
    String? condicion;
    List<Object?>? argumentos;
    if (clienteNombre != null) {
      condicion = 'cliente_nombre = ?';
      argumentos = [clienteNombre];
    } else if (tecnicoId != null) {
      condicion = 'tecnico_id = ?';
      argumentos = [tecnicoId];
    }
    final filas = await db.query(
      BaseDatos.tablaCitas,
      where: condicion,
      whereArgs: argumentos,
      orderBy: 'fecha_hora ASC',
    );
    return filas.map(Cita.desdeMapa).toList();
  }

  Future<int> insertar(Cita cita) async {
    final db = await BaseDatos.instancia.obtener();
    final datos = cita.aMapa();
    datos.remove('id');
    return db.insert(BaseDatos.tablaCitas, datos);
  }

  Future<int> actualizar(Cita cita) async {
    final db = await BaseDatos.instancia.obtener();
    return db.update(
      BaseDatos.tablaCitas,
      cita.aMapa(),
      where: 'id = ?',
      whereArgs: [cita.id],
    );
  }

  Future<int> eliminar(int id) async {
    final db = await BaseDatos.instancia.obtener();
    return db.delete(BaseDatos.tablaCitas, where: 'id = ?', whereArgs: [id]);
  }
}
