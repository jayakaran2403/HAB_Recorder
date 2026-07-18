import 'dart:async';
import 'package:employee_call_recorder/models/recording_metadata.dart';
import 'package:employee_call_recorder/models/employee.dart';
import 'package:employee_call_recorder/database/database_helper.dart';
import 'package:employee_call_recorder/services/native_bridge_service.dart';
import 'package:employee_call_recorder/services/location_service.dart';
import 'package:employee_call_recorder/services/upload_service.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

class RecordingRepository {
  final _db = DatabaseHelper();
  final _nativeBridge = nativeBridgeService;
  final _locationService = locationService;
  final _uploadService = uploadService;

  final _recordingController = StreamController<RecordingMetadata>.broadcast();

  RecordingRepository() {
    _initCallEventsListener();
  }

  void _initCallEventsListener() {
    _nativeBridge.callEventsStream.listen((event) {
      _handleCallEvent(event);
    });
  }

  Future<void> _handleCallEvent(Map<dynamic, dynamic> event) async {
    final type = event['type'] as String?;

    loggerService.info('Handling call event: $type');

    if (type == 'call_started') {
      await _handleCallStarted(event);
    } else if (type == 'call_ended') {
      await _handleCallEnded(event);
    } else if (type == 'fallback_activated') {
      await _handleFallbackActivated(event);
    }
  }

  Future<void> _handleCallStarted(Map<dynamic, dynamic> event) async {
    try {
      final recordingId = event['recordingId'] as String?;
      final phoneNumber = event['phoneNumber'] as String?;
      final timestamp = event['timestamp'] as int?;

      if (recordingId == null || phoneNumber == null || timestamp == null) {
        loggerService.warning('Invalid call_started event data');
        return;
      }

      // Get location
      final location = await _locationService.getCurrentLocation();

      // Create recording metadata
      final recording = RecordingMetadata(
        id: recordingId,
        employeeId: 'unknown', // Will be set from SharedPreferences
        employeeName: 'unknown',
        phoneNumber: phoneNumber,
        startTime: DateTime.fromMillisecondsSinceEpoch(timestamp),
        latitude: location?.latitude,
        longitude: location?.longitude,
        address: location?.address,
        status: RecordingStatus.inProgress,
      );

      // Save to database
      await _db.insertRecording(recording);
      _recordingController.add(recording);

      loggerService.info('Call started recorded: $recordingId');
    } catch (e) {
      loggerService.error('Error handling call_started', e);
    }
  }

  Future<void> _handleFallbackActivated(Map<dynamic, dynamic> event) async {
    try {
      final recordingId = event['recordingId'] as String?;
      if (recordingId == null) return;

      var recording = await _db.getRecording(recordingId);
      if (recording != null) {
        recording = recording.copyWith(
          recordingType: RecordingType.FALLBACK,
          isFallbackUsed: true,
        );
        await _db.updateRecording(recording);
        _recordingController.add(recording);
      }

      loggerService.warning('Fallback recording activated: $recordingId');
    } catch (e) {
      loggerService.error('Error handling fallback_activated', e);
    }
  }

  Future<void> _handleCallEnded(Map<dynamic, dynamic> event) async {
    try {
      final recordingId = event['recordingId'] as String?;
      final filePath = event['filePath'] as String?;
      final endTime = event['endTime'] as int?;
      final duration = event['duration'] as int?;
      final recordingTypeStr = event['recordingType'] as String?;
      final recordingQualityStr = event['recordingQuality'] as String?;

      if (recordingId == null) {
        loggerService.warning('Invalid call_ended event data');
        return;
      }

      // Get existing recording
      var recording = await _db.getRecording(recordingId);

      if (recording != null) {
        // Update with end time and location info
        recording = recording.copyWith(
          filePath: filePath,
          endTime: endTime != null ? DateTime.fromMillisecondsSinceEpoch(endTime) : null,
          duration: duration != null ? Duration(milliseconds: duration) : null,
          status: RecordingStatus.completed,
          latitude: event['latitude'] as double? ?? recording.latitude,
          longitude: event['longitude'] as double? ?? recording.longitude,
          address: event['address'] as String? ?? recording.address,
          recordingType: recordingTypeStr != null
              ? RecordingType.values.byName(recordingTypeStr)
              : recording.recordingType,
          recordingQuality: recordingQualityStr != null
              ? RecordingQuality.values.byName(recordingQualityStr)
              : recording.recordingQuality,
          isFallbackUsed: recordingTypeStr == RecordingType.FALLBACK.name
              ? true
              : recording.isFallbackUsed,
        );

        await _db.updateRecording(recording);
        _recordingController.add(recording);

        // Attempt upload
        unawaited(_uploadService.uploadRecording(recording));

        loggerService.info('Call ended recorded: $recordingId');
      } else {
        loggerService.warning('Recording not found: $recordingId');
      }
    } catch (e) {
      loggerService.error('Error handling call_ended', e);
    }
  }

  // Public API
  Stream<RecordingMetadata> get recordingUpdates => _recordingController.stream;

  Future<List<RecordingMetadata>> getAllRecordings() async {
    return _db.getAllRecordings();
  }

  Future<List<RecordingMetadata>> getRecordingsByEmployee(String employeeId) async {
    return _db.getRecordingsByEmployee(employeeId);
  }

  Future<RecordingMetadata?> getRecording(String id) async {
    return _db.getRecording(id);
  }

  Future<void> deleteRecording(String id) async {
    await _db.deleteRecording(id);
  }

  Future<int> getRecordingCount({String? employeeId}) async {
    return _db.getRecordingCount(employeeId: employeeId);
  }

  Future<List<RecordingMetadata>> getFailedUploads() async {
    return _db.getRecordingsByStatus(RecordingStatus.failed);
  }

  Future<void> retryFailedUploads() async {
    await _uploadService.retryFailedUploads();
  }

  void dispose() {
    _recordingController.close();
  }
}
