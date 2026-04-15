# Store Filter Architecture Diagram

## System Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                        HOME SCREEN                              │
│                   (home_screen.dart)                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  App Bar                                               │    │
│  │  [Logo] Koutix          [Orders] [Logout]            │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                 │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  Promoted Carousel                                     │    │
│  │  [Store 1] [Store 2] [Store 3]                        │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                 │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  Map Section                                           │    │
│  │  🗺️  Shows all stores on map                           │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                 │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  FILTER SEGMENT (NEW) ✨                               │    │
│  │  ───────────────────────────────────────────────────   │    │
│  │  Stores Near You                                       │    │
│  │  ┌─────────────────────────────────────────────────┐   │    │
│  │  │ [All] │[Subscribed]│[Registered]                │   │    │
│  │  └─────────────────────────────────────────────────┘   │    │
│  │  (User selects filter)                                 │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                 │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  FILTERED STORE LIST (NEW) ✨                          │    │
│  │  ───────────────────────────────────                  │    │
│  │  [Store 1 .........................]                   │    │
│  │  [Store 2 .........................]                   │    │
│  │  [Store 3 .........................]                   │    │
│  │  (Shows stores based on selected filter)             │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## Data Flow Architecture

```
                    USER INTERACTION
                          │
                          ↓
         ┌─────────────────────────────────┐
         │  StoreFilterSegment Widget      │
         │  (store_filter_segment.dart)    │
         └────────────┬────────────────────┘
                      │ (User taps button)
                      ↓
         ┌─────────────────────────────────┐
         │ storeFilterTypeProvider         │
         │ (StateProvider<FilterType>)     │
         │                                 │
         │ State: FilterType.subscribed    │
         └────────────┬────────────────────┘
                      │ (State changes)
                      ↓
         ┌─────────────────────────────────┐
         │ filteredStoresProvider          │
         │ (FutureProvider<List<Store>>)   │
         │                                 │
         │ Watches:                        │
         │ - storeFilterTypeProvider       │
         │ - nearbyStoresProvider          │
         │ - subscribedStoresProvider      │
         │ - registeredStoresProvider      │
         └────────────┬────────────────────┘
                      │ (Recomputes)
                      ↓
         ┌─────────────────────────────────┐
         │ Returns: List<StoreModel>       │
         │                                 │
         │ if filter == ALL                │
         │   → nearbyStores                │
         │ if filter == SUBSCRIBED         │
         │   → subscribedStores            │
         │ if filter == REGISTERED         │
         │   → registeredStores            │
         └────────────┬────────────────────┘
                      │
                      ↓
         ┌─────────────────────────────────┐
         │ Home Screen (Consumer)          │
         │ Watches: filteredStoresProvider │
         │                                 │
         │ UI Rebuilds with filtered data  │
         └─────────────────────────────────┘
```

---

## Provider Dependency Graph

```
                    storeFilterTypeProvider
                           │
                ┌──────────┼──────────┐
                │          │          │
                ↓          ↓          ↓
         ┌────────┐ ┌─────────────┐ ┌──────────────┐
         │nearbyS │ │subscribed   │ │registeredS   │
         │Provider│ │StoresProvider│StoresProvider│
         └────┬───┘ └──────┬──────┘ └──────┬───────┘
              │            │               │
              │            │ (API Calls)   │
              │            │               │
              └────────────┼───────────────┘
                           │
                           ↓
               ┌─────────────────────────┐
               │ filteredStoresProvider  │ (Selector)
               │                         │
               │ Returns appropriate     │
               │ store list based on     │
               │ current filter type     │
               └────────┬────────────────┘
                        │
                        ↓
              ┌──────────────────────┐
              │  Home Screen         │
              │  Watches filtered    │
              │  Rebuilds with new   │
              │  store data          │
              └──────────────────────┘
```

---

## File Structure

```
lib/features/home/
│
├── screens/
│   └── home_screen.dart ⚡ MODIFIED
│       ├── Imports: store_providers, store_filter_segment
│       ├── Watches: filteredStoresProvider
│       ├── Integrates: StoreFilterSegment()
│       └── Uses: filteredAsync for store list
│
├── providers/
│   └── store_providers.dart ✨ NEW
│       ├── enum StoreFilterType
│       │   ├── all
│       │   ├── subscribed
│       │   └── registered
│       │
│       ├── storeFilterTypeProvider (StateProvider)
│       ├── subscribedStoresProvider (FutureProvider)
│       ├── registeredStoresProvider (FutureProvider)
│       ├── filteredStoresProvider (FutureProvider) ⭐ Main
│       ├── storesLoadingProvider (Provider)
│       └── storeCountsProvider (FutureProvider)
│
└── widgets/
    └── store_filter_segment.dart ✨ NEW
        └── StoreFilterSegment (ConsumerWidget)
            ├── Displays filter buttons
            ├── Handles tap events
            ├── Updates provider state
            └── Manages visual feedback
```

---

## State Transitions

```
Initial State:
┌──────────────────────────────────────┐
│ storeFilterTypeProvider: ALL          │
│ filteredStoresProvider: All stores    │
│ [All] button highlighted              │
└──────────────────────────────────────┘
         ↓ (User taps Subscribed)
┌──────────────────────────────────────┐
│ storeFilterTypeProvider: SUBSCRIBED   │
│ filteredStoresProvider: Loading...    │
│ [Subscribed] button highlighted       │
└──────────────────────────────────────┘
         ↓ (API response received)
┌──────────────────────────────────────┐
│ storeFilterTypeProvider: SUBSCRIBED   │
│ filteredStoresProvider: Subscribed    │
│ [Subscribed] button highlighted       │
│ Store list shows subscribed stores    │
└──────────────────────────────────────┘
```

---

## Component Interaction

```
StoreFilterSegment
    │
    ├─ Renders 3 GestureDetector buttons
    │  ├─ All
    │  ├─ Subscribed
    │  └─ Registered
    │
    ├─ Watches storeFilterTypeProvider
    │  └─ Updates visual state (highlight)
    │
    └─ On Tap:
       └─ Updates storeFilterTypeProvider
          └─ Triggers:
             └─ filteredStoresProvider recomputes
                └─ Home screen rebuilds
                   └─ Store list updates
```

---

## API Integration Layer

```
FRONTEND (Riverpod)              BACKEND (API)
─────────────────────────────────────────────
                │
    subscribedStoresProvider
         │
         ├─ Makes request:
         │  GET /stores/nearby
         │      ?lat=25.2048
         │      &lng=55.2708
         │      &radius=20
         │      &filter=subscribed  ← NEW PARAM
         │
         └─ Receives response:
            {
              "stores": [
                { "id": "...", "name": "..." },
                ...
              ]
            }
                │
                ↓
         Parsed to List<StoreModel>
                │
                ↓
         Returned to filteredStoresProvider
                │
                ↓
         UI updates


    registeredStoresProvider
         │
         ├─ Makes request:
         │  GET /stores/nearby
         │      ?lat=25.2048
         │      &lng=55.2708
         │      &radius=20
         │      &filter=registered  ← NEW PARAM
         │
         └─ (Same as subscribed)
```

---

## Caching Strategy

```
Riverpod Automatic Caching
─────────────────────────

nearbyStoresProvider
  ├─ Cached after first fetch
  ├─ Reused when filter = ALL
  └─ Invalidated on app restart

subscribedStoresProvider
  ├─ Cached after first fetch
  ├─ Reused when filter = SUBSCRIBED
  └─ Separate cache from others

registeredStoresProvider
  ├─ Cached after first fetch
  ├─ Reused when filter = REGISTERED
  └─ Separate cache from others

filteredStoresProvider
  ├─ Recomputes only when:
  │  ├─ storeFilterTypeProvider changes
  │  ├─ Source provider changes (all/subscribed/registered)
  │  └─ Manual refresh
  └─ Uses cached data from source
```

---

## Loading States

```
Filter Change Sequence:
─────────────────────

1. User taps "Subscribed"
   └─ storeFilterTypeProvider updates

2. filteredStoresProvider reacts
   └─ If not cached: isLoading = true
   └─ fetchStores() called

3. While loading:
   └─ storesLoadingProvider = true
   └─ UI shows shimmer/skeleton

4. Response received:
   └─ Data cached
   └─ isLoading = false
   └─ UI rebuilds with stores

5. Switch back to "All":
   └─ Data already cached
   └─ No loading (instant)
```

---

## Error Handling

```
Error Scenarios:
───────────────

1. Network Error
   ├─ API request fails
   ├─ Exception caught
   └─ Returns empty list []

2. Empty Response
   ├─ No stores match filter
   ├─ Returns [] naturally
   └─ UI shows "No stores found"

3. Parsing Error
   ├─ Invalid JSON from server
   ├─ Exception caught
   └─ Returns empty list []

4. Timeout
   ├─ Request takes too long
   ├─ Exception caught
   └─ Returns empty list []

All handled gracefully with fallbacks!
```

---

## Performance Considerations

```
Optimization Techniques:
──────────────────────

1. Separate Caches
   └─ Each filter has own cache
   └─ No wasted re-fetches

2. Lazy Loading
   └─ Only fetch when needed
   └─ Initially shows cached "all"

3. Selective Rebuilds
   └─ Only store list rebuilds
   └─ Map doesn't rebuild
   └─ App bar doesn't rebuild

4. Efficient Providers
   └─ Using select() where needed
   └─ Avoiding unnecessary watches

5. Const Widgets
   └─ Reduce memory allocations
   └─ Faster rebuilds
```

---

## Extension Points

```
Future Enhancements:
───────────────────

1. Add More Filters
   ├─ open: OpenStatus enum
   ├─ rating: 4+ stars only
   ├─ new: New stores
   └─ favorite: User favorites

2. Combine Filters
   ├─ subscribed AND open
   ├─ rating AND nearby
   └─ Multiple simultaneous

3. Sorting Options
   ├─ By distance
   ├─ By rating
   ├─ By name
   └─ By popularity

4. Search + Filter
   ├─ Combine text search
   ├─ With filter segments
   └─ Advanced queries

5. Persistence
   ├─ Save user preference
   ├─ Remember last filter
   └─ Across sessions
```

---

## Testing Strategy

```
Unit Tests:
──────────
✓ StoreFilterType enum values
✓ Provider logic (which stores returned)
✓ Error handling

Widget Tests:
────────────
✓ StoreFilterSegment renders
✓ Buttons respond to taps
✓ Visual state updates

Integration Tests:
──────────────────
✓ Complete filter flow
✓ API interaction
✓ Store list updates

End-to-End Tests:
─────────────────
✓ Manual testing on device
✓ Filter switching
✓ Data accuracy
```

---

## Summary

```
┌────────────────────────────────────────────┐
│         STORE FILTER ARCHITECTURE          │
├────────────────────────────────────────────┤
│                                            │
│  UI Layer:                                 │
│  ├─ StoreFilterSegment (buttons)           │
│  └─ Home Screen (list display)             │
│                                            │
│  State Layer:                              │
│  ├─ storeFilterTypeProvider (current)      │
│  └─ filteredStoresProvider (derived)       │
│                                            │
│  Data Layer:                               │
│  ├─ nearbyStoresProvider (all)             │
│  ├─ subscribedStoresProvider               │
│  └─ registeredStoresProvider               │
│                                            │
│  API Layer:                                │
│  └─ /stores/nearby with filter param       │
│                                            │
└────────────────────────────────────────────┘
```

**Clean, modular, and scalable!** ✨

