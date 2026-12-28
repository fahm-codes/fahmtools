# fahmtools

A local-first collection of small, crisp, zero-tracking browser utilities — inspired by [delphitools](https://github.com/1612elphi/delphitools) and styled in a utilitarian printshop stationery aesthetic.

- **No logins, no paywalls, no data collection.**
- **3 full suites** + **52 utility tools** across 10 categories.
- **5 colour palettes** (Light Paper & Dark Ink), collapsible tape sidebar, smart file-drop omnibox, `Ctrl+K` quick search, custom workflows, and peel-to-download high-res PNG stickers.

## Suites

- **Strata** — Browser Canvas image editor (brush, shapes, text annotations, filters, rotate/flip, PNG/JPEG/WebP export)
- **Folio** — Local PDF studio powered by `pdf-lib` (merge, reorder, rotate, remove pages, stamp page numbers)
- **Forma** — Universal file inspector & converter (SHA-1/256/512 checksums, hex dump, JSON ↔ CSV/TSV converter)

## Tool Categories

- **Social Media** — Matte Generator, Social Media Cropper, Watermarker
- **Colour** — Colour Converter, Contrast Checker (WCAG 2.1), Gradient Generator, Harmony Generator, Palette Generator, Tailwind Shade Generator, Colour Blindness Simulator, Palette Extractor, Pixel Picker (zoom loupe)
- **Images & Assets** — Image Compressor, Image Converter, Favicon Generator, Base64 Image Encoder, Metadata Stripper, Placeholder Generator, SVG Optimiser, Artwork Enhancer
- **Typography & Text** — Word Counter, Text Diff (LCS), Markdown Editor, PX to REM, Line Height Calculator, Text Scratchpad, Large Type
- **PDF & Print** — Images to PDF, PDF Organiser, PDF Page Numbers, Paper Sizes
- **Dev Tools** — JSON Formatter (split-pane + interactive tree), Regex Tester, Cron Builder, HTTP Status Search, UUID/Nano ID Generator, Meta Tag Generator, Request Builder
- **Codes** — QR Generator, Barcode Generator, Encoding Tools, Morse Code (Web Audio playback), NATO Phonetic
- **Security** — Password Generator, JWT Decoder
- **Calculators** — Base Converter (BigInt), Scientific Calculator, Time Calculator, Unit Converter, Graph Calculator
- **Turbo-nerd Stuff** — Braille Converter, Cipher Decoder (Caesar brute-force & Atbash)

## Development (Web)

```bash
npm install
npm run dev
npm run build
```

Everything runs locally in the browser using React, Vite, Vanilla CSS, `lucide-react`, `qrcode`, `jsbarcode`, `pdf-lib`, and `marked`.

## Android App (Flutter) & Release APK

The Flutter Android version lives in [`mobile/`](mobile/) and ships **26 offline tools** across 7 categories with 5 selectable Canon themes (defaulting to **Blueprint**, plus **Terracotta**, **Forest Paper**, **Risograph**, and **Slate Mono**), Light/Dark modes, local starred tools, workflows, and bundled artwork.

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

### Automated GitHub Actions APK Releases

Workflow: [`.github/workflows/release-apk.yml`](.github/workflows/release-apk.yml)

- **Push to `main`** (changes under `mobile/` or the workflow): analyzes, tests, builds `fahmtools-release.apk`, and uploads it as a downloadable Actions artifact.
- **Push a tag** (e.g. `git tag v1.0.0 && git push origin v1.0.0`) or run manually via **Actions → Run workflow** with a `release_tag`: builds and publishes a **GitHub Release** with `fahmtools-release.apk` attached.
- **Signing**: falls back to debug signing automatically so CI succeeds out of the box. For Play Store / permanent release signing, add repository secrets `KEYSTORE_BASE64`, `KEY_ALIAS`, `KEYSTORE_PASSWORD`, and `KEY_PASSWORD`.
