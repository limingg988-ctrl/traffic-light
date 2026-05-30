import 'package:flutter_test/flutter_test.dart';
import 'package:signal_sync_commute/src/domain/crosswalk_candidate.dart';

void main() {
  test('parses imported crosswalk candidate json', () {
    final candidate = CrosswalkCandidate.fromJson({
      'id': 123,
      'lat': 34.123456,
      'lng': 135.654321,
      'type': 'zebra',
      'source': 'way',
    });

    expect(candidate.id, 123);
    expect(candidate.latitude, 34.123456);
    expect(candidate.longitude, 135.654321);
    expect(candidate.type, 'zebra');
    expect(candidate.source, 'way');
  });
}
