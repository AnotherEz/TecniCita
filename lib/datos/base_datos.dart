import 'package:path/path.dart' as ruta;
import 'package:sqflite/sqflite.dart';

import '../modelos/tecnico.dart';
import '../modelos/tipos.dart';

class BaseDatos {
  BaseDatos._();

  static final BaseDatos instancia = BaseDatos._();

  static const String tablaCitas = 'citas';
  static const String tablaTecnicos = 'tecnicos';

  Future<Database>? _apertura;

  Future<Database> obtener() async {
    try {
      return await (_apertura ??= _abrir());
    } catch (_) {
      _apertura = null;
      rethrow;
    }
  }

  Future<Database> _abrir() async {
    final carpeta = await getDatabasesPath();
    final archivo = ruta.join(carpeta, 'tecnicita.db');
    return openDatabase(
      archivo,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _crearTablas,
    );
  }

  Future<void> _crearTablas(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tablaTecnicos (
        id INTEGER PRIMARY KEY,
        nombre TEXT NOT NULL,
        servicio INTEGER NOT NULL,
        latitud REAL NOT NULL,
        longitud REAL NOT NULL,
        calificacion REAL NOT NULL,
        trabajos INTEGER NOT NULL,
        telefono TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $tablaCitas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cliente_nombre TEXT NOT NULL,
        tecnico_id INTEGER NOT NULL,
        servicio INTEGER NOT NULL,
        descripcion TEXT NOT NULL,
        fecha_hora INTEGER NOT NULL,
        estado INTEGER NOT NULL,
        foto_ruta TEXT,
        latitud REAL NOT NULL,
        longitud REAL NOT NULL,
        direccion TEXT NOT NULL,
        FOREIGN KEY (tecnico_id) REFERENCES $tablaTecnicos (id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_citas_cliente ON $tablaCitas (cliente_nombre)',
    );
    await db.execute(
      'CREATE INDEX idx_citas_tecnico ON $tablaCitas (tecnico_id)',
    );
    await _sembrarTecnicos(db);
  }

  Future<void> _sembrarTecnicos(Database db) async {
    const tecnicos = [
      Tecnico(
        id: 1,
        nombre: 'Carlos Ramírez',
        servicio: TipoServicio.electricidad,
        latitud: -5.1890,
        longitud: -80.6250,
        calificacion: 4.8,
        trabajos: 124,
        telefono: '987 111 222',
      ),
      Tecnico(
        id: 2,
        nombre: 'Luis Chávez',
        servicio: TipoServicio.electricidad,
        latitud: -5.2050,
        longitud: -80.6400,
        calificacion: 4.5,
        trabajos: 87,
        telefono: '987 333 444',
      ),
      Tecnico(
        id: 3,
        nombre: 'Marco Salazar',
        servicio: TipoServicio.gasfiteria,
        latitud: -5.1800,
        longitud: -80.6500,
        calificacion: 4.7,
        trabajos: 142,
        telefono: '987 555 666',
      ),
      Tecnico(
        id: 4,
        nombre: 'Jorge Peña',
        servicio: TipoServicio.gasfiteria,
        latitud: -5.2150,
        longitud: -80.6150,
        calificacion: 4.3,
        trabajos: 63,
        telefono: '987 777 888',
      ),
      Tecnico(
        id: 5,
        nombre: 'Andrea Neyra',
        servicio: TipoServicio.computo,
        latitud: -5.1990,
        longitud: -80.6300,
        calificacion: 4.9,
        trabajos: 203,
        telefono: '987 999 000',
      ),
      Tecnico(
        id: 6,
        nombre: 'Diego Calle',
        servicio: TipoServicio.computo,
        latitud: -5.1700,
        longitud: -80.6200,
        calificacion: 4.4,
        trabajos: 51,
        telefono: '987 121 212',
      ),
      Tecnico(
        id: 7,
        nombre: 'Rosa Távara',
        servicio: TipoServicio.electricidad,
        latitud: -5.2000,
        longitud: -80.6050,
        calificacion: 4.6,
        trabajos: 98,
        telefono: '987 343 434',
      ),
    ];
    final lote = db.batch();
    for (final tecnico in tecnicos) {
      lote.insert(tablaTecnicos, tecnico.aMapa());
    }
    await lote.commit(noResult: true);
  }
}
