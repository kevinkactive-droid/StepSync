class WalkSession {
  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final double distanceMeters;
  final int steps;
  final List<WalkPoint> route;
  final double averagePaceMinPerKm;
  final String activityType;
  final int durationSeconds;

  WalkSession({
    required this.id,
    required this.startTime,
    this.endTime,
    this.distanceMeters = 0,
    this.steps = 0,
    this.route = const [],
    this.averagePaceMinPerKm = 0,
    this.activityType = 'Walk',
    this.durationSeconds = 0,
  });

  Duration get duration {
    if (durationSeconds > 0) return Duration(seconds: durationSeconds);
    final end = endTime ?? DateTime.now();
    return end.difference(startTime);
  }

  double get distanceKm => distanceMeters / 1000;

  String get formattedDuration {
    final d = duration;
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  String get formattedPace {
    if (averagePaceMinPerKm <= 0 ||
        averagePaceMinPerKm.isInfinite ||
        averagePaceMinPerKm > 30) {
      return '--:--';
    }
    final mins = averagePaceMinPerKm.floor();
    final secs =
        ((averagePaceMinPerKm - mins) * 60).round().toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  WalkSession copyWith({
    DateTime? endTime,
    double? distanceMeters,
    int? steps,
    List<WalkPoint>? route,
    double? averagePaceMinPerKm,
    String? activityType,
    int? durationSeconds,
  }) {
    return WalkSession(
      id: id,
      startTime: startTime,
      endTime: endTime ?? this.endTime,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      steps: steps ?? this.steps,
      route: route ?? this.route,
      averagePaceMinPerKm: averagePaceMinPerKm ?? this.averagePaceMinPerKm,
      activityType: activityType ?? this.activityType,
      durationSeconds: durationSeconds ?? this.durationSeconds,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'distanceMeters': distanceMeters,
      'steps': steps,
      'averagePaceMinPerKm': averagePaceMinPerKm,
      'activityType': activityType,
      'durationSeconds': durationSeconds,
    };
  }

  factory WalkSession.fromMap(Map<String, dynamic> map) {
    return WalkSession(
      id: map['id'],
      startTime: DateTime.parse(map['startTime']),
      endTime: map['endTime'] != null ? DateTime.parse(map['endTime']) : null,
      distanceMeters: map['distanceMeters'] ?? 0.0,
      steps: map['steps'] ?? 0,
      averagePaceMinPerKm: map['averagePaceMinPerKm'] ?? 0.0,
      activityType: map['activityType'] ?? 'Walk',
      durationSeconds: map['durationSeconds'] ?? 0,
    );
  }
}

class WalkPoint {
  final double latitude;
  final double longitude;
  final DateTime timestamp;

  WalkPoint({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'lat': latitude,
        'lng': longitude,
        'ts': timestamp.toIso8601String(),
      };

  factory WalkPoint.fromMap(Map<String, dynamic> map) => WalkPoint(
        latitude: map['lat'],
        longitude: map['lng'],
        timestamp: DateTime.parse(map['ts']),
      );
}
