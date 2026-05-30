import '../domain/analysis_snapshot.dart';
import '../domain/optimization_advice.dart';
import '../domain/signal_observation.dart';

class OptimizationService {
  OptimizationAdvice? buildAdvice({
    required String signalId,
    required List<SignalObservation> observations,
    required AnalysisSnapshot? snapshot,
  }) {
    if (snapshot == null || observations.isEmpty) {
      return null;
    }

    final latest = observations
        .where((observation) => observation.signalId == signalId)
        .fold<SignalObservation?>(null, (current, observation) {
      if (current == null) {
        return observation;
      }
      return observation.recordedAt.isAfter(current.recordedAt)
          ? observation
          : current;
    });

    if (latest == null || snapshot.estimatedCycleSeconds <= 0) {
      return null;
    }

    final now = DateTime.now().toUtc();
    final elapsed = now.difference(latest.recordedAt).inSeconds.toDouble();
    final phase = elapsed % snapshot.estimatedCycleSeconds;
    final earlyWindow = snapshot.estimatedCycleSeconds * 0.2;
    final lateWindow = snapshot.estimatedCycleSeconds * 0.65;

    if (phase <= earlyWindow) {
      return OptimizationAdvice(
        signalId: signalId,
        headline: '今は急ぐ価値あり',
        detail: '直近で青開始が入っています。歩行速度を少し上げると抜けやすいです。',
        phaseSeconds: phase,
        cycleSeconds: snapshot.estimatedCycleSeconds,
      );
    }

    if (phase >= lateWindow) {
      return OptimizationAdvice(
        signalId: signalId,
        headline: '少し待つ方が良い',
        detail: '周期後半です。走っても赤で止まる可能性が高いです。',
        phaseSeconds: phase,
        cycleSeconds: snapshot.estimatedCycleSeconds,
      );
    }

    return OptimizationAdvice(
      signalId: signalId,
      headline: '普通に歩けばよい',
      detail: '現状の位相なら、無理に走らず通常速度で十分です。',
      phaseSeconds: phase,
      cycleSeconds: snapshot.estimatedCycleSeconds,
    );
  }
}
