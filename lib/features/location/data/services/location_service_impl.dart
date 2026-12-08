import 'package:geolocator/geolocator.dart';
import 'package:food_user_app/core/testing/test_location.dart';
import 'package:food_user_app/features/location/domain/services/location_service.dart';

class LocationServiceImpl implements LocationService {
  @override
  Future<Position> getCurrentLocation() async {
    // TEST ONLY: "TEST GPS" switch → New Damietta.
    if (TestLocation.active) return TestLocation.position;
    final isEnabled = await isLocationServiceEnabled();
    if (!isEnabled) {
      throw Exception('Location services are disabled');
    }
    final permission = await requestLocationPermission();
    if (!permission) {
      throw Exception('Location permission denied');
    }
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  @override
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  @override
  Future<bool> requestLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }
}
