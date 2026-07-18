import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/models/recording_metadata.dart';
import 'package:employee_call_recorder/repository/recording_repository.dart';
import 'package:employee_call_recorder/database/database_helper.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

final recordingRepositoryProvider = Provider<RecordingRepository>((ref) {
  return RecordingRepository();
});

final allRecordingsProvider = FutureProvider<List<RecordingMetadata>>((ref) async {
  final repo = ref.watch(recordingRepositoryProvider);
  return repo.getAllRecordings();
});

final employeeRecordingsProvider = FutureProvider.family<List<RecordingMetadata>, String>(
  (ref, employeeId) async {
    final repo = ref.watch(recordingRepositoryProvider);
    return repo.getRecordingsByEmployee(employeeId);
  },
);

final recordingStreamProvider = StreamProvider<RecordingMetadata>((ref) {
  final repo = ref.watch(recordingRepositoryProvider);
  return repo.recordingUpdates;
});

final failedUploadsProvider = FutureProvider<List<RecordingMetadata>>((ref) async {
  final repo = ref.watch(recordingRepositoryProvider);
  return repo.getFailedUploads();
});

final recordingCountProvider = FutureProvider.family<int, String?>((ref, employeeId) async {
  final db = DatabaseHelper();
  return db.getRecordingCount(employeeId: employeeId);
});

final recordingNotifierProvider =
    StateNotifierProvider<RecordingNotifier, RecordingState>((ref) {
  final repo = ref.watch(recordingRepositoryProvider);
  return RecordingNotifier(repo);
});

class RecordingNotifier extends StateNotifier<RecordingState> {
  final RecordingRepository _repository;

  RecordingNotifier(this._repository) : super(RecordingState.initial());

  Future<void> loadRecordings({String? employeeId}) async {
    try {
      state = state.copyWith(isLoading: true);

      final recordings = employeeId != null
          ? await _repository.getRecordingsByEmployee(employeeId)
          : await _repository.getAllRecordings();

      state = state.copyWith(
        isLoading: false,
        recordings: recordings,
      );

      loggerService.info('Loaded ${recordings.length} recordings');
    } catch (e) {
      loggerService.error('Error loading recordings', e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> deleteRecording(String recordingId) async {
    try {
      state = state.copyWith(isLoading: true);

      await _repository.deleteRecording(recordingId);

      final updated = state.recordings.where((r) => r.id != recordingId).toList();
      state = state.copyWith(
        isLoading: false,
        recordings: updated,
      );

      loggerService.info('Recording deleted: $recordingId');
    } catch (e) {
      loggerService.error('Error deleting recording', e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> retryFailedUploads() async {
    try {
      state = state.copyWith(isLoading: true);

      await _repository.retryFailedUploads();

      await loadRecordings();

      state = state.copyWith(isLoading: false);
      loggerService.info('Retried failed uploads');
    } catch (e) {
      loggerService.error('Error retrying failed uploads', e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}

class RecordingState {
  final bool isLoading;
  final List<RecordingMetadata> recordings;
  final String? error;

  RecordingState({
    required this.isLoading,
    required this.recordings,
    this.error,
  });

  factory RecordingState.initial() {
    return RecordingState(
      isLoading: false,
      recordings: [],
    );
  }

  RecordingState copyWith({
    bool? isLoading,
    List<RecordingMetadata>? recordings,
    String? error,
  }) {
    return RecordingState(
      isLoading: isLoading ?? this.isLoading,
      recordings: recordings ?? this.recordings,
      error: error ?? this.error,
    );
  }
}
