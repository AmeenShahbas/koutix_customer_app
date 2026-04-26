import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/nearby_store.dart';
import 'store_marker.dart';

class NearbyMap extends StatelessWidget {
  const NearbyMap({
    super.key,
    required this.controller,
    required this.userPosition,
    required this.stores,
    required this.selectedStoreId,
    required this.onStoreTap,
  });

  final MapController controller;
  final LatLng? userPosition;
  final List<NearbyStore> stores;
  final String? selectedStoreId;
  final ValueChanged<NearbyStore> onStoreTap;

  static const _osmTile =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  // CARTO Voyager dark — free for non-commercial / attribution required.
  static const _darkTile =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}@2x.png';

  LatLng get _initialCenter =>
      userPosition ??
      (stores.isNotEmpty ? stores.first.latLng : const LatLng(25.2048, 55.2708));

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: _initialCenter,
        initialZoom: 13,
        minZoom: 3,
        maxZoom: 19,
        backgroundColor: AppConstants.darkBackground,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: _darkTile,
          fallbackUrl: _osmTile,
          subdomains: const ['a', 'b', 'c', 'd'],
          userAgentPackageName: 'com.koutix.customer',
          maxZoom: 19,
          retinaMode: true,
          tileProvider: NetworkTileProvider(),
        ),
        MarkerClusterLayerWidget(
          options: MarkerClusterLayerOptions(
            maxClusterRadius: 60,
            size: const Size(46, 46),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(40),
            markers: stores.map((s) {
              return Marker(
                point: s.latLng,
                width: 50,
                height: 60,
                alignment: Alignment.bottomCenter,
                child: StoreMarker(
                  store: s,
                  selected: s.id == selectedStoreId,
                  onTap: () => onStoreTap(s),
                ),
              );
            }).toList(),
            builder: (_, markers) => Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppConstants.darkAccent,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: AppConstants.darkAccent.withValues(alpha: 0.5),
                    blurRadius: 10,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                '${markers.length}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppConstants.darkBackground,
                ),
              ),
            ),
          ),
        ),
        // User location pin — drawn LAST so it sits above clusters/markers.
        if (userPosition != null)
          MarkerLayer(
            markers: [
              Marker(
                point: userPosition!,
                width: 60,
                height: 60,
                alignment: Alignment.center,
                child: const UserLocationMarker(),
              ),
            ],
          ),
        const RichAttributionWidget(
          alignment: AttributionAlignment.bottomLeft,
          attributions: [
            TextSourceAttribution('© OpenStreetMap, © CARTO'),
          ],
        ),
      ],
    );
  }
}
