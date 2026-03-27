import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/walk_session.dart';
import '../models/walk_reminder.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'walktracker.db');
    return await openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE walks (
            id TEXT PRIMARY KEY,
            startTime TEXT NOT NULL,
            endTime TEXT,
            distanceMeters REAL DEFAULT 0,
            steps INTEGER DEFAULT 0,
            averagePaceMinPerKm REAL DEFAULT 0,
            activityType TEXT DEFAULT 'Walk',
            durationSeconds INTEGER DEFAULT 0,
            route TEXT DEFAULT '[]'
          )
        ''');
        await db.execute('''
          CREATE TABLE reminders (
            id TEXT PRIMARY KEY,
            date TEXT NOT NULL,
            hour INTEGER NOT NULL,
            minute INTEGER NOT NULL,
            label TEXT DEFAULT 'Walk/Jog',
            isActive INTEGER DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE users (
            email TEXT PRIMARY KEY,
            password TEXT NOT NULL,
            registeredAt TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS walks (
              id TEXT PRIMARY KEY,
              startTime TEXT NOT NULL,
              endTime TEXT,
              distanceMeters REAL DEFAULT 0,
              steps INTEGER DEFAULT 0,
              averagePaceMinPerKm REAL DEFAULT 0,
              route TEXT DEFAULT '[]'
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS reminders (
              id TEXT PRIMARY KEY,
              date TEXT NOT NULL,
              hour INTEGER NOT NULL,
              minute INTEGER NOT NULL,
              label TEXT DEFAULT 'Walk/Jog',
              isActive INTEGER DEFAULT 1
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS users (
              email TEXT PRIMARY KEY,
              password TEXT NOT NULL,
              registeredAt TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS users (
              email TEXT PRIMARY KEY,
              password TEXT NOT NULL,
              registeredAt TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 4) {
          try {
            await db.execute(
                'ALTER TABLE walks ADD COLUMN activityType TEXT DEFAULT "Walk"');
          } catch (e) {
            debugPrint('Error adding activityType column: $e');
          }
        }
        if (oldVersion < 5) {
          try {
            await db.execute(
                'ALTER TABLE walks ADD COLUMN durationSeconds INTEGER DEFAULT 0');
          } catch (e) {
            debugPrint('Error adding durationSeconds column: $e');
          }
        }
      },
    );
  }

  // ── Walk sessions ──────────────────────────────
  Future<void> saveWalk(WalkSession session) async {
    try {
      final database = await db;
      final routeJson =
          jsonEncode(session.route.map((p) => p.toMap()).toList());
      final map = session.toMap();
      map['route'] = routeJson;
      await database.insert('walks', map,
          conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      debugPrint('Error saving walk: $e');
    }
  }

  Future<List<WalkSession>> getAllWalks() async {
    try {
      final database = await db;
      final maps = await database.query('walks', orderBy: 'startTime DESC');
      return maps.map((map) {
        final session = WalkSession.fromMap(map);
        final routeData = jsonDecode(map['route'] as String? ?? '[]') as List;
        final route = routeData
            .map((r) => WalkPoint.fromMap(r as Map<String, dynamic>))
            .toList();
        return session.copyWith(route: route);
      }).toList();
    } catch (e) {
      debugPrint('Error fetching walks: $e');
      return [];
    }
  }

  Future<void> deleteWalk(String id) async {
    try {
      final database = await db;
      await database.delete('walks', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      debugPrint('Error deleting walk: $e');
    }
  }

  // ── User Auth ──────────────────────────────────
  Future<void> saveUser(String email, String password) async {
    try {
      final database = await db;
      await database.insert(
        'users',
        {
          'email': email,
          'password': password,
          'registeredAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('Error saving user: $e');
    }
  }

  Future<Map<String, dynamic>?> getUser(String email) async {
    try {
      final database = await db;
      final maps =
          await database.query('users', where: 'email = ?', whereArgs: [email]);
      if (maps.isNotEmpty) return maps.first;
      return null;
    } catch (e) {
      debugPrint('Error fetching user: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      final database = await db;
      return await database.query('users', orderBy: 'registeredAt DESC');
    } catch (e) {
      debugPrint('Error fetching all users: $e');
      return [];
    }
  }

  Future<void> deleteUser(String email) async {
    try {
      final database = await db;
      await database.delete('users', where: 'email = ?', whereArgs: [email]);
    } catch (e) {
      debugPrint('Error deleting user: $e');
    }
  }

  // ── Reminders ──────────────────────────────────
  Future<void> saveReminder(WalkReminder reminder) async {
    try {
      final database = await db;
      await database.insert('reminders', reminder.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      debugPrint('Error saving reminder: $e');
    }
  }

  Future<List<WalkReminder>> getAllReminders() async {
    try {
      final database = await db;
      final maps = await database.query('reminders', orderBy: 'date ASC');
      return maps.map((m) => WalkReminder.fromMap(m)).toList();
    } catch (e) {
      debugPrint('Error fetching reminders: $e');
      return [];
    }
  }

  Future<void> deleteReminder(String id) async {
    try {
      final database = await db;
      await database.delete('reminders', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      debugPrint('Error deleting reminder: $e');
    }
  }

  Future<void> updateReminderActive(String id, bool isActive) async {
    try {
      final database = await db;
      await database.update(
        'reminders',
        {'isActive': isActive ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      debugPrint('Error updating reminder: $e');
    }
  }
}
