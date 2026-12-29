# Loteria MX (Lotería Mexicana)

A modern, family-friendly **Mexican Lotería** mobile app built with Flutter, pairing traditional Mexican folk craft with modern gameplay: a free 54-card chromolithograph **Clásica** deck, 6 additional themed deck editions, 5 craft-driven Mexican heritage app themes, dual-track Spanish voice calling, printable US Letter Tablas, and local Wi-Fi **Big Screen & Party Play**.

---

## Highlights

### 7 Complete 54-Card Illustrated Decks
Each deck is driven by a data-driven `deck.json` schema (`1024×1536` WebP artwork) with its own custom card frame, table token, Big Screen atmosphere, and tailored `es-MX` Gritón / Gritona voice pack:
- **Clásica** *(Free, included in this repo)* — 19th-century chromolithograph artwork, classic gilded frame, tactile *frijolito* token, and traditional `es-MX` caller voice (54 card names, 54 *dichos*, and 3 callouts).
- **Día de Muertos** — Midnight indigo, antique gold & marigold calavera edition with ornamental gold framing and *cempasúchil* flower tokens.
- **Lucha Libre** — Peacock-vibrant Chibi luchadores with arena ring-rope framing and luchador mask tokens.
- **Retro 8-Bit** — Vibrant 8-bit NES arcade pixel-art edition with beveled pixel framing and arcade coin tokens.
- **Maya y Azteca** — Illuminated Mesoamerican codex & jade-gold stone relief with *greca* step-fret borders, jade sun tokens, and a feminine Gritona voice.
- **Monumentos** — Golden-age Mexican travel posters with vintage postcard framing and compass stamp tokens.
- **Comida Regional** — Sunlit *fonda* & *mercado* gouache portraits of iconic Mexican dishes with Talavera kitchen framing and chile pepper tokens.

> **Note on public repository assets:** Only the free **Clásica** deck and `es_mx_*` audio tracks are tracked in Git. Premium deck artwork, manifests, and voice packs are excluded via `.gitignore` (replaced by `.gitkeep` placeholders).

### 5 Mexican Heritage App Appearance Themes
Appearance themes are independent of your active card deck and transform the app across **4 visual layers** — color palette, bundled offline typography, icon family, and custom button/card geometry — with live 3-screen previews and **Match System** Light/Dark pairing:
- **Free Themes**
  - **Papel & Tinta** *(Light)* — Warm alabaster linen, deep editorial ink, heritage vermilion, and classic bookbinders' rounded cards (`Fraunces`).
  - **Espresso & Ink** *(Dark)* — Low-glare roasted espresso dark mode with tailored bistro rectangles (`DM Serif Display`).
- **Bonus Heritage Themes** *(unlocked automatically with any premium deck)*
  - **Talavera Daylight** *(Light)* — Crisp Puebla porcelain canvas with hand-painted corner cobalt ceramic tile frames (`EB Garamond`).
  - **Jade Oaxaca** *(Dark)* — Deep volcanic obsidian slate with emerald jade inlays, 45°-chamfered carved stone blocks, Burnished Temple Gold borders, and chiseled `Cinzel` headers.
  - **Noche de Fiesta** *(Dark)* — Midnight indigo with scalloped hanging *papel picado* buttons, warm marigold gold accents, and alternating festive Orange / Purple / Green navigation tabs (`Fredoka`).

### Gritón (Caller) Mode
- Unbiased Fisher-Yates shuffler with zero duplicate draws per round and a festive stacked-deck ready state
- Tap or swipe the card to call the next card, or toggle **Auto Play** with a live countdown bar and automatic screen wakelock
- Distraction-free **Full Screen** caller mode with an enlarged accessible **Auto Play** control and automatic visual **Recently Called** strip
- **¡Ponte las pilas!** *(Rapid-Fire / Hard Mode)* — calls card names back-to-back with no countdown bar and hides Recently Called history across Gritón, Full Screen, Big Screen, and Party Play
- Quick deck switcher, thumbnail-equipped **Called Cards** history sheet for settling *"¡Buenas!"* disputes, and a round **Reshuffle** confirmation guard

### Tabla (Player Board) & Printable PDFs
- Responsive 4×4 board generator synced live to Gritón's active round
- Compact **"Now Calling"** header bar with Play/Pause & Next controls so auto-calling continues uninterrupted
- Tap-to-mark deck-matched tokens with subtle gold winning-cell highlights and **"¡Lotería!"** claim verification
- **Print Tablas (PDF)** — export multi-page US Letter PDFs (`1-up` full-page or `2-up` half-sheet) of unique randomized Tablas styled with the active deck's artwork and frame

### Big Screen & Party Play (`tv_receiver/`)
- Built-in local Wi-Fi HTTP + WebSocket server (`TvCastServer`) with QR code pairing — display the live caller stage on any Smart TV, laptop, or tablet browser on the same network
- **Party Play (`play.html`)** lets guests scan the QR code from their own phones to play along on synced digital Tablas with deck-matched tokens and no app install required
- Also supports Google Cast CAF (`urn:x-cast:com.bearmoose.mxloteria`)

### Spoken Audio & Game Settings
- Offline `just_audio` playback supporting **Dicho**, **Card Name**, and **Mute** modes plus round callouts
- Configurable **Auto-Draw Speed** (`3s` / `4s` / `6s` / `8s`) and visual mini-grid **Win Patterns** (`Any Line`, `Row`, `Column`, `Diagonal`, `Four Corners`, `Center 2×2`, `Any 2×2`, `X Pattern`, `Full Board`)

---

## Repository Structure

```text
.
├── app/                                # Flutter app (com.bearmoose.mxloteria)
│   ├── assets/
│   │   ├── branding/                   # App icon & Android adaptive/splash assets
│   │   ├── fonts/                      # Bundled offline fonts (Fraunces, DM Serif Display, EB Garamond, Cinzel, Fredoka)
│   │   ├── decks/
│   │   │   ├── classic/                # Complete 54-card WebP deck + deck.json (tracked)
│   │   │   └── <premium_decks>/        # 6 themed deck directories (artwork gitignored)
│   │   ├── audio/
│   │   │   ├── es_mx_{names,dichos,callouts}/  # Free Clásica Spanish audio clips (tracked)
│   │   │   └── <deck>_{names,dichos}/          # Deck-specific voice clips (gitignored)
│   │   └── tv_receiver/                # Bundled copy of Big Screen & Party Play web assets
│   ├── lib/
│   │   ├── core/                       # DeckLoader, DeckShuffler, TablaGenerator, WinPatternValidator, GameController
│   │   ├── models/                     # LoteriaCard, ThemeDeck, DeckCatalog, DeckThemeStyle, AppAppearanceThemeId, GameSettings
│   │   ├── services/                   # AudioService, TvCastServer, CastService, TablaPdfGenerator, PurchaseService, SettingsStorage, WakelockService
│   │   ├── theme/                      # AppTheme (5 heritage themes, custom OutlinedBorders, theme icons & craft ornaments)
│   │   ├── widgets/                    # LoteriaCardWidget, LoteriaWinnerDialog, QrCodeWidget
│   │   └── features/
│   │       ├── caller/                 # Gritón tab, festive card back, Full Screen view, Called History sheet, Big Screen & Party Play sheet
│   │       ├── tabla/                  # 4×4 Tabla tab, Now Calling bar, Print Tablas PDF sheet
│   │       ├── themes/                 # Decks showcase page (3-card fans) & Quick Deck Picker sheet
│   │       └── settings/               # Settings page, Appearance page (3-screen theme previews), WinPatternMiniGrid
│   └── test/                           # Unit & widget test suite (72 tests)
├── tv_receiver/                        # Source HTML/CSS/JS for Big Screen (`index.html`) & Party Play (`play.html`)
├── scripts/
│   ├── generate_audio.py               # Gemini 3.8 Flash TTS es-MX Gritón voice designer & batch .m4a generator
│   ├── optimize_deck.sh                # Batch 1024×1536 WebP converter & resizer (cwebp)
│   └── requirements.txt                # Python dependencies for audio generation
└── PLAN.md                             # Initial project architecture outline
```

---

## Getting Started

### Prerequisites
- Flutter SDK (Dart `^3.13.7`)
- Xcode & CocoaPods (for iOS/macOS) or Android Studio (for Android)
- Optional: `cwebp` (`brew install webp`) for optimizing card artwork
- Optional: Python 3 + `GEMINI_API_KEY` (for generating new TTS voice packs with `scripts/generate_audio.py`)

### Run Locally
```sh
cd app
flutter pub get
flutter run
```

To unlock all Appearance themes and any locally available decks during development testing:
```sh
cd app
flutter run --release --dart-define=DEV_PREVIEW_UNLOCK=true
```

### Run Static Analysis & Tests
```sh
cd app
flutter analyze --fatal-infos
flutter test
```

### Optimize Deck Artwork
Convert `.png`, `.jpg`, or unoptimized `.webp` card art to `1024×1536` WebP:
```sh
./scripts/optimize_deck.sh classic --delete-originals
```

### Generate Spanish Gritón Voice Clips
```sh
export GEMINI_API_KEY="your-key"
python3 scripts/generate_audio.py design-voice
python3 scripts/generate_audio.py generate --voice <voice_id> --dry-run
```

---

## Roadmap
- [x] Core Lotería engine (shuffler, 4×4 tabla generator, win-pattern validator) + 72 unit & widget tests
- [x] Complete 54-card **Clásica** illustrated deck (`1024×1536` WebP) + `deck.json`
- [x] 6 additional illustrated 54-card decks (**Día de Muertos**, **Lucha Libre**, **Retro 8-Bit**, **Maya y Azteca**, **Monumentos**, **Comida Regional**) with custom frames, tokens & voice packs
- [x] 5 craft-driven Mexican heritage **Appearance** themes with Match System pairing & live 3-screen previews
- [x] Offline dual-track Spanish voice playback (`Dicho`, `Card Name`, `Mute`) & round callouts
- [x] **Big Screen & Party Play** embedded local Wi-Fi server with QR code pairing & synced guest Tablas
- [x] Printable US Letter **Tablas** PDF export (`1-up` and `2-up`)
- [x] **¡Ponte las pilas!** rapid-fire mode, Full Screen caller with visual recents, and custom app icons/splashes
- [ ] App Store (StoreKit) & Google Play Billing integration for premium deck purchases and restore
- [ ] Store listing screenshots, privacy policy & production release builds (iOS / Android)

---

## License

- **Source Code:** Licensed under the **MIT License** — see [LICENSE](LICENSE).
- **Artwork, Audio & Branding (`app/assets/`):** **All Rights Reserved**, Copyright © 2026 BearMoose. Card illustrations, icons, splash graphics, and audio assets are not covered by the MIT License and may not be redistributed or reused without written permission.
