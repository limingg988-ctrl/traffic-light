import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../domain/signal_observation.dart';
import '../services/local_store.dart';

class ObservationRepository {
  ObservationRepository(this._localStore);

  static const _storageKey = 'observations';
  final LocalStore _localStore;

  Future<List<SignalObservation>> loadObservations() async {
    final cached = _localStore.readJsonList(_storageKey);
    return cached.map(SignalObservation.fromJson).toList(growable: false)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveObservation(SignalObservation observation) async {
    final current = await loadObservations();
    final updated = [observation, ...current];
    await _localStore.writeJsonList(
      _storageKey,
      updated.map((item) => item.toJson()).toList(growable: false),
    );

    unawaited(_syncToFirestore(observation).catchError((_) {}));
  }

  Future<void> _syncToFirestore(SignalObservation observation) async {
    if (Firebase.apps.isEmpty) {
      return;
    }

    final firestore = FirebaseFirestore.instance;
    await firestore
        .collection('signal_observations')
        .doc(observation.observationId)
        .set({
      'observation_id': observation.observationId,
      'signal_id': observation.signalId,
      'signal_name': observation.signalName,
      'timestamp': Timestamp.fromDate(observation.recordedAt.toUtc()),
      'timestamp_epoch_ms': observation.recordedAtEpochMs,
      'timezone_offset_minutes': observation.timezoneOffsetMinutes,
      'gps': observation.latitude == null || observation.longitude == null
          ? null
          : {
              'lat': observation.latitude,
              'lng': observation.longitude,
              'accuracy_m': observation.locationAccuracyMeters,
            },
      'walking_mode': observation.walkingMode.name,
      'walking_speed_mps': observation.walkingSpeedMps,
      'event_type': observation.eventType.name,
      'user_id': observation.userId,
      'source': observation.source,
      'notes': observation.notes,
      'synced_at': FieldValue.serverTimestamp(),
    });
  }
}
