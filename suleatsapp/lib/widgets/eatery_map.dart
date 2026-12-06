import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/maps_link.dart';

class EateryPoint {
  const EateryPoint({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
}

/// A map with one or many pins. Shows nothing if there are no points.
class EateryMap extends StatelessWidget {
  const EateryMap({
    super.key,
    required this.points,
    this.height = 240,
    this.onPointTap,
  });

  final List<EateryPoint> points;
  final double height;
  final void Function(EateryPoint point)? onPointTap;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();

    final center = LatLng(points.first.lat, points.first.lng);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: points.length == 1 ? 16 : 15,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              // Use your Android applicationId (see android/app/build.gradle).
              userAgentPackageName: 'com.example.suleatsapp',
            ),
            MarkerLayer(
              markers: [
                for (final p in points)
                  Marker(
                    point: LatLng(p.lat, p.lng),
                    width: 44,
                    height: 44,
                    child: GestureDetector(
                      onTap: onPointTap == null ? null : () => onPointTap!(p),
                      child: Tooltip(
                        message: p.name,
                        child: const Icon(
                          Icons.location_on,
                          size: 44,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            // Required by the OpenStreetMap license. Keep it.
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One eatery: a map plus a "Get directions" button.
/// If the eatery has no coordinates, it shows nothing, so screens and
/// tests without coordinates are not affected.
class EateryLocationCard extends StatelessWidget {
  const EateryLocationCard({
    super.key,
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String name;
  final double? latitude;
  final double? longitude;

  @override
  Widget build(BuildContext context) {
    final lat = latitude;
    final lng = longitude;
    if (lat == null || lng == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EateryMap(
          points: [EateryPoint(id: id, name: name, lat: lat, lng: lng)],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => openDirections(lat, lng),
          icon: const Icon(Icons.directions),
          label: const Text('Get directions'),
        ),
      ],
    );
  }
}