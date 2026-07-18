import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:employee_call_recorder/models/recording_metadata.dart';
import 'package:employee_call_recorder/models/employee.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'call_recorder.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    // Enable WAL mode for crash safety
    await db.execute('PRAGMA journal_mode = WAL');
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    // Employees table
    await db.execute('''
      CREATE TABLE employees (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    // Recordings table
    await db.execute('''
      CREATE TABLE recordings (
        id TEXT PRIMARY KEY,
        employeeId TEXT NOT NULL,
        employeeName TEXT NOT NULL,
        phoneNumber TEXT NOT NULL,
        filePath TEXT,
        startTime TEXT NOT NULL,
        endTime TEXT,
        duration INTEGER,
        latitude REAL,
        longitude REAL,
        address TEXT,
        status TEXT NOT NULL,
        uploadUrl TEXT,
        uploadedAt TEXT,
        errorMessage TEXT,
        recording_type TEXT DEFAULT 'PRIMARY',
        recording_quality TEXT,
        is_fallback_used INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY(employeeId) REFERENCES employees(id)
      )
    ''');

    // Create indexes
    await db.execute('CREATE INDEX idx_employee_id ON recordings(employeeId)');
    await db.execute('CREATE INDEX idx_status ON recordings(status)');
    await db.execute('CREATE INDEX idx_startTime ON recordings(startTime DESC)');
  }

  // Employee operations
  Future<void> insertEmployee(Employee employee) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'employees',
        employee.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<Employee?> getEmployee(String id) async {
    final db = await database;
    final result = await db.query(
      'employees',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) return null;
    return Employee.fromMap(result.first);
  }

  Future<List<Employee>> getAllEmployees() async {
    final db = await database;
    final result = await db.query('employees');
    return result.map((e) => Employee.fromMap(e)).toList();
  }

  // Recording operations
  Future<void> insertRecording(RecordingMetadata recording) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'recordings',
        {
          ...recording.toMap(),
          'createdAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> updateRecording(RecordingMetadata recording) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'recordings',
        {
          ...recording.toMap(),
          'updatedAt': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [recording.id],
      );
    });
  }

  Future<RecordingMetadata?> getRecording(String id) async {
    final db = await database;
    final result = await db.query(
      'recordings',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) return null;
    return RecordingMetadata.fromMap(result.first);
  }

  Future<List<RecordingMetadata>> getRecordingsByEmployee(String employeeId) async {
    final db = await database;
    final result = await db.query(
      'recordings',
      where: 'employeeId = ?',
      whereArgs: [employeeId],
      orderBy: 'startTime DESC',
    );

    return result.map((e) => RecordingMetadata.fromMap(e)).toList();
  }

  Future<List<RecordingMetadata>> getAllRecordings({
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await database;
    final result = await db.query(
      'recordings',
      orderBy: 'startTime DESC',
      limit: limit,
      offset: offset,
    );

    return result.map((e) => RecordingMetadata.fromMap(e)).toList();
  }

  Future<List<RecordingMetadata>> getRecordingsByStatus(RecordingStatus status) async {
    final db = await database;
    final result = await db.query(
      'recordings',
      where: 'status = ?',
      whereArgs: [status.name],
      orderBy: 'startTime DESC',
    );

    return result.map((e) => RecordingMetadata.fromMap(e)).toList();
  }

  Future<void> deleteRecording(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'recordings',
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<int> getRecordingCount({String? employeeId}) async {
    final db = await database;
    if (employeeId != null) {
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM recordings WHERE employeeId = ?',
        [employeeId],
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } else {
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM recordings');
      return Sqflite.firstIntValue(result) ?? 0;
    }
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
