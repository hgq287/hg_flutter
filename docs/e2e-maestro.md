# End-to-End Testing with Maestro

This project includes modular Maestro E2E flows in `.maestro/flows/` covering onboarding, sign-in, items CRUD/search/filtering, notifications, profile, and settings.

## Prerequisites

1. Install Maestro CLI:
   ```bash
   curl -Ls "https://get.maestro.mobile.dev" | bash
   ```
2. Start the local mock backend:
   ```bash
   make mock
   ```
3. Boot an iOS simulator or Android emulator and install the `dev` flavor build.

## Running Flows

Run the smoke suite on iOS or Android:

```bash
make e2e-ios
make e2e-android
```

Or run a single flow directly:

```bash
maestro test -e APP_ID=com.hgs.hgflutter.dev .maestro/flows/02-items-crud-and-undo.yaml
```

## Semantic Identifiers

Interactive controls expose stable `Semantics(identifier: ...)` values (such as `onboarding.skip`, `signIn.email`, `home.add`, `home.search`, `itemSheet.save`, `nav.profile`, `settings.theme.dark`) so flows stay resilient across locale and theme changes.
