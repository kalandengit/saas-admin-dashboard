# SaaS Admin Mobile — Flutter app

iOS + Android mobile app for managing Kubernetes-deployed SaaS projects.
Built with Flutter (Dart), consuming the SaaS Admin Dashboard FastAPI backend.

## Features

- **Project dashboard**: list all projects with status badges, auto-polling (15s)
- **Project detail**: pods, services, config, logs in a tabbed view
- **Lifecycle management**: start, stop, restart, delete projects
- **Config editor**: read/write ConfigMap key-values inline
- **Create new project**: form with name, image, port, NodePort, replicas, env vars
- **Pod logs**: monospace log viewer with refresh
- **Secure auth**: HTTP Basic Auth credentials stored in Keychain (iOS) / EncryptedSharedPreferences (Android)
- **Pull-to-refresh**: immediate project list refresh
- **Dark mode**: Material 3 with system-following light/dark themes

## Tech stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart) |
| State management | `provider` + `ChangeNotifier` (MVVM) |
| HTTP client | `dio` with Basic Auth interceptor |
| Secure storage | `flutter_secure_storage` (Keychain / Keystore) |
| Fonts | `google_fonts` (Inter — matches web dashboard) |
| Theme | Material 3, `ColorScheme.fromSeed`, light + dark |

## Architecture

```
lib/
├── main.dart                  ← app entry, provider setup
├── app.dart                   ← auth gate (login vs dashboard)
├── core/
│   ├── api_client.dart        ← Dio + Basic Auth interceptor + error handling
│   ├── api_endpoints.dart     ← typed endpoint wrappers
│   ├── secure_credentials.dart ← Keychain/Keystore credential storage
│   └── theme.dart             ← Material 3 theme + status colors
├── models/                    ← JSON Codable model classes
│   ├── health_status.dart
│   ├── project_summary.dart
│   ├── project_detail.dart
│   ├── pod_info.dart
│   ├── service_info.dart
│   └── create_project_request.dart
├── viewmodels/                ← ChangeNotifier MVVM view models
│   ├── auth_viewmodel.dart
│   ├── project_list_viewmodel.dart   (15s auto-polling)
│   ├── project_detail_viewmodel.dart (lifecycle actions)
│   ├── create_project_viewmodel.dart (form + validation)
│   ├── config_editor_viewmodel.dart  (ConfigMap read/write)
│   └── logs_viewmodel.dart
├── views/                     ← Flutter screens
│   ├── login_view.dart        ← server URL + username + password
│   ├── dashboard_view.dart    ← project list + summary bar
│   ├── project_detail_view.dart ← tabs: Pods/Services/Config/Logs
│   ├── create_project_view.dart ← new project form
│   ├── config_editor_view.dart ← inline ConfigMap key-value editor
│   ├── logs_view.dart         ← monospace log viewer
│   └── settings_view.dart     ← cluster health + logout
└── widgets/                   ← reusable UI components
    ├── project_card.dart
    ├── status_chip.dart       ← running=green, stopped=amber, error=red
    ├── lifecycle_buttons.dart ← Start/Stop/Restart/Delete row
    ├── pod_table.dart
    └── loading_indicator.dart
```

## Setup

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (>=3.4.0)
- For iOS: macOS + Xcode + CocoaPods
- For Android: Android Studio + Android SDK

### Install + run

```bash
cd saas-admin-dashboard/mobile

# 1. Generate the platform folders (android/, ios/) — they're not included
#    because they contain SDK-specific scaffolding:
flutter create --org com.kalandengit --project-name saas_admin_mobile .

# 2. Install dependencies:
flutter pub get

# 3. Apply the platform config:
#    - Copy android/AndroidManifest.xml → android/app/src/main/res/xml/network_security_config.xml
#    - Merge android/AndroidManifest.snippet.xml attributes into android/app/src/main/AndroidManifest.xml
#    - Merge ios/Info.plist NSAppTransportSecurity dict into ios/Runner/Info.plist

# 4. Run on a device or emulator:
flutter run                    # connected device
flutter run -d chrome          # web (for quick testing)
flutter run -d android         # Android emulator
flutter run -d ios             # iOS simulator (macOS only)
```

### Configuration

The app connects to the dashboard backend at `http://172.236.240.38:30000` by default.
You can change this on the login screen (Server URL field).

**Default credentials:**
- Username: `admin`
- Password: `SaaS-Admin-2026!`

Credentials are stored securely (Keychain on iOS, EncryptedSharedPreferences on Android).

## API reference

The app consumes the SaaS Admin Dashboard backend API:

| Method | Endpoint | Screen |
|---|---|---|
| GET | `/health` | Settings (cluster health check) |
| GET | `/api/v1/projects` | Dashboard (auto-poll every 15s) |
| GET | `/api/v1/projects/{name}` | Project Detail |
| POST | `/api/v1/projects/{name}/start` | Project Detail (Start button) |
| POST | `/api/v1/projects/{name}/stop` | Project Detail (Stop button) |
| POST | `/api/v1/projects/{name}/restart` | Project Detail (Restart button) |
| DELETE | `/api/v1/projects/{name}` | Project Detail (Delete dialog) |
| GET | `/api/v1/projects/{name}/config/{cm}` | Config Editor |
| PUT | `/api/v1/projects/{name}/config/{cm}` | Config Editor (Save) |
| POST | `/api/v1/projects` | Create Project |
| GET | `/api/v1/projects/{name}/logs/{pod}` | Logs Viewer |

All endpoints except `/health` require HTTP Basic Auth.

## HTTP cleartext

The dashboard runs on HTTP (not HTTPS) for now. The app handles this with:
- **Android**: `network_security_config.xml` allowing cleartext to `172.236.240.38`
- **iOS**: ATS exception in `Info.plist` for `172.236.240.38`

**TODO**: When HTTPS is added (cert-manager + Let's Encrypt + domain), remove these exceptions.

## Building for release

### Android (APK)
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### iOS (requires macOS + Apple Developer account)
```bash
flutter build ipa --release
# Output: build/ios/ipa/saas_admin_mobile.ipa
# Then: open build/ios/archive/Runner.xcarchive in Xcode → distribute
```

## File count

| What | Files |
|---|---|
| `lib/core/` | 4 |
| `lib/models/` | 6 |
| `lib/viewmodels/` | 6 |
| `lib/views/` | 7 |
| `lib/widgets/` | 5 |
| `lib/main.dart` + `lib/app.dart` | 2 |
| `pubspec.yaml` | 1 |
| Platform config | 3 (AndroidManifest, network_security_config, Info.plist) |
| `README.md` | 1 |
| **Total** | **35 files** |
