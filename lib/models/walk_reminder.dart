class WalkReminder {
  final String id;
  final DateTime date;
  final TimeOfDay time;
  final String label;
  bool isActive;

  WalkReminder({
    required this.id,
    required this.date,
    required this.time,
    this.label = 'Walk/Jog',
    this.isActive = true,
  });

  DateTime get scheduledDateTime => DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );

  String get formattedTime {
    final h = time.hour;
    final m = time.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$displayH:$m $period';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'date': date.toIso8601String(),
        'hour': time.hour,
        'minute': time.minute,
        'label': label,
        'isActive': isActive ? 1 : 0,
      };

  factory WalkReminder.fromMap(Map<String, dynamic> map) => WalkReminder(
        id: map['id'],
        date: DateTime.parse(map['date']),
        time: TimeOfDay(hour: map['hour'], minute: map['minute']),
        label: map['label'] ?? 'Walk/Jog',
        isActive: (map['isActive'] ?? 1) == 1,
      );
}

// We need TimeOfDay without Flutter in model, so define a simple version
class TimeOfDay {
  final int hour;
  final int minute;
  const TimeOfDay({required this.hour, required this.minute});
}
