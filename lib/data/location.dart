import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../domain/models.dart';
import 'repository.dart';

class LocationFix {
  const LocationFix(this.position, this.accuracyM, {this.simulated = false});
  final GeoPoint position;
  final double accuracyM;
  final bool simulated;

  /// Ab 30 m Abweichung landet der Baum leicht an der falschen Stelle.
  bool get isWeak => accuracyM > 30;
}

abstract interface class LocationService {
  /// Wirft [AppException] mit einer Erklärung, wenn kein Standort verfügbar ist.
  Future<LocationFix> locate();
}

class DeviceLocationService implements LocationService {
  const DeviceLocationService();

  @override
  Future<LocationFix> locate() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const PermissionDeniedException(null);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationFix(GeoPoint(p.latitude, p.longitude), p.accuracy);
    } on PermissionDeniedException {
      throw const AppException(
        'Der Standortzugriff ist nicht erlaubt. Schalte ihn in den Einstellungen deines Browsers oder Geräts frei.',
      );
    } on TimeoutException {
      throw const AppException(
        'Kein GPS-Signal innerhalb von 15 Sekunden. Geh ins Freie und versuche es erneut.',
      );
    } on Exception {
      throw const AppException('Der Standort konnte nicht bestimmt werden.');
    }
  }
}
