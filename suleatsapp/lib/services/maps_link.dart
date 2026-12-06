import 'package:url_launcher/url_launcher.dart';

/// Turns Firestore values into a double, or null if missing or not a number.
double? asCoordinate(Object? value) => value is num ? value.toDouble() : null;

/// Opens Google Maps directions to the place. Free, needs no API key.
Future<void> openDirections(double lat, double lng) async {
  final uri = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
  );
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}