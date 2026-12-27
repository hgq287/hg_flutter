# CI/CD and Store Releases

This project ships with hardened GitHub Actions workflows (`.github/workflows/ci.yml` and `.github/workflows/release.yml`) and Fastlane templates (`fastlane/Fastfile`, `fastlane/Appfile`, `fastlane/Matchfile`).

## Continuous Integration (`ci.yml`)

Runs on every pull request and push to `main`:

1. Blocks committed `.env` or `.env.local` files.
2. Verifies Dart formatting (`dart format --output=none --set-exit-if-changed lib test`).
3. Runs `flutter analyze --fatal-infos` on both the root app and `packages/hg_native`.
4. Runs `flutter test --coverage` on the root app and `flutter test` on `packages/hg_native`.
5. Runs `node scripts/contract-test.mjs` against the local mock backend.
6. Builds an Android debug APK for the `dev` flavor.

## Store Releases (`release.yml` + Fastlane)

Trigger a release from GitHub Actions via **Actions -> Release -> Run workflow**, choosing:

- `flavor`: `dev`, `staging`, or `prod`
- `platform`: `ios`, `android`, or `both`

### Required GitHub Secrets

#### iOS (App Store Connect + Match)

| Secret | Description |
| --- | --- |
| `IOS_APP_IDENTIFIER` | Bundle identifier for the target flavor (for example `com.hgs.hgflutter`) |
| `APPLE_TEAM_ID` | 10-character Apple Developer Team ID |
| `ASC_KEY_ID` | App Store Connect API Key ID |
| `ASC_ISSUER_ID` | App Store Connect API Issuer ID |
| `ASC_KEY_CONTENT` | Base64-encoded contents of the `.p8` API key |
| `MATCH_GIT_URL` | Optional private Git repository URL for Fastlane Match certificates |
| `MATCH_PASSWORD` | Optional passphrase for Fastlane Match decryption |

#### Android (Play Console + Upload Keystore)

| Secret | Description |
| --- | --- |
| `ANDROID_PACKAGE_NAME` | Android application ID (for example `com.hgs.hgflutter`) |
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded upload keystore (`.jks`) |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Signing key alias |
| `ANDROID_KEY_PASSWORD` | Signing key password |
| `PLAY_SERVICE_ACCOUNT_JSON` | Google Play Console service account JSON key |

## Local One-Command Release Usage

With the required environment variables exported locally:

```bash
make release-ios-staging
make release-android-staging
```

Available lanes:

- `fastlane ios beta_dev` / `beta_staging` / `release_prod`
- `fastlane android internal_dev` / `internal_staging` / `release_prod`
