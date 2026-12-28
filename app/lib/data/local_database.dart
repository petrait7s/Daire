import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/diary_entry.dart';

class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final databasePath = await getDatabasesPath();
    _database = await openDatabase(
      path.join(databasePath, 'longform_diary.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0,
            sync_status TEXT NOT NULL DEFAULT 'local'
          )
        ''');
        await db.execute('''
          CREATE TABLE mistakes (
            id TEXT PRIMARY KEY,
            entry_id TEXT NOT NULL,
            sentence_hash TEXT NOT NULL,
            original_text TEXT NOT NULL,
            replacement_text TEXT,
            category TEXT NOT NULL,
            explanation TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            resolved INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE vocabulary (
            id TEXT PRIMARY KEY,
            word TEXT NOT NULL,
            meaning TEXT,
            example TEXT,
            source_entry_id TEXT,
            created_at INTEGER NOT NULL,
            review_status TEXT NOT NULL DEFAULT 'new'
          )
        ''');
        await db.execute('''
          CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)
        ''');
        await db.execute('''
          CREATE TABLE sync_queue (
            id TEXT PRIMARY KEY,
            operation TEXT NOT NULL,
            entity_type TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            payload TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            retry_count INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
    return _database!;
  }

  Future<List<DiaryEntry>> listEntries({String query = ''}) async {
    final db = await database;
    final rows = await db.query(
      'entries',
      where: query.trim().isEmpty
          ? 'is_deleted = 0'
          : 'is_deleted = 0 AND (title LIKE ? OR content LIKE ?)',
      whereArgs: query.trim().isEmpty ? null : ['%$query%', '%$query%'],
      orderBy: 'updated_at DESC',
    );
    return rows.map(DiaryEntry.fromMap).toList();
  }

  Future<void> saveEntry(DiaryEntry entry) async {
    final db = await database;
    await db.insert('entries', entry.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteEntry(String id) async {
    final db = await database;
    await db.update('entries', {'is_deleted': 1, 'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> saveMistake({required String id, required String entryId, required String original,
      required String explanation, required String category}) async {
    final db = await database;
    await db.insert('mistakes', {
      'id': id,
      'entry_id': entryId,
      'sentence_hash': original.hashCode.toString(),
      'original_text': original,
      'category': category,
      'explanation': explanation,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, Object?>>> listMistakes() async {
    final db = await database;
    return db.query('mistakes', orderBy: 'created_at DESC', limit: 100);
  }

  Future<void> saveVocabulary({required String id, required String word, String? meaning, String? example}) async {
    final db = await database;
    await db.insert('vocabulary', {
      'id': id, 'word': word, 'meaning': meaning, 'example': example,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, Object?>>> listVocabulary() async {
    final db = await database;
    return db.query('vocabulary', orderBy: 'created_at DESC');
  }
}

