#!/usr/bin/env bash
# PICXY-OS 11 :: download base ISO + LCU. Runs on the GitHub runner only.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DL="$ROOT/work/dl"
mkdir -p "$DL"

ISO_NAME="Win11_22H2_English_x64v2.iso"
ISO_URL_DEFAULT="https://archive.org/download/win-11-22-h-2-english-x-64v-2_20230624/${ISO_NAME}"
ISO_URL="${PICXY_ISO_URL:-$ISO_URL_DEFAULT}"
[ -z "$ISO_URL" ] && ISO_URL="$ISO_URL_DEFAULT"
ISO_MD5="6cbab0315c53ee61159b261a4d5845a0"

LCU_URL="https://catalog.s.download.windowsupdate.com/d/msdownload/update/software/secu/2023/09/windows11.0-kb5030219-x64_659d407821da654d564a3108bf493594bd143ab1.msu"
LCU_SIZE="420090383"
LCU_MD5="${PICXY_LCU_MD5:-}"

get() {
  local url="$1" out="$2"
  if [ -s "$out" ]; then echo "[=] cached: $(basename "$out")"; return 0; fi
  echo "[>] downloading: $(basename "$out")"
  curl -fL --retry 8 --retry-delay 5 --retry-connrefused --continue-at - -o "$out.part" "$url"
  mv "$out.part" "$out"
}

get "$ISO_URL" "$DL/$ISO_NAME"
echo "[i] verifying ISO md5 (must be $ISO_MD5) ..."
echo "$ISO_MD5  $DL/$ISO_NAME" | md5sum -c - || {
  echo "[x] ISO md5 mismatch -> try a mirror via PICXY_ISO_URL workflow input"; exit 1; }

get "$LCU_URL" "$DL/kb5030219-x64.msu"
ACTUAL="$(stat -c%s "$DL/kb5030219-x64.msu")"
[ "$ACTUAL" = "$LCU_SIZE" ] || { echo "[x] LCU size mismatch: $ACTUAL != $LCU_SIZE"; exit 1; }
echo "[ok] LCU size exact: $ACTUAL bytes (matches Microsoft catalog)"
if [ -n "$LCU_MD5" ]; then echo "$LCU_MD5  $DL/kb5030219-x64.msu" | md5sum -c -; fi
du -sh "$DL"
