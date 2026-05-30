import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/crosswalk_candidate.dart';
import '../../domain/signal_entity.dart';

class SignalMapSection extends StatelessWidget {
  const SignalMapSection({
    super.key,
    required this.signals,
    required this.crosswalkCandidates,
    required this.selectedSignalId,
    required this.onSignalSelected,
  });

  final List<SignalEntity> signals;
  final List<CrosswalkCandidate> crosswalkCandidates;
  final String? selectedSignalId;
  final ValueChanged<String> onSignalSelected;

  @override
  Widget build(BuildContext context) {
    if (signals.isEmpty) {
      return const SizedBox.shrink();
    }

    final selected = signals
            .where((signal) => signal.signalId == selectedSignalId)
            .firstOrNull ??
        signals.first;
    final center = LatLng(selected.latitude, selected.longitude);
    final primaryPoints = signals
        .where((signal) => signal.isPrimary)
        .toList(growable: false)
      ..sort((a, b) => a.routeOrder.compareTo(b.routeOrder));
    final crosswalkPolylines = signals
        .map(
          (signal) => Polyline(
            points: [
              LatLng(signal.crosswalkStartLatitude,
                  signal.crosswalkStartLongitude),
              LatLng(signal.crosswalkEndLatitude, signal.crosswalkEndLongitude),
            ],
            strokeWidth: signal.signalId == selectedSignalId ? 6 : 4,
            color: signal.signalId == selectedSignalId
                ? const Color(0xFFE6A400)
                : const Color(0xFF262626),
          ),
        )
        .toList(growable: false);
    final candidateMarkers = crosswalkCandidates
        .map(
          (candidate) => Marker(
            point: LatLng(candidate.latitude, candidate.longitude),
            width: 18,
            height: 18,
            child: Tooltip(
              message: 'Overpass ${candidate.source}: ${candidate.type}',
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFDA6B00).withOpacity(0.85),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ),
        )
        .toList(growable: false);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '横断歩道マップ',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              '黒い線が GeoJSON から整理した横断歩道です。選択中の横断歩道は黄色で強調します。',
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 320,
                child: FlutterMap(
                  key: ValueKey(selected.signalId),
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 17.2,
                    onTap: (_, __) {},
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'signal_sync_commute',
                    ),
                    PolylineLayer(
                      polylines: [
                        ...crosswalkPolylines,
                        if (primaryPoints.length >= 2)
                          Polyline(
                            points: primaryPoints
                                .map((signal) =>
                                    LatLng(signal.latitude, signal.longitude))
                                .toList(growable: false),
                            strokeWidth: 4,
                            color: const Color(0x990E5A8A),
                          ),
                      ],
                    ),
                    MarkerLayer(
                      markers: signals
                          .map(
                            (signal) => Marker(
                              point: LatLng(signal.latitude, signal.longitude),
                              width: 48,
                              height: 48,
                              child: GestureDetector(
                                onTap: () => onSignalSelected(signal.signalId),
                                child: _SignalMarker(
                                  label: signal.isPrimary
                                      ? signal.routeOrder.toString()
                                      : '?',
                                  selected: signal.signalId == selectedSignalId,
                                  isPrimary: signal.isPrimary,
                                ),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                    MarkerLayer(markers: candidateMarkers),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _SelectedSignalSummary(signal: selected),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: signals
                  .map(
                    (signal) => ChoiceChip(
                      label: Text(
                        signal.isPrimary
                            ? '${signal.routeOrder}. ${signal.name}'
                            : '候補: ${signal.name}',
                      ),
                      selected: signal.signalId == selectedSignalId,
                      onSelected: (_) => onSignalSelected(signal.signalId),
                    ),
                  )
                  .toList(growable: false),
            ),
            if (crosswalkCandidates.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '候補横断歩道 ${crosswalkCandidates.length}件',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'オレンジの点は Overpass から取った横断歩道候補です。信号マスタとは分けて、位置確認用の補助レイヤーとして表示しています。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SelectedSignalSummary extends StatelessWidget {
  const _SelectedSignalSummary({required this.signal});

  final SignalEntity signal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7D7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE6A400)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(signal.name, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(signal.crosswalkDescription),
            const SizedBox(height: 6),
            Text(
              '横断歩道 ${signal.crosswalkStartLatitude.toStringAsFixed(6)}, '
              '${signal.crosswalkStartLongitude.toStringAsFixed(6)} -> '
              '${signal.crosswalkEndLatitude.toStringAsFixed(6)}, '
              '${signal.crosswalkEndLongitude.toStringAsFixed(6)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SignalMarker extends StatelessWidget {
  const _SignalMarker({
    required this.label,
    required this.selected,
    required this.isPrimary,
  });

  final String label;
  final bool selected;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final background =
        isPrimary ? const Color(0xFF0E5A8A) : const Color(0xFFB66A1E);
    return AnimatedScale(
      duration: const Duration(milliseconds: 140),
      scale: selected ? 1.12 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.white : Colors.black12,
            width: selected ? 3 : 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
