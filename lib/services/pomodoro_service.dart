import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/pomodoro_session.dart';

class PomodoroService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<int> startSession(PomodoroSession session) async {
    final db = await _databaseHelper.database;
    return db.insert(
      'pomodoro_sessions',
      session.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<PomodoroSession>> getSessions() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'pomodoro_sessions',
      orderBy: 'started_at DESC',
    );
    return rows.map(PomodoroSession.fromMap).toList();
  }

  Future<PomodoroSession?> getSession(int id) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'pomodoro_sessions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : PomodoroSession.fromMap(rows.first);
  }

  Future<void> saveProgress({
    required int id,
    required int completedWorkSeconds,
    required int completedRestSeconds,
    String? notes,
  }) async {
    final db = await _databaseHelper.database;
    final values = <String, Object?>{
      'completed_work_seconds': completedWorkSeconds,
      'completed_rest_seconds': completedRestSeconds,
    };
    if (notes != null) values['notes'] = notes;
    await db.update(
      'pomodoro_sessions',
      values,
      where: 'id = ? AND status = ?',
      whereArgs: [id, 'active'],
    );
  }

  Future<void> finishSession({
    required int id,
    required String status,
    required DateTime endedAt,
    required int completedWorkSeconds,
    required int completedRestSeconds,
    required String notes,
  }) async {
    final db = await _databaseHelper.database;
    await db.update(
      'pomodoro_sessions',
      {
        'status': status,
        'ended_at': endedAt.toIso8601String(),
        'completed_work_seconds': completedWorkSeconds,
        'completed_rest_seconds': completedRestSeconds,
        'notes': notes,
      },
      where: 'id = ? AND status = ?',
      whereArgs: [id, 'active'],
    );
  }

  Future<void> markAbandonedSessionsInterrupted() async {
    final db = await _databaseHelper.database;
    await db.update(
      'pomodoro_sessions',
      {'status': 'interrupted', 'ended_at': DateTime.now().toIso8601String()},
      where: 'status = ?',
      whereArgs: ['active'],
    );
  }
}
