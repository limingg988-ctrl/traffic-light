class AnalysisSnapshot {
  const AnalysisSnapshot({
    required this.signalId,
    required this.signalName,
    required this.estimatedCycleSeconds,
    required this.offsetFromReferenceSeconds,
    required this.sampleCount,
    required this.lastUpdatedAt,
    required this.reliability,
  });

  final String signalId;
  final String signalName;
  final double estimatedCycleSeconds;
  final double offsetFromReferenceSeconds;
  final int sampleCount;
  final DateTime lastUpdatedAt;
  final double reliability;
}
