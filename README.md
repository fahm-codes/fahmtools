<div align="center">

<img src="docs/fahmtools-icon.png" alt="FahmTools Logo" width="136" />

# FAHM**TOOLS**
<sub>**ALL-IN-ONE UTILITY TOOLKIT • FAHMWORLD**</sub>

### Private, offline-first utility toolkit for Web & Android — powered by `Ember/Vite` & `Flutter`.

<p>
  <a href="https://github.com/fahm-codes/fahmtools/releases/latest">
    <img src="https://img.shields.io/github/v/release/fahm-codes/fahmtools?label=release&color=f06d42&style=flat" alt="Latest Release" />
  </a>
  <a href="https://github.com/fahm-codes/fahmtools/actions/workflows/release-apk.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/fahm-codes/fahmtools/release-apk.yml?label=android&style=flat" alt="Android Build" />
  </a>
  <img src="https://img.shields.io/badge/platform-Web%20%7C%20Android%207%2B-555555?style=flat" alt="Platform" />
  <img src="https://img.shields.io/badge/engine-WASM%20%2B%20Flutter-555555?style=flat" alt="Engine" />
  <img src="https://img.shields.io/badge/server-%240%20%2F%20on--device-22a04b?style=flat" alt="Serverless On-Device" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/license-MIT-blue?style=flat" alt="MIT License" />
  </a>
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

- **100% On-Device** — images, PDFs, audio, video, hashes, QR codes, passwords, and JWTs run locally inside your browser or phone.
- **Zero Accounts, Zero Ads, Zero Tracking** — no sign-ups, no paywalls, no analytics, no remote servers.
- **Full 100+ Web Tool Suite + 3 Full WASM Studios** — Substrata, Errata, Schemata, Audio & Video, PDF & Print, Images, Colour, Text, Dev Tools, Codes, Security, Calculators & more.
- **Android Companion App (`mobile/`)** — full tool catalog in native Flutter with **26 live offline tools** and the rest clearly marked **Upcoming**.
- **Blueprint Default + 25+ Themes** — Light & Dark modes, collapsible sidebar, smart file-drop omnibox, workflows, and printable PNG stickers.

---

## Download (Latest Release)

Grab the latest compiled Android APK directly from GitHub Releases:

<p>
  <a href="https://github.com/fahm-codes/fahmtools/releases/latest/download/fahmtools-release.apk">
    <img src="https://img.shields.io/badge/Download-Latest%20APK%20(Android)-f06d42?style=for-the-badge&logo=android&logoColor=white" alt="Download Latest Android APK" />
  </a>
  <a href="https://github.com/fahm-codes/fahmtools/releases">
    <img src="https://img.shields.io/badge/View-All%20Releases-374151?style=for-the-badge&logo=github&logoColor=white" alt="View All Releases" />
  </a>
</p>

> Signed with debug keys for direct sideloading. Releases are built automatically by [GitHub Actions](.github/workflows/release-apk.yml) on every `v*` tag.

---

## Suites

Built-in full-screen studio apps included in the web version:

| Suite | Purpose | Highlights |
| :--- | :--- | :--- |
| **Substrata** | Image Editor | Layers, masks, crop, brush, LUT filters, text markup & export |
| **Errata** | PDF Editor | Real browser PDF editing via `MuPDF` WASM — redact, forms, sign & impose |
| **Schemata** | File Converter | Images (`ImageMagick` / `jSquash`), audio, archives, SQLite, Parquet, hex & checksums |

---

## Web Tools

Full client-side catalog across 11 categories:

| Category | Count | Highlights |
| :--- | :---: | :--- |
| **Images & Assets** | 19 | Background Remover, Image Compressor/Converter (PNG/JPG/WebP/AVIF/JXL), De-skewer, Ditherer, Diff, Tracer, SVG Optimiser, Metadata Stripper |
| **Audio & Video** | 17 | Auto Subtitle, Subtitle Studio, Audio/Video Trimmer, Compressor, Normaliser, Extractor, Muter, Video to GIF, Screen & Voice Recorder, Waveform |
| **Typography & Text** | 13 | Document Converter (`pandoc`), Markdown Editor, Font File Explorer, Font Subsetter, Glyph Browser, Unicode Inspector, Text Diff, Word Counter |
| **PDF & Print** | 11 | PDF Preflight, Organiser, Compressor, Rotate & Crop, Page Numbers, Images ↔ PDF, Print Imposer, Zine Imposer, Riso Separator, Paper Sizes |
| **Colour** | 11 | Colour Atlas, Blindness Simulator, Converter, WCAG Contrast, Gradient, Harmony, Palette Collection/Extractor/Generator, Pixel Picker, Tailwind Shades |
| **Dev Tools** | 8 | JSON Formatter, Regex Tester, Cron Builder, HTTP Status, Meta Tag Generator, Request Builder, Tailwind Cheat Sheet, UUID Generator |
| **Calculators** | 8 | Algebra, Expression Builder, Graph, Scientific, Base Converter, Crop Factor, Time Calculator, Unit Converter |
| **Codes** | 7 | QR Generator, Barcode Generator, Cipher Decoder, Encoding Tools, Morse Code, NATO Phonetic, Braille Converter |
| **Security** | 4 | Password Generator, File Encrypter (`age`), JWT Decoder, X.509 Certificate Decoder |
| **Social Media** | 4 | Matte Generator, Seamless Scroll Generator, Social Media Cropper, Watermarker |
| **Turbo-nerd Stuff** | 3 | Shavian Transliterator, IPA Transcription, Recipe Table |

---

## Android App

The native **Flutter** app lives in [`mobile/`](mobile/) and displays the **full 108-tool catalog across 12 categories** (defaulting to **FahmTools Coral** with a bundled offline **Pixel 8-Bit** font theme + Blueprint, Terracotta, Forest Paper, Risograph & Slate Mono):

- **51 Live Native Tools**:
  - *Dev Tools*: JSON Formatter, Regex Tester, Cron Builder, HTTP Status, UUID Generator, Meta Tag Generator, Request Builder, Tailwind Cheat Sheet
  - *Colour*: Colour Converter, Contrast Checker, Palette Generator, Tailwind Shades, Gradient Generator, Harmony Generator, Colour Atlas, Colour Blindness Simulator, Palette Collection
  - *Typography & Text*: Word Counter, Text Diff, PX to REM, Text Scratchpad, Line Height Calculator, Typography Calculator, Large Type, Unicode Inspector, Glyph Browser
  - *Codes & Security*: QR Generator, Barcode Generator, Encoding & SHA/MD5 Hashes, Morse Code, NATO Phonetic, Braille Converter, Cipher Decoder, Password Generator, JWT Decoder, Certificate Decoder
  - *Calculators & Media/Print/Nerd*: Base Converter, Scientific Calculator, Graph Calculator, Algebra Calculator, Expression Builder (LaTeX), Crop Factor, Time Calculator, Unit Converter, Paper Sizes, Timecode Calculator, Subtitle Converter, Placeholder SVG, SVG Optimiser, Recipe Table, IPA Transcription
- **Upcoming on Android (57)**: Heavy WASM/ML suites & studios (`Substrata`, `Errata`, `Schemata`), Audio/Video encoders, AI Background Remover, PDF editor/imposer, and raster image tools (all **live now on web**).

---

## Build From Source

### Web

```bash
npm install --legacy-peer-deps
npm run start   # local dev server (port 3000)
npm run build   # production build -> dist/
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
git tag v1.1.0
git push origin v1.1.0
```

To use your own signing certificate in CI, add repository secrets `KEYSTORE_BASE64`, `KEY_ALIAS`, `KEYSTORE_PASSWORD`, and `KEY_PASSWORD`.

---

## License

Licensed under the [**MIT License**](LICENSE) — see [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md) and [`ACKNOWLEDGEMENTS.md`](ACKNOWLEDGEMENTS.md) for third-party component notices (`MuPDF` AGPL-3.0, MIT, BSD, Apache-2.0, OFL fonts, CC BY-SA 4.0 LUTs).

<div align="center">

Built by **fahm-codes** · Fast, private, on-device tools.

</div>
