import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pedometer/pedometer.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/walk_session.dart';
import '../models/walk_reminder.dart';
import '../services/location_service.dart';
import '../services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

enum WalkStatus { idle, active, paused }

class WalkProvider extends ChangeNotifier {
  final LocationService _locationService = LocationService();
  final DatabaseService _dbService = DatabaseService();

  String? _activeUserId;
  WalkStatus _status = WalkStatus.idle;
  WalkSession? _currentSession;
  WalkSession? _lastFinishedSession;
  UserProfile? _userProfile;
  List<WalkSession> _history = [];
  List<WalkReminder> _reminders = [];
  double? _goalKm;
  bool _goalReachedForSession = false;

  double _currentDistanceMeters = 0;
  int _currentSteps = 0;
  int _lastHardwareSteps = -1;
  int _totalDurationSeconds = 0;
  Timer? _durationTimer;

  double _currentPaceMinPerKm = 0;
  WalkPoint? _lastPoint;
  DateTime? _lastPaceUpdate;
  double _distanceSinceLastPace = 0;

  StreamSubscription<StepCount>? _stepSubscription;
  StreamSubscription<PedestrianStatus>? _pedestrianSubscription;
  int _initialStepCount = -1;
  String _pedestrianStatus = 'stopped';
  StreamSubscription<WalkPoint>? _locationSubscription;

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  Timer? _lockNotificationTimer;
  final int _lockNotificationId = 23450;

  // Getters
  WalkStatus get status => _status;
  WalkSession? get currentSession => _currentSession;
  WalkSession? get lastFinishedSession => _lastFinishedSession;
  UserProfile? get userProfile => _userProfile;
  List<WalkSession> get history => _history;
  List<WalkReminder> get reminders => _reminders;
  double? get goalKm => _goalKm;
  double get currentDistanceKm => _currentDistanceMeters / 1000;
  int get currentSteps => _currentSteps;
  int get totalDurationSeconds => _totalDurationSeconds;
  double get currentPaceMinPerKm => _currentPaceMinPerKm;
  String get pedestrianStatus => _pedestrianStatus;

  String get formattedDuration {
    final h = _totalDurationSeconds ~/ 3600;
    final m = (_totalDurationSeconds % 3600) ~/ 60;
    final s = _totalDurationSeconds % 60;
    if (h > 0)
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get formattedPace {
    if (_currentPaceMinPerKm <= 0 ||
        _currentPaceMinPerKm.isInfinite ||
        _currentPaceMinPerKm > 30) {
      return '--:--';
    }
    final mins = _currentPaceMinPerKm.floor();
    final secs =
        ((_currentPaceMinPerKm - mins) * 60).round().toString().padLeft(2, '0');
    return '$mins:$secs /km';
  }

  String get formattedDistance {
    if (_currentDistanceMeters < 1000) {
      return '${_currentDistanceMeters.toStringAsFixed(0)} m';
    }
    return '${(_currentDistanceMeters / 1000).toStringAsFixed(2)} km';
  }

  Future<void> init() async {
    await _initNotifications();
    await loadHistory();
    await loadReminders();
  }

  Future<void> _initNotifications() async {
    if (!Platform.isAndroid) return;
    const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'));
    await _notifications.initialize(initSettings);

    const channel = AndroidNotificationChannel(
      'stepsync_tracking',
      'StepSync Tracking',
      description: 'Shows tracking stats while walking',
      importance: Importance.low,
    );

    const goalChannel = AndroidNotificationChannel(
      'stepsync_goal',
      'StepSync Goal',
      description: 'Goal reached notifications',
      importance: Importance.high,
    );

    final androidImpl = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.createNotificationChannel(channel);
    await androidImpl?.createNotificationChannel(goalChannel);
  }


  AndroidNotificationDetails _trackingNotificationDetails() {
    return const AndroidNotificationDetails(
      'stepsync_tracking',
      'StepSync Tracking',
      channelDescription: 'Shows tracking stats while walking',
      importance: Importance.low,
      priority: Priority.low,
      visibility: NotificationVisibility.public,
      ongoing: true,
      onlyAlertOnce: true,
      showWhen: false,
      category: AndroidNotificationCategory.service,
    );
  }

  AndroidNotificationDetails _goalNotificationDetails() {
    return const AndroidNotificationDetails(
      'stepsync_goal',
      'StepSync Goal',
      channelDescription: 'Goal reached notifications',
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.public,
      onlyAlertOnce: true,
      autoCancel: true,
    );
  }

  Future<void> _notifyGoalReached(double goalKm) async {
    if (!Platform.isAndroid) return;
    await _notifications.show(
      _lockNotificationId + 1,
      'Goal reached!',
      'You reached ${goalKm.toStringAsFixed(2)} km',
      NotificationDetails(android: _goalNotificationDetails()),
    );
  }

  Future<void> _updateLockscreenNotification() async {
    if (!Platform.isAndroid) return;
    if (_status == WalkStatus.idle) return;

    final distanceKm = (_currentDistanceMeters / 1000);
    final title =
        _status == WalkStatus.active ? 'StepSync Tracking' : 'StepSync Paused';
    final body =
        'Steps: $_currentSteps  •  Dist: ${distanceKm.toStringAsFixed(2)} km  •  Time: $formattedDuration';

    await _notifications.show(
      _lockNotificationId,
      title,
      body,
      NotificationDetails(android: _trackingNotificationDetails()),
    );
  }

  void _startLockscreenNotification() {
    if (!Platform.isAndroid) return;
    _lockNotificationTimer?.cancel();
    _lockNotificationTimer =
        Timer.periodic(const Duration(seconds: 1), (_) async {
      await _updateLockscreenNotification();
    });
    unawaited(_updateLockscreenNotification());
  }

  Future<void> _stopLockscreenNotification() async {
    if (!Platform.isAndroid) return;
    _lockNotificationTimer?.cancel();
    _lockNotificationTimer = null;
    await _notifications.cancel(_lockNotificationId);
  }

  String _profileKey(String rawUserId, String field) {
    final safe = Uri.encodeComponent(rawUserId);
    return 'profile_${safe}_$field';
  }

  Future<void> setActiveUser(String? userId) async {
    _activeUserId = userId;
    await loadUserProfileForActiveUser();
    await _loadGoalForActiveUser();
  }

  Future<void> _loadGoalForActiveUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = _activeUserId;
    if (userId == null) {
      _goalKm = null;
      notifyListeners();
      return;
    }
    _goalKm = prefs.getDouble(_profileKey(userId, 'goalKm'));
    notifyListeners();
  }

  Future<void> setGoalKm(double? goalKm) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = _activeUserId ?? 'default';
    if (goalKm == null || goalKm <= 0) {
      await prefs.remove(_profileKey(userId, 'goalKm'));
      _goalKm = null;
    } else {
      await prefs.setDouble(_profileKey(userId, 'goalKm'), goalKm);
      _goalKm = goalKm;
    }
    notifyListeners();
  }

  Future<void> loadUserProfileForActiveUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = _activeUserId;
    if (userId == null) {
      _userProfile = null;
      notifyListeners();
      return;
    }

    final name = prefs.getString(_profileKey(userId, 'name'));
    if (name != null) {
      _userProfile = UserProfile(
        name: name,
        age: prefs.getInt(_profileKey(userId, 'age')) ?? 0,
        weightKg: prefs.getDouble(_profileKey(userId, 'weightKg')) ?? 0.0,
        heightCm: prefs.getDouble(_profileKey(userId, 'heightCm')) ?? 0.0,
        dateOfBirth: prefs.getString(_profileKey(userId, 'dateOfBirth')) ?? '',
        gender:
            prefs.getString(_profileKey(userId, 'gender')) ?? 'Not specified',
        level: prefs.getString(_profileKey(userId, 'level')) ?? 'Beginner',
        photoPath: prefs.getString(_profileKey(userId, 'photoPath')),
      );
    } else {
      _userProfile = null;
    }
    notifyListeners();
  }

  Future<void> setUserProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = _activeUserId ?? 'default';
    await prefs.setString(_profileKey(userId, 'name'), profile.name);
    await prefs.setInt(_profileKey(userId, 'age'), profile.age);
    await prefs.setDouble(_profileKey(userId, 'weightKg'), profile.weightKg);
    await prefs.setDouble(_profileKey(userId, 'heightCm'), profile.heightCm);
    await prefs.setString(
        _profileKey(userId, 'dateOfBirth'), profile.dateOfBirth);
    await prefs.setString(_profileKey(userId, 'gender'), profile.gender);
    await prefs.setString(_profileKey(userId, 'level'), profile.level);
    if (profile.photoPath != null) {
      await prefs.setString(
          _profileKey(userId, 'photoPath'), profile.photoPath!);
    } else {
      await prefs.remove(_profileKey(userId, 'photoPath'));
    }
    _userProfile = profile;
    notifyListeners();
  }

  Future<void> loadHistory() async {
    _history = await _dbService.getAllWalks();
    notifyListeners();
  }

  Future<Position?> getCurrentPosition() async {
    return await _locationService.getCurrentPosition();
  }

  Future<void> loadReminders() async {
    _reminders = await _dbService.getAllReminders();
    notifyListeners();
  }

  // ── Reminders ───────────────────────────────────
  Future<void> addReminder(WalkReminder reminder) async {
    await _dbService.saveReminder(reminder);
    await loadReminders();
  }

  Future<void> deleteReminder(String id) async {
    await _dbService.deleteReminder(id);
    await loadReminders();
  }

  Future<void> toggleReminder(String id, bool isActive) async {
    await _dbService.updateReminderActive(id, isActive);
    await loadReminders();
  }

  List<WalkReminder> remindersForDay(DateTime day) {
    return _reminders
        .where((r) =>
            r.date.year == day.year &&
            r.date.month == day.month &&
            r.date.day == day.day)
        .toList();
  }

  // ── Walk Tracking ────────────────────────────────
  Future<bool> startWalk({String activityType = 'Walk'}) async {
    final hasPermission = await _locationService.requestPermissions();
    if (!hasPermission) return false;

    _currentDistanceMeters = 0;
    _currentSteps = 0;
    _lastHardwareSteps = -1;
    _totalDurationSeconds = 0;
    _currentPaceMinPerKm = 0;
    _lastPoint = null;
    _initialStepCount = -1;
    _lastPaceUpdate = null;
    _distanceSinceLastPace = 0;
    _goalReachedForSession = false;

    _currentSession = WalkSession(
      id: const Uuid().v4(),
      startTime: DateTime.now(),
      activityType: activityType,
    );

    _status = WalkStatus.active;

    final initialPosition = await _locationService.getCurrentPosition();
    if (initialPosition != null) {
      final initialPoint = WalkPoint(
        latitude: initialPosition.latitude,
        longitude: initialPosition.longitude,
        timestamp: DateTime.now(),
      );
      _lastPoint = initialPoint;
      _currentSession = _currentSession?.copyWith(route: [initialPoint]);
    }

    _startLocationTracking();
    _startPedometer();
    _startDurationTimer();
    _startLockscreenNotification();
    notifyListeners();
    return true;
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_status == WalkStatus.active) {
        _totalDurationSeconds++;
        notifyListeners();
      }
    });
  }

  void pauseWalk() {
    if (_status != WalkStatus.active) return;
    _status = WalkStatus.paused;
    _locationService.stopTracking();
    _lastPoint = null;
    _lastPaceUpdate = null;
    _distanceSinceLastPace = 0;
    _currentPaceMinPerKm = 0;
    unawaited(_updateLockscreenNotification());
    notifyListeners();
  }

  void resumeWalk() {
    if (_status != WalkStatus.paused) return;
    _status = WalkStatus.active;
    _locationService.startTracking();
    unawaited(_updateLockscreenNotification());
    notifyListeners();
  }

  Future<WalkSession?> stopWalk() async {
    if (_currentSession == null) return null;

    _durationTimer?.cancel();
    _locationService.stopTracking();
    _locationSubscription?.cancel();
    _stepSubscription?.cancel();
    _pedestrianSubscription?.cancel();
    await _stopLockscreenNotification();

    var route = _currentSession!.route;
    if (route.isEmpty) {
      final pos = await _locationService.getCurrentPosition();
      if (pos != null) {
        route = [
          WalkPoint(
            latitude: pos.latitude,
            longitude: pos.longitude,
            timestamp: DateTime.now(),
          ),
        ];
      }
      _currentSession = _currentSession!.copyWith(route: route);
    }

    if (route.length < 2) {
      final pos = await _locationService.getCurrentPosition();
      if (pos != null) {
        final last = route.isNotEmpty ? route.last : null;
        final p = WalkPoint(
          latitude: pos.latitude,
          longitude: pos.longitude,
          timestamp: DateTime.now(),
        );
        if (last == null ||
            (last.latitude != p.latitude || last.longitude != p.longitude)) {
          route = [...route, p];
        }
      }
      _currentSession = _currentSession!.copyWith(route: route);
    }

    if (route.length == 1) {
      final p = route.first;
      final synthetic = WalkPoint(
        latitude: p.latitude + 0.00005,
        longitude: p.longitude + 0.00005,
        timestamp: p.timestamp.add(const Duration(seconds: 1)),
      );
      route = [p, synthetic];
      _currentSession = _currentSession!.copyWith(route: route);
    } else if (route.length >= 2) {
      final first = route.first;
      var anyDifferent = false;
      for (final p in route) {
        if ((p.latitude - first.latitude).abs() > 0.000001 ||
            (p.longitude - first.longitude).abs() > 0.000001) {
          anyDifferent = true;
          break;
        }
      }
      if (!anyDifferent) {
        final synthetic = WalkPoint(
          latitude: first.latitude + 0.00005,
          longitude: first.longitude + 0.00005,
          timestamp: first.timestamp.add(const Duration(seconds: 1)),
        );
        route = [...route, synthetic];
        _currentSession = _currentSession!.copyWith(route: route);
      }
    }

    final avgPace = _currentPaceMinPerKm > 0 && _currentPaceMinPerKm < 30
        ? _currentPaceMinPerKm
        : _calculateAveragePace();

    final finalSession = _currentSession!.copyWith(
      endTime: DateTime.now(),
      distanceMeters: _currentDistanceMeters,
      steps: _currentSteps,
      averagePaceMinPerKm: avgPace,
      durationSeconds: _totalDurationSeconds,
    );

    await _dbService.saveWalk(finalSession);
    await loadHistory();

    _lastFinishedSession = finalSession;
    _currentSession = null;
    _status = WalkStatus.idle;
    _currentDistanceMeters = 0;
    _currentSteps = 0;
    _currentPaceMinPerKm = 0;
    _totalDurationSeconds = 0;

    notifyListeners();
    return finalSession;
  }

  void _startLocationTracking() {
    _locationService.startTracking();
    _locationSubscription = _locationService.pointStream.listen((point) {
      if (_status != WalkStatus.active) return;
      final type = _currentSession?.activityType ?? 'Walk';

      final maxSpeedMps = type == 'Ride'
          ? 15.0
          : type == 'Run'
              ? 6.0
              : 3.5;

      if (_lastPoint != null) {
        final dist = _locationService.distanceBetween(_lastPoint!, point);
        final timeDiff =
            point.timestamp.difference(_lastPoint!.timestamp).inSeconds;
        final speed = timeDiff > 0 ? dist / timeDiff : 0;

        if (speed < maxSpeedMps && dist > 2.0) {
          _currentDistanceMeters += dist;
          _distanceSinceLastPace += dist;
          _updatePace(point);
        }
      }

      _lastPoint = point;
      _currentSession = _currentSession?.copyWith(
        distanceMeters: _currentDistanceMeters,
        route: [...(_currentSession?.route ?? []), point],
      );
      final goal = _goalKm;
      if (!_goalReachedForSession && goal != null && goal > 0) {
        final km = _currentDistanceMeters / 1000;
        if (km >= goal) {
          _goalReachedForSession = true;
          unawaited(_notifyGoalReached(goal));
        }
      }
      notifyListeners();
    });
  }

  void _updatePace(WalkPoint currentPoint) {
    final now = currentPoint.timestamp;
    if (_lastPaceUpdate == null) {
      _lastPaceUpdate = now;
      return;
    }
    final timeDiff = now.difference(_lastPaceUpdate!).inSeconds;
    if (timeDiff >= 10 || _distanceSinceLastPace >= 20) {
      if (_distanceSinceLastPace > 0 && timeDiff > 0) {
        final paceSecPerMeter = timeDiff / _distanceSinceLastPace;
        final paceMinPerKm = (paceSecPerMeter * 1000) / 60;
        _currentPaceMinPerKm = _currentPaceMinPerKm <= 0
            ? paceMinPerKm
            : (_currentPaceMinPerKm * 0.7) + (paceMinPerKm * 0.3);
      }
      _lastPaceUpdate = now;
      _distanceSinceLastPace = 0;
    }
  }

  double _calculateAveragePace() {
    if (_currentSession == null || _currentDistanceMeters < 10) return 0;
    final durationMinutes = _totalDurationSeconds / 60;
    final distanceKm = _currentDistanceMeters / 1000;
    if (distanceKm <= 0) return 0;
    return durationMinutes / distanceKm;
  }

  void _startPedometer() {
    _stepSubscription = Pedometer.stepCountStream.listen(
      (StepCount event) {
        if (_lastHardwareSteps < 0) {
          _lastHardwareSteps = event.steps;
          return;
        }

        final diff = event.steps - _lastHardwareSteps;
        _lastHardwareSteps = event.steps;

        if (_status == WalkStatus.active) {
          _currentSteps += diff;
          _currentSession = _currentSession?.copyWith(steps: _currentSteps);
          notifyListeners();
        }
      },
      onError: (e) => debugPrint('Step count error: $e'),
    );
    _pedestrianSubscription = Pedometer.pedestrianStatusStream.listen(
      (PedestrianStatus event) {
        _pedestrianStatus = event.status;
        notifyListeners();
      },
      onError: (_) => _pedestrianStatus = 'unknown',
    );
  }

  Future<void> deleteWalk(String id) async {
    await _dbService.deleteWalk(id);
    await loadHistory();
  }

  @override
  void dispose() {
    _locationService.dispose();
    _locationSubscription?.cancel();
    _stepSubscription?.cancel();
    _pedestrianSubscription?.cancel();
    super.dispose();
  }
}
