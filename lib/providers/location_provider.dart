import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/models/location_data.dart';
import 'package:employee_call_recorder/services/location_service.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return locationService;
});

final currentLocationProvider = FutureProvider<LocationData?>((ref) async {
  final service = ref.watch(locationServiceProvider);
  return service.getCurrentLocation();
});

final locationEnabledProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(locationServiceProvider);
  return service.isLocationServiceEnabled();
});

final locationNotifierProvider =
    StateNotifierProvider<LocationNotifier, LocationState>((ref) {
  return LocationNotifier(ref.watch(locationServiceProvider));
});

class LocationNotifier extends StateNotifier<LocationState> {
  final LocationService _service;

  LocationNotifier(this._service) : super(LocationState.initial());

  Future<void> getCurrentLocation() async {
    try {
      state = state.copyWith(isLoading: true);

      final location = await _service.getCurrentLocation();

      state = state.copyWith(
        isLoading: false,
        currentLocation: location,
      );

      if (location != null) {
        loggerService.info(
          'Current location: ${location.latitude}, ${location.longitude}',
        );
      } else {
        loggerService.warning('Location service disabled or permission denied');
      }
    } catch (e) {
      loggerService.error('Error getting current location', e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> requestLocationPermission() async {
    try {
      final granted = await _service.requestLocationPermission();

      if (granted) {
        await getCurrentLocation();
      } else {
        loggerService.warning('Location permission not granted');
      }
    } catch (e) {
      loggerService.error('Error requesting location permission', e);
    }
  }
}

class LocationState {
  final bool isLoading;
  final LocationData? currentLocation;
  final String? error;

  LocationState({
    required this.isLoading,
    this.currentLocation,
    this.error,
  });

  factory LocationState.initial() {
    return LocationState(
      isLoading: false,
    );
  }

  LocationState copyWith({
    bool? isLoading,
    LocationData? currentLocation,
    String? error,
  }) {
    return LocationState(
      isLoading: isLoading ?? this.isLoading,
      currentLocation: currentLocation ?? this.currentLocation,
      error: error ?? this.error,
    );
  }
}
