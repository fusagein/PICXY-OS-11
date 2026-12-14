#!/usr/bin/env bash
# PICXY-OS 11 :: prepare build inputs (ISO + LCU) — cache-first.
# Cache = prerelease "iso-cache" in this same repo; files stored as release-asset chunks:
#   kb5030219-x64.msu.lcu.NNN          (2MB chunks, 201 parts)
#   win11-22h2-en-x64v2.iso.part-NNNN  (8MB chunks, 697 parts)
#   manifest.json                      (uploaded only when the cache is COMPLETE)
# If the cache is missing/incomplete the script falls back to the upstream sources,
# then saves the freshly downloaded inputs into the cache for all future runs.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DL="$ROOT/work/dl"
CH="$ROOT/work/chunks"
mkdir -p "$DL"

PY="$(command -v python3 2>/dev/null || command -v python 2>/dev/null || true)"
[ -z "$PY" ] && PY="$(command -v py 2>/dev/null || true)"

ISO_NAME="Win11_22H2_English_x64v2.iso"
ISO_URL_DEFAULT="https://archive.org/download/win-11-22-h-2-english-x-64v-2_20230624/${ISO_NAME}"
ISO_URL="${PICXY_ISO_URL:-$ISO_URL_DEFAULT}"
[ -z "$ISO_URL" ] && ISO_URL="$ISO_URL_DEFAULT"
ISO_SIZE="5842186240"; ISO_MD5="6cbab0315c53ee61159b261a4d5845a0"

LCU_URL="https://catalog.s.download.windowsupdate.com/d/msdownload/update/software/secu/2023/09/windows11.0-kb5030219-x64_659d407821da654d564a3108bf493594bd143ab1.msu"
LCU_SIZE="420090383"; LCU_MD5="${PICXY_LCU_MD5:-}"

SUPPORT_ARCHIVE="${PICXY_SUPPORT_ARCHIVE:-}"
REPO="${GITHUB_REPOSITORY:-}"
GH_TOKEN="${GH_TOKEN:-${GITHUB_TOKEN:-}}"
CACHE_TAG="iso-cache"
ISO_PREFIX="win11-22h2-en-x64v2.iso.part-"
LCU_PREFIX="kb5030219-x64.msu.lcu."

log(){ echo "[dl] $*"; }
log "python: ${PY:-NOT FOUND}"

# ---------- release helpers ----------
CACHE_OK=0
if [ -n "$REPO" ] && [ -n "$GH_TOKEN" ]; then
  if curl -fsSL -o /dev/null -H "Authorization: Bearer $GH_TOKEN" \
      "https://api.github.com/repos/$REPO/releases/tags/$CACHE_TAG" 2>/dev/null; then
    CACHE_OK=1
  fi
fi

build_asset_map(){ # writes $CH/assets.map  (paginated: handles 100+ assets)
  mkdir -p "$CH"
  GH_TOKEN="$GH_TOKEN" REPO="$REPO" PY="$PY" "$PY" - "$CH" <<'PYEOF'
import json,os,subprocess,sys
ch=sys.argv[1]; token=os.environ['GH_TOKEN']; repo=os.environ['REPO']
def api(url):
    out=subprocess.check_output(['curl','-fsSL','-H',f'Authorization: Bearer {token}','-H','Accept: application/vnd.github+json',url])
    return json.loads(out)
rel=api(f'https://api.github.com/repos/{repo}/releases/tags/iso-cache')
rid=rel['id']
assets=[]; page=1
while True:
    batch=api(f'https://api.github.com/repos/{repo}/releases/{rid}/assets?per_page=100&page={page}')
    if not batch: break
    assets+=batch; page+=1
    if page>30: break
with open(f'{ch}/assets.map','w') as f:
    for a in assets: f.write(f"{a['name']} {a['id']}\n")
print(f"[dl] cache assets indexed: {len(assets)}")
PYEOF
}

asset_id(){ awk -v n="$1" '$1==n {print $2}' "$CH/assets.map" 2>/dev/null | head -1; }

fetch_asset(){ # name dest  (direct release URL - no API rate limit)
  curl -fsSL --retry 6 --retry-delay 3 -H "Authorization: Bearer $GH_TOKEN" \
    "https://github.com/$REPO/releases/download/$CACHE_TAG/$1" -o "$2"
}
export -f asset_id fetch_asset 2>/dev/null || true

RESTORE_MODE="${PICXY_CACHE_MODE:-restore}"
if [ "$CACHE_OK" = "1" ] && [ "$RESTORE_MODE" != "off" ] && [ -n "$PY" ]; then
  if build_asset_map && grep -qE '^(manifest\.json|cache-complete) ' "$CH/assets.map"; then
    log "complete cache marker found -> restoring inputs from cache"

    # ---------- LCU from cache ----------
    if [ ! -s "$DL/kb5030219-x64.msu" ]; then
      mapfile -t LC <<< "$(awk -v p="$LCU_PREFIX" 'index($1,p)==1 {print $1}' "$CH/assets.map" | sort)"
      if [ "${#LC[@]}" -gt 0 ]; then
        log "restoring LCU: ${#LC[@]} chunks"
        mkdir -p "$CH/lcu"; rm -f "$CH/lcu/"*
        export GH_TOKEN REPO CH
        printf '%s\n' "${LC[@]}" > "$CH/lcu.list"
        get_lcu_chunk(){ fetch_asset "$1" "$CH/lcu/$1"; }
        export -f get_lcu_chunk 2>/dev/null || true
        cat "$CH/lcu.list" | xargs -P 6 -I{} bash -c 'get_lcu_chunk "$@"' _ {} || true
        cat "$CH/lcu/"kb5030219-x64.msu.lcu.* > "$DL/kb5030219-x64.msu" 2>/dev/null || true
        rm -rf "$CH/lcu"
        sz=$(stat -c%s "$DL/kb5030219-x64.msu" 2>/dev/null || echo 0)
        if [ "$sz" != "$LCU_SIZE" ]; then log "restored LCU bad size ($sz) -> will download from source"; rm -f "$DL/kb5030219-x64.msu"; else log "LCU restored from cache OK ($sz bytes)"; fi
      fi
    fi

    # ---------- ISO from cache ----------
    if [ ! -s "$DL/$ISO_NAME" ]; then
      mapfile -t IC <<< "$(awk -v p="$ISO_PREFIX" 'index($1,p)==1 {print $1}' "$CH/assets.map" | sort)"
      if [ "${#IC[@]}" -gt 0 ]; then
        log "restoring ISO: ${#IC[@]} chunks"
        mkdir -p "$CH/iso"; rm -f "$CH/iso/"*
        printf '%s\n' "${IC[@]}" > "$CH/iso.list"
        export GH_TOKEN REPO CH
        get_iso_chunk(){ fetch_asset "$1" "$CH/iso/$1"; }
        export -f get_iso_chunk 2>/dev/null || true
        cat "$CH/iso.list" | xargs -P 6 -I{} bash -c 'get_iso_chunk "$@"' _ {} || true
        have=$(ls "$CH/iso" 2>/dev/null | wc -l)
        log "iso chunks downloaded: $have / ${#IC[@]}"
        if [ "$have" = "${#IC[@]}" ]; then
          cat "$CH/iso/"win11-22h2-en-x64v2.iso.part-* > "$DL/$ISO_NAME"
          sz=$(stat -c%s "$DL/$ISO_NAME")
          md5=$(md5sum "$DL/$ISO_NAME" | cut -d' ' -f1)
          log "restored ISO: size=$sz md5=$md5"
          if [ "$sz" != "$ISO_SIZE" ] || [ "$md5" != "$ISO_MD5" ]; then
            log "restored ISO is corrupt -> deleting, will download from source"; rm -f "$DL/$ISO_NAME"
          else
            log "ISO restored from cache OK"
          fi
        fi
        rm -rf "$CH/iso" "$CH/iso.list"
      fi
    fi
  else
    log "no complete cache marker -> normal downloads"
  fi
fi

# ---------- support archive (resume from a previous run's artifact) ----------
if [ ! -s "$DL/$ISO_NAME" ] && [ -n "$SUPPORT_ARCHIVE" ] && [ -d "$SUPPORT_ARCHIVE" ]; then
  if [ -f "$SUPPORT_ARCHIVE/PICXY-OS11.iso" ]; then
    log "fast-path: using support-archive ISO"; cp "$SUPPORT_ARCHIVE/PICXY-OS11.iso" "$DL/$ISO_NAME"
  elif [ -d "$SUPPORT_ARCHIVE/dl" ]; then
    log "fast-path: using support-archive dl folder"; cp -r "$SUPPORT_ARCHIVE/dl/." "$DL/" 2>/dev/null || true
  fi
fi

# ---------- upstream downloads ----------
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

# ---------- save to cache if not complete yet ----------
if [ "$CACHE_OK" = "1" ] && [ "$RESTORE_MODE" != "off" ] && [ -n "$PY" ]; then
  if ! grep -qE '^(manifest\.json|cache-complete) ' "$CH/assets.map" 2>/dev/null; then
    log "cache incomplete -> uploading inputs into '$CACHE_TAG' release"
    GH_TOKEN="$GH_TOKEN" REPO="$REPO" "$PY" - "$CH" "$DL" <<'PYEOF' || log "cache save failed (non-fatal, continuing build)"
import json,os,subprocess,sys
ch,dl=sys.argv[1],sys.argv[2]
token=os.environ['GH_TOKEN']; repo=os.environ['REPO']
def api(url, raw=False):
    args=['curl','-fsSL','-H',f'Authorization: Bearer {token}','-H','Accept: application/vnd.github+json',url]
    out=subprocess.check_output(args)
    return out if raw else json.loads(out)
rel=api(f'https://api.github.com/repos/{repo}/releases/tags/iso-cache')
rid=rel['id']
have=set(); page=1
while True:
    batch=api(f'https://api.github.com/repos/{repo}/releases/{rid}/assets?per_page=100&page={page}')
    if not batch: break
    have.update(a['name'] for a in batch); page+=1
    if page>40: break
def upload(name, path):
    if name in have: return '422'
    code=subprocess.run(['curl','-s','-o','/dev/null','-w','%{http_code}','-X','POST',
        '-H',f'Authorization: Bearer {token}','-H','Content-Type: application/octet-stream',
        '--data-binary',f'@{path}',
        f'https://uploads.github.com/repos/{repo}/releases/{rid}/assets?name={name}'],
        capture_output=True,text=True).stdout
    return code
def chunks(src,size,fmt):
    data=open(src,'rb'); i=0; okc=0
    tmp=f'{ch}/up.bin'
    while True:
        d=data.read(size)
        if not d: break
        name=fmt%i
        if name not in have:
            open(tmp,'wb').write(d)
            code=upload(name,tmp)
            if code in ('201','422'): okc+=1
            else: print(f"[dl] upload {name} -> {code}")
        else: okc+=1
        i+=1
    data.close()
    return i, okc
n1,ok1=chunks(f'{dl}/kb5030219-x64.msu',2*1024*1024,'kb5030219-x64.msu.lcu.%03d')
n2,ok2=chunks(f'{dl}/Win11_22H2_English_x64v2.iso',8*1024*1024,'win11-22h2-en-x64v2.iso.part-%04d')
print(f"[dl] chunks: lcu={ok1}/{n1} iso={ok2}/{n2}")
if ok1==201 and ok2==697:
    open(f'{ch}/manifest.json','w').write(json.dumps({
        "iso":{"file":"Win11_22H2_English_x64v2.iso","size":5842186240,"md5":"6cbab0315c53ee61159b261a4d5845a0","parts":697},
        "lcu":{"file":"kb5030219-x64.msu","size":420090383,"parts":201},
        "note":"managed by PICXY-OS-11 build workflow"}))
    print("[dl] manifest upload ->", upload('manifest.json', f'{ch}/manifest.json'))
else:
    print("[dl] cache upload incomplete — next run will continue from source")
PYEOF
  else
    log "cache already complete -> skip save"
  fi
fi
log "inputs ready"
