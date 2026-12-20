#!/usr/bin/env bash
set -euo pipefail

# Batch-convert and optimize Mexican Lotería deck card images into true WebP.
#
# Usage:
#   ./scripts/optimize_deck.sh classic
#   ./scripts/optimize_deck.sh app/assets/decks/dia_de_muertos --delete-originals
#   ./scripts/optimize_deck.sh classic --quality 82 --no-resize

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
DECKS_ROOT="${REPO_ROOT}/app/assets/decks"

QUALITY=85
METHOD=6
TARGET_WIDTH=1024
TARGET_HEIGHT=1536
DO_RESIZE=1
DELETE_ORIGINALS=0
FORCE=0
DRY_RUN=0
TARGET=""

usage() {
  cat <<'EOF'
Usage: scripts/optimize_deck.sh <deck-id-or-dir> [options]

Converts PNG/JPG/JPEG or misnamed WebP card artwork in a deck folder into
optimized true WebP files using cwebp.

Arguments:
  <deck-id-or-dir>      Theme folder name under app/assets/decks/ (e.g. classic,
                        dia_de_muertos) or a path to any image directory.

Options:
  -q, --quality <0-100> WebP quality (default: 85)
  -m, --method <0-6>    Compression effort 0..6 (default: 6)
  -w, --width <px>      Target width in pixels (default: 1024)
  -h, --height <px>     Target height in pixels (default: 1536)
      --no-resize       Keep original image dimensions
      --delete-originals Remove .png/.jpg/.jpeg source files after conversion
      --force           Re-encode files even if already WebP at target size
      --dry-run         Show planned conversions without writing files
      --help            Show this help message
EOF
}

format_bytes() {
  local bytes="$1"
  if (( bytes >= 1048576 )); then
    awk -v b="$bytes" 'BEGIN { printf "%.2f MB", b / 1048576 }'
  elif (( bytes >= 1024 )); then
    awk -v b="$bytes" 'BEGIN { printf "%.1f KB", b / 1024 }'
  else
    printf "%d B" "$bytes"
  fi
}

file_size_bytes() {
  if stat -f%z "$1" >/dev/null 2>&1; then
    stat -f%z "$1"
  else
    stat -c%s "$1"
  fi
}

is_real_webp() {
  file -b "$1" 2>/dev/null | grep -qi 'Web/P'
}

# Parse arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    -q|--quality)
      QUALITY="${2:?Missing value for $1}"
      shift 2
      ;;
    -m|--method)
      METHOD="${2:?Missing value for $1}"
      shift 2
      ;;
    -w|--width)
      TARGET_WIDTH="${2:?Missing value for $1}"
      shift 2
      ;;
    -h|--height)
      TARGET_HEIGHT="${2:?Missing value for $1}"
      shift 2
      ;;
    --no-resize)
      DO_RESIZE=0
      shift
      ;;
    --delete-originals)
      DELETE_ORIGINALS=1
      shift
      ;;
    --force)
      FORCE=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --help)
      usage
      exit 0
      ;;
    -*)
      echo "Error: Unknown option '$1'" >&2
      usage >&2
      exit 1
      ;;
    *)
      if [[ -z "$TARGET" ]]; then
        TARGET="$1"
      else
        echo "Error: Unexpected extra argument '$1'" >&2
        usage >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$TARGET" ]]; then
  echo "Error: Missing <deck-id-or-dir>." >&2
  usage >&2
  exit 1
fi

if ! command -v cwebp >/dev/null 2>&1; then
  echo "Error: 'cwebp' not found. Install it with: brew install webp" >&2
  exit 1
fi

if [[ -d "$TARGET" ]]; then
  DECK_DIR="$(cd "$TARGET" && pwd)"
elif [[ -d "${DECKS_ROOT}/${TARGET}" ]]; then
  DECK_DIR="${DECKS_ROOT}/${TARGET}"
else
  echo "Error: Directory not found: '$TARGET' (also checked '${DECKS_ROOT}/${TARGET}')" >&2
  exit 1
fi

TMP_FILE=""
cleanup() {
  if [[ -n "$TMP_FILE" && -f "$TMP_FILE" ]]; then
    rm -f "$TMP_FILE"
  fi
}
trap cleanup EXIT INT TERM

# Collect matching image files (sorted, bash 3.2 compatible)
FILES=()
while IFS= read -r -d '' filepath; do
  FILES+=("$filepath")
done < <(
  find "$DECK_DIR" -maxdepth 1 -type f \
    \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
    ! -name '*.tmp.webp' \
    -print0 | LC_ALL=C sort -z
)

if [[ ${#FILES[@]} -eq 0 ]]; then
  echo "No image files (.png/.jpg/.jpeg/.webp) found in: $DECK_DIR"
  exit 0
fi

echo "Optimizing deck: $DECK_DIR"
if (( DO_RESIZE )); then
  echo "Settings: quality=${QUALITY}, method=${METHOD}, resize=${TARGET_WIDTH}x${TARGET_HEIGHT}"
else
  echo "Settings: quality=${QUALITY}, method=${METHOD}, resize=none"
fi
echo ""

TOTAL_BEFORE=0
TOTAL_AFTER=0
CONVERTED=0
SKIPPED=0

for src in "${FILES[@]}"; do
  base="$(basename "$src")"
  ext="${base##*.}"
  ext_lower="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"
  stem="${base%.*}"
  dest="${DECK_DIR}/${stem}.webp"

  # Skip files that are already true WebP (unless --force or dimensions differ when resizing).
  if [[ "$ext_lower" == "webp" ]] && (( FORCE == 0 )) && is_real_webp "$src"; then
    if (( DO_RESIZE == 0 )); then
      echo "  skip  $base (already WebP; use --force to re-encode)"
      SKIPPED=$((SKIPPED + 1))
      continue
    fi
    if command -v webpinfo >/dev/null 2>&1; then
      cur_w="$(webpinfo "$src" 2>/dev/null | awk '/Width:/ {print $2; exit}')"
      cur_h="$(webpinfo "$src" 2>/dev/null | awk '/Height:/ {print $2; exit}')"
      if [[ "$cur_w" == "$TARGET_WIDTH" && "$cur_h" == "$TARGET_HEIGHT" ]]; then
        echo "  skip  $base (already WebP ${cur_w}x${cur_h}; use --force to re-encode)"
        SKIPPED=$((SKIPPED + 1))
        continue
      fi
    fi
  fi

  before_bytes="$(file_size_bytes "$src")"
  TOTAL_BEFORE=$((TOTAL_BEFORE + before_bytes))

  if (( DRY_RUN )); then
    src_type="$(file -b "$src" | cut -d',' -f1)"
    echo "  plan  $base ($src_type, $(format_bytes "$before_bytes")) -> $(basename "$dest")"
    CONVERTED=$((CONVERTED + 1))
    continue
  fi

  TMP_FILE="${DECK_DIR}/.${stem}.tmp.webp"
  cwebp_args=(-quiet -q "$QUALITY" -m "$METHOD")
  if (( DO_RESIZE )); then
    cwebp_args+=(-resize "$TARGET_WIDTH" "$TARGET_HEIGHT")
  fi

  cwebp "${cwebp_args[@]}" "$src" -o "$TMP_FILE"
  mv "$TMP_FILE" "$dest"
  TMP_FILE=""

  after_bytes="$(file_size_bytes "$dest")"
  TOTAL_AFTER=$((TOTAL_AFTER + after_bytes))
  CONVERTED=$((CONVERTED + 1))

  pct="$(awk -v b="$before_bytes" -v a="$after_bytes" 'BEGIN { if (b > 0) printf "%.1f%%", ((b - a) * 100.0) / b; else print "0.0%" }')"
  echo "  done  $base -> $(basename "$dest"): $(format_bytes "$before_bytes") -> $(format_bytes "$after_bytes") (${pct} saved)"

  if (( DELETE_ORIGINALS )) && [[ "$src" != "$dest" ]]; then
    rm -f "$src"
  fi
done

echo ""
if (( DRY_RUN )); then
  echo "Dry run complete: ${CONVERTED} file(s) would be converted, ${SKIPPED} skipped."
elif (( CONVERTED > 0 )); then
  total_pct="$(awk -v b="$TOTAL_BEFORE" -v a="$TOTAL_AFTER" 'BEGIN { if (b > 0) printf "%.1f%%", ((b - a) * 100.0) / b; else print "0.0%" }')"
  echo "Summary: ${CONVERTED} converted, ${SKIPPED} skipped | $(format_bytes "$TOTAL_BEFORE") -> $(format_bytes "$TOTAL_AFTER") (${total_pct} saved)"
else
  echo "Summary: 0 converted, ${SKIPPED} skipped."
fi
