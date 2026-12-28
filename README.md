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
- **Full 108 / 108 Tool Suite + 3 WASM Studios** — Substrata, Errata, Schemata, Audio & Video, PDF & Print, Images, Social Media, Colour, Text, Dev Tools, Codes, Security, Calculators & more.
- **Android App (`mobile/`, `v2.0.0`)** — **all 108 / 108 tools live offline** natively in Flutter across all 12 categories.
- **Aesthetic Bento UI + Custom Themes & Fonts** — Light & Dark modes, **4 Font Styles (including Pixel)**, **7 Colour Themes**, theme-tinted wrench-`F` logo, handwritten sticker wall, and smart file-drop omnibox.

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

> Releases are built and signed automatically by [GitHub Actions](.github/workflows/release-apk.yml) on every `v*` tag using a persistent release keystore (`KEYSTORE_BASE64`) so updates install seamlessly in place.

---

## FahmWorld Ecosystem

| App | Repo / Source | Releases (APK) |
| :--- | :--- | :--- |
| **FahmTools** | [fahm-codes/fahmtools](https://github.com/fahm-codes/fahmtools) | [Latest Release](https://github.com/fahm-codes/fahmtools/releases/latest) |
| **Fahmusic** | [fahm-codes/Fahmusic](https://github.com/fahm-codes/Fahmusic) | [Latest Release](https://github.com/fahm-codes/Fahmusic/releases/latest) |
| **FahmLLM** | [fahm-codes/fahm-llm](https://github.com/fahm-codes/fahm-llm) | [Latest Release](https://github.com/fahm-codes/fahm-llm/releases/latest) |
| **FahmNotes** | [fahm-codes/FahmNotes](https://github.com/fahm-codes/FahmNotes) | [Latest Release](https://github.com/fahm-codes/FahmNotes/releases/latest) |
| **JEMS** | [fahm-codes/JEMS](https://github.com/fahm-codes/JEMS) | [Latest Release](https://github.com/fahm-codes/JEMS/releases/latest) |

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

The native **Flutter** app lives in [`mobile/`](mobile/) and now has **all 108 / 108 tools live offline across all 12 categories** (with **4 font styles including Pixel** and **7 colour themes**):

- **All 12 Categories Live (108 tools)**:
  - *Suites (3)*: Substrata (Image Studio: brush, brightness, text overlay, export), Errata (PDF Studio: inspect, rotate, JPEG extract), Schemata (Universal File Suite: magic bytes, MD5/SHA-1/SHA-256, Hex/ASCII dump, Base64 export)
  - *Social Media (4)*: Matte Generator, Seamless Scroll Generator, Social Media Cropper, Watermarker
  - *Colour (11)*: Converter, Contrast Checker, Palette Generator/Extractor/Collection, Tailwind Shades, Atlas, Blindness Simulator, Gradient, Harmony, Pixel Picker
  - *Images & Assets (19)*: Image Atlas, Artwork Enhancer, Background Remover (local colour-key), Base64 Encoder, Favicon Generator, Clipper, Compressor, Converter, De-skewer, Diff, Ditherer, Masker, Metadata Stripper, Paste Image, Placeholder Generator, Splitter, Stitcher, SVG Optimiser, Tracer
  - *Audio & Video (17)*: Audio/Video Atlas, Extractor, Normaliser, Trimmer, Auto Subtitle, Subtitle Studio/Converter, Frame Extractor, Screen/Voice Recorder, Timecode Calculator, Video Compressor/Muter/to GIF, Waveform Generator
  - *Typography & Text (13)*: Text Editor (Markdown + auto-save), Document Converter (MD/HTML/TXT/LaTeX), Font Explorer & Subsetter (SFNT), Word Counter, Text Diff, PX to REM, Scratchpad, Line Height & Typography Calcs, Large Type, Unicode Inspector, Glyph Browser
  - *PDF & Print (11)*: Preflight, Images to PDF (pure-Dart PDF 1.4 writer), PDF to Images, Organiser, Rotate & Crop, Page Numbers, Compressor, Print Imposer, Zine Imposer, Riso Separator, Paper Sizes
  - *Dev Tools (8)*, *Codes (7)*, *Security (4)*, *Calculators (8)*, *Turbo-nerd Stuff (3)* — all 100% live offline.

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
