import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/cooking_session.dart';

class DatabaseService {
  Database? _db;
  final Map<String, CookingSession> _webStore = {};

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'smart_kitchen_alarm.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cooking_sessions (
            id TEXT PRIMARY KEY,
            dishName TEXT NOT NULL,
            originalPrompt TEXT NOT NULL,
            quantity TEXT NOT NULL,
            method TEXT NOT NULL,
            stagesJson TEXT NOT NULL,
            totalDurationSeconds INTEGER NOT NULL,
            remainingSecondsAtPause INTEGER NOT NULL,
            targetEndTimeMs INTEGER,
            status TEXT NOT NULL,
            createdAtMs INTEGER NOT NULL,
            completedAtMs INTEGER,
            completionMessage TEXT NOT NULL,
            requiresAttention INTEGER NOT NULL,
            safetyWarningsJson TEXT NOT NULL,
            uncertaintyNote TEXT NOT NULL,
            lastTriggeredStageIndex INTEGER NOT NULL,
            escalatedCount INTEGER NOT NULL,
            lastAlertTimeMs INTEGER
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> upsertSession(CookingSession session) async {
    if (kIsWeb) {
      _webStore[session.id] = session;
      return;
    }
    final db = await database;
    await db.insert(
      'cooking_sessions',
      session.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<CookingSession>> getActiveSessions() async {
    if (kIsWeb) {
      return _webStore.values.where((s) => s.isActive).toList()
        ..sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));
    }
    final db = await database;
    final rows = await db.query(
      'cooking_sessions',
      where: 'status IN (?, ?, ?)',
      whereArgs: [
        CookingSessionStatus.running.name,
        CookingSessionStatus.paused.name,
        CookingSessionStatus.awaitingAck.name,
      ],
      orderBy: 'createdAtMs ASC',
    );
    return rows.map(CookingSession.fromDbMap).toList();
  }

  Future<List<CookingSession>> getHistorySessions({int limit = 50}) async {
    if (kIsWeb) {
      final list = _webStore.values.where((s) => !s.isActive).toList()
        ..sort((a, b) => (b.completedAtMs ?? b.createdAtMs)
            .compareTo(a.completedAtMs ?? a.createdAtMs));
      return list.take(limit).toList();
    }
    final db = await database;
    final rows = await db.query(
      'cooking_sessions',
      where: 'status IN (?, ?)',
      whereArgs: [
        CookingSessionStatus.completed.name,
        CookingSessionStatus.cancelled.name,
      ],
      orderBy: 'completedAtMs DESC, createdAtMs DESC',
      limit: limit,
    );
    return rows.map(CookingSession.fromDbMap).toList();
  }

  Future<void> deleteSession(String id) async {
    if (kIsWeb) {
      _webStore.remove(id);
      return;
    }
    final db = await database;
    await db.delete('cooking_sessions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearHistory() async {
    if (kIsWeb) {
      _webStore.removeWhere((_, s) => !s.isActive);
      return;
    }
    final db = await database;
    await db.delete(
      'cooking_sessions',
      where: 'status IN (?, ?)',
      whereArgs: [
        CookingSessionStatus.completed.name,
        CookingSessionStatus.cancelled.name,
      ],
    );
  }
}
