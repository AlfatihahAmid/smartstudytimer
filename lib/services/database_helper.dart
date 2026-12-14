import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'dart:io';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, 'smartstudy.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Subjects table
    await db.execute('''
      CREATE TABLE subjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT
      )
    ''');

    // Study sessions table
    await db.execute('''
      CREATE TABLE study_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        subject TEXT NOT NULL,
        durationSeconds INTEGER NOT NULL,
        startTime TEXT NOT NULL,
        endTime TEXT NOT NULL
      )
    ''');

    // Insert default subjects
    await db.insert('subjects', {'name': 'Mathematics', 'description': 'Algebra, Calculus, Statistics'});
    await db.insert('subjects', {'name': 'Science', 'description': 'Physics, Chemistry, Biology'});
    await db.insert('subjects', {'name': 'English', 'description': 'Grammar, Literature, Writing'});
    await db.insert('subjects', {'name': 'History', 'description': 'World History, Local History'});
    await db.insert('subjects', {'name': 'Programming', 'description': 'Flutter, Dart, Firebase'});
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Drop and recreate if needed
    await db.execute('DROP TABLE IF EXISTS subjects');
    await db.execute('DROP TABLE IF EXISTS study_sessions');
    await _onCreate(db, newVersion);
  }

  // ========== SUBJECTS ==========

  Future<List<Map<String, dynamic>>> getSubjects() async {
    Database db = await database;
    return await db.query('subjects', orderBy: 'name');
  }

  Future<int> addSubject(String name, String description) async {
    Database db = await database;
    return await db.insert('subjects', {
      'name': name,
      'description': description,
    });
  }

  Future<int> updateSubject(int id, String name, String description) async {
    Database db = await database;
    return await db.update(
      'subjects',
      {'name': name, 'description': description},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteSubject(int id) async {
    Database db = await database;
    return await db.delete(
      'subjects',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ========== STUDY SESSIONS ==========

  Future<int> saveStudySession(Map<String, dynamic> session) async {
    Database db = await database;
    return await db.insert('study_sessions', session);
  }

  Future<List<Map<String, dynamic>>> getStudySessions(String userId) async {
    Database db = await database;
    return await db.query(
      'study_sessions',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'startTime DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getAllStudySessions() async {
    Database db = await database;
    return await db.query('study_sessions', orderBy: 'startTime DESC');
  }

  Future<int> getTotalStudyTime(String userId) async {
    Database db = await database;
    final result = await db.rawQuery('''
      SELECT SUM(durationSeconds) as total 
      FROM study_sessions 
      WHERE userId = ?
    ''', [userId]);
    return result.first['total'] as int? ?? 0;
  }

  // ========== CLEAR ALL ==========

  Future<void> clearAllData() async {
    Database db = await database;
    await db.delete('subjects');
    await db.delete('study_sessions');
  }
}