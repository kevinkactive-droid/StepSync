import 'dart:async';
import 'dart:io';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/walk_session.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  StreamSubscription<Position>? _positionSubscription;
  final StreamController<WalkPoint> _pointController =
      StreamController.broadcast();
  Stream<WalkPoint> get pointStream => _pointController.stream;

  Future<bool> requestPermissions() async {
    // Check Location
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }
    if (permission == LocationPermission.deniedForever) return false;

    // Check Activity Recognition (Required for Pedometer/Steps)
    final activityStatus = await Permission.activityRecognition.request();
    if (activityStatus.isDenied || activityStatus.isPermanentlyDenied) {
      return false;
    }

    if (Platform.isAndroid) {
      final notif = await Permission.notification.request();
      if (notif.isDenied || notif.isPermanentlyDenied) {}
    }

    return true;
  }

  Future<Position?> getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );
    } catch (e) {
      return null;
    }
  }

  void startTracking() {
    _positionSubscription?.cancel();

    // Use proper settings for live tracking
    final appleSettings = AppleSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 5,
      pauseLocationUpdatesAutomatically: false,
      showBackgroundLocationIndicator: true,
    );

    final androidSettings = AndroidSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 5,
      intervalDuration: const Duration(seconds: 2),
      foregroundNotificationConfig: const ForegroundNotificationConfig(
        notificationText: "StepSync is tracking your activity",
        notificationTitle: "Activity in Progress",
        enableWakeLock: true,
      ),
    );

    final settings = Platform.isAndroid ? androidSettings : appleSettings;

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen((position) {
      // Always add the point if tracking is active
      _pointController.add(WalkPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
      ));
    });
  }

  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  double distanceBetween(WalkPoint a, WalkPoint b) {
    return Geolocator.distanceBetween(
      a.latitude,
      a.longitude,
      b.latitude,
      b.longitude,
    );
  }

  void dispose() {
    stopTracking();
    _pointController.close();
  }
}
