import 'package:flutter_test/flutter_test.dart';
import 'package:signal_sync_commute/src/core/seed_data.dart';
import 'package:signal_sync_commute/src/domain/signal_observation.dart';
import 'package:signal_sync_commute/src/services/analysis_service.dart';

void main() {
  test('estimates average cycle from repeated green events', () {
    final service = AnalysisService();
    final observations = [
      SignalObservation(
        observationId: '1',
        signalId: 'hirano_exit_a',
        signalName: '平野駅 6号出口前',
        eventType: ObservationEventType.greenStarted,
        recordedAt: DateTime.parse('2026-05-23T07:00:00Z'),
        recordedAtEpochMs:
            DateTime.parse('2026-05-23T07:00:00Z').millisecondsSinceEpoch,
        userId: 'u1',
        source: 'manual_tap',
        walkingMode: WalkingMode.normal,
        walkingSpeedMps: 1.3,
        timezoneOffsetMinutes: 540,
      ),
      SignalObservation(
        observationId: '2',
        signalId: 'hirano_exit_a',
        signalName: '平野駅 6号出口前',
        eventType: ObservationEventType.greenStarted,
        recordedAt: DateTime.parse('2026-05-23T07:01:30Z'),
        recordedAtEpochMs:
            DateTime.parse('2026-05-23T07:01:30Z').millisecondsSinceEpoch,
        userId: 'u1',
        source: 'manual_tap',
        walkingMode: WalkingMode.normal,
        walkingSpeedMps: 1.3,
        timezoneOffsetMinutes: 540,
      ),
      SignalObservation(
        observationId: '3',
        signalId: 'hirano_exit_a',
        signalName: '平野駅 6号出口前',
        eventType: ObservationEventType.greenStarted,
        recordedAt: DateTime.parse('2026-05-23T07:03:00Z'),
        recordedAtEpochMs:
            DateTime.parse('2026-05-23T07:03:00Z').millisecondsSinceEpoch,
        userId: 'u1',
        source: 'manual_tap',
        walkingMode: WalkingMode.normal,
        walkingSpeedMps: 1.3,
        timezoneOffsetMinutes: 540,
      ),
    ];

    final snapshots =
        service.buildSnapshots(observations, signals: seededSignals);

    expect(snapshots, hasLength(1));
    expect(snapshots.first.estimatedCycleSeconds, 90);
    expect(snapshots.first.offsetFromReferenceSeconds, 0);
  });
}
