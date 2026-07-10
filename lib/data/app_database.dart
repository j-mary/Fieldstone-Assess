import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final root = await getDatabasesPath();
    return openDatabase(
      p.join(root, 'assessment_sync.db'),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            role TEXT NOT NULL,
            pin_hash TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE assessments (
            id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            subject TEXT NOT NULL,
            duration_minutes INTEGER NOT NULL,
            status TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE questions (
            id INTEGER PRIMARY KEY,
            assessment_id INTEGER NOT NULL,
            prompt TEXT NOT NULL,
            options_json TEXT NOT NULL,
            correct_option INTEGER NOT NULL,
            points INTEGER NOT NULL,
            FOREIGN KEY (assessment_id) REFERENCES assessments(id)
          )
        ''');
        await db.execute('''
          CREATE TABLE attempts (
            id TEXT PRIMARY KEY,
            assessment_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            started_at TEXT NOT NULL,
            submitted_at TEXT,
            answers_json TEXT NOT NULL DEFAULT '{}',
            score INTEGER,
            total_points INTEGER,
            sync_status TEXT NOT NULL DEFAULT 'draft',
            FOREIGN KEY (assessment_id) REFERENCES assessments(id),
            FOREIGN KEY (user_id) REFERENCES users(id)
          )
        ''');
        await db.execute('''
          CREATE TABLE sync_queue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            attempt_id TEXT NOT NULL UNIQUE,
            idempotency_key TEXT NOT NULL UNIQUE,
            payload_json TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending',
            retry_count INTEGER NOT NULL DEFAULT 0,
            last_error TEXT,
            next_retry_at TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY (attempt_id) REFERENCES attempts(id)
          )
        ''');
        await _seed(db);
      },
    );
  }

  Future<void> _seed(Database db) async {
    String hash(String pin) => sha256.convert(utf8.encode(pin)).toString();
    final users = [
      {
        'id': 1,
        'name': 'Maya Chen',
        'role': 'student',
        'pin_hash': hash('1234'),
      },
      {
        'id': 2,
        'name': 'Daniel Brooks',
        'role': 'teacher',
        'pin_hash': hash('2468'),
      },
      {
        'id': 3,
        'name': 'Amina Yusuf',
        'role': 'admin',
        'pin_hash': hash('0000'),
      },
    ];
    for (final user in users) {
      await db.insert('users', user);
    }
    final assessments = [
      {
        'id': 1,
        'title': 'Algebra Foundations',
        'subject': 'Mathematics',
        'duration_minutes': 20,
        'status': 'Ready offline',
      },
      {
        'id': 2,
        'title': 'Cell Biology Checkpoint',
        'subject': 'Biology',
        'duration_minutes': 15,
        'status': 'Ready offline',
      },
      {
        'id': 3,
        'title': 'World History Review',
        'subject': 'History',
        'duration_minutes': 25,
        'status': 'Opens Monday',
      },
    ];
    for (final assessment in assessments) {
      await db.insert('assessments', assessment);
    }
    final questions = [
      [
        1,
        1,
        'Solve 3x + 5 = 20.',
        ['3', '5', '8', '15'],
        1,
        10,
      ],
      [
        2,
        1,
        'Which expression equals 2(x + 4)?',
        ['2x + 4', '2x + 6', '2x + 8', 'x + 8'],
        2,
        10,
      ],
      [
        3,
        1,
        'What is the slope between (1, 2) and (3, 6)?',
        ['1', '2', '3', '4'],
        1,
        10,
      ],
      [
        4,
        2,
        'Which organelle produces most cellular energy?',
        ['Nucleus', 'Mitochondrion', 'Ribosome', 'Golgi body'],
        1,
        10,
      ],
      [
        5,
        2,
        'The cell membrane is primarily made of a...',
        [
          'Phospholipid bilayer',
          'Cellulose wall',
          'Protein shell',
          'DNA layer',
        ],
        0,
        10,
      ],
      [
        6,
        2,
        'Mitosis produces how many daughter cells?',
        ['One', 'Two', 'Three', 'Four'],
        1,
        10,
      ],
      [
        7,
        3,
        'The Renaissance began in which country?',
        ['France', 'Italy', 'Spain', 'Germany'],
        1,
        10,
      ],
      [
        8,
        3,
        'The Magna Carta was signed in...',
        ['1066', '1215', '1492', '1776'],
        1,
        10,
      ],
    ];
    for (final row in questions) {
      await db.insert('questions', {
        'id': row[0],
        'assessment_id': row[1],
        'prompt': row[2],
        'options_json': jsonEncode(row[3]),
        'correct_option': row[4],
        'points': row[5],
      });
    }
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
