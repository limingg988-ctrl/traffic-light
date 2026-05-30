class WalkingProfile {
  const WalkingProfile({
    required this.userId,
    required this.normalMetersPerSecond,
    required this.briskMetersPerSecond,
    required this.updatedAt,
  });

  final String userId;
  final double normalMetersPerSecond;
  final double briskMetersPerSecond;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'normalMetersPerSecond': normalMetersPerSecond,
        'briskMetersPerSecond': briskMetersPerSecond,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory WalkingProfile.fromJson(Map<String, dynamic> json) => WalkingProfile(
        userId: json['userId'] as String,
        normalMetersPerSecond:
            (json['normalMetersPerSecond'] as num).toDouble(),
        briskMetersPerSecond: (json['briskMetersPerSecond'] as num).toDouble(),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );

  WalkingProfile copyWith({
    double? normalMetersPerSecond,
    double? briskMetersPerSecond,
    DateTime? updatedAt,
  }) {
    return WalkingProfile(
      userId: userId,
      normalMetersPerSecond:
          normalMetersPerSecond ?? this.normalMetersPerSecond,
      briskMetersPerSecond: briskMetersPerSecond ?? this.briskMetersPerSecond,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
