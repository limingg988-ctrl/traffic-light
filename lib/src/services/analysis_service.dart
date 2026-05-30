import '../domain/analysis_snapshot.dart';
import '../domain/signal_entity.dart';
import '../domain/signal_observation.dart';

class AnalysisService {
  List<AnalysisSnapshot> buildSnapshots(
    List<SignalObservation> observations, {
    List<SignalEntity> signals = const [],
  }) {
    final bySignal = <String, List<SignalObservation>>{};
    for (final observation in observations) {
      bySignal
          .putIfAbsent(observation.signalId, () => <SignalObservation>[])
          .add(observation);
    }

    final referenceSignalId = _referenceSignalId(signals, observations);
    final referenceMoments = bySignal[referenceSignalId] ?? const [];

    return bySignal.entries
        .map(
          (entry) => _snapshotForSignal(
            entry.key,
            entry.value,
            signals: signals,
            referenceMoments: referenceMoments,
          ),
        )
        .whereType<AnalysisSnapshot>()
        .toList()
      ..sort((a, b) => a.signalId.compareTo(b.signalId));
  }

  String? _referenceSignalId(
    List<SignalEntity> signals,
    List<SignalObservation> observations,
  ) {
    if (signals.isNotEmpty) {
      final sortedSignals = [...signals]
        ..sort((a, b) => a.routeOrder.compareTo(b.routeOrder));
      return sortedSignals.first.signalId;
    }
    if (observations.isNotEmpty) {
      return observations.first.signalId;
    }
    return null;
  }

  AnalysisSnapshot? _snapshotForSignal(
    String signalId,
    List<SignalObservation> observations, {
    required List<SignalEntity> signals,
    required List<SignalObservation> referenceMoments,
  }) {
    if (observations.length < 2) {
      return null;
    }

    final sorted = [...observations]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final intervals = <int>[];

    for (var index = 1; index < sorted.length; index++) {
      intervals.add(
        sorted[index]
            .recordedAt
            .difference(sorted[index - 1].recordedAt)
            .inSeconds,
      );
    }

    if (intervals.isEmpty) {
      return null;
    }

    final average = intervals.reduce((a, b) => a + b) / intervals.length;
    final signal =
        signals.where((item) => item.signalId == signalId).firstOrNull;
    return AnalysisSnapshot(
      signalId: signalId,
      signalName: signal?.name ?? sorted.last.signalName,
      estimatedCycleSeconds: average,
      offsetFromReferenceSeconds: _estimateOffsetSeconds(
        sorted,
        referenceMoments,
        average,
      ),
      sampleCount: observations.length,
      lastUpdatedAt: sorted.last.recordedAt,
      reliability: _estimateReliability(intervals),
    );
  }

  double _estimateOffsetSeconds(
    List<SignalObservation> signalObservations,
    List<SignalObservation> referenceObservations,
    double cycleSeconds,
  ) {
    if (referenceObservations.isEmpty || signalObservations.isEmpty) {
      return 0;
    }
    if (referenceObservations.first.signalId ==
        signalObservations.first.signalId) {
      return 0;
    }

    final deltas = <double>[];
    for (final target in signalObservations) {
      final nearest = referenceObservations.reduce((best, current) {
        final currentDelta =
            current.recordedAt.difference(target.recordedAt).inSeconds.abs();
        final bestDelta =
            best.recordedAt.difference(target.recordedAt).inSeconds.abs();
        return currentDelta < bestDelta ? current : best;
      });
      final offset =
          target.recordedAt.difference(nearest.recordedAt).inSeconds.toDouble();
      deltas.add(_normalizeOffset(offset, cycleSeconds));
    }

    return deltas.reduce((a, b) => a + b) / deltas.length;
  }

  double _normalizeOffset(double offset, double cycleSeconds) {
    if (cycleSeconds <= 0) {
      return offset;
    }
    var normalized = offset % cycleSeconds;
    if (normalized < 0) {
      normalized += cycleSeconds;
    }
    return normalized;
  }

  double _estimateReliability(List<int> intervals) {
    if (intervals.length == 1) {
      return 0.4;
    }
    final average = intervals.reduce((a, b) => a + b) / intervals.length;
    final variance = intervals
            .map((value) => (value - average) * (value - average))
            .reduce((a, b) => a + b) /
        intervals.length;
    final deviation = variance.sqrt();
    final normalized = average == 0 ? 0 : (deviation / average).clamp(0, 1);
    return (1 - normalized).clamp(0.1, 0.99).toDouble();
  }
}

extension on num {
  double sqrt() {
    var x = toDouble();
    if (x <= 0) {
      return 0;
    }
    var guess = x / 2;
    for (var i = 0; i < 8; i++) {
      guess = (guess + x / guess) / 2;
    }
    return guess;
  }
}
