import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/services/upload_service.dart';
import 'package:employee_call_recorder/models/recording_metadata.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

final uploadServiceProvider = Provider<UploadService>((ref) {
  return uploadService;
});

final uploadNotifierProvider =
    StateNotifierProvider<UploadNotifier, UploadState>((ref) {
  return UploadNotifier(ref.watch(uploadServiceProvider));
});

class UploadNotifier extends StateNotifier<UploadState> {
  final UploadService _service;

  UploadNotifier(this._service) : super(UploadState.initial());

  Future<bool> uploadRecording(RecordingMetadata recording) async {
    try {
      state = state.copyWith(
        isLoading: true,
        uploadingRecordingId: recording.id,
      );

      final success = await _service.uploadRecording(recording);

      state = state.copyWith(
        isLoading: false,
        uploadingRecordingId: null,
        lastUploadSuccess: success,
      );

      if (success) {
        loggerService.info('Recording uploaded: ${recording.id}');
      } else {
        loggerService.warning('Recording upload failed: ${recording.id}');
      }

      return success;
    } catch (e) {
      loggerService.error('Error uploading recording', e);
      state = state.copyWith(
        isLoading: false,
        uploadingRecordingId: null,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<void> retryFailedUploads() async {
    try {
      state = state.copyWith(isLoading: true);

      await _service.retryFailedUploads();

      state = state.copyWith(isLoading: false);
      loggerService.info('Retried failed uploads');
    } catch (e) {
      loggerService.error('Error retrying uploads', e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> retryInProgressUploads() async {
    try {
      state = state.copyWith(isLoading: true);

      await _service.retryInProgressUploads();

      state = state.copyWith(isLoading: false);
      loggerService.info('Retried in-progress uploads');
    } catch (e) {
      loggerService.error('Error retrying in-progress uploads', e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}

class UploadState {
  final bool isLoading;
  final String? uploadingRecordingId;
  final bool lastUploadSuccess;
  final String? error;

  UploadState({
    required this.isLoading,
    this.uploadingRecordingId,
    required this.lastUploadSuccess,
    this.error,
  });

  factory UploadState.initial() {
    return UploadState(
      isLoading: false,
      lastUploadSuccess: false,
    );
  }

  UploadState copyWith({
    bool? isLoading,
    String? uploadingRecordingId,
    bool? lastUploadSuccess,
    String? error,
  }) {
    return UploadState(
      isLoading: isLoading ?? this.isLoading,
      uploadingRecordingId: uploadingRecordingId ?? this.uploadingRecordingId,
      lastUploadSuccess: lastUploadSuccess ?? this.lastUploadSuccess,
      error: error ?? this.error,
    );
  }
}
