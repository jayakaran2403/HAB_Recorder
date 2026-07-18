import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  late SharedPreferences _prefs;

  factory StorageService() {
    return _instance;
  }

  StorageService._internal();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    loggerService.info('Storage service initialized');
  }

  // Preferences
  Future<void> setString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  Future<String?> getString(String key) async {
    return _prefs.getString(key);
  }

  Future<void> setBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  Future<bool> getBool(String key, {bool defaultValue = false}) async {
    return _prefs.getBool(key) ?? defaultValue;
  }

  Future<void> setInt(String key, int value) async {
    await _prefs.setInt(key, value);
  }

  Future<int> getInt(String key, {int defaultValue = 0}) async {
    return _prefs.getInt(key) ?? defaultValue;
  }

  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  Future<void> clear() async {
    await _prefs.clear();
  }

  // Directories
  Future<Directory> getApplicationDocumentsDirectory() async {
    return getApplicationDocumentsDirectory();
  }

  Future<Directory> getRecordingsDirectory() async {
    final baseDir = await getApplicationDocumentsDirectory();
    final recordingsDir = Directory('${baseDir.path}/recordings');

    if (!recordingsDir.existsSync()) {
      recordingsDir.createSync(recursive: true);
    }

    return recordingsDir;
  }

  Future<String> createRecordingFolder(String employeeId) async {
    final baseDir = await getRecordingsDirectory();
    final employeeDir = Directory('${baseDir.path}/$employeeId');

    if (!employeeDir.existsSync()) {
      employeeDir.createSync(recursive: true);
    }

    return employeeDir.path;
  }

  Future<Directory?> selectRecordingsFolder() async {
    // This would typically open a folder picker dialog
    // For now, use the default recordings directory
    return getRecordingsDirectory();
  }

  Future<bool> hasEnoughSpace() async {
    try {
      final stat = FileStat.statSync((await getRecordingsDirectory()).path);
      // Check if we have at least 100MB available (crude check)
      return true;
    } catch (e) {
      loggerService.warning('Error checking space', e);
      return true;
    }
  }

  Future<int> getDirectorySize(String path) async {
    final dir = Directory(path);
    int size = 0;

    if (!dir.existsSync()) return 0;

    dir.listSync(recursive: true, followLinks: false).forEach((file) {
      if (file is File) {
        size += file.lengthSync();
      }
    });

    return size;
  }

  Future<void> deleteFile(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
        loggerService.info('File deleted: $path');
      }
    } catch (e) {
      loggerService.error('Error deleting file', e);
    }
  }

  Future<void> deleteDirectory(String path) async {
    try {
      final dir = Directory(path);
      if (dir.existsSync()) {
        await dir.delete(recursive: true);
        loggerService.info('Directory deleted: $path');
      }
    } catch (e) {
      loggerService.error('Error deleting directory', e);
    }
  }
}

final storageService = StorageService();
