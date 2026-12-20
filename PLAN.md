 ~/Code/loteria/
├── app/                          # Flutter mobile app (com.bearmoose.mxloteria)
│   ├── assets/
│   │   ├── decks/
│   │   │   ├── classic/          # Free default deck (01.webp - 54.webp + deck.json)
│   │   │   ├── dia_de_muertos/   # Flagship themed deck
│   │   │   ├── lucha_libre/
│   │   │   ├── retro_8bit/
│   │   │   ├── regional_food/
│   │   │   ├── landmarks/
│   │   │   └── maya_aztec/
│   │   └── audio/
│   │       ├── es_mx_names/      # 54 short card name clips (.ogg/.mp3)
│   │       └── es_mx_dichos/     # 54 short verse clips (.ogg/.mp3)
│   └── lib/
│       ├── core/                 # Deck engine, 4x4 tabla generator, win validator
│       ├── models/               # LoteriaCard, ThemeDeck, GameSettings
│       ├── services/
│       │   ├── audio_service.dart       # just_audio / audioplayers wrapper
│       │   ├── cast_service.dart        # Google Cast SDK bridge
│       │   └── local_tv_server.dart     # Shelf HTTP/WebSocket fallback server
│       └── features/
│           ├── caller/           # Gritón mode (auto-timer, manual draw, history)
│           ├── tabla/            # Player board (frijolitos, win patterns)
│           ├── themes/           # Deck picker & preview
│           └── settings/         # Audio mode (Name only / Dicho / Mute), speed
└── tv_receiver/                  # Static HTML/JS/CSS page for Chromecast & Smart TVs
    ├── index.html                # Full-screen card display + recent card strip
    └── receiver.js               # Handles both Cast SDK & local WebSocket events