import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:auto_sos/models/emergencias/emergencia_offline.dart';

class OfflineQueueService {
  static final OfflineQueueService _instance = OfflineQueueService._internal();
  factory OfflineQueueService() => _instance;
  OfflineQueueService._internal();

  Database? _db;

  Future<Database> get _database async {
    _db ??= await _abrirDb();
    return _db!;
  }

  Future<Database> _abrirDb() async {
    final path = join(await getDatabasesPath(), 'autosos_offline.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE emergencias_offline (
          id          INTEGER PRIMARY KEY AUTOINCREMENT,
          latitud     REAL    NOT NULL,
          longitud    REAL    NOT NULL,
          usuario_id  INTEGER NOT NULL,
          token       TEXT    NOT NULL,
          fotos_paths TEXT    NOT NULL,
          audio_path  TEXT    NOT NULL,
          created_at  TEXT    NOT NULL,
          incidente_id INTEGER,
          synced      INTEGER NOT NULL DEFAULT 0,
          error       TEXT
        )
      '''),
    );
  }

  Future<int> guardar(EmergenciaOffline e) async {
    final db = await _database;
    return db.insert('emergencias_offline', e.toMap());
  }

  Future<List<EmergenciaOffline>> obtenerPendientes() async {
    final db = await _database;
    final rows = await db.query(
      'emergencias_offline',
      where: 'synced = 0',
      orderBy: 'created_at ASC',
    );
    return rows.map(EmergenciaOffline.fromMap).toList();
  }

  Future<void> actualizarIncidenteId(int id, int incidenteId) async {
    final db = await _database;
    await db.update(
      'emergencias_offline',
      {'incidente_id': incidenteId},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> marcarSincronizada(int id) async {
    final db = await _database;
    await db.update(
      'emergencias_offline',
      {'synced': 1, 'error': null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> marcarError(int id, String error) async {
    final db = await _database;
    await db.update(
      'emergencias_offline',
      {'error': error},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> contarPendientes() async {
    final db = await _database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as c FROM emergencias_offline WHERE synced = 0',
    );
    return (result.first['c'] as int?) ?? 0;
  }
}
