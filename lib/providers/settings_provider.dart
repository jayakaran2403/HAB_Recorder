import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/services/storage_service.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});

class SettingsNotifier extends StateNotifier<SettingsState> {
  final _storage = storageService;

  SettingsNotifier() : super(SettingsState.initial()) {
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      state = state.copyWith(isLoading: true);

      final recordingEnabled = await _storage.getBool('recording_enabled');
      final recordingFolderPath = await _storage.getString('recording_folder_path');
      final autoRetryUploads = await _storage.getBool('auto_retry_uploads', defaultValue: true);
      final deleteAfterDays =
          await _storage.getInt('delete_after_days', defaultValue: 30);
      final enableLocation = await _storage.getBool('enable_location', defaultValue: true);
      final enableRemoteSync = await _storage.getBool('enable_remote_sync', defaultValue: true);

      state = state.copyWith(
        isLoading: false,
        recordingEnabled: recordingEnabled,
        recordingFolderPath: recordingFolderPath,
        autoRetryUploads: autoRetryUploads,
        deleteAfterDays: deleteAfterDays,
        enableLocation: enableLocation,
        enableRemoteSync: enableRemoteSync,
      );

      loggerService.info('Settings loaded');
    } catch (e) {
      loggerService.error('Error loading settings', e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> setRecordingEnabled(bool enabled) async {
    try {
      await _storage.setBool('recording_enabled', enabled);
      state = state.copyWith(recordingEnabled: enabled);
      loggerService.info('Recording enabled: $enabled');
    } catch (e) {
      loggerService.error('Error setting recording enabled', e);
    }
  }

  Future<void> setRecordingFolderPath(String path) async {
    try {
      await _storage.setString('recording_folder_path', path);
      state = state.copyWith(recordingFolderPath: path);
      loggerService.info('Recording folder path set: $path');
    } catch (e) {
      loggerService.error('Error setting folder path', e);
    }
  }

  Future<void> setAutoRetryUploads(bool enabled) async {
    try {
      await _storage.setBool('auto_retry_uploads', enabled);
      state = state.copyWith(autoRetryUploads: enabled);
      loggerService.info('Auto-retry uploads: $enabled');
    } catch (e) {
      loggerService.error('Error setting auto-retry', e);
    }
  }

  Future<void> setDeleteAfterDays(int days) async {
    try {
      await _storage.setInt('delete_after_days', days);
      state = state.copyWith(deleteAfterDays: days);
      loggerService.info('Delete after days: $days');
    } catch (e) {
      loggerService.error('Error setting delete days', e);
    }
  }

  Future<void> setEnableLocation(bool enabled) async {
    try {
      await _storage.setBool('enable_location', enabled);
      state = state.copyWith(enableLocation: enabled);
      loggerService.info('Location enabled: $enabled');
    } catch (e) {
      loggerService.error('Error setting location', e);
    }
  }

  Future<void> setEnableRemoteSync(bool enabled) async {
    try {
      await _storage.setBool('enable_remote_sync', enabled);
      state = state.copyWith(enableRemoteSync: enabled);
      loggerService.info('Remote sync enabled: $enabled');
    } catch (e) {
      loggerService.error('Error setting remote sync', e);
    }
  }
}

class SettingsState {
  final bool isLoading;
  final bool recordingEnabled;
  final String? recordingFolderPath;
  final bool autoRetryUploads;
  final int deleteAfterDays;
  final bool enableLocation;
  final bool enableRemoteSync;
  final String? error;

  SettingsState({
    required this.isLoading,
    required this.recordingEnabled,
    this.recordingFolderPath,
    required this.autoRetryUploads,
    required this.deleteAfterDays,
    required this.enableLocation,
    required this.enableRemoteSync,
    this.error,
  });

  factory SettingsState.initial() {
    return SettingsState(
      isLoading: false,
      recordingEnabled: false,
      autoRetryUploads: true,
      deleteAfterDays: 30,
      enableLocation: true,
      enableRemoteSync: true,
    );
  }

  SettingsState copyWith({
    bool? isLoading,
    bool? recordingEnabled,
    String? recordingFolderPath,
    bool? autoRetryUploads,
    int? deleteAfterDays,
    bool? enableLocation,
    bool? enableRemoteSync,
    String? error,
  }) {
    return SettingsState(
      isLoading: isLoading ?? this.isLoading,
      recordingEnabled: recordingEnabled ?? this.recordingEnabled,
      recordingFolderPath: recordingFolderPath ?? this.recordingFolderPath,
      autoRetryUploads: autoRetryUploads ?? this.autoRetryUploads,
      deleteAfterDays: deleteAfterDays ?? this.deleteAfterDays,
      enableLocation: enableLocation ?? this.enableLocation,
      enableRemoteSync: enableRemoteSync ?? this.enableRemoteSync,
      error: error ?? this.error,
    );
  }
}
