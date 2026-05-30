import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/seed_data.dart';
import '../../domain/crosswalk_candidate.dart';
import '../../domain/analysis_snapshot.dart';
import '../../domain/signal_entity.dart';
import '../../domain/signal_observation.dart';
import '../../domain/walking_profile.dart';
import 'signal_map_section.dart';
import '../../repositories/observation_repository.dart';
import '../../repositories/signal_repository.dart';
import '../../repositories/walking_profile_repository.dart';
import '../../services/analysis_service.dart';
import '../../services/local_store.dart';
import '../../services/crosswalk_import_service.dart';
import '../../services/location_service.dart';
import '../../services/map_link_service.dart';
import '../../services/optimization_service.dart';

class SignalHomePage extends StatefulWidget {
  const SignalHomePage({super.key});

  @override
  State<SignalHomePage> createState() => _SignalHomePageState();
}

class _SignalHomePageState extends State<SignalHomePage> {
  final _timeFormat = DateFormat('MM/dd HH:mm:ss');
  final _uuid = const Uuid();
  final _locationService = LocationService();
  final _analysisService = AnalysisService();
  final _optimizationService = OptimizationService();
  final _mapLinkService = MapLinkService();
  final _crosswalkImportService = CrosswalkImportService();

  List<SignalEntity> _signals = seededSignals;
  List<CrosswalkCandidate> _crosswalkCandidates = const [];
  List<SignalObservation> _observations = const [];
  List<AnalysisSnapshot> _snapshots = const [];
  WalkingProfile? _walkingProfile = seededWalkingProfile;
  WalkingMode _walkingMode = WalkingMode.normal;
  String? _selectedSignalId = seededSignals.first.signalId;
  String? _loadError;
  String? _loadWarning;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final store = await LocalStore.create().timeout(
        const Duration(seconds: 4),
      );
      final signalRepository = SignalRepository(store);
      final observationRepository = ObservationRepository(store);
      final walkingProfileRepository = WalkingProfileRepository(store);
      final results = await Future.wait([
        signalRepository.loadSignals(),
        observationRepository.loadObservations(),
        walkingProfileRepository.loadProfile(),
        _crosswalkImportService.loadCandidates(),
      ]).timeout(const Duration(seconds: 4));
      final signals = results[0] as List<SignalEntity>;
      final observations = results[1] as List<SignalObservation>;
      final walkingProfile = results[2] as WalkingProfile;
      final crosswalkCandidates = results[3] as List<CrosswalkCandidate>;

      if (!mounted) {
        return;
      }

      setState(() {
        _signals = signals;
        _crosswalkCandidates = crosswalkCandidates;
        _observations = observations;
        _walkingProfile = walkingProfile;
        _selectedSignalId ??= signals.isEmpty ? null : signals.first.signalId;
        _snapshots = _analysisService.buildSnapshots(
          observations,
          signals: signals,
        );
        _loadError = null;
        _loadWarning = null;
      });
    } on TimeoutException {
      if (!mounted) {
        return;
      }
      _loadSeedFallback(
        'ローカル保存の初期化がタイムアウトしたため、初期データで表示しています。',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadError = 'データの読み込みに失敗しました: $error';
      });
    }
  }

  void _loadSeedFallback(String warning) {
    setState(() {
      _signals = seededSignals;
      _crosswalkCandidates = const [];
      _observations = const [];
      _walkingProfile = seededWalkingProfile;
      _selectedSignalId ??= seededSignals.first.signalId;
      _snapshots = const [];
      _loadError = null;
      _loadWarning = warning;
    });
  }

  Future<void> _recordGreen(SignalEntity signal) async {
    final position = await _locationService.getCurrentPosition();
    final now = DateTime.now();
    final observation = SignalObservation(
      observationId: _uuid.v4(),
      signalId: signal.signalId,
      signalName: signal.name,
      eventType: ObservationEventType.greenStarted,
      recordedAt: now.toUtc(),
      recordedAtEpochMs: now.millisecondsSinceEpoch,
      userId: _walkingProfile?.userId ?? 'local-device',
      source: 'manual_tap',
      walkingMode: _walkingMode,
      walkingSpeedMps: _walkingSpeedForMode(_walkingMode),
      timezoneOffsetMinutes: now.timeZoneOffset.inMinutes,
      latitude: position?.latitude,
      longitude: position?.longitude,
      locationAccuracyMeters: position?.accuracy,
    );

    final store = await LocalStore.create();
    final repository = ObservationRepository(store);
    await repository.saveObservation(observation);
    await _load();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${signal.name} の青開始を記録しました')),
    );
  }

  Future<void> _updateWalkingSpeed(WalkingMode mode, String rawValue) async {
    final parsed = double.tryParse(rawValue);
    if (parsed == null || parsed <= 0) {
      return;
    }

    final store = await LocalStore.create();
    final repository = WalkingProfileRepository(store);
    await repository.updateSpeed(mode: mode, speedMps: parsed);
    await _load();
  }

  double _walkingSpeedForMode(WalkingMode mode) {
    final profile = _walkingProfile;
    if (profile == null) {
      return mode == WalkingMode.normal ? 1.3 : 1.7;
    }
    return mode == WalkingMode.normal
        ? profile.normalMetersPerSecond
        : profile.briskMetersPerSecond;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Signal Sync Commute'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loadError != null) ...[
            _LoadErrorBanner(
              message: _loadError!,
              onRetry: () {
                setState(() {
                  _loadError = null;
                  _loadWarning = null;
                });
                unawaited(_load());
              },
            ),
            const SizedBox(height: 16),
          ] else if (_loadWarning != null) ...[
            _LoadWarningBanner(message: _loadWarning!),
            const SizedBox(height: 16),
          ],
          _OverviewCard(
            walkingMode: _walkingMode,
            walkingProfile: _walkingProfile,
            signals: _signals,
            onOpenFullRoute: _openFullRoute,
            onOpenSchoolAccess: _openSchoolAccess,
            onWalkingModeChanged: (mode) {
              setState(() {
                _walkingMode = mode;
              });
            },
            onWalkingSpeedSaved: _updateWalkingSpeed,
          ),
          const SizedBox(height: 16),
          SignalMapSection(
            signals: _signals,
            crosswalkCandidates: _crosswalkCandidates,
            selectedSignalId: _selectedSignalId,
            onSignalSelected: (signalId) {
              setState(() {
                _selectedSignalId = signalId;
              });
            },
          ),
          const SizedBox(height: 16),
          Text(
            '主要信号',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          ..._signals.where((signal) => signal.isPrimary).map(_buildSignalCard),
          const SizedBox(height: 16),
          Text(
            '周辺候補',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          ..._signals
              .where((signal) => !signal.isPrimary)
              .map(_buildSignalCard),
          const SizedBox(height: 24),
          Text(
            '周期と位相',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (_snapshots.isEmpty)
            const Text('まだ観測が少ないため、周期推定はありません。')
          else
            ..._snapshots.map(_buildSnapshotTile),
          const SizedBox(height: 24),
          Text(
            '最近の観測',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (_observations.isEmpty)
            const Text('観測データはまだありません。')
          else
            ..._observations.take(20).map(_buildObservationTile),
        ],
      ),
    );
  }

  Future<void> _openFullRoute() async {
    final opened = await _mapLinkService.openDirections(
      origin: '大阪メトロ谷町線 平野駅 6番出口',
      destination: '大阪教育大学附属高等学校平野校舎 正門',
      waypoints: const ['流町2交差点 大阪市平野区'],
    );
    if (!mounted || opened) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google Maps を開けませんでした')),
    );
  }

  Future<void> _openSchoolAccess() async {
    final opened = await _mapLinkService.openQuery(
      '大阪教育大学附属高等学校平野校舎',
    );
    if (!mounted || opened) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google Maps を開けませんでした')),
    );
  }

  Widget _buildSignalCard(SignalEntity signal) {
    final snapshot = _snapshots
        .where((item) => item.signalId == signal.signalId)
        .firstOrNull;
    final advice = _optimizationService.buildAdvice(
      signalId: signal.signalId,
      observations: _observations,
      snapshot: snapshot,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(signal.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(signal.signalId),
            const SizedBox(height: 4),
            Text(signal.isPrimary ? '主要信号 / 観測順 ${signal.routeOrder}' : '周辺候補'),
            const SizedBox(height: 4),
            Text(signal.crosswalkDescription),
            if (signal.routeHint != null) ...[
              const SizedBox(height: 6),
              Text(
                signal.routeHint!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 6),
            Text(
              '座標 ${signal.latitude.toStringAsFixed(6)}, '
              '${signal.longitude.toStringAsFixed(6)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (signal.notes != null) ...[
              const SizedBox(height: 8),
              Text(signal.notes!),
            ],
            if (advice != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F1F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      advice.headline,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(advice.detail),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _openSignalMap(signal),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Google Maps'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _recordGreen(signal),
                child: const Text('青になった'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSnapshotTile(AnalysisSnapshot snapshot) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(snapshot.signalName),
      subtitle: Text(
        'ID ${snapshot.signalId} / 観測数 ${snapshot.sampleCount} / '
        'offset ${snapshot.offsetFromReferenceSeconds.toStringAsFixed(1)} 秒',
      ),
      trailing: Text('${snapshot.estimatedCycleSeconds.toStringAsFixed(1)} 秒'),
    );
  }

  Widget _buildObservationTile(SignalObservation observation) {
    final gpsText =
        observation.latitude == null || observation.longitude == null
            ? 'GPSなし'
            : '${observation.latitude!.toStringAsFixed(5)}, '
                '${observation.longitude!.toStringAsFixed(5)}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(observation.signalName),
      subtitle: Text(
        '${observation.eventType.name} / ${observation.walkingMode.name} / '
        '${observation.walkingSpeedMps.toStringAsFixed(1)} m/s / $gpsText',
      ),
      trailing: Text(_timeFormat.format(observation.recordedAt.toLocal())),
    );
  }

  Future<void> _openSignalMap(SignalEntity signal) async {
    final opened = await _mapLinkService.openQuery(signal.googleMapsQuery);
    if (!mounted || opened) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${signal.name} の地図を開けませんでした')),
    );
  }
}

class _LoadWarningBanner extends StatelessWidget {
  const _LoadWarningBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: colorScheme.onTertiaryContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onTertiaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadErrorBanner extends StatelessWidget {
  const _LoadErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onErrorContainer),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('再試行'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewCard extends StatefulWidget {
  const _OverviewCard({
    required this.walkingMode,
    required this.walkingProfile,
    required this.signals,
    required this.onOpenFullRoute,
    required this.onOpenSchoolAccess,
    required this.onWalkingModeChanged,
    required this.onWalkingSpeedSaved,
  });

  final WalkingMode walkingMode;
  final WalkingProfile? walkingProfile;
  final List<SignalEntity> signals;
  final Future<void> Function() onOpenFullRoute;
  final Future<void> Function() onOpenSchoolAccess;
  final ValueChanged<WalkingMode> onWalkingModeChanged;
  final Future<void> Function(WalkingMode mode, String rawValue)
      onWalkingSpeedSaved;

  @override
  State<_OverviewCard> createState() => _OverviewCardState();
}

class _OverviewCardState extends State<_OverviewCard> {
  late final TextEditingController _normalController;
  late final TextEditingController _briskController;

  @override
  void initState() {
    super.initState();
    _normalController = TextEditingController();
    _briskController = TextEditingController();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant _OverviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.walkingProfile != widget.walkingProfile) {
      _syncControllers();
    }
  }

  void _syncControllers() {
    _normalController.text =
        widget.walkingProfile?.normalMetersPerSecond.toStringAsFixed(1) ??
            '1.3';
    _briskController.text =
        widget.walkingProfile?.briskMetersPerSecond.toStringAsFixed(1) ?? '1.7';
  }

  @override
  void dispose() {
    _normalController.dispose();
    _briskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '観測モード',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              '観測データはローカル保存しつつ Firebase に同期します。周期・位相分析用に epoch と GPS も保持します。',
            ),
            const SizedBox(height: 16),
            Text(
              '対象ルート',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              '学校公式アクセス案内をもとに、平野駅 6番出口から流町2交差点を経由し、附属高校正門へ向かう徒歩導線として整理しています。',
            ),
            const SizedBox(height: 12),
            ...widget.signals.where((signal) => signal.isPrimary).map(
                  (signal) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      signal.name,
                    ),
                  ),
                ),
            const SizedBox(height: 4),
            const Text(
              '周辺候補は、駅出口情報や周辺交差点から追加した補助観測点です。現地確認で増減する前提です。',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: widget.onOpenFullRoute,
                  icon: const Icon(Icons.route_outlined),
                  label: const Text('全体ルートを開く'),
                ),
                OutlinedButton.icon(
                  onPressed: widget.onOpenSchoolAccess,
                  icon: const Icon(Icons.school_outlined),
                  label: const Text('学校周辺を開く'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<WalkingMode>(
              segments: const [
                ButtonSegment(
                  value: WalkingMode.normal,
                  label: Text('通常'),
                ),
                ButtonSegment(
                  value: WalkingMode.brisk,
                  label: Text('速歩き'),
                ),
              ],
              selected: {widget.walkingMode},
              onSelectionChanged: (selected) {
                widget.onWalkingModeChanged(selected.first);
              },
            ),
            const SizedBox(height: 16),
            Text(
              '歩行速度プロファイル',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _SpeedField(
                    label: '通常 m/s',
                    controller: _normalController,
                    onSaved: () => widget.onWalkingSpeedSaved(
                        WalkingMode.normal, _normalController.text),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SpeedField(
                    label: '速歩き m/s',
                    controller: _briskController,
                    onSaved: () => widget.onWalkingSpeedSaved(
                        WalkingMode.brisk, _briskController.text),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeedField extends StatelessWidget {
  const _SpeedField({
    required this.label,
    required this.controller,
    required this.onSaved,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: onSaved,
            child: const Text('保存'),
          ),
        ),
      ],
    );
  }
}
