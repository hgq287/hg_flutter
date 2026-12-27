# hg_flutter

A clean, production-ready Flutter starter template. It gives you a clear feature-sliced architecture, warm editorial Light and Obsidian Dark themes, custom SVG icons and brand logo, live English and Vietnamese localization, resilient networking with single-flight token refresh, and a stateful local mock backend.

## What is inside

- **Flutter 3.50.4 / Dart 3.14.4** with Riverpod 3, GoRouter 18, Dio 5, and `material_ui`
- **Clean feature-sliced architecture**: `lib/core/`, `lib/shared/`, `lib/features/`, `lib/app/` with automated architecture boundary tests
- **Visual design system**: Warm editorial Light theme (`#F7F6F3` / `#FFFFFF` / `#A66E24`) and Obsidian Dark theme (`#0D0F12` / `#15181E` / `#E2A854`), with System / Light / Dark switching persisted in storage
- **SVG icons & brand assets**: 30 crisp SVG icons via `flutter_svg`, verbatim `hg` SVG brand logo (`assets/brand/hg-logo.svg`), 3 custom SVG onboarding illustrations, and real generated iOS & Android app icons and launch screens
- **Live i18n**: Full English (`en`) and Vietnamese (`vi`) translations with instant runtime switching
- **Networking & auth**: Dio client with 15s timeouts, single-flight token refresh, GET retry with backoff, typed `AppError`, secure token storage, and `hgapp://` deep linking
- **Production core services**:
  - **Telemetry**: `CrashReporter`, `AnalyticsTracker`, and a 50-event `TelemetryBuffer` wired into Flutter error boundaries and route observer
  - **Remote Config & App Gate**: `GET /v1/app/config` with semver checks and Force Update / Maintenance gate screen
  - **Push Notifications Adapter**: `PushNotificationAdapter`, mock adapter, `/v1/devices` registration, and deep-link tap routing
  - **Biometric App Lock**: `local_auth` adapter + foreground resume lock overlay
  - **Hidden Developer Menu**: Tap App Version 5 times in Settings (debug builds only) for API override, live feature flags, gate simulator, onboarding reset, push deep-link test, telemetry viewer, storage key inspector, and error boundary test
- **Local mock backend**: Zero-dependency stateful server on port `4106`, OpenAPI 3.1 spec, Postman Collection v2.1 + environments, and contract test suite

## Quick start

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Start the local mock API

```bash
make mock
# Runs on http://localhost:4106
```

Demo accounts (password `Password123!`):
- `demo@example.com` (seeded items and notifications)
- `locked@example.com` (locked account, HTTP 423)
- `empty@example.com` (empty workspace)

### 3. Run the app

```bash
make run-dev
# or: flutter run --flavor dev --dart-define=FLAVOR=dev
```

## Useful commands

```bash
make analyze        # Run flutter analyze --fatal-infos
make format-check   # Check Dart formatting
make test           # Run all unit & widget tests with coverage
make contract-test  # Run mock backend contract tests
make icons          # Regenerate iOS and Android icons from assets/brand/hg-logo.svg
make new-feature NAME=orders
make rename-app ARGS='--name "My App" --bundle-id com.acme.app --scheme myapp --dry-run'
make ci             # Run full CI quality gate locally
```

## Flavors & release signing

Android defines `dev`, `staging`, and `prod` flavors in `android/app/build.gradle`, with optional release signing via `android/key.properties` (see `android/key.properties.example` and `docs/android-release-keystore.md`). iOS flavor configs live in `ios/Configs/{Dev,Staging,Prod}.xcconfig`.

## Production Polish (Pagination, Offline Sync, E2E, CI/Release, Accessibility)

- **Resilient Data Layer:** Cursor-based pagination on items and notifications, 280ms debounced server-side search with stale-response cancellation, optimistic updates, and a persistent FIFO `OfflineMutationQueue` with `Idempotency-Key` deduplication, exponential backoff, and Dev Menu queue inspection/flushing.
- **Maestro E2E Flows:** Modular UI test suites in `.maestro/flows/` (`make e2e-ios`, `make e2e-android`). See [docs/e2e-maestro.md](docs/e2e-maestro.md).
- **CI/CD and Store Releases:** Hardened GitHub Actions CI + manual `workflow_dispatch` release pipeline backed by Fastlane (`fastlane/Fastfile`). See [docs/ci-and-release.md](docs/ci-and-release.md).
- **Accessibility:** Minimum 44x44pt tap targets, semantic roles/states/live regions across all shared UI components, decorative SVG exclusion, and large-text scaling resilience.
