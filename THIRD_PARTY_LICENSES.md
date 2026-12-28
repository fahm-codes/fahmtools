# Third-Party Licenses & Upstream Notices

Original FahmTools modifications and the Flutter Android app (`mobile/`) are licensed under the [MIT License](LICENSE). The bundled upstream web engine and third-party assets below retain their own licenses:

## Upstream Core — Zero-Clause BSD (0BSD)

Copyright (C) 2025-2026 Ruby Morgan Voigt

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY
SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR
IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

## Third-Party Components in This Repository

- `app/lib/editor/footnote-md.ts` — Vendored from `markdown-it-footnote` 4.0.0, **MIT**.
- `app/lib/substrata/preset-shapes.ts` — SVG path data from Phosphor Icons v2.1.1, **MIT** (Copyright (c) 2023 Phosphor Icons).
- `app/lib/pandoc/pandoc-core.js` — `pandoc-wasm` JavaScript wrapper, **MIT** (Tweag I/O Limited, Johannes Wilm, and contributors). The `pandoc.wasm` binary itself is **GPL-2.0-or-later** and fetched at runtime from a public CDN.
- `public/lib/imagetracer_v1.2.6.js` — `imagetracerjs` (Andras Jankovics), **The Unlicense**.
- `public/compress/` — jSquash builds of MozJPEG, libwebp, OxiPNG, and libavif/aom; see `LICENSE.*.md` files in that directory.
- `public/jxl/` — jSquash build of libjxl (wrapper **Apache-2.0**, libjxl **BSD-3-Clause**).
- `public/mupdf/` — MuPDF, **AGPL-3.0**; see `LICENSE.mupdf.txt` in that directory.
- `public/mediainfo/` — MediaInfoLib, **BSD-2-Clause**; see `LICENSE.mediainfo.txt` in that directory.
- `public/fonts/OpenSansCondensedV*.woff2` — Open Sans, **SIL Open Font License 1.1**.
- `public/fonts/iAWriterQuattroV*.woff2` — iA Writer Quattro, **SIL Open Font License 1.1**.
- `public/fonts/Iosevka-*.woff2` — Iosevka (Renzhi Li), **SIL Open Font License 1.1**.
- `public/fonts/NotoSansShavian-Regular.woff2` — Noto Sans Shavian (Google), **SIL Open Font License 1.1**.
- `app/components/canon-docs/brands/` — Simple Icons 16.35.0, **CC0 1.0**.
- `public/flags/` — `circle-flags` (HatScripts), **MIT**.
- `public/data/shavian-dictionary-full.json`, `app/lib/shavian/dictionary-core.json` — Derived from CMU Pronouncing Dictionary, **BSD-2-Clause**.
- `public/data/eff-large-wordlist.txt` — EFF long wordlist, **CC BY 3.0**.
- `public/substrata/luts/` — Includes LUTs derived from the RawTherapee Film Simulation Collection, **CC BY-SA 4.0** (see `ACKNOWLEDGEMENTS.md`).

Note: Proprietary `fluoWrite-Regular.otf` and third-party copyrighted hero/sticker/character artwork from upstream have been removed and replaced with original FahmTools assets.
