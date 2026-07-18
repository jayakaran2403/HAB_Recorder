import 'package:permission_handler/permission_handler.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

class PermissionService {
  static final PermissionService _instance = PermissionService._internal();

  factory PermissionService() {
    return _instance;
  }

  PermissionService._internal();

  Future<PermissionStatus> requestRecordAudio() async {
    try {
      final status = await Permission.microphone.request();
      loggerService.info('RECORD_AUDIO permission: $status');
      return status;
    } catch (e) {
      loggerService.error('Error requesting RECORD_AUDIO', e);
      return PermissionStatus.denied;
    }
  }

  Future<PermissionStatus> requestPhoneState() async {
    try {
      final status = await Permission.phone.request();
      loggerService.info('READ_PHONE_STATE permission: $status');
      return status;
    } catch (e) {
      loggerService.error('Error requesting READ_PHONE_STATE', e);
      return PermissionStatus.denied;
    }
  }

  Future<PermissionStatus> requestLocation() async {
    try {
      final status = await Permission.location.request();
      loggerService.info('LOCATION permission: $status');
      return status;
    } catch (e) {
      loggerService.error('Error requesting LOCATION', e);
      return PermissionStatus.denied;
    }
  }

  Future<PermissionStatus> requestStorage() async {
    try {
      final status = await Permission.storage.request();
      loggerService.info('STORAGE permission: $status');
      return status;
    } catch (e) {
      loggerService.error('Error requesting STORAGE', e);
      return PermissionStatus.denied;
    }
  }

  Future<PermissionStatus> requestNotification() async {
    try {
      final status = await Permission.notification.request();
      loggerService.info('NOTIFICATION permission: $status');
      return status;
    } catch (e) {
      loggerService.error('Error requesting NOTIFICATION', e);
      return PermissionStatus.denied;
    }
  }

  Future<bool> checkAllPermissions() async {
    final recordAudio = await Permission.microphone.status;
    final phone = await Permission.phone.status;
    final location = await Permission.location.status;
    final storage = await Permission.storage.status;
    final notification = await Permission.notification.status;

    return recordAudio.isGranted &&
        phone.isGranted &&
        location.isGranted &&
        storage.isGranted &&
        notification.isGranted;
  }

  Future<List<String>> getMissingPermissions() async {
    final missing = <String>[];

    if (!(await Permission.microphone.status).isGranted) missing.add('Microphone');
    if (!(await Permission.phone.status).isGranted) missing.add('Phone State');
    if (!(await Permission.location.status).isGranted) missing.add('Location');
    if (!(await Permission.storage.status).isGranted) missing.add('Storage');
    if (!(await Permission.notification.status).isGranted) missing.add('Notifications');

    return missing;
  }

  Future<void> openAppSettings() async {
    openAppSettings();
  }
}

final permissionService = PermissionService();
