import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_constants.dart';

@immutable
class NearbyStore {
  const NearbyStore({
    required this.id,
    required this.name,
    required this.address,
    required this.logoUrl,
    required this.latitude,
    required this.longitude,
    required this.isOpen,
    required this.primaryColor,
    this.distanceKm,
    this.openingHours,
  });

  final String id;
  final String name;
  final String address;
  final String logoUrl;
  final double latitude;
  final double longitude;
  final bool isOpen;
  final String primaryColor;
  final double? distanceKm;
  final String? openingHours;

  LatLng get latLng => LatLng(latitude, longitude);

  Color get color {
    try {
      return Color(int.parse(primaryColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppConstants.darkAccent;
    }
  }

  NearbyStore copyWith({
    String? id,
    String? name,
    String? address,
    String? logoUrl,
    double? latitude,
    double? longitude,
    bool? isOpen,
    String? primaryColor,
    double? distanceKm,
    String? openingHours,
  }) {
    return NearbyStore(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      logoUrl: logoUrl ?? this.logoUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isOpen: isOpen ?? this.isOpen,
      primaryColor: primaryColor ?? this.primaryColor,
      distanceKm: distanceKm ?? this.distanceKm,
      openingHours: openingHours ?? this.openingHours,
    );
  }

  factory NearbyStore.fromJson(Map<String, dynamic> json) {
    final rawDistance = json['distance'] ?? json['distanceKm'];
    double? distanceKm;
    if (rawDistance is num) {
      // Backend sometimes returns metres, sometimes km. Treat values >50 as
      // metres and convert; smaller numbers are already km.
      final value = rawDistance.toDouble();
      distanceKm = value > 50 ? value / 1000.0 : value;
    }

    return NearbyStore(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      logoUrl: (json['logoUrl'] ?? json['logo'] ?? '').toString(),
      latitude: (json['latitude'] ?? json['lat'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? json['lng'] ?? 0).toDouble(),
      isOpen: json['isOpen'] ?? true,
      primaryColor: (json['primaryColor'] ?? '#A9ED42').toString(),
      distanceKm: distanceKm,
      openingHours: json['openingHours']?.toString(),
    );
  }
}
