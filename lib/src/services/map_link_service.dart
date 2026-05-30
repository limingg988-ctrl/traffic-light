import 'package:url_launcher/url_launcher.dart';

class MapLinkService {
  Future<bool> openQuery(String query) {
    final encoded = Uri.encodeComponent(query);
    final uri =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$encoded');
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> openDirections({
    required String origin,
    required String destination,
    List<String> waypoints = const [],
  }) {
    final waypointParam = waypoints.isEmpty
        ? ''
        : '&waypoints=${Uri.encodeComponent(waypoints.join('|'))}';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=${Uri.encodeComponent(origin)}'
      '&destination=${Uri.encodeComponent(destination)}'
      '&travelmode=walking$waypointParam',
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
