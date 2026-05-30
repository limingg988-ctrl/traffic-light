import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/seed_data.dart';
import '../domain/signal_entity.dart';
import '../services/local_store.dart';

class SignalRepository {
  SignalRepository(this._localStore);

  static const _storageKey = 'signals';
  static const _seedVersionKey = 'signals_seed_version';
  final LocalStore _localStore;

  Future<List<SignalEntity>> loadSignals() async {
    final cached = _localStore.readJsonList(_storageKey);
    if (cached.isEmpty) {
      await _saveSeededSignals();
      return seededSignals;
    }

    if (_localStore.readString(_seedVersionKey) != seededSignalsVersion) {
      final migrated = _mergeSeededSignals(cached);
      await saveSignals(migrated);
      await _localStore.writeString(_seedVersionKey, seededSignalsVersion);
      return migrated;
    }

    return cached.map(SignalEntity.fromJson).toList(growable: false)
      ..sort((a, b) => a.routeOrder.compareTo(b.routeOrder));
  }

  Future<void> saveSignals(List<SignalEntity> signals) async {
    await _localStore.writeJsonList(
      _storageKey,
      signals.map((signal) => signal.toJson()).toList(growable: false),
    );
    unawaited(_syncToFirestore(signals).catchError((_) {}));
  }

  Future<void> _saveSeededSignals() async {
    await saveSignals(seededSignals);
    await _localStore.writeString(_seedVersionKey, seededSignalsVersion);
  }

  List<SignalEntity> _mergeSeededSignals(List<Map<String, dynamic>> cached) {
    final seededIds = seededSignals.map((signal) => signal.signalId).toSet();
    final customSignals = cached
        .map(SignalEntity.fromJson)
        .where((signal) => !seededIds.contains(signal.signalId))
        .toList(growable: false);
    return <SignalEntity>[...seededSignals, ...customSignals]
      ..sort((a, b) => a.routeOrder.compareTo(b.routeOrder));
  }

  Future<void> _syncToFirestore(List<SignalEntity> signals) async {
    if (Firebase.apps.isEmpty) {
      return;
    }

    final firestore = FirebaseFirestore.instance;
    for (final signal in signals) {
      await firestore.collection('signals').doc(signal.signalId).set({
        'signal_id': signal.signalId,
        'name': signal.name,
        'route_order': signal.routeOrder,
        'is_primary': signal.isPrimary,
        'crosswalk_description': signal.crosswalkDescription,
        'google_maps_query': signal.googleMapsQuery,
        'route_hint': signal.routeHint,
        'intersection_group': signal.intersectionGroup,
        'location': GeoPoint(signal.latitude, signal.longitude),
        'crosswalk_start': GeoPoint(
          signal.crosswalkStartLatitude,
          signal.crosswalkStartLongitude,
        ),
        'crosswalk_end': GeoPoint(
          signal.crosswalkEndLatitude,
          signal.crosswalkEndLongitude,
        ),
        'notes': signal.notes,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }
}
