import '../modelos/tecnico.dart';
import 'base_datos.dart';

class RepositorioTecnicos {
  const RepositorioTecnicos();

  Future<List<Tecnico>> listar() async {
    final db = await BaseDatos.instancia.obtener();
    final filas = await db.query(BaseDatos.tablaTecnicos, orderBy: 'nombre');
    return filas.map(Tecnico.desdeMapa).toList();
  }
}
