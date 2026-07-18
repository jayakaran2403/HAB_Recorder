import 'package:intl/intl.dart';

class RecordingMetadata {
  final String id;
  final String employeeId;
  final String employeeName;
  final String phoneNumber;
  final String? filePath;
  final DateTime startTime;
  final DateTime? endTime;
  final Duration? duration;
  final double? latitude;
  final double? longitude;
  final String? address;
  final RecordingStatus status;
  final String? uploadUrl;
  final DateTime? uploadedAt;
  final String? errorMessage;

  // NEW FIELDS
  final RecordingType recordingType;     // PRIMARY, FALLBACK, or DUAL
  final RecordingQuality? recordingQuality; // GOOD, POOR, SILENT
  final bool isFallbackUsed;             // Was fallback activated?

  RecordingMetadata({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.phoneNumber,
    this.filePath,
    required this.startTime,
    this.endTime,
    this.duration,
    this.latitude,
    this.longitude,
    this.address,
    this.status = RecordingStatus.inProgress,
    this.uploadUrl,
    this.uploadedAt,
    this.errorMessage,
    this.recordingType = RecordingType.PRIMARY,
    this.recordingQuality,
    this.isFallbackUsed = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'phoneNumber': phoneNumber,
      'filePath': filePath,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'duration': duration?.inSeconds,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'status': status.name,
      'uploadUrl': uploadUrl,
      'uploadedAt': uploadedAt?.toIso8601String(),
      'errorMessage': errorMessage,
      'recordingType': recordingType.name,
      'recordingQuality': recordingQuality?.name,
      'isFallbackUsed': isFallbackUsed,
    };
  }

  factory RecordingMetadata.fromMap(Map<String, dynamic> map) {
    return RecordingMetadata(
      id: map['id'] as String,
      employeeId: map['employeeId'] as String,
      employeeName: map['employeeName'] as String,
      phoneNumber: map['phoneNumber'] as String,
      filePath: map['filePath'] as String?,
      startTime: DateTime.parse(map['startTime'] as String),
      endTime: map['endTime'] != null ? DateTime.parse(map['endTime'] as String) : null,
      duration: map['duration'] != null ? Duration(seconds: map['duration'] as int) : null,
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
      address: map['address'] as String?,
      status: RecordingStatus.values.byName(map['status'] as String? ?? 'inProgress'),
      uploadUrl: map['uploadUrl'] as String?,
      uploadedAt: map['uploadedAt'] != null ? DateTime.parse(map['uploadedAt'] as String) : null,
      errorMessage: map['errorMessage'] as String?,
      recordingType: RecordingType.values.byName(
        map['recordingType'] as String? ?? 'PRIMARY',
      ),
      recordingQuality: map['recordingQuality'] != null
          ? RecordingQuality.values.byName(map['recordingQuality'] as String)
          : null,
      isFallbackUsed: map['isFallbackUsed'] as bool? ?? false,
    );
  }

  RecordingMetadata copyWith({
    String? id,
    String? employeeId,
    String? employeeName,
    String? phoneNumber,
    String? filePath,
    DateTime? startTime,
    DateTime? endTime,
    Duration? duration,
    double? latitude,
    double? longitude,
    String? address,
    RecordingStatus? status,
    String? uploadUrl,
    DateTime? uploadedAt,
    String? errorMessage,
    RecordingType? recordingType,
    RecordingQuality? recordingQuality,
    bool? isFallbackUsed,
  }) {
    return RecordingMetadata(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      filePath: filePath ?? this.filePath,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      duration: duration ?? this.duration,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      status: status ?? this.status,
      uploadUrl: uploadUrl ?? this.uploadUrl,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      errorMessage: errorMessage ?? this.errorMessage,
      recordingType: recordingType ?? this.recordingType,
      recordingQuality: recordingQuality ?? this.recordingQuality,
      isFallbackUsed: isFallbackUsed ?? this.isFallbackUsed,
    );
  }

  String get formattedDuration {
    if (duration == null) return '--:--';
    final minutes = duration!.inMinutes;
    final seconds = duration!.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedStartTime {
    return DateFormat('MMM dd, yyyy HH:mm').format(startTime);
  }

  String get formattedEndTime {
    if (endTime == null) return '--:--';
    return DateFormat('HH:mm').format(endTime!);
  }

  String get recordingTypeLabel {
    switch (recordingType) {
      case RecordingType.PRIMARY:
        return 'App Recording';
      case RecordingType.FALLBACK:
        return 'System Recording';
      case RecordingType.DUAL:
        return 'Dual Recording';
    }
  }

  String get qualityLabel {
    if (recordingQuality == null) return 'Unknown';
    switch (recordingQuality!) {
      case RecordingQuality.GOOD:
        return 'Good Quality \u2705';
      case RecordingQuality.POOR:
        return 'Poor Quality \u26a0\ufe0f';
      case RecordingQuality.SILENT:
        return 'Silent \u274c';
    }
  }

  get isComplete => status == RecordingStatus.completed;
  get isUploaded => status == RecordingStatus.uploaded;
  get isFailed => status == RecordingStatus.failed;
}

enum RecordingStatus {
  inProgress,
  completed,
  uploading,
  uploaded,
  failed,
}

enum RecordingType {
  PRIMARY,   // App's manual recording
  FALLBACK,  // Android built-in recording
  DUAL,      // Both active
}

enum RecordingQuality {
  GOOD,      // Good audio captured
  POOR,      // Minimal audio
  SILENT,    // No audio (silence)
}
