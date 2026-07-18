import 'dart:async';
import 'package:flutter/services.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

class NativeBridgeService {
  static const String _serviceChannel = 'com.hab.callrecorder/service';
  static const String _recordingChannel = 'com.hab.callrecorder/recording';
  static const String _callEventsChannel = 'com.hab.callrecorder/call_events';

  static final NativeBridgeService _instance = NativeBridgeService._internal();

  late final MethodChannel _serviceMethodChannel;
  late final MethodChannel _recordingMethodChannel;
  late final EventChannel _callEventsEventChannel;

  final _callEventsController = StreamController<Map<dynamic, dynamic>>.broadcast();

  factory NativeBridgeService() {
    return _instance;
  }

  NativeBridgeService._internal() {
    _serviceMethodChannel = MethodChannel(_serviceChannel);
    _recordingMethodChannel = MethodChannel(_recordingChannel);
    _callEventsEventChannel = EventChannel(_callEventsChannel);

    _initCallEventsStream();
  }

  void _initCallEventsStream() {
    _callEventsEventChannel.receiveBroadcastStream().listen(
      (event) {
        loggerService.info('Call event received: $event');
        _callEventsController.add(event as Map<dynamic, dynamic>);
      },
      onError: (error) {
        loggerService.error('Error in call events stream', error);
      },
    );
  }

  Stream<Map<dynamic, dynamic>> get callEventsStream => _callEventsController.stream;

  Future<bool> startService({
    required String folderPath,
    required String employeeId,
    required String employeeName,
  }) async {
    try {
      final result = await _serviceMethodChannel.invokeMethod<bool>(
        'startService',
        {
          'folderPath': folderPath,
          'employeeId': employeeId,
          'employeeName': employeeName,
        },
      );
      loggerService.info('Service started: $result');
      return result ?? false;
    } catch (e) {
      loggerService.error('Error starting service', e);
      return false;
    }
  }

  Future<bool> stopService() async {
    try {
      final result = await _serviceMethodChannel.invokeMethod<bool>('stopService');
      loggerService.info('Service stopped: $result');
      return result ?? false;
    } catch (e) {
      loggerService.error('Error stopping service', e);
      return false;
    }
  }

  Future<bool> isServiceRunning() async {
    try {
      final result = await _serviceMethodChannel.invokeMethod<bool>('isServiceRunning');
      return result ?? false;
    } catch (e) {
      loggerService.error('Error checking service status', e);
      return false;
    }
  }

  Future<Map<dynamic, dynamic>> getServiceStatus() async {
    try {
      final result = await _serviceMethodChannel.invokeMethod<Map>(
        'getServiceStatus',
      );
      return result ?? {};
    } catch (e) {
      loggerService.error('Error getting service status', e);
      return {};
    }
  }

  Future<Map<dynamic, dynamic>> getRecordingState() async {
    try {
      final result = await _recordingMethodChannel.invokeMethod<Map>(
        'getRecordingState',
      );
      return result ?? {};
    } catch (e) {
      loggerService.error('Error getting recording state', e);
      return {};
    }
  }

  Future<bool> testMicrophone() async {
    try {
      final result = await _recordingMethodChannel.invokeMethod<bool>(
        'testMicrophone',
      );
      loggerService.info('Microphone test result: $result');
      return result ?? false;
    } catch (e) {
      loggerService.error('Error testing microphone', e);
      return false;
    }
  }

  void dispose() {
    _callEventsController.close();
  }
}

final nativeBridgeService = NativeBridgeService();
