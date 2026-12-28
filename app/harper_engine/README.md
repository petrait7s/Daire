# Daire Harper engine

This folder bundles Harper's WebAssembly grammar checker for the Flutter Android WebView.
The generated files are written to `app/assets/harper/` and are loaded locally by Flutter.

## Build the bundled offline engine

```bash
cd app/harper_engine
npm install
npm run build
cd ..
flutter pub get
```

Do not replace the bundled `assets/harper` output with a CDN import. The app must ship the
JavaScript and WebAssembly with its assets so grammar checking works without a network.

Harper currently supports English. This prototype uses American English and the public
`harper.js` 2.4.0 API. The package documents `harper.js` as early access, so pinning the
version is intentional until the integration has been tested on real Android devices.
