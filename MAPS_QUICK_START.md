# OpenStreetMap Migration — Quick Start

## Installation

```bash
# 1. Update dependencies
flutter pub get

# 2. Build runner (if needed for code generation)
flutter pub run build_runner build
```

## Verify Installation

```bash
# Check that flutter_map and latlong2 are installed
flutter pub list

# Run the app
flutter run
```

## Key Files at a Glance

| File | Purpose | Type |
|------|---------|------|
| `pubspec.yaml` | Dependencies: flutter_map, latlong2 | Config |
| `lib/features/maps/domain/models/marker_model.dart` | Marker data model | Domain |
| `lib/features/maps/presentation/providers/map_controller_provider.dart` | Riverpod state | Provider |
| `lib/features/maps/presentation/widgets/store_marker.dart` | Custom store marker UI | Widget |
| `lib/features/maps/presentation/widgets/user_location_marker.dart` | Animated location marker | Widget |
| `lib/features/maps/presentation/screens/nearby_map_screen.dart` | Full-screen map view | Screen |
| `lib/features/home/screens/home_screen.dart` | Updated with flutter_map | Modified |

## Most Important Changes

### 1. Home Screen Map Widget (`_StoreMap`)

**Before:**
```dart
GoogleMap(
  initialCameraPosition: CameraPosition(target: initialPosition, zoom: 13),
  markers: markers,
)
```

**After:**
```dart
FlutterMap(
  options: MapOptions(
    initialCenter: initialPosition,
    initialZoom: 13.0,
  ),
  children: [
    TileLayer(
      urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
      subdomains: const ['a', 'b', 'c'],
    ),
    MarkerLayer(markers: storeMarkers),
  ],
)
```

### 2. Marker Creation

**Before:**
```dart
Marker(
  markerId: MarkerId(store.id),
  position: LatLng(lat, lng),
  infoWindow: InfoWindow(title: store.name),
)
```

**After:**
```dart
Marker(
  point: LatLng(lat, lng),
  width: 44,
  height: 44,
  child: _CompactStoreMarker(store: store),
)
```

## State Management (Riverpod)

### Watch Map State
```dart
final selectedStore = ref.watch(selectedStoreIdProvider);
final mapCenter = ref.watch(mapCenterProvider);
final mapZoom = ref.watch(mapZoomProvider);
```

### Update Map State
```dart
// Select a store and animate to it
final selectStore = ref.read(selectStoreProvider);
selectStore('store-123', LatLng(25.2048, 55.2708));

// Reset selection
ref.read(resetSelectedStoreProvider)();
```

## Testing Checklist

- [ ] Run on Web
  ```bash
  flutter run -d chrome
  ```
- [ ] Run on Android
  ```bash
  flutter run -d emulator-5554
  ```
- [ ] Run on iOS
  ```bash
  flutter run -d ios
  ```
- [ ] Test tap on markers
- [ ] Test store list navigation
- [ ] Test location permission request
- [ ] Verify no console errors on Web

## Common Issues

### Issue: "Target of URI doesn't exist"
**Solution:** Run `flutter pub get` to fetch dependencies. Errors disappear after pub get completes.

### Issue: "Map shows blank on Web"
**Solution:** Check:
1. Internet connectivity
2. Browser allows tile downloads
3. No CORS errors in DevTools Console

### Issue: "Markers don't appear"
**Solution:** Verify:
1. Stores have valid latitude/longitude (between -90 and 90, -180 and 180)
2. Initial map center is reasonable
3. Zoom level is between 2 and 18

### Issue: "App crashes on location permission"
**Solution:** Ensure:
1. AndroidManifest.xml has location permissions
2. Info.plist has location privacy description (iOS)
3. Permission.location.request() is awaited

## Running Full-Screen Map (Optional)

To test the full-screen `NearbyMapScreen`:

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => NearbyMapScreen(stores: storesList),
  ),
);
```

Or update router:

```dart
GoRoute(
  path: '/maps/nearby/:storeId',
  builder: (context, state) {
    final storeId = state.pathParameters['storeId']!;
    return NearbyMapScreen(stores: storesList);
  },
)
```

## Performance Tips

1. **Limit visible markers** — For 50+ stores, consider clustering
2. **Cache tiles** — flutter_map automatically caches tiles
3. **Lazy load** — Only load nearby stores via API
4. **Optimize images** — Store logos should be <50KB

## Next Steps

1. ✅ Run `flutter pub get`
2. ✅ Test on all platforms
3. ✅ Verify markers and interactions work
4. ✅ Check no console errors on Web
5. 🔲 (Optional) Add marker clustering
6. 🔲 (Optional) Add custom tile layer switching

---

**Need more details?** See `MAPS_MIGRATION.md` for comprehensive guide.
