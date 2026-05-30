import '../core/seed_data.dart';
import '../domain/signal_observation.dart';
import '../domain/walking_profile.dart';
import '../services/local_store.dart';

class WalkingProfileRepository {
  WalkingProfileRepository(this._localStore);

  static const _storageKey = 'walking_profile';
  final LocalStore _localStore;

  Future<WalkingProfile> loadProfile() async {
    final cached = _localStore.readJsonMap(_storageKey);
    if (cached == null) {
      await saveProfile(seededWalkingProfile);
      return seededWalkingProfile;
    }
    return WalkingProfile.fromJson(cached);
  }

  Future<void> saveProfile(WalkingProfile profile) {
    return _localStore.writeJsonMap(_storageKey, profile.toJson());
  }

  Future<WalkingProfile> updateSpeed({
    required WalkingMode mode,
    required double speedMps,
  }) async {
    final current = await loadProfile();
    final updated = current.copyWith(
      normalMetersPerSecond:
          mode == WalkingMode.normal ? speedMps : current.normalMetersPerSecond,
      briskMetersPerSecond:
          mode == WalkingMode.brisk ? speedMps : current.briskMetersPerSecond,
      updatedAt: DateTime.now().toUtc(),
    );
    await saveProfile(updated);
    return updated;
  }
}
