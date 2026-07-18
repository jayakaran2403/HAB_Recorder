import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:employee_call_recorder/models/location_data.dart';
import 'package:employee_call_recorder/services/logger_service.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();

  factory LocationService() {
    return _instance;
  }

  LocationService._internal();

  Future<bool> requestLocationPermission() async {
    try {
      final permission = await Geolocator.requestPermission();
      loggerService.info('Location permission: $permission');
      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e) {
      loggerService.error('Error requesting location permission', e);
      return false;
    }
  }

  Future<bool> isLocationServiceEnabled() async {
    return Geolocator.isLocationServiceEnabled();
  }

  Future<LocationData?> getCurrentLocation() async {
    try {
      if (!await isLocationServiceEnabled()) {
        loggerService.warning('Location service is disabled');
        return null;
      }

      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        loggerService.warning('Location permission not granted');
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      );

      final address = await getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      loggerService.warning('Error getting location', e);
      return null;
    }
  }

  Future<String?> getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);

      if (placemarks.isNotEmpty) {
        final place = placemarks[0];
        final parts = <String>[];

        if (place.street != null && place.street!.isNotEmpty) parts.add(place.street!);
        if (place.locality != null && place.locality!.isNotEmpty) parts.add(place.locality!);
        if (place.administrativeArea != null &&
            place.administrativeArea!.isNotEmpty) {
          parts.add(place.administrativeArea!);
        }
        if (place.country != null && place.country!.isNotEmpty) parts.add(place.country!);

        return parts.isNotEmpty ? parts.join(', ') : null;
      }

      return null;
    } catch (e) {
      loggerService.warning('Error getting address', e);
      return null;
    }
  }

  Future<List<LocationData>> getLocationHistory() async {
    // This would fetch from database if implemented
    return [];
  }

  Future<void> startBackgroundLocationTracking() async {
    try {
      await Geolocator.requestPermission();
      loggerService.info('Background location tracking started');
    } catch (e) {
      loggerService.error('Error starting background location tracking', e);
    }
  }
}

final locationService = LocationService();
