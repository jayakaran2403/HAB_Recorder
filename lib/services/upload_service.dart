import 'package:dio/dio.dart';
import 'package:employee_call_recorder/models/recording_metadata.dart';
import 'package:employee_call_recorder/database/database_helper.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

class UploadService {
  static final UploadService _instance = UploadService._internal();

  late Dio _dio;
  final _db = DatabaseHelper();
  final String _baseUrl = 'https://api.example.com'; // Replace with actual API

  factory UploadService() {
    return _instance;
  }

  UploadService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: Duration(seconds: 30),
        receiveTimeout: Duration(seconds: 30),
        sendTimeout: Duration(seconds: 120),
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) {
          loggerService.error('Dio error: ${error.message}', error);
          return handler.next(error);
        },
      ),
    );
  }

  Future<bool> uploadRecording(RecordingMetadata recording) async {
    if (recording.filePath == null) {
      loggerService.warning('No file path for recording ${recording.id}');
      return false;
    }

    try {
      // Update status to uploading
      await _db.updateRecording(recording.copyWith(
        status: RecordingStatus.uploading,
      ));

      const maxRetries = 5;
      var delaySeconds = 5;

      for (var attempt = 0; attempt < maxRetries; attempt++) {
        try {
          final formData = FormData.fromMap({
            'metadata': recording.toMap(),
            'audio': await MultipartFile.fromFile(
              recording.filePath!,
              filename: '${recording.id}.mp3',
            ),
          });

          final response = await _dio.post(
            '/api/recordings/upload',
            data: formData,
            onSendProgress: (int sent, int total) {
              final progress = (sent / total * 100).toStringAsFixed(0);
              loggerService.info('Upload progress: $progress%');
            },
          );

          if (response.statusCode == 200) {
            // Update status to uploaded
            await _db.updateRecording(recording.copyWith(
              status: RecordingStatus.uploaded,
              uploadedAt: DateTime.now(),
              uploadUrl: response.data['url'] as String?,
            ));

            loggerService.info('Recording uploaded successfully: ${recording.id}');
            return true;
          }
        } catch (e) {
          if (attempt < maxRetries - 1) {
            loggerService.warning(
              'Upload attempt ${attempt + 1} failed, retrying in ${delaySeconds}s',
            );
            await Future.delayed(Duration(seconds: delaySeconds));
            delaySeconds = (delaySeconds * 2 > 300) ? 300 : delaySeconds * 2;
          } else {
            throw e;
          }
        }
      }

      return false;
    } catch (e) {
      loggerService.error('Upload failed for ${recording.id}', e);

      // Mark as failed
      await _db.updateRecording(recording.copyWith(
        status: RecordingStatus.failed,
        errorMessage: e.toString(),
      ));

      return false;
    }
  }

  Future<void> retryFailedUploads() async {
    try {
      final failedRecordings = await _db.getRecordingsByStatus(RecordingStatus.failed);

      for (final recording in failedRecordings) {
        await uploadRecording(recording);
      }

      loggerService.info('Retried ${failedRecordings.length} failed uploads');
    } catch (e) {
      loggerService.error('Error retrying failed uploads', e);
    }
  }

  Future<void> retryInProgressUploads() async {
    try {
      final inProgressRecordings =
          await _db.getRecordingsByStatus(RecordingStatus.uploading);

      for (final recording in inProgressRecordings) {
        await uploadRecording(recording);
      }

      loggerService.info('Retried ${inProgressRecordings.length} in-progress uploads');
    } catch (e) {
      loggerService.error('Error retrying in-progress uploads', e);
    }
  }

  void dispose() {
    _dio.close();
  }
}

final uploadService = UploadService();
