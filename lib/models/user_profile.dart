class UserProfile {
  final String name;
  final int age;
  final double weightKg;
  final double heightCm;
  final String dateOfBirth; // Stored as ISO string or YYYY-MM-DD
  final String gender;
  final String level;
  final String? photoPath;

  UserProfile({
    required this.name,
    required this.age,
    required this.weightKg,
    this.heightCm = 0.0,
    this.dateOfBirth = '',
    this.gender = 'Not specified',
    required this.level,
    this.photoPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'age': age,
      'weightKg': weightKg,
      'heightCm': heightCm,
      'dateOfBirth': dateOfBirth,
      'gender': gender,
      'level': level,
      'photoPath': photoPath,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      name: map['name'] ?? '',
      age: map['age'] ?? 0,
      weightKg: (map['weightKg'] ?? 0.0).toDouble(),
      heightCm: (map['heightCm'] ?? 0.0).toDouble(),
      dateOfBirth: map['dateOfBirth'] ?? '',
      gender: map['gender'] ?? 'Not specified',
      level: map['level'] ?? 'Beginner',
      photoPath: map['photoPath'],
    );
  }

  UserProfile copyWith({
    String? name,
    int? age,
    double? weightKg,
    double? heightCm,
    String? dateOfBirth,
    String? gender,
    String? level,
    String? photoPath,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      level: level ?? this.level,
      photoPath: photoPath ?? this.photoPath,
    );
  }
}
