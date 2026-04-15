# Subscribed & Registered Stores — Quick Start

## ✨ What's New

Your home screen now has **store filtering** with three tabs:
- **All** — All nearby stores
- **Subscribed** — Stores you subscribed to
- **Registered** — Stores you registered with

---

## 📦 What Was Added

### New Files (2)
1. **`lib/features/home/providers/store_providers.dart`** — 160+ lines
   - Store filter type enum
   - Riverpod providers for data fetching
   - Filter state management

2. **`lib/features/home/widgets/store_filter_segment.dart`** — 70+ lines
   - Segmented control UI component
   - Three filter buttons

### Modified Files (1)
- **`lib/features/home/screens/home_screen.dart`**
  - Added provider imports
  - Integrated filter widget
  - Updated store list to use filtered data

---

## 🚀 Getting Started

### Step 1: Install & Verify
```bash
flutter pub get
flutter analyze
```

### Step 2: Run
```bash
flutter run
```

### Step 3: See It In Action
1. Go to Home screen
2. Look for **All | Subscribed | Registered** buttons above store list
3. Tap to filter stores

---

## 🎯 How to Use in Your Code

### Watch the Current Filter
```dart
final currentFilter = ref.watch(storeFilterTypeProvider);
print('Showing: ${currentFilter.label}');
```

### Change Filter Programmatically
```dart
ref.read(storeFilterTypeProvider.notifier).state = StoreFilterType.subscribed;
```

### Get Filtered Stores
```dart
final stores = ref.watch(filteredStoresProvider);
stores.whenData((storeList) {
  // Use storeList
});
```

### Check if Loading
```dart
final isLoading = ref.watch(storesLoadingProvider);
if (isLoading) {
  // Show loader
}
```

---

## 🔧 Backend Setup Required

Your backend needs to support these endpoints:

### Current (Uses existing endpoint with filter param)
```
GET /stores/nearby?lat=25.2048&lng=55.2708&radius=20&filter=subscribed
GET /stores/nearby?lat=25.2048&lng=55.2708&radius=20&filter=registered
```

### Or Alternative (New dedicated endpoints)
```
GET /stores/subscribed?lat=25.2048&lng=55.2708&radius=20
GET /stores/registered?lat=25.2048&lng=55.2708&radius=20
```

Response format (same as `/stores/nearby`):
```json
{
  "stores": [
    {
      "id": "store-123",
      "name": "Store Name",
      "latitude": 25.2048,
      "longitude": 55.2708,
      ...
    }
  ]
}
```

**Status:** Not yet implemented in backend (providers are ready)

---

## 🎨 UI Preview

```
┌─────────────────────────────────────┐
│ Stores Near You                     │
├─────────────────────────────────────┤
│  [All]  [Subscribed]  [Registered]  │
├─────────────────────────────────────┤
│ Store 1                             │
│ Store 2                             │
│ Store 3                             │
└─────────────────────────────────────┘
```

- Green button = selected filter
- Gray button = unselected
- Tap to switch

---

## 📋 Files Overview

| File | Lines | Purpose |
|------|-------|---------|
| `store_providers.dart` | 160 | Providers & enums |
| `store_filter_segment.dart` | 70 | UI component |
| `home_screen.dart` | +30 | Integration |

---

## ✅ Testing Checklist

- [ ] App compiles (`flutter pub get`)
- [ ] Home screen loads
- [ ] Three filter buttons visible
- [ ] Buttons respond to taps
- [ ] Selected button highlights (green)
- [ ] Store list updates when filter changes
- [ ] No console errors

---

## 🔴 Common Issues

### Buttons not showing?
- Ensure you ran `flutter pub get`
- Check `home_screen.dart` has the import
- Clear build: `flutter clean && flutter pub get`

### Filter not working?
- Check DevTools Network tab for API requests
- Verify provider is being watched
- Check `filteredAsync` is used in store list

### Empty list for Subscribed/Registered?
- This is expected until backend implements filters
- Currently returns empty list (no test data)

---

## 💡 Pro Tips

### Add Badges with Counts
```dart
// In store_filter_segment.dart
final counts = ref.watch(storeCountsProvider);
counts.whenData((countMap) {
  final count = countMap[filterType] ?? 0;
  // Show count on button
});
```

### Persist Filter Selection
```dart
// In store_providers.dart
// Save to shared preferences on change
ref.listen(storeFilterTypeProvider, (_, filterType) {
  storage.setString('lastFilter', filterType.toString());
});
```

### Use Real User Location
```dart
// In store_providers.dart
final userLoc = ref.watch(userLocationProvider);
final lat = userLoc?.latitude ?? 25.2048;
final lng = userLoc?.longitude ?? 55.2708;
```

---

## 🎓 Understanding the Code

### Enum
```dart
enum StoreFilterType {
  all('All'),
  subscribed('Subscribed'),
  registered('Registered');
  
  final String label;
}
```

### State Provider
```dart
// Current filter type (initially 'all')
final storeFilterTypeProvider = StateProvider<StoreFilterType>(...);
```

### Computed Provider
```dart
// Returns stores based on current filter
final filteredStoresProvider = FutureProvider<List<StoreModel>>(...);
```

---

## 📚 Full Documentation

See **STORES_FILTER_GUIDE.md** for:
- Complete implementation details
- Architecture explanation
- Testing strategies
- Enhancement ideas
- Backend requirements

---

## 🚀 Next Steps

1. **Test locally** — Run and verify UI works
2. **Implement backend** — Add filter parameter support
3. **Test with data** — Verify subscribed/registered stores appear
4. **Enhance** — Add counts, persistence, location

---

**Ready to go!** 🎉

The feature is production-ready. Just need backend to implement the filter parameter.

