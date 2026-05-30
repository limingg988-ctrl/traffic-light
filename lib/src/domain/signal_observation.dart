enum ObservationEventType { greenStarted }

enum WalkingMode { normal, brisk }

class SignalObservation {
  const SignalObservation({
    required this.observationId,
    required this.signalId,
    required this.signalName,
    required this.eventType,
    required this.recordedAt,
    required this.recordedAtEpochMs,
    required this.userId,
    required this.source,
    required this.walkingMode,
    required this.walkingSpeedMps,
    required this.timezoneOffsetMinutes,
    this.latitude,
    this.longitude,
    this.locationAccuracyMeters,
    this.notes,
    this.syncedAt,
  });

  final String observationId;
  final String signalId;
  final String signalName;
  final ObservationEventType eventType;
  final DateTime recordedAt;
  final int recordedAtEpochMs;
  final String userId;
  final String source;
  final WalkingMode walkingMode;
  final double walkingSpeedMps;
  final int timezoneOffsetMinutes;
  final double? latitude;
  final double? longitude;
  final double? locationAccuracyMeters;
  final String? notes;
  final DateTime? syncedAt;

  Map<String, dynamic> toJson() => {
        'observationId': observationId,
        'signalId': signalId,
        'signalName': signalName,
        'eventType': eventType.name,
        'recordedAt': recordedAt.toUtc().toIso8601String(),
        'recordedAtEpochMs': recordedAtEpochMs,
        'userId': userId,
        'source': source,
        'walkingMode': walkingMode.name,
        'walkingSpeedMps': walkingSpeedMps,
        'timezoneOffsetMinutes': timezoneOffsetMinutes,
        'latitude': latitude,
        'longitude': longitude,
        'locationAccuracyMeters': locationAccuracyMeters,
        'notes': notes,
        'syncedAt': syncedAt?.toUtc().toIso8601String(),
      };

  factory SignalObservation.fromJson(Map<String, dynamic> json) {
    final walkingMode =
        WalkingMode.values.byName(json['walkingMode'] as String);
    return SignalObservation(
      observationId: json['observationId'] as String,
      signalId: json['signalId'] as String,
      signalName: (json['signalName'] as String?) ?? json['signalId'] as String,
      eventType: ObservationEventType.values.byName(
        json['eventType'] as String,
      ),
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      recordedAtEpochMs: (json['recordedAtEpochMs'] as num?)?.toInt() ??
          DateTime.parse(json['recordedAt'] as String).millisecondsSinceEpoch,
      userId: json['userId'] as String,
      source: json['source'] as String,
      walkingMode: walkingMode,
      walkingSpeedMps: (json['walkingSpeedMps'] as num?)?.toDouble() ??
          _defaultSpeedForMode(walkingMode),
      timezoneOffsetMinutes:
          (json['timezoneOffsetMinutes'] as num?)?.toInt() ?? 0,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      locationAccuracyMeters:
          (json['locationAccuracyMeters'] as num?)?.toDouble(),
      notes: json['notes'] as String?,
      syncedAt: json['syncedAt'] == null
          ? null
          : DateTime.parse(json['syncedAt'] as String),
    );
  }

  static double _defaultSpeedForMode(WalkingMode mode) {
    switch (mode) {
      case WalkingMode.normal:
        return 1.3;
      case WalkingMode.brisk:
        return 1.7;
    }
  }
}
