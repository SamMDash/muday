import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'package:zemen/core/database/app_database.dart';

/// A SQLite-backed lease shared by the foreground isolate and OS workers.
/// The short lease prevents overlapping drains across process/isolate boundaries;
/// an expired lease is recoverable after process death.
class SyncExecutionLock {
  SyncExecutionLock._();

  static final SyncExecutionLock instance = SyncExecutionLock._();
  static const _table = 'sync_execution_lock';
  static const _leaseDuration = Duration(minutes: 4);
  static const _uuid = Uuid();

  Future<void> _ensureTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_table (
        lock_id INTEGER PRIMARY KEY CHECK (lock_id = 1),
        owner_user_id TEXT NOT NULL,
        lock_token TEXT NOT NULL,
        lease_until INTEGER NOT NULL
      )
    ''');
  }

  Future<String?> acquire(String ownerUserId) async {
    if (ownerUserId.isEmpty) return null;
    final db = await AppDatabase.instance.database;
    await _ensureTable(db);
    final now = DateTime.now().millisecondsSinceEpoch;
    final token = _uuid.v4();
    return db.transaction((txn) async {
      final rows = await txn.query(
        _table,
        where: 'lock_id = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (rows.isNotEmpty &&
          (rows.first['lease_until'] as int? ?? 0) > now) {
        return null;
      }
      await txn.insert(
        _table,
        {
          'lock_id': 1,
          'owner_user_id': ownerUserId,
          'lock_token': token,
          'lease_until': now + _leaseDuration.inMilliseconds,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return token;
    });
  }

  Future<void> release(String token) async {
    final db = await AppDatabase.instance.database;
    await _ensureTable(db);
    await db.delete(
      _table,
      where: 'lock_id = ? AND lock_token = ?',
      whereArgs: [1, token],
    );
  }
}
