class OptimizationAdvice {
  const OptimizationAdvice({
    required this.signalId,
    required this.headline,
    required this.detail,
    required this.phaseSeconds,
    required this.cycleSeconds,
  });

  final String signalId;
  final String headline;
  final String detail;
  final double phaseSeconds;
  final double cycleSeconds;
}
