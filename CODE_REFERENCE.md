# Code Reference — OpenStreetMap Implementation

## Quick Copy-Paste Examples

### 1. Using Map State in Your Widget

```dart
// Watch and react to map state changes
final selectedStoreId = ref.watch(selectedStoreIdProvider);
final mapCenter = ref.watch(mapCenterProvider);
final mapZoom = ref.watch(mapZoomProvider);

// Build UI based on map state
if (selectedStoreId != null) {
  // Highlight selected store
  _scrollToStore(selectedStoreId);
}
```

### 2. Select a Store (Animate Map)

```dart
void _onStoreTapped(StoreModel store) {
  // Get the select function from Riverpod
  final selectStore = ref.read(selectStoreProvider);
  
  // Call it with store ID and location
  selectStore(
    store.id,
    LatLng(store.latitude, store.longitude),
  );
}
```

### 3. Reset Map Selection

```dart
void _resetMapSelection() {
  final resetSelected = ref.read(resetSelectedStoreProvider);
  resetSelected();
}
```

### 4. Update User Location

```dart
Future<void> _updateUserLocation() async {
  // Get location (you'd use geolocator or similar)
  final latitude = 25.2048;
  final longitude = 55.2708;
  
  // Update provider
  ref.read(userLocationProvider.notifier).state = 
      LatLng(latitude, longitude);
}
```

### 5. Create Marker from Store

```dart
// Convert store to flutter_map marker
final marker = Marker(
  point: LatLng(store.latitude, store.longitude),
  width: 44,
  height: 44,
  child: GestureDetector(
    onTap: () => _onStoreTapped(store),
    child: _CompactStoreMarker(store: store),
  ),
);
```

### 6. Using the Full-Screen Map

```dart
// In your route handler or button
void _showMapScreen() {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => NearbyMapScreen(stores: storesList),
    ),
  );
}

// Or with go_router
context.push(
  '/maps/nearby',
  extra: {'stores': storesList},
);
```

---

## Common Patterns

### Pattern 1: Synchronize Map with List

```dart
// When user taps item in list
void _selectStoreFromList(StoreModel store) {
  final selectStore = ref.read(selectStoreProvider);
  selectStore(store.id, LatLng(store.latitude, store.longitude));
}

// When user taps marker on map
void _selectStoreFromMap(String storeId, LatLng position) {
  final selectStore = ref.read(selectStoreProvider);
  selectStore(storeId, position);
  
  // Optionally scroll list to selected store
  _scrollListToStore(storeId);
}

// Build UI that reacts to selection
final selectedId = ref.watch(selectedStoreIdProvider);
bool isSelected = store.id == selectedId;
```

### Pattern 2: Conditional Marker Rendering

```dart
// Show different markers based on condition
MarkerLayer(
  markers: stores
      .where((store) => 
          store.isOpen // Only show open stores
      )
      .map((store) => Marker(
            point: LatLng(store.latitude, store.longitude),
            width: 44,
            height: 44,
            child: StoreMarker(
              store: store,
              isSelected: store.id == ref.watch(selectedStoreIdProvider),
              onTap: () => _onStoreTapped(store),
            ),
          ))
      .toList(),
)
```

### Pattern 3: Map Animation

```dart
// Animate map to specific location
void _animateToStore(StoreModel store) {
  final mapController = ref.read(mapControllerProvider);
  
  mapController.move(
    LatLng(store.latitude, store.longitude),
    15.0, // Zoom level
  );
}

// Note: For home_screen._StoreMap, we don't have a controller
// But you can add one using MapController() if needed
```

### Pattern 4: Error Handling

```dart
// Safe marker creation with fallbacks
try {
  final markers = stores.map((store) {
    if (store.latitude == 0 || store.longitude == 0) {
      // Skip stores with invalid coords
      return null;
    }
    return Marker(
      point: LatLng(store.latitude, store.longitude),
      width: 44,
      height: 44,
      child: _CompactStoreMarker(store: store),
    );
  }).whereType<Marker>().toList();
} catch (e) {
  debugPrint('Error creating markers: $e');
  return [];
}
```

---

## Widget Integration Examples

### Using StoreMarker in Custom Widget

```dart
class MyCustomMarker extends StatelessWidget {
  final StoreModel store;
  final bool isSelected;
  
  const MyCustomMarker({
    required this.store,
    this.isSelected = false,
  });
  
  @override
  Widget build(BuildContext context) {
    return StoreMarker(
      store: store,
      isSelected: isSelected,
      onTap: () => context.push('/store/${store.id}'),
    );
  }
}
```

### Using UserLocationMarker in Custom Widget

```dart
class MyLocationDisplay extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userLocation = ref.watch(userLocationProvider);
    
    if (userLocation == null) {
      return const Text('Location unavailable');
    }
    
    return UserLocationMarker(
      radius: 50, // Accuracy radius in pixels
    );
  }
}
```

---

## Riverpod Patterns

### Watch Multiple State Values

```dart
// Watch multiple providers at once
ref.watch(mapCenterProvider.select((center) => center.latitude));

// Or watch them all together
final mapState = (
  center: ref.watch(mapCenterProvider),
  zoom: ref.watch(mapZoomProvider),
  selectedStore: ref.watch(selectedStoreIdProvider),
);
```

### Computed Provider (Future)

```dart
// Create a derived provider
final selectedStoreProvider = Provider((ref) {
  final selectedId = ref.watch(selectedStoreIdProvider);
  final stores = ref.watch(nearbyStoresProvider);
  
  if (selectedId == null) return null;
  return stores.valueOrNull?.firstWhere(
    (s) => s.id == selectedId,
  );
});
```

### Effect (Side Effects)

```dart
// Update map center when user location changes
ref.listen(userLocationProvider, (previous, next) {
  if (next != null && previous == null) {
    // User location just became available
    ref.read(mapCenterProvider.notifier).state = next;
  }
});
```

---

## FlutterMap Configuration Examples

### Custom Tile Layer (Mapbox)

```dart
// Use Mapbox instead of OpenStreetMap
TileLayer(
  urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/streets-v12/static/{x},{y},{z}/600x400@2x?access_token=YOUR_TOKEN',
  subdomains: const ['a', 'b', 'c'],
  userAgentPackageName: 'com.koutix.customer',
)
```

### Custom Tile Layer (Stamen)

```dart
TileLayer(
  urlTemplate: 'https://stamen-tiles.a.ssl.fastly.net/terrain/{z}/{x}/{y}.png',
  subdomains: const ['a', 'b', 'c'],
  userAgentPackageName: 'com.koutix.customer',
)
```

### Zoom Controls

```dart
FlutterMap(
  options: MapOptions(
    initialCenter: initialCenter,
    initialZoom: 13.0,
    minZoom: 5.0,   // Can't zoom out more
    maxZoom: 18.0,  // Can't zoom in more
  ),
  children: [
    // ... tiles and markers
    
    // Add zoom buttons (optional)
    RichAttributionWidget(
      attributions: [
        TextSourceAttribution('OpenStreetMap'),
      ],
    ),
  ],
)
```

---

## Data Model Examples

### Create Marker from API Response

```dart
// Convert API response to MarkerModel
MarkerModel.fromJson(Map<String, dynamic> json) {
  return MarkerModel(
    id: json['id'] ?? '',
    title: json['name'] ?? 'Unnamed Store',
    subtitle: json['address'],
    position: LatLng(
      (json['latitude'] ?? 0).toDouble(),
      (json['longitude'] ?? 0).toDouble(),
    ),
    iconUrl: json['logoUrl'],
    color: json['primaryColor'] ?? '#A9ED42',
    metadata: StoreModel.fromJson(json),
  );
}
```

### Copy and Modify Marker

```dart
final marker = MarkerModel(
  id: 'store-123',
  title: 'Carrefour',
  position: LatLng(25.2, 55.3),
);

// Create modified copy
final updatedMarker = marker.copyWith(
  title: 'Carrefour - Dubai Mall',
  position: LatLng(25.21, 55.31),
);
```

---

## Performance Tips

### Limit Rendered Markers

```dart
// Only render nearby markers (filter by distance)
MarkerLayer(
  markers: stores
      .where((store) {
        // Calculate distance
        final distance = calculateDistance(
          userLocation,
          LatLng(store.latitude, store.longitude),
        );
        return distance < 50; // 50km radius
      })
      .map((store) => Marker(
            point: LatLng(store.latitude, store.longitude),
            width: 44,
            height: 44,
            child: _CompactStoreMarker(store: store),
          ))
      .toList(),
)
```

### Use Const Constructors

```dart
// ✅ Good - const reduces rebuild overhead
const UserLocationMarker(radius: 20);

// ❌ Avoid - forces rebuild
UserLocationMarker(radius: 20);
```

### Memoize Expensive Computations

```dart
// Use select() to prevent unnecessary rebuilds
final visibleStores = ref.watch(
  nearbyStoresProvider.select((stores) =>
    stores.valueOrNull?.where((s) => s.isOpen).toList() ?? []
  ),
);
```

---

## Testing Patterns (Future)

### Unit Test Marker Model

```dart
test('MarkerModel creates with correct values', () {
  final marker = MarkerModel(
    id: 'test',
    title: 'Test Store',
    position: LatLng(25.2, 55.3),
  );
  
  expect(marker.id, equals('test'));
  expect(marker.position.latitude, equals(25.2));
});

test('MarkerModel copyWith creates new instance', () {
  final m1 = MarkerModel(id: 'test', ...);
  final m2 = m1.copyWith(title: 'New Title');
  
  expect(m1.title, isNot(equals(m2.title)));
});
```

### Widget Test Store Marker

```dart
testWidgets('StoreMarker displays store logo', (WidgetTester tester) async {
  const storeMarker = StoreMarker(
    store: testStore,
    onTap: () {},
  );
  
  await tester.pumpWidget(MaterialApp(home: storeMarker));
  
  expect(find.byType(CachedNetworkImage), findsOneWidget);
});
```

---

## Debugging Tips

### Log Marker Updates

```dart
ref.listen(selectedStoreIdProvider, (previous, next) {
  debugPrint('Selected store changed: $previous → $next');
});

ref.listen(mapCenterProvider, (previous, next) {
  debugPrint('Map moved to: ${next.latitude}, ${next.longitude}');
});
```

### Inspect Marker Positions

```dart
// Add debugging markers
List<Marker> debugMarkers = stores.map((store) {
  return Marker(
    point: LatLng(store.latitude, store.longitude),
    width: 44,
    height: 44,
    child: Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.red),
      ),
      child: Center(
        child: Text(
          store.id,
          style: const TextStyle(color: Colors.red, fontSize: 10),
        ),
      ),
    ),
  );
}).toList();
```

### Check Coordinates

```dart
// Verify stores have valid lat/lng
for (var store in stores) {
  assert(
    store.latitude >= -90 && store.latitude <= 90,
    'Invalid latitude: ${store.latitude}',
  );
  assert(
    store.longitude >= -180 && store.longitude <= 180,
    'Invalid longitude: ${store.longitude}',
  );
  debugPrint('✅ ${store.name}: ${store.latitude}, ${store.longitude}');
}
```

---

## Migration Checklist for Existing Code

### Before
```dart
// Google Maps imports
import 'package:google_maps_flutter/google_maps_flutter.dart';

// Creating markers
Marker(
  markerId: MarkerId(store.id),
  position: LatLng(lat, lng),
  infoWindow: InfoWindow(title: store.name),
)

// Map widget
GoogleMap(
  initialCameraPosition: CameraPosition(target: pos, zoom: 13),
  markers: markers,
)
```

### After
```dart
// flutter_map imports
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

// Creating markers
Marker(
  point: LatLng(lat, lng),
  width: 44,
  height: 44,
  child: _CompactStoreMarker(store: store),
)

// Map widget
FlutterMap(
  options: MapOptions(initialCenter: pos, initialZoom: 13),
  children: [
    TileLayer(...),
    MarkerLayer(markers: markers),
  ],
)
```

---

## References

- **flutter_map Docs:** https://flutter-map.dev/
- **latlong2 Package:** https://pub.dev/packages/latlong2
- **OpenStreetMap:** https://www.openstreetmap.org/
- **Riverpod Docs:** https://riverpod.dev/

---

Last Updated: April 2026
Status: ✅ Production Ready

