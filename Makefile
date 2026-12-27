# Makefile for hg_flutter

.PHONY: run-dev run-staging run-prod build-apk-dev build-aab-prod mock contract-test test analyze format format-check icons new-feature rename-app check ci

## Run app with dev flavor
run-dev:
	flutter run --flavor dev --dart-define=FLAVOR=dev

## Run app with staging flavor
run-staging:
	flutter run --flavor staging --dart-define=FLAVOR=staging

## Run app with prod flavor
run-prod:
	flutter run --flavor prod --dart-define=FLAVOR=prod

## Build Android dev APK
build-apk-dev:
	flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev

## Build signed Android prod AAB
build-aab-prod:
	flutter build appbundle --release --flavor prod --dart-define=FLAVOR=prod

## Run the local stateful mock API server on port 4106
mock:
	node scripts/mock-server.mjs

## Run the mock API contract test suite
contract-test:
	node scripts/contract-test.mjs

## Run all unit and widget tests with coverage
test:
	flutter test --coverage
	cd packages/hg_native && flutter test

## Run static analysis
analyze:
	flutter analyze --fatal-infos
	cd packages/hg_native && flutter analyze --fatal-infos

## Format Dart source files
format:
	dart format lib test

## Check formatting without modifying files
format-check:
	dart format --output=none --set-exit-if-changed lib test

## Regenerate iOS and Android app icons and launch logos from assets/brand/hg-logo.svg
icons:
	node scripts/generate-app-icons.mjs

## Scaffold a new feature: make new-feature NAME=orders
new-feature:
	node scripts/new-feature.mjs $(NAME)

## Rename the template app: make rename-app ARGS='--name "My App" --bundle-id com.acme.app --scheme myapp --dry-run'
rename-app:
	node scripts/rename-app.mjs $(ARGS)

## Run all local quality checks
check: ci

## Same quality gate as CI
ci: format-check analyze test contract-test

e2e-ios:
	maestro test -e APP_ID=com.hgs.hgflutter.dev .maestro/flows/smoke.yaml

e2e-android:
	maestro test -e APP_ID=com.hgs.hgflutter.dev .maestro/flows/smoke.yaml

release-ios-dev:
	bundle exec fastlane ios beta_dev

release-ios-staging:
	bundle exec fastlane ios beta_staging

release-ios-prod:
	bundle exec fastlane ios release_prod

release-android-dev:
	bundle exec fastlane android internal_dev

release-android-staging:
	bundle exec fastlane android internal_staging

release-android-prod:
	bundle exec fastlane android release_prod
