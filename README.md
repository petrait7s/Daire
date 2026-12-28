# Daire

Daire is a private, offline-first Android diary with an English grammar checker powered by the bundled Harper engine.

## Features

- Local diary entries with SQLite storage.
- Automatic saving, search, import and export.
- Optional app PIN and biometric lock.
- Offline English grammar and spelling suggestions using Harper.
- No account, login, cloud API or remote AI service.
- Original writing is not changed unless the user applies a suggested correction.

## Build the Harper engine

The Harper JavaScript/WebAssembly bundle is generated during GitHub Actions builds and packaged into the Android app. For a local build:

```bash
cd app/harper_engine
npm install
npm run build
cd ..
flutter pub get
flutter build apk --release
```

## GitHub Actions

Every push to `main` or `master` builds the offline Harper bundle, runs Flutter analysis and tests, then builds an APK. Download it from the workflow run's **Artifacts** section. Pushes to `main` also publish a GitHub Release.

## Limitations

Harper currently checks English. It is a rule-based grammar and spelling checker, not a generative AI model; it does not provide ChatGPT-style paragraph rewriting. Grammar results must be reviewed before applying.
