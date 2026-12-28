<div align="center">

<img src="docs/fahmtools-banner.svg" alt="FahmTools — Offline Digital Toolkit" width="520" />

### Private, offline-first utility toolkit for Web & Android — powered by `React` & `Flutter`.

<p>
  <a href="https://github.com/fahm-codes/fahmtools/releases/latest">
    <img src="https://img.shields.io/github/v/release/fahm-codes/fahmtools?label=release&color=0891b2&style=flat" alt="Latest Release" />
  </a>
  <a href="https://github.com/fahm-codes/fahmtools/actions/workflows/release-apk.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/fahm-codes/fahmtools/release-apk.yml?label=android&style=flat" alt="Android Build" />
  </a>
  <img src="https://img.shields.io/badge/platform-Web%20%7C%20Android%207%2B-555555?style=flat" alt="Platform" />
  <img src="https://img.shields.io/badge/engine-React%20%2B%20Flutter-555555?style=flat" alt="Engine" />
  <img src="https://img.shields.io/badge/server-%240%20%2F%20on--device-22a04b?style=flat" alt="Serverless On-Device" />
</p>

<p>
  <a href="https://github.com/fahm-codes/fahmtools/releases/latest/download/fahmtools-release.apk"><strong>Download APK (Android)</strong></a> ·
  <a href="https://github.com/fahm-codes/fahmtools/releases/latest">Releases</a> ·
  <a href="#features">Features</a> ·
  <a href="#suites">Suites</a> ·
  <a href="#web-tools">Web Tools</a> ·
  <a href="#android-app">Android App</a> ·
  <a href="https://github.com/fahm-codes/fahmtools/issues">Report Bug</a>
</p>

</div>

---

## Features

- **100% On-Device** — every file, image, PDF, hash, QR code, password, and JWT stays inside your browser or phone.
- **Zero Accounts, Zero Ads, Zero Tracking** — no sign-ups, no paywalls, no analytics, no remote servers.
- **55 Web Tools & 26 Native Android Tools** — fast, clean, single-purpose utilities designed for everyday work.
- **5 Canon Themes (Light & Dark)** — Blueprint, Terracotta, Forest Paper, Risograph, and Slate Mono.
- **Smart Workflows & Quick Search** — chain tools together, star your favorites, and jump anywhere with `Ctrl+K`.

---

## Download (Latest Release)

Grab the latest compiled Android APK directly from GitHub Releases:

<p>
  <a href="https://github.com/fahm-codes/fahmtools/releases/latest/download/fahmtools-release.apk">
    <img src="https://img.shields.io/badge/Download-Latest%20APK%20(Android)-0891b2?style=for-the-badge&logo=android&logoColor=white" alt="Download Latest Android APK" />
  </a>
  <a href="https://github.com/fahm-codes/fahmtools/releases">
    <img src="https://img.shields.io/badge/View-All%20Releases-374151?style=for-the-badge&logo=github&logoColor=white" alt="View All Releases" />
  </a>
</p>

> Signed with debug keys for direct sideloading. Releases are built automatically by [GitHub Actions](.github/workflows/release-apk.yml) on every `v*` tag.

---

## Suites

Built-in full-screen studio apps included inside the web version:

| Suite | Purpose | Highlights |
| :--- | :--- | :--- |
| **Strata** | Image Editor | Brush, shapes, text markup, filters, rotate/flip, PNG/JPEG/WebP export |
| **Folio** | PDF Studio | Merge, reorder, rotate, delete pages, stamp page numbers via `pdf-lib` |
| **Forma** | File Inspector & Converter | SHA-1 / SHA-256 / SHA-512 checksums, hex dump, JSON ↔ CSV / TSV |

---

## Web Tools

52 local-only utilities grouped across 10 categories:

| Category | Tools |
| :--- | :--- |
| **Dev Tools** | JSON Formatter (interactive tree), Regex Tester, Cron Builder, HTTP Status Search, UUID / Nano ID Generator, Meta Tag Generator, Request Builder |
| **Codes** | QR Generator, Barcode Generator, Encoding & Hash Tools, Morse Code (Web Audio playback), NATO Phonetic |
| **Colour** | Colour Converter (HEX/RGB/HSL/HSV/CMYK/OKLCH), WCAG 2.1 Contrast Checker, Gradient Generator, Harmony Generator, Palette Generator, Tailwind Shades, Colour Blindness Simulator, Palette Extractor, Pixel Picker |
| **Images & Assets** | Image Compressor, Image Converter, Favicon Generator, Base64 Image Encoder, Metadata Stripper, Placeholder Generator, SVG Optimiser, Artwork Enhancer |
| **Social Media** | Matte Generator, Social Media Cropper, Watermarker |
| **Typography & Text** | Word Counter, Text Diff (LCS), Markdown Editor, PX to REM, Line Height Calculator, Text Scratchpad, Large Type |
| **PDF & Print** | Images to PDF, PDF Organiser, PDF Page Numbers, Paper Sizes |
| **Security** | Password & Passphrase Generator, JWT Decoder |
| **Calculators** | Base Converter (BigInt), Scientific Calculator, Time Calculator, Unit Converter, Graph Calculator |
| **Turbo-nerd Stuff** | Braille Converter, Cipher Decoder (Caesar brute-force & Atbash) |

---

## Android App

The native **Flutter** app lives in [`mobile/`](mobile/) and ships **26 offline tools** across 7 categories with local starred tools, workflows, bundled artwork, and 5 switchable themes (defaulting to **Blueprint**).

| Category | Included Tools |
| :--- | :--- |
| **Dev Tools** | JSON Formatter, Regex Tester, Cron Builder, HTTP Status Search, UUID v4 / v7 / Nano ID |
| **Codes** | QR Generator, Barcode Generator, Encoding & SHA/MD5 Hashes, Morse Code, NATO Phonetic |
| **Colour** | Colour Converter, Contrast Checker, Palette Generator, Tailwind Shades |
| **Typography & Text** | Word Counter, Text Diff (LCS), PX to REM, Text Scratchpad |
| **Security** | Password & Passphrase Generator, JWT Decoder |
| **Calculators** | Base Converter (BigInt), Scientific Calculator, Time Calculator, Unit Converter |
| **Turbo-nerd Stuff** | Braille Converter, Cipher Decoder |

---

## Build From Source

### Web (`React` + `Vite`)

```bash
npm install
npm run dev
npm run build
```

### Android (`Flutter`)

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

### Automated APK Releases

Every push to `main` touching `mobile/` builds and uploads `fahmtools-release.apk` as a workflow artifact. Pushing a tag cuts a full GitHub Release automatically:

```bash
git tag v1.0.1
git push origin v1.0.1
```

To use your own signing certificate in CI, add repository secrets `KEYSTORE_BASE64`, `KEY_ALIAS`, `KEYSTORE_PASSWORD`, and `KEY_PASSWORD`.

---

<div align="center">

Built by **fahm-codes** · Fast, private, on-device tools.

</div>
