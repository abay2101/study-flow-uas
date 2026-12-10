import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/task.dart';
import 'task_change_notifier.dart';

class TaskService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<List<Task>> getTasks() async {
    final db = await _databaseHelper.database;
    final rows = await db.query('tasks', orderBy: 'created_at DESC');

    return rows.map((row) => Task.fromMap(row)).toList();
  }

  Future<List<Task>> getUpcomingTasks() async {
    final db = await _databaseHelper.database;

    final today = DateTime.now();
    final todayString =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';

    final rows = await db.query(
      'tasks',
      where: 'is_completed = 0 AND deadline IS NOT NULL AND deadline >= ?',
      whereArgs: [todayString],
      orderBy: 'deadline ASC',
      limit: 3,
    );

    return rows.map((row) => Task.fromMap(row)).toList();
  }

  Future<int> getActiveTaskCount() async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM tasks WHERE is_completed = 0',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> insertTask(Task task) async {
    final db = await _databaseHelper.database;

    final id = await db.insert(
      'tasks',
      task.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    TaskChangeNotifier.notifyChanged();
    return id;
  }

  Future<int> updateTask(Task task) async {
    if (task.id == null) {
      throw ArgumentError('ID tugas tidak boleh kosong.');
    }

    final db = await _databaseHelper.database;

    final result = await db.update(
      'tasks',
      task.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [task.id],
    );

    if (result > 0) {
      TaskChangeNotifier.notifyChanged();
    }

    return result;
  }

  Future<int> deleteTask(int id) => deleteTasks([id]);

  Future<int> deleteTasks(List<int> ids) async {
    if (ids.isEmpty) return 0;
    final db = await _databaseHelper.database;
    final result = await db.transaction((txn) async {
      var deleted = 0;
      // Keep each statement below SQLite's variable limit.
      for (var offset = 0; offset < ids.length; offset += 500) {
        final args = ids.skip(offset).take(500).toList();
        final placeholders = List.filled(args.length, '?').join(', ');
        deleted += await txn.delete(
          'tasks',
          where: 'id IN ($placeholders)',
          whereArgs: args,
        );
      }
      return deleted;
    });
    if (result > 0) TaskChangeNotifier.notifyChanged();
    return result;
  }

  Future<int> toggleTaskStatus(Task task) async {
    if (task.id == null) {
      throw ArgumentError('ID tugas tidak boleh kosong.');
    }

    final db = await _databaseHelper.database;

    final result = await db.update(
      'tasks',
      {'is_completed': task.isCompleted ? 0 : 1},
      where: 'id = ?',
      whereArgs: [task.id],
    );

    if (result > 0) {
      TaskChangeNotifier.notifyChanged();
    }

    return result;
  }
}
