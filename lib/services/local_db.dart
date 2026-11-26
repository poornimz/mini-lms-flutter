import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class LocalDb {
  static Database? _db;

  static Future<Database> get db async {
    if (_db != null) return _db!;
    final dbPath = join(await getDatabasesPath(), 'mini_lms_standalone.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL,
            passwordHash TEXT NOT NULL,
            role TEXT NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE courses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            description TEXT NOT NULL,
            instructorId INTEGER NOT NULL,
            instructorName TEXT NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE lessons (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            courseId INTEGER NOT NULL,
            title TEXT NOT NULL,
            description TEXT,
            videoPath TEXT NOT NULL,
            orderIndex INTEGER NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE enrollments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            studentId INTEGER NOT NULL,
            courseId INTEGER NOT NULL,
            completedLessonIds TEXT NOT NULL,
            progressPercentage INTEGER NOT NULL,
            isCompleted INTEGER NOT NULL,
            completedAt TEXT,
            UNIQUE(studentId, courseId)
          )
        ''');
      },
    );
    return _db!;
  }

  static String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  // ---------- AUTH ----------
  static Future<Map<String, dynamic>> register(
      String name, String email, String password, String role) async {
    if (password.length < 6) {
      throw Exception('Password must be at least 6 characters');
    }
    final database = await db;
    final cleanEmail = email.trim().toLowerCase();
    final existing = await database.query('users', where: 'email = ?', whereArgs: [cleanEmail]);
    if (existing.isNotEmpty) {
      throw Exception('User already exists');
    }
    final id = await database.insert('users', {
      'name': name.trim(),
      'email': cleanEmail,
      'passwordHash': _hashPassword(password),
      'role': role,
    });
    final user = {'id': id, 'name': name.trim(), 'email': cleanEmail, 'role': role};
    await _saveSession(user);
    return user;
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final database = await db;
    final cleanEmail = email.trim().toLowerCase();
    final res = await database.query(
      'users',
      where: 'email = ? AND passwordHash = ?',
      whereArgs: [cleanEmail, _hashPassword(password)],
    );
    if (res.isEmpty) {
      throw Exception('Invalid email or password');
    }
    final row = res.first;
    final user = {
      'id': row['id'],
      'name': row['name'],
      'email': row['email'],
      'role': row['role'],
    };
    await _saveSession(user);
    return user;
  }

  static Future<void> _saveSession(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_user', jsonEncode(user));
  }

  static Future<Map<String, dynamic>?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('current_user');
    return raw != null ? jsonDecode(raw) : null;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('current_user');
  }

  // ---------- COURSES & LESSONS ----------
  static Future<int> createCourse(String title, String description, Map<String, dynamic> user) async {
    final database = await db;
    return await database.insert('courses', {
      'title': title.trim(),
      'description': description.trim(),
      'instructorId': user['id'],
      'instructorName': user['name'],
    });
  }

  static Future<void> addLesson(
      int courseId, String title, String description, String videoPath) async {
    final database = await db;
    final existing = await database.query('lessons', where: 'courseId = ?', whereArgs: [courseId]);
    await database.insert('lessons', {
      'courseId': courseId,
      'title': title.trim(),
      'description': description.trim(),
      'videoPath': videoPath,
      'orderIndex': existing.length + 1,
    });

    // Recalculate progress for existing enrolled students
    final total = existing.length + 1;
    final enrollments = await database.query('enrollments', where: 'courseId = ?', whereArgs: [courseId]);
    for (final e in enrollments) {
      final completed = List<int>.from(jsonDecode(e['completedLessonIds'] as String));
      final pct = ((completed.length / total) * 100).round();
      await database.update(
        'enrollments',
        {
          'progressPercentage': pct,
          'isCompleted': completed.length == total ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [e['id']],
      );
    }
  }

  static Future<List<Map<String, dynamic>>> getAllCourses() async {
    final database = await db;
    final courses = await database.query('courses', orderBy: 'id DESC');
    final List<Map<String, dynamic>> result = [];
    for (final c in courses) {
      final lessons = await database.query(
        'lessons',
        where: 'courseId = ?',
        whereArgs: [c['id']],
        orderBy: 'orderIndex ASC',
      );
      result.add({...c, 'lessons': lessons});
    }
    return result;
  }

  static Future<Map<String, dynamic>> getCourseById(int courseId) async {
    final database = await db;
    final courses = await database.query('courses', where: 'id = ?', whereArgs: [courseId]);
    final lessons = await database.query(
      'lessons',
      where: 'courseId = ?',
      whereArgs: [courseId],
      orderBy: 'orderIndex ASC',
    );
    return {...courses.first, 'lessons': lessons};
  }

  // ---------- ENROLLMENT & PROGRESS ----------
  static Future<Map<String, dynamic>> enroll(int studentId, int courseId) async {
    final database = await db;
    final existing = await database.query(
      'enrollments',
      where: 'studentId = ? AND courseId = ?',
      whereArgs: [studentId, courseId],
    );
    if (existing.isNotEmpty) return existing.first;

    final id = await database.insert('enrollments', {
      'studentId': studentId,
      'courseId': courseId,
      'completedLessonIds': jsonEncode([]),
      'progressPercentage': 0,
      'isCompleted': 0,
      'completedAt': null,
    });
    final created = await database.query('enrollments', where: 'id = ?', whereArgs: [id]);
    return created.first;
  }

  static Future<Map<int, Map<String, dynamic>>> getMyEnrollmentsMap(int studentId) async {
    final database = await db;
    final rows = await database.query('enrollments', where: 'studentId = ?', whereArgs: [studentId]);
    return {for (final r in rows) r['courseId'] as int: r};
  }

  static Future<Map<String, dynamic>> markLessonComplete(
      int studentId, int courseId, int lessonId) async {
    final database = await db;
    final enrollment = await enroll(studentId, courseId);
    final lessons = await database.query('lessons', where: 'courseId = ?', whereArgs: [courseId]);

    final completed = List<int>.from(jsonDecode(enrollment['completedLessonIds'] as String));
    if (!completed.contains(lessonId)) {
      completed.add(lessonId);
    }

    final total = lessons.length;
    final pct = total > 0 ? ((completed.length / total) * 100).round() : 0;
    final isDone = total > 0 && completed.length == total;

    await database.update(
      'enrollments',
      {
        'completedLessonIds': jsonEncode(completed),
        'progressPercentage': pct,
        'isCompleted': isDone ? 1 : 0,
        'completedAt': isDone
            ? (enrollment['completedAt'] ?? DateTime.now().toIso8601String())
            : null,
      },
      where: 'id = ?',
      whereArgs: [enrollment['id']],
    );

    final updated = await database.query('enrollments', where: 'id = ?', whereArgs: [enrollment['id']]);
    return updated.first;
  }
}