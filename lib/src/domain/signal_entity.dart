class SignalEntity {
  const SignalEntity({
    required this.signalId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.crosswalkStartLatitude,
    required this.crosswalkStartLongitude,
    required this.crosswalkEndLatitude,
    required this.crosswalkEndLongitude,
    required this.routeOrder,
    required this.isPrimary,
    required this.crosswalkDescription,
    required this.googleMapsQuery,
    this.routeHint,
    this.notes,
    this.intersectionGroup,
  });

  final String signalId;
  final String name;
  final double latitude;
  final double longitude;
  final double crosswalkStartLatitude;
  final double crosswalkStartLongitude;
  final double crosswalkEndLatitude;
  final double crosswalkEndLongitude;
  final int routeOrder;
  final bool isPrimary;
  final String crosswalkDescription;
  final String googleMapsQuery;
  final String? routeHint;
  final String? notes;
  final String? intersectionGroup;

  Map<String, dynamic> toJson() => {
        'signalId': signalId,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'crosswalkStartLatitude': crosswalkStartLatitude,
        'crosswalkStartLongitude': crosswalkStartLongitude,
        'crosswalkEndLatitude': crosswalkEndLatitude,
        'crosswalkEndLongitude': crosswalkEndLongitude,
        'routeOrder': routeOrder,
        'isPrimary': isPrimary,
        'crosswalkDescription': crosswalkDescription,
        'googleMapsQuery': googleMapsQuery,
        'routeHint': routeHint,
        'notes': notes,
        'intersectionGroup': intersectionGroup,
      };

  factory SignalEntity.fromJson(Map<String, dynamic> json) => SignalEntity(
        signalId: json['signalId'] as String,
        name: json['name'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        crosswalkStartLatitude:
            (json['crosswalkStartLatitude'] as num?)?.toDouble() ??
                (json['latitude'] as num).toDouble(),
        crosswalkStartLongitude:
            (json['crosswalkStartLongitude'] as num?)?.toDouble() ??
                (json['longitude'] as num).toDouble(),
        crosswalkEndLatitude:
            (json['crosswalkEndLatitude'] as num?)?.toDouble() ??
                (json['latitude'] as num).toDouble(),
        crosswalkEndLongitude:
            (json['crosswalkEndLongitude'] as num?)?.toDouble() ??
                (json['longitude'] as num).toDouble(),
        routeOrder: (json['routeOrder'] as num?)?.toInt() ?? 0,
        isPrimary: json['isPrimary'] as bool? ?? true,
        crosswalkDescription:
            (json['crosswalkDescription'] as String?) ?? '横断歩道の説明なし',
        googleMapsQuery:
            (json['googleMapsQuery'] as String?) ?? json['name'] as String,
        routeHint: json['routeHint'] as String?,
        notes: json['notes'] as String?,
        intersectionGroup: json['intersectionGroup'] as String?,
      );
}
