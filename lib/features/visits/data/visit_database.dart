import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'database_factory_init.dart';
import 'models/visit.dart';

abstract interface class VisitLocalDataSource {
  Future<Visit> insertVisit(Visit visit);
  Future<Visit?> getVisitById(int id);
  Future<List<Visit>> getVisitsForDate(DateTime date);
  Future<List<Visit>> getUnsyncedVisits();
  Future<void> updateSyncState({
    required int id,
    required SyncStatus syncStatus,
    DateTime? lastSyncedAt,
    String? lastError,
  });
}

class VisitDatabase implements VisitLocalDataSource {
  VisitDatabase({DatabaseFactory? databaseFactory, String? databasePath})
    : _customFactory = databaseFactory,
      _customPath = databasePath;

  static const String _databaseName = 'fieldvisit.db';
  static const int _databaseVersion = 1;
  static const String _tableVisits = 'visits';

  final DatabaseFactory? _customFactory;
  final String? _customPath;
  Database? _database;

  /// Configures the platform-appropriate SQLite factory:
  /// - Web: `sqflite_common_ffi_web` (IndexedDB-backed SQLite via WASM)
  /// - Windows/Linux: `sqflite_common_ffi`
  /// - Android/iOS/macOS: default native `sqflite`
  static void initializeForDesktop() {
    initPlatformDatabaseFactory();
  }

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }

    final factory = _customFactory ?? databaseFactory;
    final path = _customPath ?? await _resolveDatabasePath(factory);

    _database = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _databaseVersion,
        onCreate: _onCreate,
      ),
    );
    return _database!;
  }

  Future<String> _resolveDatabasePath(DatabaseFactory factory) async {
    if (kIsWeb) {
      return _databaseName;
    }
    final dir = await factory.getDatabasesPath();
    return p.join(dir, _databaseName);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableVisits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        shop_name TEXT NOT NULL,
        outcome TEXT NOT NULL,
        notes TEXT NOT NULL,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL,
        last_synced_at TEXT,
        last_error TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_visits_created_at ON $_tableVisits (created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_visits_sync_status ON $_tableVisits (sync_status)',
    );
  }

  @override
  Future<Visit> insertVisit(Visit visit) async {
    final db = await database;
    final id = await db.insert(
      _tableVisits,
      visit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return visit.copyWith(id: id);
  }

  @override
  Future<Visit?> getVisitById(int id) async {
    final db = await database;
    final rows = await db.query(
      _tableVisits,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Visit.fromMap(rows.first);
  }

  @override
  Future<List<Visit>> getVisitsForDate(DateTime date) async {
    final db = await database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final startOfNextDay = DateTime(date.year, date.month, date.day + 1);

    final rows = await db.query(
      _tableVisits,
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [
        startOfDay.toIso8601String(),
        startOfNextDay.toIso8601String(),
      ],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Visit.fromMap).toList();
  }

  @override
  Future<List<Visit>> getUnsyncedVisits() async {
    final db = await database;
    final rows = await db.query(
      _tableVisits,
      where: 'sync_status IN (?, ?)',
      whereArgs: [
        SyncStatus.pending.storageValue,
        SyncStatus.failed.storageValue,
      ],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(Visit.fromMap).toList();
  }

  @override
  Future<void> updateSyncState({
    required int id,
    required SyncStatus syncStatus,
    DateTime? lastSyncedAt,
    String? lastError,
  }) async {
    final db = await database;
    await db.update(
      _tableVisits,
      {
        'sync_status': syncStatus.storageValue,
        'last_synced_at': lastSyncedAt?.toIso8601String(),
        'last_error': lastError,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
