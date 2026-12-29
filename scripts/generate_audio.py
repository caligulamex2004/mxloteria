#!/usr/bin/env python3
"""Generate Mexican Lotería Gritón audio clips (.m4a) using Gemini 3.8 Flash TTS.

Two-step workflow:
  1) Design & audition a custom es-MX Gritón voice (saves a reusable voice_... ID):
       export GEMINI_API_KEY="your-key"   # or put GEMINI_API_KEY=... in repo .env
       python3 scripts/generate_audio.py design-voice

  2) Generate all 111 clips (54 names + 54 dichos + 3 callouts) from classic/deck.json:
       python3 scripts/generate_audio.py generate --voice voice_abc123...

  Helpful utilities:
    - List voices already saved in your Gemini project:
        python3 scripts/generate_audio.py list-voices
    - Preview missing clips offline:
        python3 scripts/generate_audio.py generate --voice voice_abc123... --dry-run
    - Test cards 1-3 before running all 54:
        python3 scripts/generate_audio.py generate --voice voice_abc123... --cards 1-3
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
APP_ROOT = REPO_ROOT / "app"
DEFAULT_DECK_JSON = APP_ROOT / "assets" / "decks" / "classic" / "deck.json"
DEFAULT_ENV_FILE = REPO_ROOT / ".env"

DEFAULT_MODEL = "gemini-3.8-flash-tts"
DEFAULT_TIMEOUT_SECONDS = 60.0

DEFAULT_VOICE_PROMPT = (
    "A warm, resonant, distinctive masculine voice in his 40s with a natural, "
    "native central Mexican Spanish (es-MX) accent—never Spain or generic neutral "
    "Latin American. Sounds like a charismatic, seasoned cantador de lotería "
    "hosting a lively family gathering: conversational, culturally authentic, "
    "playful, confident, and gently theatrical with natural Mexican picardía, "
    "crisp diction, and a rhythmic, engaging cadence—never sounding commercial, "
    "robotic, cartoonish, or like someone reading a script."
)
NOCTURNAL_VOICE_PROMPT = (
    "A rich, warm, resonant baritone masculine voice in his late 40s with a "
    "natural, native central Mexican Spanish (es-MX) accent—never Spain or "
    "generic neutral Latin American. Sounds like a beloved, charismatic Mexican "
    "storyteller and cantador de lotería hosting a glowing candlelit Día de "
    "Muertos family velada: deeply warm, velvety, soulful, affectionately "
    "theatrical, and quietly celebratory—never gloomy, eerie, scary, spooky, "
    "robotic, or like a commercial announcer—with crisp diction and a musical, "
    "rhythmic Mexican cadence."
)
NAME_STYLE_INSTRUCTION = (
    "high-energy, booming, jubilant Mexican bingo-night announcer calling out "
    "a card name to a packed festive room, crisp clear triumphant projection, "
    "rhythmic Chilango cantadito with strong drawn-out emphasis on the final word"
)
DICHO_STYLE_INSTRUCTION = (
    "high-energy, booming, jubilant Mexican bingo-night announcer calling "
    "Lotería to a packed festive room, crisp clear triumphant projection, "
    "rhythmic Chilango cantadito with strong drawn-out emphasis on the final "
    "word of each phrase"
)
NOCTURNAL_NAME_STYLE_INSTRUCTION = (
    "lively, warm, charismatic Mexican Lotería caller announcing a card name "
    "at a vibrant festive Día de Muertos family game night, brisk energetic "
    "pacing, rich baritone projection, rhythmic central Mexican cantadito "
    "with bright celebratory punch on the final word"
)
NOCTURNAL_DICHO_STYLE_INSTRUCTION = (
    "lively, warm, charismatic Mexican Lotería caller hosting a vibrant festive "
    "Día de Muertos family game night, brisk upbeat conversational pacing, "
    "rich expressive baritone projection, rhythmic central Mexican cantadito "
    "with bright celebratory punch on the final card name"
)
RETRO_ARCADE_VOICE_PROMPT = (
    "An electric, bright, charismatic masculine voice in his 30s with a natural, "
    "native central Mexican Spanish (es-MX) accent—never Spain or generic neutral "
    "Latin American. Sounds like a beloved 1980s Mexican retro arcade tournament "
    "and TV game-show announcer calling Lotería: punchy, energetic, crisp, "
    "playful, fast-paced, and genuinely exciting—never robotic, cheesy, "
    "cartoonish, or laughing."
)
RETRO_ARCADE_NAME_STYLE_INSTRUCTION = (
    "punchy, electric, upbeat 1980s Mexican arcade announcer calling out a "
    "Lotería card name with crisp bright projection, brisk rhythmic pacing, "
    "and an exciting game-show finish on the final word"
)
RETRO_ARCADE_DICHO_STYLE_INSTRUCTION = (
    "punchy, electric, upbeat 1980s Mexican arcade announcer calling a Lotería "
    "dicho at a high-energy retro game night, brisk snappy rhythmic pacing, "
    "bright central Mexican Spanish delivery with an exciting triumphant punch "
    "on the final card name"
)
LUCHA_ARENA_VOICE_PROMPT = (
    "A deep, booming, thunderous bass-baritone masculine voice in his 40s with "
    "an authentic, native central Mexican Spanish (es-MX) accent—never Spain or "
    "generic neutral Latin American. Sounds like an iconic Mexican Lucha Libre "
    "ring announcer at a packed, joyous family arena show: rich deep chest "
    "resonance, charismatic showman presenter cadence, playful theatrical "
    "excitement, crisp articulation, and thrilling arena projection—never "
    "aggressive, gravelly, angry, cartoonish, or laughing."
)
LUCHA_ARENA_NAME_STYLE_INSTRUCTION = (
    "deep, booming, charismatic Mexican Lucha Libre ring announcer calling out "
    "a card name at a brisk, snappy game-night pace—rich resonant bass-baritone "
    "projection, crisp punchy delivery, quick exciting presenter energy, "
    "without dragging or stretching out syllables"
)
LUCHA_ARENA_DICHO_STYLE_INSTRUCTION = (
    "deep, booming, charismatic Mexican Lucha Libre ring announcer calling "
    "Lotería at a brisk, upbeat, snappy family game-night pace—rich resonant "
    "bass-baritone projection, rhythmic lively Mexican Spanish presenter "
    "cadence with a punchy arena finish on the final card name, without "
    "slowing down or dragging out syllables"
)
MAYA_AZTEC_VOICE_PROMPT = (
    "A regal, warm, resonant feminine contralto voice in her late 30s with an "
    "authentic, native central Mexican Spanish (es-MX) accent—never Spain or "
    "generic neutral Latin American. Sounds like a proud, luminous Mexican "
    "storyteller and ceremonial cantadora de lotería celebrating Mesoamerican "
    "heritage at a joyful family gathering: rich velvety resonance, dignified "
    "warmth, crisp authentic pronunciation of Nahuatl and Mayan words "
    "(Quetzalcóatl, Tláloc, Xoloitzcuintle, Chichén Itzá), and an engaging "
    "lively rhythmic cadence—never robotic, gloomy, sleepy, or cartoonish."
)
MAYA_AZTEC_NAME_STYLE_INSTRUCTION = (
    "regal, warm, proud Mexican contralto Lotería caller announcing a sacred "
    "Mesoamerican card name with clear luminous projection, crisp authentic "
    "Nahuatl and Mayan Mexican Spanish pronunciation, brisk celebratory "
    "game-night pacing and a resonant confident finish on the final word"
)
MAYA_AZTEC_DICHO_STYLE_INSTRUCTION = (
    "regal, warm, proud Mexican contralto Lotería caller reciting a poetic "
    "Mesoamerican dicho at a lively family game night—velvety expressive "
    "projection, crisp authentic Mexican Spanish pronunciation of Nahuatl and "
    "Mayan names, brisk rhythmic musical cadence with a bright triumphant "
    "finish on the final card name, without dragging syllables"
)
LANDMARKS_VOICE_PROMPT = (
    "A cultured, sun-drenched, charismatic masculine tenor-baritone voice in "
    "his late 40s to early 50s with an authentic, native central Mexican "
    "Spanish (es-MX) accent—never Spain or generic neutral Latin American. "
    "Sounds like a beloved Golden-Age Mexican cinema and cultural travelogue "
    "host celebrating the wonders of Mexico at a lively family Lotería night: "
    "warm, smiling, proud, buoyant, refined yet approachable, with crystal-clear "
    "native Mexican pronunciation of iconic place names (Xochimilco, "
    "Popocatépetl, Iztaccíhuatl, Pátzcuaro, Janitzio, Guanajuato, Oaxaca, "
    "Tepoztlán) and a crisp, rhythmic, upbeat cadence—never stiff, slow, "
    "robotic, or cartoonish."
)
LANDMARKS_NAME_STYLE_INSTRUCTION = (
    "warm, smiling, proud Golden-Age Mexican radio and travelogue host "
    "announcing an iconic Mexican landmark at a lively family Lotería night—"
    "buoyant clear projection, crisp authentic Mexican Spanish pronunciation "
    "of place names, brisk upbeat game-night pacing with a bright celebratory "
    "finish on the final word"
)
LANDMARKS_DICHO_STYLE_INSTRUCTION = (
    "warm, smiling, proud Golden-Age Mexican radio and travelogue host calling "
    "a Lotería dicho celebrating Mexico's wonders at a lively family game night—"
    "buoyant expressive projection, crisp native Mexican Spanish pronunciation "
    "of place names, brisk rhythmic musical cadence with a joyful celebratory "
    "finish on the final landmark name, without dragging syllables"
)
REGIONAL_FOOD_VOICE_PROMPT = (
    "A joyful, warm, vibrant feminine voice in her late 30s to early 40s with "
    "an authentic, native central Mexican Spanish (es-MX) accent—never Spain "
    "or generic neutral Latin American. Sounds like a beloved, charismatic "
    "Mexican cocinera tradicional and lively mercado host calling Lotería at "
    "a bustling Sunday family sobremesa: sunny, affectionate, appetizing, "
    "sparkling with Mexican warmth and picardía, crystal-clear native Mexican "
    "pronunciation of dishes (chiles en nogada, tlayuda, aguachile, "
    "cacahuazintle, cochinita pibil, pambazo), and a brisk, rhythmic, festive "
    "cadence—never robotic, cartoonish, shrill, or commercial."
)
REGIONAL_FOOD_NAME_STYLE_INSTRUCTION = (
    "warm, natural, smiling Mexican woman hosting a lively Sunday family "
    "Lotería game—steady affectionate conversational projection, crisp native "
    "central Mexican Spanish pronunciation, brisk upbeat rhythm, keeping the "
    "exact same warm voice tone without shouting or shifting pitch"
)
REGIONAL_FOOD_DICHO_STYLE_INSTRUCTION = (
    "warm, natural, smiling Mexican woman hosting a lively Sunday family "
    "Lotería game—steady affectionate conversational projection, crisp native "
    "central Mexican Spanish pronunciation, brisk rhythmic musical cadence "
    "that carries smoothly and consistently through the verse and the final "
    "dish name in the exact same warm tone without shifting pitch or shouting"
)
CALLOUT_STYLE_INSTRUCTION = (
    "high-energy, booming, jubilant Mexican bingo-night host rallying a packed "
    "festive room, crisp clear triumphant projection, rhythmic Chilango "
    "cantadito with strong drawn-out emphasis on the final word"
)
WIN_BUENAS_STYLE_INSTRUCTION = (
    "ecstatic, thrilled, booming victory cheer shouting in sudden excitement "
    "after winning a lively family game night, bright celebratory energy "
    "jumping with pure joy, energetic Mexican Spanish exclamation"
)
WIN_LOTERIA_STYLE_INSTRUCTION = (
    "ecstatic, explosive, overjoyed victory shout like yelling Yahtzee or "
    "Bingo after winning the grand prize at a packed fiesta, loud bright "
    "celebratory cheer bursting with pure excitement and a triumphant "
    "drawn-out finish"
)

# Per-card delivery flavors for Classic deck (matched to the jubilant booming announcer tone—no comedic/laugh triggers).
CARD_STYLE_OVERRIDES: dict[int, str] = {
    3: "high-energy, booming, gallant, theatrical Mexican bingo-night announcer calling to a packed festive room, crisp clear projection, rhythmic Chilango cantadito with strong drawn-out emphasis on the final word",
    12: "high-energy, bold, booming, triumphant Mexican bingo-night announcer rallying a packed festive room, crisp clear projection, rhythmic Chilango cantadito with strong drawn-out emphasis on the final word",
    14: "high-energy, booming, dramatic, theatrical Mexican bingo-night announcer calling to a packed festive room, crisp clear projection, rhythmic Chilango cantadito with strong drawn-out emphasis on the final word",
}

STYLE_PRESETS: dict[str, dict[str, Any]] = {
    "classic": {
        "display_name": "Cantador de Lotería MX",
        "voice_prompt": DEFAULT_VOICE_PROMPT,
        "name_style": NAME_STYLE_INSTRUCTION,
        "dicho_style": DICHO_STYLE_INSTRUCTION,
        "card_overrides": CARD_STYLE_OVERRIDES,
        "audition_cards": [
            (
                1,
                "El Gallo",
                "El que le cantó a San Pedro no le volverá a cantar.",
                True,
            ),
        ],
    },
    "nocturnal": {
        "display_name": "Cantador Nocturno Día de Muertos MX",
        "voice_prompt": NOCTURNAL_VOICE_PROMPT,
        "name_style": NOCTURNAL_NAME_STYLE_INSTRUCTION,
        "dicho_style": NOCTURNAL_DICHO_STYLE_INSTRUCTION,
        "card_overrides": {},
        "audition_cards": [
            (
                1,
                "El Xolo",
                "Xoloitzcuintle fiel, guía de las almas por el Mictlán.",
                True,
            ),
            (
                27,
                "La Catrina",
                "Elegante y sonriente, reina del baile con sombrero de pluma.",
                False,
            ),
        ],
    },
    "retro_arcade": {
        "display_name": "Locutor Retro Arcade MX",
        "voice_prompt": RETRO_ARCADE_VOICE_PROMPT,
        "name_style": RETRO_ARCADE_NAME_STYLE_INSTRUCTION,
        "dicho_style": RETRO_ARCADE_DICHO_STYLE_INSTRUCTION,
        "card_overrides": {},
        "audition_cards": [
            (
                1,
                "El Gallo",
                "El que le cantó a San Pedro no le volverá a cantar.",
                True,
            ),
            (
                27,
                "El Corazón",
                "No me extrañes corazón, que regreso en el camión.",
                False,
            ),
        ],
    },
    "lucha_arena": {
        "display_name": "Anunciador de Arena Lucha Libre MX",
        "voice_prompt": LUCHA_ARENA_VOICE_PROMPT,
        "name_style": LUCHA_ARENA_NAME_STYLE_INSTRUCTION,
        "dicho_style": LUCHA_ARENA_DICHO_STYLE_INSTRUCTION,
        "card_overrides": {},
        "audition_cards": [
            (
                1,
                "El Gallo Enmascarado",
                "¡Desde el gallinero salta al cuadrilátero con capa y máscara de campeonato!",
                True,
            ),
            (
                9,
                "El Anunciador",
                "¡De dos a tres caídas sin límite de tiempo, resuena su voz con puro sentimiento!",
                False,
            ),
        ],
    },
    "maya_aztec": {
        "display_name": "Cantadora Maya y Azteca MX",
        "voice_prompt": MAYA_AZTEC_VOICE_PROMPT,
        "name_style": MAYA_AZTEC_NAME_STYLE_INSTRUCTION,
        "dicho_style": MAYA_AZTEC_DICHO_STYLE_INSTRUCTION,
        "card_overrides": {},
        "audition_cards": [
            (
                1,
                "Quetzalcóatl",
                "La serpiente emplumada que trae el alba y la sabiduría.",
                True,
            ),
            (
                15,
                "El Xoloitzcuintle",
                "Fiel compañero de los caminos del alma.",
                False,
            ),
            (
                30,
                "Chichén Itzá",
                "Maravilla maya donde el sol dibuja a la serpiente.",
                False,
            ),
        ],
    },
    "landmarks": {
        "display_name": "Narrador Monumentos México Lindo MX",
        "voice_prompt": LANDMARKS_VOICE_PROMPT,
        "name_style": LANDMARKS_NAME_STYLE_INSTRUCTION,
        "dicho_style": LANDMARKS_DICHO_STYLE_INSTRUCTION,
        "card_overrides": {},
        "audition_cards": [
            (
                1,
                "El Ángel de la Independencia",
                "La victoria alada que vigila el corazón de Reforma.",
                True,
            ),
            (
                9,
                "Xochimilco",
                "Trajineras de colores y mariachis sobre canales de flores.",
                False,
            ),
            (
                39,
                "Popocatépetl e Iztaccíhuatl",
                "El guerrero humeante y la mujer dormida vestidos de nieve.",
                False,
            ),
        ],
    },
    "regional_food": {
        "display_name": "Cantadora Comida Regional MX",
        "voice_prompt": REGIONAL_FOOD_VOICE_PROMPT,
        "name_style": REGIONAL_FOOD_NAME_STYLE_INSTRUCTION,
        "dicho_style": REGIONAL_FOOD_DICHO_STYLE_INSTRUCTION,
        "card_overrides": {},
        "audition_cards": [
            (
                1,
                "Los Tacos al Pastor",
                "Del trompo encendido con piña, cilantro y su limoncito.",
                True,
            ),
            (
                16,
                "El Pozole Rojo",
                "Maíz cacahuazintle humeante con rábano, lechuga y orégano.",
                False,
            ),
            (
                23,
                "La Tlayuda",
                "Tortilla gigante al carbón con asiento, quesillo y tasajo de Oaxaca.",
                False,
            ),
        ],
    },
}


def resolve_style_preset(
    preset_arg: str,
    deck_id: str | None = None,
) -> tuple[str, dict[str, Any]]:
    if preset_arg == "auto":
        if deck_id == "dia_de_muertos":
            return "nocturnal", STYLE_PRESETS["nocturnal"]
        if deck_id == "retro_8bit":
            return "retro_arcade", STYLE_PRESETS["retro_arcade"]
        if deck_id == "lucha_libre":
            return "lucha_arena", STYLE_PRESETS["lucha_arena"]
        if deck_id == "maya_aztec":
            return "maya_aztec", STYLE_PRESETS["maya_aztec"]
        if deck_id == "landmarks":
            return "landmarks", STYLE_PRESETS["landmarks"]
        if deck_id == "regional_food":
            return "regional_food", STYLE_PRESETS["regional_food"]
        return "classic", STYLE_PRESETS["classic"]
    return preset_arg, STYLE_PRESETS[preset_arg]


def format_name_transcript(name: str) -> str:
    return f"¡{name}!"


def format_dicho_transcript(
    card_id: int,
    name: str,
    dicho: str,
    *,
    append_name: bool = True,
) -> str:
    del card_id
    if append_name:
        return f"{dicho} <short pause> ¡{name}!"
    return dicho

# Extra iconic game callouts stored under app/assets/audio/es_mx_callouts/.
# Tuple: (key, transcript, relative_asset_path, style_instruction)
EXTRA_CALLOUTS: list[tuple[str, str, str, str]] = [
    (
        "corre_y_se_va",
        "¡Corre y se va corriendo!",
        "assets/audio/es_mx_callouts/corre_y_se_va.m4a",
        CALLOUT_STYLE_INSTRUCTION,
    ),
    (
        "buenas",
        "¡Buenas!",
        "assets/audio/es_mx_callouts/buenas.m4a",
        WIN_BUENAS_STYLE_INSTRUCTION,
    ),
    (
        "loteria",
        "¡Lotería!",
        "assets/audio/es_mx_callouts/loteria.m4a",
        WIN_LOTERIA_STYLE_INSTRUCTION,
    ),
]


def log(message: str, *, err: bool = False) -> None:
    print(message, file=sys.stderr if err else sys.stdout, flush=True)


def load_dotenv_if_needed() -> None:
    """Loads GEMINI_API_KEY from repo-root .env if not already in environment."""
    if os.environ.get("GEMINI_API_KEY") or not DEFAULT_ENV_FILE.is_file():
        return
    for raw_line in DEFAULT_ENV_FILE.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, val = line.split("=", 1)
        key = key.strip()
        val = val.strip().strip('"').strip("'")
        if key == "GEMINI_API_KEY" and val:
            os.environ["GEMINI_API_KEY"] = val
            return


def parse_card_filter(spec: str | None) -> set[int] | None:
    """Parses card ID specs like '1,2,5-10' into a set of ints."""
    if not spec:
        return None
    selected: set[int] = set()
    for part in spec.split(","):
        part = part.strip()
        if not part:
            continue
        if "-" in part:
            start_s, end_s = part.split("-", 1)
            start, end = int(start_s), int(end_s)
            if start > end:
                raise ValueError(f"Invalid card range '{part}': start > end.")
            selected.update(range(start, end + 1))
        else:
            selected.add(int(part))
    return selected


def require_ffmpeg() -> None:
    if shutil.which("ffmpeg") is None:
        sys.exit("Error: 'ffmpeg' not found in PATH. Install with: brew install ffmpeg")


def create_genai_client(*, timeout: float = DEFAULT_TIMEOUT_SECONDS) -> Any:
    load_dotenv_if_needed()
    api_key = os.environ.get("GEMINI_API_KEY")
    if not api_key:
        sys.exit(
            "Error: GEMINI_API_KEY is not set.\n"
            "Either run: export GEMINI_API_KEY=\"your-key\"\n"
            "Or add GEMINI_API_KEY=your-key to .env (gitignored) in the repo root."
        )
    try:
        from google import genai
    except ImportError:
        sys.exit(
            "Error: 'google-genai' Python package is not installed.\n"
            "Run: .venv/bin/pip install -r scripts/requirements.txt"
        )
    return genai.Client(
        http_options={
            "api_version": "v1beta",
            "timeout": int(timeout * 1000),
            "retry_options": {"attempts": 1},
        }
    )


def encode_wav_to_m4a(wav_bytes: bytes, dest_path: Path, bitrate: str = "96k") -> None:
    """Normalizes loudness and encodes 24 kHz WAV bytes to AAC .m4a atomically."""
    dest_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_m4a = dest_path.with_name(f".{dest_path.stem}.tmp.m4a")

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp_wav:
        tmp_wav.write(wav_bytes)
        tmp_wav_path = Path(tmp_wav.name)

    try:
        cmd = [
            "ffmpeg",
            "-y",
            "-v",
            "error",
            "-i",
            str(tmp_wav_path),
            "-af",
            "loudnorm=I=-16:TP=-1.5:LRA=11",
            "-ac",
            "1",
            "-c:a",
            "aac",
            "-b:a",
            bitrate,
            "-movflags",
            "+faststart",
            str(tmp_m4a),
        ]
        subprocess.run(cmd, check=True)
        tmp_m4a.replace(dest_path)
    finally:
        tmp_wav_path.unlink(missing_ok=True)
        if tmp_m4a.exists():
            tmp_m4a.unlink(missing_ok=True)


def synthesize_clip(
    client: Any,
    *,
    model: str,
    voice: str,
    text: str,
    style: str,
    timeout: float = DEFAULT_TIMEOUT_SECONDS,
    max_retries: int = 6,
) -> bytes:
    """Calls Gemini 3.8 Flash TTS via Interactions API with visible 429 backoff."""
    backoff = 5.0
    for attempt in range(1, max_retries + 1):
        started = time.monotonic()
        try:
            interaction = client.interactions.create(
                model=model,
                store=False,
                timeout=timeout,
                input=[
                    {
                        "type": "user_input",
                        "content": [
                            {
                                "type": "text",
                                "text": text,
                                "annotations": [
                                    {
                                        "type": "speech_metadata",
                                        "style": style,
                                    }
                                ],
                            }
                        ],
                    }
                ],
                response_format={"type": "audio"},
                generation_config={
                    "speech_config": [
                        {"voice": voice},
                    ]
                },
            )
            output_audio = getattr(interaction, "output_audio", None)
            if not output_audio or not getattr(output_audio, "data", None):
                raise RuntimeError("No audio payload returned in interaction.output_audio.")
            elapsed = time.monotonic() - started
            log(f"    synthesized in {elapsed:.1f}s")
            return base64.b64decode(output_audio.data)
        except Exception as exc:  # noqa: BLE001
            elapsed = time.monotonic() - started
            if attempt == max_retries:
                raise
            is_rate_limit = "429" in str(exc) or "rate" in type(exc).__name__.lower()
            wait_s = max(backoff, 22.0) if is_rate_limit else backoff
            reason = "rate limit (HTTP 429)" if is_rate_limit else str(exc)
            log(
                f"    attempt {attempt} hit {reason} after {elapsed:.1f}s; "
                f"waiting {wait_s:.0f}s before retry...",
                err=True,
            )
            time.sleep(wait_s)
            backoff = min(backoff * 2.0, 60.0)
    raise RuntimeError("Unreachable retry loop termination.")


def cmd_list_voices(args: argparse.Namespace) -> int:
    client = create_genai_client()
    log("Fetching custom prompted voices from your Gemini project...")
    response = client.voices.list(type="prompted", timeout=args.timeout)
    voices = getattr(response, "voices", None) or list(response)
    if not voices:
        log("No saved prompted voices found.")
        return 0
    for v in voices:
        vid = getattr(v, "id", getattr(v, "name", "?"))
        display = getattr(v, "display_name", "")
        lang = getattr(v, "language_code", "")
        log(f"  {vid}  |  {display}  ({lang})")
    return 0


def _generate_audition_clips(
    client: Any,
    *,
    model: str,
    voice_id: str,
    out_dir: Path,
    bitrate: str,
    timeout: float,
    preset: dict[str, Any],
) -> list[Path]:
    saved_paths: list[Path] = []
    audition_cards = preset["audition_cards"]
    name_style = preset["name_style"]
    dicho_style = preset["dicho_style"]

    total_clips = sum(2 if include_name else 1 for _, _, _, include_name in audition_cards)
    step = 0
    for card_id, name, dicho, include_name in audition_cards:
        if include_name:
            step += 1
            sample_name_m4a = out_dir / f"audition_{card_id:02d}_name.m4a"
            log(f"[{step}/{total_clips}] Generating #{card_id:02d} {name} card-name audition...")
            name_wav = synthesize_clip(
                client,
                model=model,
                voice=voice_id,
                text=format_name_transcript(name),
                style=name_style,
                timeout=timeout,
            )
            encode_wav_to_m4a(name_wav, sample_name_m4a, bitrate=bitrate)
            log(f"    saved: {sample_name_m4a}")
            saved_paths.append(sample_name_m4a)

        step += 1
        sample_dicho_m4a = out_dir / f"audition_{card_id:02d}_dicho.m4a"
        log(f"[{step}/{total_clips}] Generating #{card_id:02d} {name} dicho audition...")
        dicho_wav = synthesize_clip(
            client,
            model=model,
            voice=voice_id,
            text=format_dicho_transcript(card_id, name, dicho),
            style=dicho_style,
            timeout=timeout,
        )
        encode_wav_to_m4a(dicho_wav, sample_dicho_m4a, bitrate=bitrate)
        log(f"    saved: {sample_dicho_m4a}")
        saved_paths.append(sample_dicho_m4a)

    return saved_paths


def cmd_audition(args: argparse.Namespace) -> int:
    require_ffmpeg()
    client = create_genai_client(timeout=args.timeout)
    out_dir = Path(args.out_dir).expanduser().resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    preset_name, preset = resolve_style_preset(args.style_preset)

    log(f"Using existing voice ID: {args.voice} (style preset: {preset_name})")
    saved_paths = _generate_audition_clips(
        client,
        model=args.model,
        voice_id=args.voice,
        out_dir=out_dir,
        bitrate=args.bitrate,
        timeout=args.timeout,
        preset=preset,
    )
    log("\nAudition on macOS with:")
    for p in saved_paths:
        log(f"  afplay {p}")
    return 0


def cmd_design_voice(args: argparse.Namespace) -> int:
    require_ffmpeg()
    client = create_genai_client(timeout=args.timeout)

    out_dir = Path(args.out_dir).expanduser().resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    preset_name, preset = resolve_style_preset(args.style_preset)
    display_name = args.display_name or preset["display_name"]
    voice_prompt = args.prompt or preset["voice_prompt"]

    log(
        f"Creating custom es-MX voice '{display_name}' (preset={preset_name}) "
        f"with {args.model} (timeout={args.timeout:.0f}s)..."
    )
    t0 = time.monotonic()
    created_voice = client.voices.create(
        store=True,
        timeout=args.timeout,
        voice={
            "model": args.model,
            "type": "prompted",
            "display_name": display_name,
            "gender": args.gender,
            "language_code": "es-MX",
            "prompted": {
                "input": voice_prompt,
            },
        },
    )

    voice_id = created_voice.id
    (out_dir / "voice_id.txt").write_text(f"{voice_id}\n", encoding="utf-8")
    log(f"    created voice ID: {voice_id} (in {time.monotonic() - t0:.1f}s)")
    log(f"    saved voice ID to: {out_dir / 'voice_id.txt'}")

    sample_audio = getattr(created_voice, "sample_audio", None)
    if sample_audio and getattr(sample_audio, "data", None):
        sample_wav = out_dir / "voice_sample.wav"
        sample_wav.write_bytes(base64.b64decode(sample_audio.data))
        log(f"    saved model preview: {sample_wav}")

    # Brief pause so newly created voice_id propagates before first TTS synthesis.
    time.sleep(2.0)

    saved_paths = _generate_audition_clips(
        create_genai_client(timeout=args.timeout),
        model=args.model,
        voice_id=voice_id,
        out_dir=out_dir,
        bitrate=args.bitrate,
        timeout=args.timeout,
        preset=preset,
    )

    log("\nAudition on macOS with:")
    for p in saved_paths:
        log(f"  afplay {p}")
    log("\nWhen you love the voice, generate the deck clips with:")
    if preset_name == "nocturnal":
        log(
            f"  .venv/bin/python3 scripts/generate_audio.py generate "
            f"--deck app/assets/decks/dia_de_muertos/deck.json --tracks both "
            f"--style-preset nocturnal --voice {voice_id}"
        )
    else:
        log(f"  .venv/bin/python3 scripts/generate_audio.py generate --voice {voice_id}")
    return 0


def cmd_generate(args: argparse.Namespace) -> int:
    deck_path = Path(args.deck).expanduser().resolve()
    if not deck_path.is_file():
        sys.exit(f"Error: deck.json not found at {deck_path}")

    deck_data = json.loads(deck_path.read_text(encoding="utf-8"))
    deck_id = str(deck_data.get("deckId", ""))
    preset_name, preset = resolve_style_preset(args.style_preset, deck_id=deck_id)
    name_style = preset["name_style"]
    dicho_style = preset["dicho_style"]
    card_overrides: dict[int, str] = preset["card_overrides"]

    cards: list[dict[str, Any]] = deck_data.get("cards", [])
    card_filter = parse_card_filter(args.cards)
    if card_filter is not None:
        cards = [c for c in cards if c["id"] in card_filter]

    if not cards and args.tracks != "callouts":
        log("No matching cards found.")
        return 0

    tasks: list[tuple[str, str, str, str, Path]] = []
    if args.tracks in ("names", "dichos", "both", "all"):
        for card in cards:
            card_id = int(card["id"])
            name = str(card["name"])
            dicho = str(card["dicho"])

            if args.tracks in ("names", "both", "all"):
                dest = APP_ROOT / card["audioNamePath"]
                card_style = card_overrides.get(
                    card_id,
                    name_style,
                )
                tasks.append(
                    (
                        f"#{card_id:02d}",
                        "name",
                        format_name_transcript(name),
                        card_style,
                        dest,
                    )
                )
            if args.tracks in ("dichos", "both", "all"):
                dest = APP_ROOT / card["audioDichoPath"]
                spoken_dicho = format_dicho_transcript(
                    card_id,
                    name,
                    dicho,
                    append_name=args.append_name_to_dicho,
                )
                card_style = card_overrides.get(
                    card_id,
                    dicho_style,
                )
                tasks.append(
                    (f"#{card_id:02d}", "dicho", spoken_dicho, card_style, dest)
                )

    if args.tracks == "callouts" or (args.tracks == "all" and card_filter is None):
        for callout_key, text, rel_path, callout_style in EXTRA_CALLOUTS:
            tasks.append(
                (
                    callout_key,
                    "callout",
                    text,
                    callout_style,
                    APP_ROOT / rel_path,
                )
            )

    pending = [t for t in tasks if args.force or not t[4].exists()]
    skipped = len(tasks) - len(pending)

    log(
        f"Deck: {deck_data.get('name', deck_path.name)} (preset={preset_name}) | "
        f"voice={args.voice} | model={args.model}"
    )
    log(
        f"Clips: {len(pending)} to generate, {skipped} already exist "
        f"({'--force enabled' if args.force else 'resumable'})"
    )

    if args.dry_run:
        for label, kind, text, _, dest in pending[:15]:
            log(f"  plan  {label:<14s} [{kind:7s}] -> {dest.relative_to(REPO_ROOT)} | {text}")
        if len(pending) > 15:
            log(f"  ... and {len(pending) - 15} more clip(s).")
        return 0

    if not pending:
        log("All requested clips already exist. Pass --force to regenerate.")
        return 0

    require_ffmpeg()
    client = create_genai_client()

    generated = 0
    for idx, (label, kind, text, style, dest) in enumerate(pending, start=1):
        log(f"[{idx}/{len(pending)}] {label} ({kind}) -> {dest.name} ...")
        wav_bytes = synthesize_clip(
            client,
            model=args.model,
            voice=args.voice,
            text=text,
            style=style,
            timeout=args.timeout,
        )
        encode_wav_to_m4a(wav_bytes, dest, bitrate=args.bitrate)
        size_kb = dest.stat().st_size / 1024.0
        log(f"    saved {dest.relative_to(REPO_ROOT)} ({size_kb:.1f} KB)")
        generated += 1
        if idx < len(pending) and args.delay > 0:
            time.sleep(args.delay)

    log(f"\nDone! Generated {generated} clip(s), skipped {skipped}.")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Generate Lotería Mexicana Gritón .m4a audio clips with Gemini 3.8 Flash TTS."
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_list = sub.add_parser(
        "list-voices",
        help="List custom prompted voices saved in your Gemini project.",
    )
    p_list.add_argument("--timeout", type=float, default=DEFAULT_TIMEOUT_SECONDS)
    p_list.set_defaults(func=cmd_list_voices)

    p_audition = sub.add_parser(
        "audition",
        help="Generate audition clips for an existing voice ID.",
    )
    p_audition.add_argument("--voice", required=True)
    p_audition.add_argument("--model", default=DEFAULT_MODEL)
    p_audition.add_argument(
        "--style-preset",
        choices=tuple(STYLE_PRESETS.keys()),
        default="classic",
    )
    p_audition.add_argument("--bitrate", default="96k")
    p_audition.add_argument("--timeout", type=float, default=DEFAULT_TIMEOUT_SECONDS)
    p_audition.add_argument("--out-dir", default="/tmp/loteria_griton_audition")
    p_audition.set_defaults(func=cmd_audition)

    p_design = sub.add_parser(
        "design-voice",
        help="Create and audition a persistent es-MX Gritón voice via Voice Design.",
    )
    p_design.add_argument("--model", default=DEFAULT_MODEL)
    p_design.add_argument(
        "--style-preset",
        choices=tuple(STYLE_PRESETS.keys()),
        default="classic",
    )
    p_design.add_argument("--display-name", default=None)
    p_design.add_argument("--gender", choices=("male", "female"), default="male")
    p_design.add_argument("--prompt", default=None)
    p_design.add_argument("--bitrate", default="96k")
    p_design.add_argument("--timeout", type=float, default=DEFAULT_TIMEOUT_SECONDS)
    p_design.add_argument(
        "--out-dir",
        default="/tmp/loteria_griton_audition",
        help="Directory to write audition WAV/M4A files (default: /tmp/loteria_griton_audition)",
    )
    p_design.set_defaults(func=cmd_design_voice)

    p_gen = sub.add_parser(
        "generate",
        help="Batch-generate card name, dicho, and callout .m4a clips from deck.json.",
    )
    p_gen.add_argument(
        "--voice",
        required=True,
        help="Designed voice ID (voice_...) from design-voice, or a prebuilt voice name (e.g. Puck, Kore).",
    )
    p_gen.add_argument("--model", default=DEFAULT_MODEL)
    p_gen.add_argument("--deck", default=str(DEFAULT_DECK_JSON))
    p_gen.add_argument(
        "--style-preset",
        choices=("auto", *STYLE_PRESETS.keys()),
        default="auto",
        help="Voice style preset (default: auto-detects per deckId)",
    )
    p_gen.add_argument(
        "--tracks",
        choices=("names", "dichos", "both", "callouts", "all"),
        default="all",
        help="Tracks to generate: names, dichos, both, callouts (3 extra), or all (111 total; default: all)",
    )
    p_gen.add_argument(
        "--cards",
        default=None,
        help="Optional card ID subset, e.g. '1-5' or '1,26,38' (default: all 54)",
    )
    p_gen.add_argument(
        "--append-name-to-dicho",
        action="store_true",
        default=True,
        help="Finish each dicho clip by announcing the card name (default: true)",
    )
    p_gen.add_argument(
        "--no-append-name-to-dicho",
        dest="append_name_to_dicho",
        action="store_false",
        help="Recite only the dicho verse without appending the card name",
    )
    p_gen.add_argument("--bitrate", default="96k")
    p_gen.add_argument("--timeout", type=float, default=DEFAULT_TIMEOUT_SECONDS)
    p_gen.add_argument(
        "--delay",
        type=float,
        default=0.75,
        help="Seconds to pause between API requests to avoid rate limits (default: 0.75)",
    )
    p_gen.add_argument("--force", action="store_true", help="Overwrite existing .m4a clips")
    p_gen.add_argument("--dry-run", action="store_true", help="Preview clips without calling API")
    p_gen.set_defaults(func=cmd_generate)

    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    return int(args.func(args))


if __name__ == "__main__":
    raise SystemExit(main())
