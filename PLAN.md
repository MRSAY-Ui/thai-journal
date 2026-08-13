1. COMPLETE PROJECT DIRECTORY ARCHITECTURE
   Feature-first + Clean Architecture. Optimized for Flutter Web PWA.

Code
thai-journal-pwa/
├── web/
│ ├── index.html # iOS standalone, viewport-fit=cover
│ ├── manifest.json # display: standalone, lang th-TH
│ ├── icons/ # 192, 512, maskable
│ ├── canvaskit/ # wasm pre-cached
│ └── favicon.png
├──.github/workflows/deploy.yml
├── assets/
│ ├── fonts/ # Mali, Itim, Charm, Sarabun offline fallback
│ ├── paper-textures/ # sepia grain, dark grain, linen
│ ├── sticker-packs/ # cute, study, washi (zip packs offline)
│ └── book-cover-textures/ # kraft, linen, blackboard
├── lib/
│ ├── main.dart # Hive.initFlutter(), runApp
│ ├── app.dart # MaterialApp + Riverpod + Theme
│ ├── core/
│ │ ├── constants/
│ │ │ ├── app_constants.dart
│ │ │ ├── paper_templates.dart # 15 free templates definition
│ │ │ └── pen_presets.dart
│ │ ├── theme/
│ │ │ ├── app_theme.dart # Warm #FDF6E3, Dark #1C1C1E, Light
│ │ │ ├── ios_materials.dart # ultraThinMaterial blur
│ │ │ └── text_theme_th.dart # Thai lineHeight 1.4x
│ │ ├── l10n/
│ │ │ ├── app_th.arb # 100% Thai UI
│ │ │ └── date_th.dart # Buddhist Era พ.ศ. 2569
│ │ ├── utils/
│ │ │ ├── shape_detector.dart # Hold-to-snap
│ │ │ ├── lasso_math.dart
│ │ │ └── ink_engine.dart # pressure + bleed
│ │ └── services/
│ │ ├── hive_service.dart
│ │ ├── audio_service.dart # Web Audio API interop
│ │ ├── backup_service.dart # json + zip
│ │ └── haptic_service.dart
│ ├── data/
│ │ ├── models/ # Hive TypeAdapters (see Section 2)
│ │ ├── datasources/local/
│ │ └── repositories/
│ ├── domain/
│ │ ├── entities/
│ │ └── usecases/
│ └── presentation/
│ ├── providers/ # Riverpod (see Section 2)
│ └── features/
│ ├── bookshelf/ # Folder tree + 3D notebook grid
│ ├── canvas/ # Infinite canvas + floating pill toolbar
│ ├── book_mode/ # Page flip + thickness
│ ├── audio/ # Recorder + replay bar
│ ├── journal/ # Daily note + mood 10 emojis
│ └── settings/

48 lines hidden 2. EXHAUSTIVE DATA SCHEMAS & STATE MANAGEMENT
Hive TypeID Registry - No Conflicts:

TypeID

Model

Purpose

10

FolderModel

Nested folders

11

NotebookModel

Notebook = book

12

BookCoverModel

3D cover config

13

TabSessionModel

Multi-tab state

1

PageModel

Single page

2

StrokeModel

Drawing stroke

3

PaperTemplateModel

Blank, Lined, Cornell, Music etc

4

MoodEntryModel

10 emojis mood

6

AppSettingsModel

Theme, font, haptics

14

AudioEntryModel

Voice + stroke timeline

15

StickerInstanceModel

Free placement sticker/washi

Key Schemas:

dart
FolderModel { id, nameTh, parentId?, subFolderIds[], notebookIds[], color, emojiIcon }
NotebookModel { id, titleTh, cover:BookCoverModel, pageIds[], tags[], isFavorite, createdAt:DateTime }
BookCoverModel { textureId, baseColor, titleFont:Mali/Itim/Charm, bannerStyle, stickerIdsOnCover[] }
PageModel { id, notebookId, index, strokeIds[], stickerInstances[], paperTemplateId, backgroundTexture }
StrokeModel { id, points:[{x,y,pressure}], penType:ballpoint/fountain/brushCalligraphy/neonGlow/pencil/highlighter, color, thickness, timestampMs, isClosed, fillColor? }
PaperTemplateModel { id, nameTh, type:blank/lined/grid/dot/eyeCare/dark/cornell/music/engineering/vocab/planner/decorative, isHyperlinked, linkRegions[] }
MoodEntryModel { id, date, mood:10 types (happy, calm, excited, anxious, sad, crying, angry, tired, loved, focused), noteTextTh?, emoji }
AppSettingsModel { theme:warm/light/dark, fontFamily, defaultPenType, hapticsEnabled, language:th, buddhistEraEnabled }
AudioEntryModel { id, notebookId, pageId, durationMs, audioBlob:Uint8List, strokeTimeline:[{strokeId, startMs, endMs}] }
StickerInstanceModel { id, packId, assetPath, x,y, scale, rotation, pageId, type:sticker/washi/frame }
TabSessionModel { openNotebookIds[], activeNotebookId, activePageIndex }

6 lines hidden
Riverpod Provider Map:

bookshelfProvider: StateNotifier<FolderModel, NotebookModel> - handles nested CRUD, search, tag filtering, favorites. Rebuilds only grid.
canvasProvider: StateNotifier<PageModel, StrokeModel> - stroke stack, undo/redo, lasso selection, shape snap. High-frequency, keep isolated.
penToolProvider: StateProvider<PenType, Color, thickness, presetSlots[4]> - CollaNote curved pill toolbar state.
paperProvider: Provider<PaperTemplateModel> - renders texture, no rebuild canvas strokes.
audioSyncProvider: StateNotifier<AudioEntryModel, PlaybackState> - recording, playback, currentMs -> highlights strokes where stroke.timestampMs <= currentMs.
moodProvider: StateNotifier<MoodEntryModel> - daily log, calendar heatmap.
themeProvider: StateProvider<ThemeMode> - warm #FDF6E3 default, light, dark + Thai text theme.
tabSessionProvider: StateNotifier<TabSessionModel> - GoodNotes multi-tab top bar.
settingsProvider: AppSettingsModel persistence.
All providers persist via hive_service -> IndexedDB.

3. iOS PWA & SAFARI OPTIMIZATION STRATEGY
   web/manifest.json:

JSON
Tree
Raw
▶
{
"name"
:
"บันทึกใจ - Thai Journal",
"short_name"
:
"บันทึกใจ",
"start_url"
:
"/thai-journal/",
"display"
:
"standalone",
"background_color"
:
"#FDF6E3",
"theme_color"
:
"#F5EFE6",
"lang"
:
"th-TH",
"orientation"
:
"any",
▶
"icons"
:
[
▶
{
3 keys
},
▶
{
3 keys
},
▶
{
3 keys
}
]
}
web/index.html - Critical iOS Fixes:

HTML

<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover, user-scalable=no">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<meta name="apple-mobile-web-app-title" content="บันทึกใจ">
<link rel="apple-touch-icon" href="icons/Icon-192.png">
<style>
  html { overscroll-behavior: none; touch-action: none; }
  body { position: fixed; overflow: hidden; background: #FDF6E3; padding: env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left); }
</style>
CanvasKit & Font Caching Strategy:
Problem: First load on 4G shows white screen 3-5s while canvaskit.wasm downloads.
Solution: In flutter_service_worker.js, add to RESOURCES and precache in install:

/canvaskit/canvaskit.wasm, canvaskit.js, chromium/canvaskit.wasm
/assets/fonts/Mali-Regular.ttf, Itim-Regular.ttf, Charm-Regular.ttf, Sarabun-Regular.ttf (embed offline, don't rely on Google Fonts CDN)
/assets/sticker-packs/_.zip, /assets/paper-textures/_
Cache strategy: CacheFirst for wasm/fonts, StaleWhileRevalidate for pages. This makes second load instant offline. 4. GITHUB ACTIONS DEPLOYMENT WORKFLOW
.github/workflows/deploy.yml:

YAML
name: Deploy Thai Journal PWA
on:
push: { branches: [main] }
jobs:
build:
runs-on: ubuntu-latest
steps: - uses: actions/checkout@v4 - uses: subosito/flutter-action@v2
with: { channel: stable, flutter-version: '3.22.x' } - run: flutter pub get - run: flutter build web --web-renderer canvaskit --base-href /thai-journal/ --release --pwa-strategy offline-first - name: Inject iOS PWA meta
run: |
sed -i 's|<head>|<head><meta name="apple-mobile-web-app-capable" content="yes">|' build/web/index.html - uses: peaceiris/actions-gh-pages@v4
with:
github_token: ${{ secrets.GITHUB_TOKEN }}
publish_dir:./build/web
cname: false

15 lines hidden 5. DETAILED 7-PHASE ROADMAP - EXACT PROMPTS FOR CODING AI
Phase 1: Foundation & Data Layer
Goal: Hive boxes on IndexedDB, Thai localization, theme system.
Prompt to feed AI: "Implement Phase 1 of Thai Journal Master Blueprint. Setup Flutter Web project with Hive Flutter web init, create all Hive models with TypeIDs 1-15 as defined in Section 2 with adapters, implement AppSettingsModel with warm mode default #FDF6E3, setup app_th.arb with Thai strings for toolbar and bookshelf, and create app_theme.dart with 3 themes. Ensure it runs on Safari with no errors."

Phase 2: CollaNote Bookshelf 3D
Goal: Folder tree + notebook grid with 3D covers.
Prompt: "Implement Phase 2 - Bookshelf. Build FolderModel nested hierarchy UI with Riverpod bookshelfProvider. Create NotebookGrid 2-column with 3D cover widget (3 layers + shadow 0 8px 24px), customizable BookCoverModel (texture + banner + Mali font title). Add nested folders, tagging, favorites, search. Use design.md specs for playful colorful UI."

Phase 3: CollaNote Curved Pill Toolbar & Premium Pens
Goal: Iconic floating toolbar + 6 pen types.
Prompt: "Implement Phase 3 - Toolbar. Build curved floating pill toolbar (64px vertical, 28px radius, ultraThinMaterial blur) on left side. Tools: ballpoint, fountain, brushCalligraphy with ink bleed, neonGlow with shadow blur, pencil, highlighter, lasso, eraser. Implement pressure simulation via velocity, color wheel + 4 preset slots. Add hapticService via JS interop. 44pt touch targets."

Phase 4: Canvas, Paper Textures & Real Book Mode
Goal: Realistic paper + book flip.
Prompt: "Implement Phase 4 - Canvas. Create infinite canvas with CustomPainter that renders PaperTemplateModel (15 free templates: Cornell, Music Sheet, Engineering Graph, Vocab Grid, Hyperlinked Planner). Add paper texture overlay 3% opacity + edge shadow. Implement Real Book Mode with PageView + page flip animation 350ms cubic(0.32,0.72,0,1) and bottom thickness layers."

Phase 5: GoodNotes Precision Engine
Goal: Lasso, Shape Snap, Multi-tab.
Prompt: "Implement Phase 5 - Precision. Build Advanced Lasso Tool: select strokes/stickers, move/resize/recolor/delete. Implement Shape Precision Engine: hold pen 500ms at end to snap to perfect line/circle/rect/polygon. Build Multi-tab top bar 40px height with TabSessionModel for switching notebooks. Implement Nested Folders search & bookmarking."

Phase 6: Audio Sync, Stickers & Fill (CollaNote Unlocked)
Goal: All premium features free.
Prompt: "Implement Phase 6 - Creativity Unlocked. Build AudioEntryModel with Web Audio API MediaRecorder, store blob in IndexedDB. Link each stroke timestampMs to audio timeline. Create playback mode where strokes illuminate sync. Implement unlimited StickerInstanceModel & WashiTapeModel free placement with drag/scale/rotation. Add Fill Tool: detect closed stroke and fill with color. Pre-cache sticker packs offline."

Phase 7: PWA Polish, Offline & Data Safety
Goal: iOS standalone perfection.
Prompt: "Implement Phase 7 - Polish. Configure manifest.json and index.html per Section 3 for iOS standalone, viewport-fit=cover, overscroll lock, safe-area. Implement aggressive CanvasKit wasm + Thai fonts offline caching in service worker. Build BackupService: one-tap export zip (data.json + audio blobs) and import via file picker to iOS Files app. Run Lighthouse PWA audit >95, test Add to Home Screen on iPhone, ensure 60fps ink."

This blueprint is now locked. Feed Phase 1 prompt to your coding AI to start.
