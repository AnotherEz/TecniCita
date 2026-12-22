import 'package:path/path.dart' as ruta;
import 'package:sqflite/sqflite.dart';

/// Base de datos local (SQLite): caché de lo que hay en Supabase más la cola
/// de cambios hechos sin conexión que aún no se enviaron.
class BaseDatos {
  BaseDatos._();

  static final BaseDatos instancia = BaseDatos._();

  static const String tablaCitas = 'citas';
  static const String tablaTecnicos = 'tecnicos';
  static const String tablaCola = 'cola_sync';

  Future<Database>? _apertura;

  Future<Database> obtener() async {
    try {
      return await (_apertura ??= _abrir());
    } catch (_) {
      _apertura = null;
      rethrow;
    }
  }

  /// Cierra la conexión (se usa al cerrar sesión o en las pruebas).
  Future<void> cerrar() async {
    final apertura = _apertura;
    _apertura = null;
    if (apertura != null) {
      await (await apertura).close();
    }
  }

  Future<Database> _abrir() async {
    final carpeta = await getDatabasesPath();
    final archivo = ruta.join(carpeta, 'tecnicita.db');
    return abrirEn(archivo);
  }

  /// Abre (o crea) la base en [archivo]. Las pruebas pasan `inMemoryDatabasePath`.
  static Future<Database> abrirEn(String archivo) {
    return openDatabase(
      archivo,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) => crearTablas(db),
      onUpgrade: (db, anterior, nueva) async {
        // La versión 1 era un prototipo sin servidor: sus datos no se migran.
        await db.execute('DROP TABLE IF EXISTS $tablaCola');
        await db.execute('DROP TABLE IF EXISTS $tablaCitas');
        await db.execute('DROP TABLE IF EXISTS $tablaTecnicos');
        await crearTablas(db);
      },
    );
  }

  static Future<void> crearTablas(Database db) async {
    await db.execute('''
      CREATE TABLE $tablaTecnicos (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        servicio TEXT NOT NULL,
        descripcion TEXT NOT NULL DEFAULT '',
        latitud REAL NOT NULL,
        longitud REAL NOT NULL,
        calificacion REAL NOT NULL,
        resenas INTEGER NOT NULL DEFAULT 0,
        trabajos INTEGER NOT NULL,
        telefono TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE $tablaCitas (
        id TEXT PRIMARY KEY,
        cliente_id TEXT NOT NULL,
        cliente_nombre TEXT NOT NULL,
        tecnico_id TEXT NOT NULL,
        servicio TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        fecha_hora INTEGER NOT NULL,
        estado TEXT NOT NULL,
        foto_ruta TEXT,
        foto_url TEXT,
        latitud REAL NOT NULL,
        longitud REAL NOT NULL,
        direccion TEXT NOT NULL,
        actualizada_en INTEGER NOT NULL,
        pendiente INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_citas_cliente ON $tablaCitas (cliente_id)',
    );
    await db.execute(
      'CREATE INDEX idx_citas_tecnico ON $tablaCitas (tecnico_id)',
    );
    // Una sola entrada por cita: si se edita varias veces sin conexión se
    // fusionan en una sola operación (ver RepositorioCola.encolar).
    await db.execute('''
      CREATE TABLE $tablaCola (
        cita_id TEXT PRIMARY KEY,
        accion TEXT NOT NULL,
        intentos INTEGER NOT NULL DEFAULT 0,
        ultimo_error TEXT,
        creada_en INTEGER NOT NULL
      )
    ''');
  }
}
