# Koutix Customer App

> Queue-free supermarket shopping — scan, pay, and walk out.

**Version:** 1.0.0  
**Developer:** AMEEN — Flutter Developer  
**Architecture:** Riverpod + GoRouter  
**Confidential:** Koutix Team Edition v6.1

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK ^3.9.2
- Dart ^3.9.2
- Android Studio / Xcode
- Firebase project configured

### Setup Steps

1. **Clone and install dependencies:**
   ```bash
   flutter pub get
   ```

2. **Firebase Setup:**
   - Place `google-services.json` in `android/app/`
   - Place `GoogleService-Info.plist` in `ios/Runner/`
   - Generate SHA keys: `cd android && ./gradlew signingReport`
   - Add SHA-1 and SHA-256 to Firebase Console
   - Enable **Phone Auth** in Firebase Console
   - Add reversed client ID to `ios/Runner/Info.plist` under `CFBundleURLSchemes`

3. **Google Maps:**
   - Enable Maps SDK for Android + iOS in Google Cloud Console
   - Restrict API key to app SHA-1 + bundle ID
   - Update `GOOGLE_MAPS_API_KEY` in `.env`
   - Android: key goes in `AndroidManifest.xml` meta-data (already configured)
   - iOS: Call `GMSServices.provideAPIKey` in `AppDelegate.swift`

4. **Environment Variables (`.env`):**
   ```env
   API_BASE_URL=https://api.koutix.com
   GOOGLE_MAPS_API_KEY=your_key_here
   API_CERT_PIN_PRIMARY=sha256/...
   API_CERT_PIN_BACKUP=sha256/...
   ```
   - Android emulator: `http://10.0.2.2:8080`
   - iOS simulator: `http://localhost:8080`

5. **Run:**
   ```bash
   flutter run
   ```

---

## 📁 Project Structure

```
lib/
├── main.dart                          # Firebase + Hive + Riverpod init
├── app.dart                           # GoRouter + theme + FCM handling
├── core/
│   ├── constants/app_constants.dart    # Design tokens, endpoints, config
│   ├── network/dio_client.dart         # Dio + Firebase token interceptor
│   ├── security/secure_storage.dart    # flutter_secure_storage wrapper
│   ├── theme/
│   │   ├── app_theme.dart             # Dark + store-branded ThemeData
│   │   └── store_theme_provider.dart  # Riverpod StateProvider
│   ├── utils/formatters.dart          # Price, date, distance formatters
│   └── providers/app_providers.dart   # Top-level Riverpod providers
├── router/app_router.dart             # GoRouter config + auth guard
└── features/
    ├── auth/screens/
    │   ├── phone_screen.dart          # Phone number + country code
    │   ├── otp_screen.dart            # 6-digit OTP verification
    │   └── profile_setup_screen.dart  # First-time name setup
    ├── home/screens/
    │   └── home_screen.dart           # Carousel + map + store list
    ├── store/screens/
    │   └── store_detail_screen.dart   # Store info + action buttons
    ├── catalog/screens/
    │   ├── catalog_screen.dart        # Products + search + categories
    │   └── product_detail_screen.dart # Product info + add to cart
    ├── scan/screens/
    │   ├── scan_screen.dart           # Barcode scanner + running total
    │   └── scan_cart_screen.dart      # Cart review + VAT breakdown
    ├── checkout/screens/
    │   ├── checkout_screen.dart       # Order summary + pay button
    │   ├── payment_webview_screen.dart # Payment gateway WebView
    │   └── order_success_screen.dart  # Success + QR + receipt download
    └── orders/
        ├── screens/
        │   ├── orders_screen.dart     # Order history list
        │   └── order_detail_screen.dart # Full order details
        └── utils/
            └── receipt_generator.dart  # Offline PDF receipt generator
```

---

## 🎨 Design System

### Context A — Home / Discovery (Dark Premium)
| Token              | Value                        |
|-------------------|------------------------------|
| Background        | `#050505`                    |
| Surface           | `#111111`                    |
| Accent            | `#A9ED42`                    |
| Text Primary      | `#FFFFFF`                    |
| Text Secondary    | `rgba(255,255,255,0.6)`      |
| Card Border       | `rgba(255,255,255,0.08)`     |

### Context B — Inside Store (White Clean)
| Token              | Value                        |
|-------------------|------------------------------|
| Background        | `#FFFFFF`                    |
| Surface           | `#F8F9FA`                    |
| Border            | `#E5E7EB`                    |
| Text Primary      | `#111111`                    |
| Text Secondary    | `#6B7280`                    |
| Accent            | `store.primaryColor`         |

---

## 🔒 Security Measures

- **Auth tokens**: `flutter_secure_storage` — NEVER SharedPreferences
- **Hive encryption**: AES key from flutter_secure_storage
- **API auth**: Fresh `getIdToken()` before every request via Dio interceptor
- **Certificate pinning**: On API domain with primary + backup pins
- **No secrets in client**: Payment `publicKey` only, from `GET /stores/:id`
- **Screenshot protection**: Checkout + order success screens
- **Release builds**: `--obfuscate --split-debug-info`

---

## 🔔 Push Notifications (FCM)

| Event       | Message                                                |
|-------------|-------------------------------------------------------|
| `confirmed` | Your order is confirmed! We are preparing it now.     |
| `ready`     | Your order is ready. Walk straight out — no queue!    |
| `delivered` | Payment confirmed! You are all set. No waiting!       |

- **Foreground**: Animated overlay banner, auto-dismiss 3s
- **Background**: System notification
- **Tap**: Navigate to order detail

---

## 📱 Release Build

```bash
flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
flutter build ipa --release --obfuscate --split-debug-info=build/app/outputs/symbols
```

---

## 📋 Backend Requirements

Get from the backend team:
- `google-services.json` / `GoogleService-Info.plist`
- API base URL
- Payment keys are per-store (backend provides `publicKey` via `GET /stores/:id`)

---

*Koutix Team Edition v6.1 · Confidential*
