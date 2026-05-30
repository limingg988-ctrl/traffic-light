import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../domain/crosswalk_candidate.dart';

class CrosswalkImportService {
  static const _assetPath = 'assets/crosswalks_bbox.json';

  Future<List<CrosswalkCandidate>> loadCandidates() async {
    try {
      final raw = await rootBundle.loadString(_assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const [];
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CrosswalkCandidate.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}
