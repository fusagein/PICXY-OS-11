#!/usr/bin/env bash
# PICXY-OS 11 :: prepare build inputs (ISO + LCU) — cache-first.
# Cache = prerelease "iso-cache" in this repo (assets = chunks + manifest.json marker).
# Everything cache-related is handled by scripts/cache_io.py (python3).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DL="$ROOT/work/dl"
mkdir -p "$DL"

PY="$(command -v python3 2>/dev/null || command -v python 2>/dev/null || true)"

ISO_NAME="Win11_22H2_English_x64v2.iso"
ISO_URL_DEFAULT="https://archive.org/download/win-11-22-h-2-english-x-64v-2_20230624/${ISO_NAME}"
ISO_URL="${PICXY_ISO_URL:-$ISO_URL_DEFAULT}"
[ -z "$ISO_URL" ] && ISO_URL="$ISO_URL_DEFAULT"
ISO_SIZE="5842186240"; ISO_MD5="6cbab0315c53ee61159b261a4d5845a0"

LCU_URL="https://catalog.s.download.windowsupdate.com/d/msdownload/update/software/secu/2023/09/windows11.0-kb5030219-x64_659d407821da654d564a3108bf493594bd143ab1.msu"
LCU_SIZE="420090383"; LCU_MD5="${PICXY_LCU_MD5:-}"

SUPPORT_ARCHIVE="${PICXY_SUPPORT_ARCHIVE:-}"
MODE="${PICXY_CACHE_MODE:-restore}"     # restore | off
GH_TOKEN="${GH_TOKEN:-${GITHUB_TOKEN:-}}"
export GH_TOKEN

log(){ echo "[dl] $*"; }
log "python: ${PY:-NOT FOUND}"

# ---------- 1) try cache restore (fast path) ----------
CACHE_RESTORED=0
if [ -n "$PY" ] && [ -n "${GITHUB_REPOSITORY:-}" ] && [ -n "$GH_TOKEN" ] && [ "$MODE" != "off" ]; then
  if "$PY" "$ROOT/scripts/cache_io.py" restore "$DL"; then
    CACHE_RESTORED=1
    log "cache restore OK"
  else
    log "cache restore not possible -> upstream downloads"
  fi
fi

# ---------- 2) support archive (resume from previous run artifact) ----------
if [ ! -s "$DL/$ISO_NAME" ] && [ -n "$SUPPORT_ARCHIVE" ] && [ -d "$SUPPORT_ARCHIVE" ]; then
  if [ -f "$SUPPORT_ARCHIVE/PICXY-OS11.iso" ]; then
    log "fast-path: using support-archive ISO"; cp "$SUPPORT_ARCHIVE/PICXY-OS11.iso" "$DL/$ISO_NAME"
  elif [ -d "$SUPPORT_ARCHIVE/dl" ]; then
    log "fast-path: using support-archive dl folder"; cp -r "$SUPPORT_ARCHIVE/dl/." "$DL/" 2>/dev/null || true
  fi
fi

# ---------- 3) upstream downloads (only what's still missing) ----------
get(){
  local url="$1" out="$2"
  if [ -s "$out" ]; then log "cached: $(basename "$out")"; return 0; fi
  log "downloading: $(basename "$out")"
  curl -fL --retry 8 --retry-delay 5 --retry-connrefused --continue-at - -o "$out.part" "$url"
  mv "$out.part" "$out"
}

if [ ! -s "$DL/$ISO_NAME" ]; then get "$ISO_URL" "$DL/$ISO_NAME"; fi
log "verifying ISO md5 ..."
echo "$ISO_MD5  $DL/$ISO_NAME" | md5sum -c - || { log "ISO md5 mismatch"; exit 1; }

if [ ! -s "$DL/kb5030219-x64.msu" ]; then get "$LCU_URL" "$DL/kb5030219-x64.msu"; fi
ACTUAL=$(stat -c%s "$DL/kb5030219-x64.msu")
[ "$ACTUAL" = "$LCU_SIZE" ] || { log "LCU size mismatch: $ACTUAL != $LCU_SIZE"; exit 1; }
log "LCU size exact: $ACTUAL bytes"
if [ -n "$LCU_MD5" ]; then echo "$LCU_MD5  $DL/kb5030219-x64.msu" | md5sum -c -; fi
du -sh "$DL"

# ---------- 4) populate cache when this run had to fetch from upstream ----------
if [ "$CACHE_RESTORED" = "0" ] && [ -n "$PY" ] && [ -n "${GITHUB_REPOSITORY:-}" ] && [ -n "$GH_TOKEN" ] && [ "$MODE" != "off" ]; then
  log "saving inputs into iso-cache release (best effort)"
  "$PY" "$ROOT/scripts/cache_io.py" save "$DL" || log "cache save failed (non-fatal)"
fi
log "inputs ready"
