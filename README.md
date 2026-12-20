# Loteria MX (Lotería Mexicana)

A modern, family-friendly **Mexican Lotería** mobile app built with Flutter, crafted in a 19th-century Mexican chromolithograph style with a complete 54-card illustrated Classic deck, shared Gritón & Tabla gameplay, dual-track audio architecture, and Chromecast / Smart TV receiver support.

---

## Highlights

- **Complete 54-Card Classic Deck**: All 54 illustrated cards (`01.webp`–`54.webp`, `1024×1536` WebP) driven by a data-driven [deck.json](app/assets/decks/classic/deck.json) schema supporting multiple themed decks and dual audio tracks (card name vs. traditional *dicho*).
- **Gritón (Caller) Mode**:
  - Unbiased Fisher-Yates shuffler with zero duplicate draws per round
  - Manual **Next** (button or tap card) and **Auto Play** timer with live countdown bar
  - Distraction-free **Full Screen** caller view
  - Scrollable **Recent** strip + full **Called Cards** history sheet for settling *"¡Buenas!"* disputes
  - Round **Reshuffle** with confirmation guard
- **Tabla (Player Board) Mode**:
  - Responsive 4×4 board generator synced live to Gritón's active round
  - Compact **"Now Calling"** header bar with Play/Pause & Next mini-controls so auto-calling continues while you play
  - Tap-to-mark tactile **frijolito** tokens
  - Hybrid win experience: valid winning cells subtly highlight in gold, and tapping **"¡Lotería!"** verifies your board against called cards (celebrating valid wins or flagging any uncalled marks)
- **Settings, Decks & Appearance**:
  - Live controls for **Auto-Draw Speed** (`3s` / `4s` / `6s` / `8s`), **Audio Mode** (`Dicho`, `Card Name`, `Mute`), and **Win Patterns** (`Any Line`, `Four Corners`, `Center 2×2`, `X Pattern`, `Full Board`)
  - **Decks** catalog with **Clásica** (free default) and groundwork for upcoming themed decks (`Día de Muertos`, `Lucha Libre`, `Retro 8-Bit`, `Comida Regional`, `Monumentos`, `Maya y Azteca`)
  - **Appearance** page separated from card decks (currently featuring the warm editorial **Papel & Tinta** light theme, with a Warm Charcoal Spotlight full-screen caller mode)
- **Static TV Receiver (`tv_receiver/`)**: Ready-to-host HTML/CSS/JS receiver supporting both Google Cast CAF (`urn:x-cast:com.bearmoose.mxloteria`) and local Wi-Fi WebSocket events.

---

## Repository Structure

```text
.
├── app/                              # Flutter app (com.bearmoose.mxloteria)
│   ├── assets/
│   │   ├── branding/                 # App icon & Android adaptive/splash assets
│   │   ├── decks/
│   │   │   ├── classic/              # Complete 54-card WebP deck + deck.json
│   │   │   └── <future_themes>/      # Upcoming themed deck directories
│   │   └── audio/
│   │       ├── es_mx_names/          # Short card name audio clips (planned)
│   │       └── es_mx_dichos/         # Traditional dicho verse clips (planned)
│   ├── lib/
│   │   ├── core/                     # DeckShuffler, TablaGenerator, WinPatternValidator, GameController
│   │   ├── models/                   # LoteriaCard, ThemeDeck, DeckThemeStyle, GameSettings
│   │   ├── services/                 # AudioService, CastService, LocalTvServer contracts
│   │   ├── theme/                    # Static AppTheme (Papel & Tinta)
│   │   ├── widgets/                  # LoteriaCardWidget (framed card + frijolito token)
│   │   └── features/
│   │       ├── caller/               # Gritón tab, card back, full-screen view, history sheet
│   │       ├── tabla/                # 4×4 Tabla tab, Now Calling bar, ¡Lotería! claim dialog
│   │       ├── themes/               # Decks catalog page
│   │       └── settings/             # Settings & Appearance pages
│   └── test/                         # Unit & widget test suite
├── tv_receiver/                      # Static web receiver for Chromecast & Smart TVs
│   ├── index.html
│   ├── styles.css
│   └── receiver.js
├── scripts/
│   └── optimize_deck.sh              # Batch WebP converter & resizer (cwebp)
└── PLAN.md                           # Project architecture outline
```

---

## Getting Started

### Prerequisites
- Flutter SDK (`>= 3.47` / Dart `^3.13`)
- Xcode & CocoaPods (for iOS/macOS) or Android Studio (for Android)
- Optional: `cwebp` (`brew install webp`) if optimizing new card artwork

### Run Locally
```sh
cd app
flutter pub get
flutter run
```

### Run Tests & Static Analysis
```sh
cd app
flutter analyze
flutter test
```

### Optimize Deck Artwork
When adding new deck artwork (`.png`, `.jpg`, or unoptimized `.webp`), convert to `1024×1536` WebP with:
```sh
./scripts/optimize_deck.sh classic --delete-originals
```

---

## Roadmap
- [x] Core Lotería engine (shuffler, 4×4 tabla generator, win-pattern validator) + unit tests
- [x] Complete 54-card Classic illustrated deck (`1024×1536` WebP) + `deck.json`
- [x] Custom app icon & native splash screens (iOS, Android adaptive + Android 12+, macOS, Web)
- [x] Gritón, Tabla, and Settings flows (with Decks & Appearance subpages)
- [ ] Spanish voice audio clips (`es_mx_names` & `es_mx_dichos`) + `AudioService` playback
- [ ] Google Cast SDK & local Shelf WebSocket TV server integration
- [ ] Additional themed decks (`Día de Muertos`, `Lucha Libre`, etc.) & Appearance themes

---

## License

- **Source Code:** Licensed under the **MIT License** — see [LICENSE](LICENSE).
- **Artwork, Audio & Branding (`app/assets/`):** **All Rights Reserved**, Copyright © 2026 BearMoose. Card illustrations, icons, splash graphics, and audio assets are not covered by the MIT License and may not be redistributed or reused without written permission.
