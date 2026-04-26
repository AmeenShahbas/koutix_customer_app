import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/location_state.dart';

/// Full-bleed view shown when location is not available.
/// Renders different copy and CTAs depending on [LocationStatus].
class PermissionView extends StatelessWidget {
  const PermissionView({
    super.key,
    required this.state,
    required this.onPrimary,
    required this.onSecondary,
  });

  final LocationState state;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    final config = _resolve(state.status);
    if (config == null) return const SizedBox.shrink();

    return Container(
      color: AppConstants.darkBackground,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppConstants.darkAccent.withValues(alpha: 0.12),
              border: Border.all(
                color: AppConstants.darkAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Icon(
              config.icon,
              size: 42,
              color: AppConstants.darkAccent,
            ),
          ).animate().scale(duration: 320.ms, curve: Curves.easeOutBack),
          const SizedBox(height: 22),
          Text(
            config.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppConstants.darkTextPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            state.errorMessage ?? config.body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.45,
              color: AppConstants.darkTextSecondary,
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onPrimary,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.darkAccent,
                foregroundColor: AppConstants.darkBackground,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                config.primaryLabel,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: onSecondary,
            child: Text(
              config.secondaryLabel,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: AppConstants.darkTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  _Config? _resolve(LocationStatus status) {
    switch (status) {
      case LocationStatus.denied:
        return const _Config(
          icon: Icons.location_off_rounded,
          title: 'Allow location access',
          body:
              'We need your location to show supermarkets near you and calculate accurate distances.',
          primaryLabel: 'Allow location',
          secondaryLabel: 'Continue without location',
        );
      case LocationStatus.deniedForever:
        return const _Config(
          icon: Icons.settings_rounded,
          title: 'Location permission required',
          body:
              'Location access is permanently disabled. Open Settings to grant Koutix access to your location.',
          primaryLabel: 'Open Settings',
          secondaryLabel: 'Continue without location',
        );
      case LocationStatus.serviceDisabled:
        return const _Config(
          icon: Icons.gps_off_rounded,
          title: 'GPS is turned off',
          body:
              'Please enable Location Services on your device so we can find stores near you.',
          primaryLabel: 'Open location settings',
          secondaryLabel: 'Continue without location',
        );
      case LocationStatus.error:
        return const _Config(
          icon: Icons.error_outline_rounded,
          title: 'Could not get your location',
          body: 'Something went wrong while detecting your location.',
          primaryLabel: 'Try again',
          secondaryLabel: 'Continue without location',
        );
      case LocationStatus.initial:
      case LocationStatus.requesting:
      case LocationStatus.granted:
        return null;
    }
  }
}

class _Config {
  const _Config({
    required this.icon,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.secondaryLabel,
  });
  final IconData icon;
  final String title;
  final String body;
  final String primaryLabel;
  final String secondaryLabel;
}
