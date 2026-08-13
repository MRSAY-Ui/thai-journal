# บันทึกใจ - Thai Journal

A full-fledged **note-taking website** — 100% Thai UI. Draw with a premium
6-pen ink engine, organize notebooks in a CollaNote-style 3D bookshelf, record
voice notes that illuminate your strokes, place stickers, and back up
everything to a single zip file. It is an **offline-first PWA**: data lives in
Hive on **IndexedDB**, fonts and textures are bundled, so it works completely
offline after the first visit — install it on your iPhone home screen or any
browser.

Built from the master blueprint in [`PLAN.md`](PLAN.md) (architecture) and
[`DESIGN.md`](DESIGN.md) (UI/UX).

---

## ✨ Features

| Phase | Feature |
|------|---------|
| 1 | Foundation: Hive data layer (11 models, TypeIDs 1–15), 3 themes (Warm/Dark/Light), Thai l10n (ARB + Buddhist Era dates), bundled folder structure |
| 2 | CollaNote bookshelf: folder tree, 3D notebook grid (procedural textures), favorites, tags, search, cascade delete |
| 3 | Premium pen toolbar: 6 pens (ballpoint, fountain, brush, neon, pencil, highlighter), HSV color wheel, curved pill UI, haptics |
| 4 | Infinite canvas (pan/zoom), 15 paper templates, book mode with 350 ms page flip + page thickness |
| 5 | Precision tools: lasso select/move/recolor/duplicate, eraser, shape snap (hold 500 ms), 40 px multi-tab bar |
| 6 | Audio sync (MediaRecorder + stroke illumination), free sticker placement (emoji/washi/frames), fill tool |
| 7 | Zip backup/restore, settings (theme/font/pen/haptics/พ.ศ.), mood journal, GitHub Pages deploy |

---

## 📋 Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| [Flutter](https://docs.flutter.dev/get-started/install) | **3.35+** (stable) | Verified on 3.35.7 |
| Dart SDK | **^3.9.2** (bundled with Flutter) | Declared in `pubspec.yaml` |
| Chrome (dev) | any recent | Required for `flutter run -d chrome` web debugging |

> **This is a web-first application.** The project has no `ios/` or `android/`
> platform folders — it builds to the browser (and installs as a PWA on any
> device).

---

## 🚀 Setup (first run)

```bash
# 1. Clone / enter the project
cd APPNOTE

# 2. Fetch dependencies
flutter pub get

# 3. Generate Thai localizations (lib/core/l10n/generated/)
flutter gen-l10n

# 4. Sanity check — analyzer + tests should be green
flutter analyze
flutter test
```

No other setup is required: Hive uses IndexedDB on web and local storage on
mobile — there is **no server, no API key, no database to configure**.

---

## ▶️ Run locally

### Web (the only target)

```bash
flutter run -d chrome
```

For a production PWA build served from a local server:

```bash
flutter build web --release --pwa-strategy offline-first
cd build/web && python3 -m http.server 8080
# open http://localhost:8080
```

---

## 🏗️ Build commands

| Target | Command | Output |
|--------|---------|--------|
| Web PWA (release) | `flutter build web --release --pwa-strategy offline-first` | `build/web/` |
| Web (base path) | `flutter build web --release --base-href /thai-journal/` | `build/web/` (for GitHub Pages) |

**Quality gates** (run before every release):

```bash
flutter analyze      # must report: No issues found!
flutter test         # must report: All tests passed!
```

---

## 📱 PWA setup (iOS Safari & Android)

The app is a fully offline-capable PWA (`web/manifest.json` +
`web/index.html` with `viewport-fit=cover`, safe-area insets, and overscroll
lock).

**Install on iPhone/iPad (Safari):**

1. Open the deployed URL in Safari.
2. Tap **Share** → **Add to Home Screen**.
3. Tap **Add** — the app launches in `standalone` mode (no browser chrome), full
   screen under the Dynamic Island/notch, with a Thai home-screen icon.

**Install on Android (Chrome):**

1. Open the deployed URL.
2. Tap the **⋮ menu** → **Add to Home screen** / **Install app**.

**Offline behavior:** the build uses `--pwa-strategy offline-first`, so the
entire app (code + Hive/IndexedDB data) works with no network after first load.
The four Thai font families are **bundled as assets**, so typography is fully
offline too — nothing is fetched from the Google Fonts CDN.

---

## 🚢 Deploy to GitHub Pages

A ready-to-run workflow lives at `.github/workflows/deploy.yml`. It builds with
`--base-href /thai-journal/` (matching the manifest `start_url`/`scope`) and
deploys to GitHub Pages on every push to `main`.

1. In GitHub: **Settings → Pages → Source → GitHub Actions**.
2. Push to `main` (or run the workflow manually via **Actions**).
3. The app is live at `https://<owner>.github.io/thai-journal/`.

> To deploy to the repo-root URL instead, change `--base-href /thai-journal/`
> in `deploy.yml` **and** `start_url`/`scope` in `web/manifest.json`.

---

## 🧪 Testing

```bash
flutter test                      # full unit/widget suite
flutter analyze                   # static analysis (must be clean)

# End-to-end browser smoke test (loads the built app in headless Chrome,
# clicks through create → draw → undo → settings → mood, and reports any
# console errors). Requires the app served on :8080:
node tool/browser_smoke_test.mjs
```

The suite (46 tests) covers: Hive model TypeAdapters + JSON round-trips, nested
folder CRUD + cascade delete, search/tag/favorite filters, the full bookshelf
UI flow, the ink engine's velocity-pressure simulation, the shape detector
(line/circle/rect/triangle), canvas notifier (draw/undo/lasso/erase/fill/
stickers), and backup zip round-trips.

## 🔎 Browser smoke testing

`tool/browser_smoke_test.mjs` drives the real web build in headless Chrome via
CDP: it enables the accessibility tree (`ensureSemantics()` in `main.dart`),
clicks through the core user flows (create notebook with a typed title, open
book mode, draw a stroke, undo, settings, mood) using semantic labels, and
fails if any console error / exception / failed request appears. Run it after
any UI change:

```bash
cd build/web && python3 -m http.server 8080   # in one terminal
node tool/browser_smoke_test.mjs               # in another
```

---

## 📦 Asset & Configuration Inventory

### Existing (verified present, referenced and working)

| Item | Path | Used by |
|------|------|---------|
| PWA manifest | `web/manifest.json` | App name **"บันทึกใจ - Thai Journal"**, theme `#F5EFE6`, background `#FDF6E3`, 4 icons |
| App icon 192 | `web/icons/Icon-192.png` | manifest + `apple-touch-icon` |
| App icon 512 | `web/icons/Icon-512.png` | manifest + `apple-touch-startup-image` |
| Maskable 192 | `web/icons/Icon-maskable-192.png` | manifest (`purpose: maskable`) |
| Maskable 512 | `web/icons/Icon-maskable-512.png` | manifest (`purpose: maskable`) |
| Favicon | `web/favicon.png` | `web/index.html` |
| HTML shell | `web/index.html` | iOS standalone meta, viewport-fit, overscroll lock, safe-area padding |
| ARB (Thai template) | `lib/core/l10n/app_th.arb` | 186 strings, 100% Thai UI |
| Thai dates | `lib/core/l10n/date_th.dart` | Buddhist Era (พ.ศ.) formatting |
| Theme | `lib/core/theme/app_theme.dart` | Warm `#FDF6E3` (default), Dark, Light |
| Deploy workflow | `.github/workflows/deploy.yml` | GitHub Pages PWA deploy |
| L10n config | `l10n.yaml` | `flutter gen-l10n` output |
| Font: Sarabun (body) | `assets/fonts/Sarabun-{Regular,Medium,Bold}.ttf` | Default family — every text style (`text_theme_th.dart`) |
| Font: Mali (display) | `assets/fonts/Mali-{Regular,Bold,Italic}.ttf` | Book titles / display |
| Font: Itim (handwriting) | `assets/fonts/Itim-Regular.ttf` | Handwriting UI |
| Font: Charm (decorative) | `assets/fonts/Charm-{Regular,Bold}.ttf` | Calligraphy / decorative |
| Font licenses | `assets/fonts/OFL-{Sarabun,Mali,Itim,Charm}.txt` | SIL Open Font License 1.1 (required for distribution) |
| Texture: paper grain | `assets/textures/paper-grain.png` | Tiled by `PaperPainter` as the ~3% fiber overlay (procedural speckle is the fallback) |
| Texture: vintage paper | `assets/textures/paper-vintage.png` | Aged-paper full-page texture (available for covers/future use) |
| Texture: grid / lined / dotted | `assets/textures/paper-{grid,lined,dotted}.png` | Image fallbacks for the classic templates |
| Texture generator | `tool/generate_textures.py` | Deterministic Pillow script that regenerates all textures |
| Browser smoke test | `tool/browser_smoke_test.mjs` | Headless-Chrome E2E flow test (console-error gate) |
| ASCII preview | `tool/png_ascii.mjs` | Decode a screenshot to ASCII art for terminal inspection |

### Fallback-safe by design (no files required)

| Concern | How it's handled |
|---------|------------------|
| Thai fonts | Bundled offline in `assets/fonts/` (Sarabun/Mali/Itim/Charm, 9 faces) and registered in `pubspec.yaml` — no CDN, no fallback needed |
| Book-cover textures | Procedural painters (kraft/linen/blackboard) — no image assets |
| Paper templates | Guides (lines/grid/dots) drawn procedurally by `paper_painter.dart`; the fiber grain overlay tiles the bundled `paper-grain.png` with a procedural speckle fallback |
| Sticker packs | Emoji, washi tape, and frames rendered in code — no image assets |
| Audio samples | None shipped — audio is user-recorded (MediaRecorder on web) |

### Missing / optional (not blocking)

| Item | Path | Status |
|------|------|--------|
| Cover texture images | `assets/book-cover-textures/` | Not present; procedural painters (kraft/linen/blackboard) in use |
| Sticker pack images | `assets/sticker-packs/` | Not present; code-rendered emoji/washi/frames in use |

Bundled asset directories: `assets/fonts/` (9 faces + OFL licenses) and
`assets/textures/` (5 generated PNGs). The `fonts:` and `assets:` sections are
fully configured — any new font/texture must be registered there before use.
Cover and sticker packs remain procedural; add image assets only to replace
their fallbacks (then register them in `pubspec.yaml`).

> `untranslated.json` at the repo root is a generated artifact of
> `flutter gen-l10n` (currently empty `{}`) and is git-ignored.

---

## 🗂️ Project structure

```
lib/
├── core/
│   ├── constants/      # AppConstants (boxes, fonts, tokens), pen presets
│   ├── l10n/           # app_th.arb, date_th.dart, generated/
│   ├── services/       # haptics, audio (MediaRecorder), backup (zip), WebBridge
│   ├── theme/          # app_theme.dart (3 themes), Thai text theme
│   └── utils/          # ink engine, shape detector, lasso math
├── data/
│   ├── models/         # 11 Hive models + TypeAdapters + JSON (backup)
│   └── datasources/    # HiveLocalDatasource (IndexedDB on web)
├── presentation/
│   ├── providers/      # bookshelf, canvas, pen tool, tabs, audio sync, mood, settings…
│   └── features/
│       ├── bookshelf/  # 3D grid, folder sidebar, dialogs
│       ├── canvas/     # CanvasScreen, toolbar, painters, pickers, stickers
│       ├── book_mode/  # 350 ms page flip + thickness
│       ├── workspace/  # 40 px tab bar + active-notebook shell
│       ├── settings/   # theme/font/pen/haptics/พ.ศ./backup
│       └── journal/    # mood journal
└── main.dart / app.dart
```

---

## 📄 Docs

- [`PLAN.md`](PLAN.md) — full architecture, phases 1–7, Hive schema (TypeIDs 1–15), Riverpod provider map
- [`DESIGN.md`](DESIGN.md) — UI/UX guidelines: iOS PWA behavior, touch targets (44 pt), Thai typography, color system
