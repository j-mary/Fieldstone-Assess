import 'package:sqflite/sqflite.dart';

import '../domain/retry_policy.dart';
import 'app_database.dart';
import 'mock_assessment_api.dart';

class SyncReport {
  const SyncReport({required this.synced, required this.failed});

  final int synced;
  final int failed;
}

class SyncService {
  SyncService({AppDatabase? appDatabase, MockAssessmentApi? api})
    : _appDatabase = appDatabase ?? AppDatabase.instance,
      _api = api ?? MockAssessmentApi();

  final AppDatabase _appDatabase;
  final MockAssessmentApi _api;

  Future<SyncReport> syncPending() async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toUtc();
    final rows = await db.query(
      'sync_queue',
      where:
          "status != 'synced' AND (next_retry_at IS NULL OR next_retry_at <= ?)",
      whereArgs: [now.toIso8601String()],
      orderBy: 'created_at',
    );
    var synced = 0;
    var failed = 0;
    for (final row in rows) {
      final queueId = row['id'] as int;
      final attemptId = row['attempt_id'] as String;
      try {
        await _api.submit(
          idempotencyKey: row['idempotency_key'] as String,
          payloadJson: row['payload_json'] as String,
        );
        await db.transaction((txn) async {
          await txn.update(
            'sync_queue',
            {
              'status': 'synced',
              'last_error': null,
              'next_retry_at': null,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [queueId],
          );
          await txn.update(
            'attempts',
            {'sync_status': 'synced'},
            where: 'id = ?',
            whereArgs: [attemptId],
          );
        });
        synced++;
      } catch (error) {
        failed++;
        final retryCount = (row['retry_count'] as int) + 1;
        final nextRetry = now.add(RetryPolicy.delayForAttempt(retryCount));
        await db.update(
          'sync_queue',
          {
            'status': 'retry',
            'retry_count': retryCount,
            'last_error': error.toString(),
            'next_retry_at': nextRetry.toIso8601String(),
            'updated_at': now.toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [queueId],
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }
    }
    return SyncReport(synced: synced, failed: failed);
  }
}
