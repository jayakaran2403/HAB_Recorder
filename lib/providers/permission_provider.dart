import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:employee_call_recorder/services/permission_service.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

final permissionProvider = StateNotifierProvider<PermissionNotifier, PermissionState>((ref) {
  return PermissionNotifier();
});

class PermissionNotifier extends StateNotifier<PermissionState> {
  final _permissionService = permissionService;

  PermissionNotifier() : super(PermissionState.initial());

  Future<void> checkAllPermissions() async {
    try {
      state = state.copyWith(isLoading: true);

      final hasAll = await _permissionService.checkAllPermissions();
      final missing = await _permissionService.getMissingPermissions();

      state = state.copyWith(
        isLoading: false,
        allPermissionsGranted: hasAll,
        missingPermissions: missing,
      );

      loggerService.info('Permission check complete: hasAll=$hasAll');
    } catch (e) {
      loggerService.error('Error checking permissions', e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> requestRecordAudio() async {
    try {
      final status = await _permissionService.requestRecordAudio();
      await _updatePermissionStatus('RECORD_AUDIO', status);
    } catch (e) {
      loggerService.error('Error requesting RECORD_AUDIO', e);
    }
  }

  Future<void> requestPhoneState() async {
    try {
      final status = await _permissionService.requestPhoneState();
      await _updatePermissionStatus('READ_PHONE_STATE', status);
    } catch (e) {
      loggerService.error('Error requesting READ_PHONE_STATE', e);
    }
  }

  Future<void> requestLocation() async {
    try {
      final status = await _permissionService.requestLocation();
      await _updatePermissionStatus('LOCATION', status);
    } catch (e) {
      loggerService.error('Error requesting LOCATION', e);
    }
  }

  Future<void> requestStorage() async {
    try {
      final status = await _permissionService.requestStorage();
      await _updatePermissionStatus('STORAGE', status);
    } catch (e) {
      loggerService.error('Error requesting STORAGE', e);
    }
  }

  Future<void> requestNotification() async {
    try {
      final status = await _permissionService.requestNotification();
      await _updatePermissionStatus('NOTIFICATION', status);
    } catch (e) {
      loggerService.error('Error requesting NOTIFICATION', e);
    }
  }

  Future<void> _updatePermissionStatus(String name, PermissionStatus status) async {
    final allStatus = state.permissionStatus.toList();

    if (!allStatus.any((p) => p.name == name)) {
      allStatus.add(PermissionItem(
        name: name,
        status: status,
        isGranted: status.isGranted,
      ));
    } else {
      final index = allStatus.indexWhere((p) => p.name == name);
      allStatus[index] = PermissionItem(
        name: name,
        status: status,
        isGranted: status.isGranted,
      );
    }

    final hasAll = allStatus.every((p) => p.isGranted);
    final missing = allStatus.where((p) => !p.isGranted).map((p) => p.name).toList();

    state = state.copyWith(
      permissionStatus: allStatus,
      allPermissionsGranted: hasAll,
      missingPermissions: missing,
    );

    loggerService.info('Permission updated: $name = ${status.name}');
  }

  Future<void> openAppSettings() async {
    try {
      await _permissionService.openAppSettings();
    } catch (e) {
      loggerService.error('Error opening app settings', e);
    }
  }
}

class PermissionState {
  final bool isLoading;
  final bool allPermissionsGranted;
  final List<PermissionItem> permissionStatus;
  final List<String> missingPermissions;
  final String? error;

  PermissionState({
    required this.isLoading,
    required this.allPermissionsGranted,
    required this.permissionStatus,
    required this.missingPermissions,
    this.error,
  });

  factory PermissionState.initial() {
    return PermissionState(
      isLoading: false,
      allPermissionsGranted: false,
      permissionStatus: [],
      missingPermissions: [],
    );
  }

  PermissionState copyWith({
    bool? isLoading,
    bool? allPermissionsGranted,
    List<PermissionItem>? permissionStatus,
    List<String>? missingPermissions,
    String? error,
  }) {
    return PermissionState(
      isLoading: isLoading ?? this.isLoading,
      allPermissionsGranted: allPermissionsGranted ?? this.allPermissionsGranted,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      missingPermissions: missingPermissions ?? this.missingPermissions,
      error: error ?? this.error,
    );
  }
}

class PermissionItem {
  final String name;
  final PermissionStatus status;
  final bool isGranted;

  PermissionItem({
    required this.name,
    required this.status,
    required this.isGranted,
  });
}
