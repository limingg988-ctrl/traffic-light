class CrosswalkCandidate {
  const CrosswalkCandidate({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.type,
    required this.source,
  });

  final int id;
  final double latitude;
  final double longitude;
  final String type;
  final String source;

  factory CrosswalkCandidate.fromJson(Map<String, dynamic> json) {
    return CrosswalkCandidate(
      id: (json['id'] as num).toInt(),
      latitude: (json['lat'] as num).toDouble(),
      longitude: (json['lng'] as num).toDouble(),
      type: (json['type'] as String?) ?? 'unspecified',
      source: (json['source'] as String?) ?? 'unknown',
    );
  }
}
