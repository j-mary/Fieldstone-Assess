import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/assessment_scorer.dart';
import '../domain/models.dart';
import 'app_database.dart';

class AssessmentRepository {
  AssessmentRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<AppUser?> authenticate(String pin) async {
    final db = await _appDatabase.database;
    final hash = sha256.convert(utf8.encode(pin)).toString();
    final rows = await db.query(
      'users',
      where: 'pin_hash = ?',
      whereArgs: [hash],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return AppUser(
      id: row['id'] as int,
      name: row['name'] as String,
      role: UserRole.values.byName(row['role'] as String),
    );
  }

  Future<List<Assessment>> getAssessments() async {
    final db = await _appDatabase.database;
    final assessmentRows = await db.query('assessments', orderBy: 'id');
    final questionRows = await db.query('questions', orderBy: 'id');
    return assessmentRows.map((row) {
      final id = row['id'] as int;
      final questions = questionRows
          .where((question) => question['assessment_id'] == id)
          .map(
            (question) => Question(
              id: question['id'] as int,
              prompt: question['prompt'] as String,
              options: (jsonDecode(question['options_json'] as String) as List)
                  .cast<String>(),
              correctOption: question['correct_option'] as int,
              points: question['points'] as int,
            ),
          )
          .toList();
      return Assessment(
        id: id,
        title: row['title'] as String,
        subject: row['subject'] as String,
        durationMinutes: row['duration_minutes'] as int,
        questions: questions,
        status: row['status'] as String,
      );
    }).toList();
  }

  Future<List<AttemptSummary>> getAttempts(int userId, UserRole role) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery('''
      SELECT attempts.*, assessments.title AS assessment_title
      FROM attempts
      JOIN assessments ON attempts.assessment_id = assessments.id
      WHERE attempts.submitted_at IS NOT NULL
        ${role == UserRole.student ? 'AND attempts.user_id = ?' : ''}
      ORDER BY attempts.submitted_at DESC
    ''', role == UserRole.student ? [userId] : null);
    return rows
        .map(
          (row) => AttemptSummary(
            id: row['id'] as String,
            assessmentTitle: row['assessment_title'] as String,
            score: row['score'] as int,
            totalPoints: row['total_points'] as int,
            submittedAt: DateTime.parse(row['submitted_at'] as String),
            syncStatus: row['sync_status'] as String,
          ),
        )
        .toList();
  }

  Future<String> startAttempt(Assessment assessment, AppUser user) async {
    final db = await _appDatabase.database;
    final id =
        '${user.id}-${assessment.id}-${DateTime.now().microsecondsSinceEpoch}';
    await db.insert('attempts', {
      'id': id,
      'assessment_id': assessment.id,
      'user_id': user.id,
      'started_at': DateTime.now().toUtc().toIso8601String(),
      'answers_json': '{}',
    });
    return id;
  }

  Future<void> saveDraft(String attemptId, Map<int, int> answers) async {
    final db = await _appDatabase.database;
    await db.update(
      'attempts',
      {
        'answers_json': jsonEncode(
          answers.map((key, value) => MapEntry('$key', value)),
        ),
      },
      where: 'id = ?',
      whereArgs: [attemptId],
    );
  }

  Future<SubmissionResult> submitAttempt({
    required String attemptId,
    required Assessment assessment,
    required AppUser user,
    required Map<int, int> answers,
    int latePenalty = 0,
  }) async {
    final db = await _appDatabase.database;
    final result = AssessmentScorer.score(
      assessment.questions,
      answers,
      latePenalty: latePenalty,
    );
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = {
      'attemptId': attemptId,
      'assessmentId': assessment.id,
      'studentId': user.id,
      'answers': answers.map((key, value) => MapEntry('$key', value)),
      'score': result.score,
      'totalPoints': result.totalPoints,
      'submittedAt': now,
    };
    await db.transaction((txn) async {
      await txn.update(
        'attempts',
        {
          'answers_json': jsonEncode(payload['answers']),
          'submitted_at': now,
          'score': result.score,
          'total_points': result.totalPoints,
          'sync_status': 'queued',
        },
        where: 'id = ?',
        whereArgs: [attemptId],
      );
      await txn.insert('sync_queue', {
        'attempt_id': attemptId,
        'idempotency_key': 'attempt-$attemptId',
        'payload_json': jsonEncode(payload),
        'status': 'pending',
        'created_at': now,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    });
    return result;
  }

  Future<List<SyncQueueItem>> getQueue() async {
    final db = await _appDatabase.database;
    final rows = await db.query('sync_queue', orderBy: 'created_at DESC');
    return rows.map(_queueItemFromRow).toList();
  }

  SyncQueueItem _queueItemFromRow(Map<String, Object?> row) => SyncQueueItem(
    id: row['id'] as int,
    attemptId: row['attempt_id'] as String,
    status: row['status'] as String,
    retryCount: row['retry_count'] as int,
    createdAt: DateTime.parse(row['created_at'] as String),
    lastError: row['last_error'] as String?,
    nextRetryAt: row['next_retry_at'] == null
        ? null
        : DateTime.parse(row['next_retry_at'] as String),
  );
}
