import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';

class PermissionsService {
  static const MethodChannel _permissionsChannel =
      MethodChannel('com.simhasthanashik.guide/permissions');

  /// Check and request location permission for SOS and map services.
  static Future<bool> requestLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint('[PermissionsService] Location services are disabled.');
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        debugPrint('[PermissionsService] Location permissions are denied');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint(
          '[PermissionsService] Location permissions are permanently denied.');
      return false;
    }

    return true;
  }

  /// Check if notification permission is granted (Android 13+ / API 33+).
  /// Returns true on older Android versions or Web/iOS fallbacks.
  static Future<bool> checkNotificationPermission() async {
    if (kIsWeb) return true;
    try {
      final bool? isGranted = await _permissionsChannel
          .invokeMethod<bool>('checkNotificationPermission');
      return isGranted ?? true;
    } catch (e) {
      debugPrint('[PermissionsService] Notification permission check error: $e');
      return true;
    }
  }

  /// Request notification permission contextually (Android 13+ / API 33+).
  /// Safe to call on all platforms.
  static Future<void> requestNotificationPermission() async {
    if (kIsWeb) return;
    try {
      await _permissionsChannel.invokeMethod('requestNotificationPermission');
    } catch (e) {
      debugPrint(
          '[PermissionsService] Notification permission request error: $e');
    }
  }
}
