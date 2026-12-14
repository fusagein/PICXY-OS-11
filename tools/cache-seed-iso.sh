#!/usr/bin/env bash
# seeds the base ISO into the iso-cache release as 8MB chunks (parallel upload)
set -u
TOKEN=$(cat /tmp/.ghtok)
REL=$(cat /tmp/cache_rel_id.txt)
URL="https://archive.org/download/win-11-22-h-2-english-x-64v-2_20230624/Win11_22H2_English_x64v2.iso"
W=/home/user/.cache/seediso; mkdir -p $W; cd $W

if [ ! -s iso.bin ]; then
  echo "[>] downloading iso (single stream, sandbox is fast)"
  curl -fsSL --retry 8 -C - -o iso.bin "$URL" || { echo "[x] iso download failed"; exit 1; }
fi
SIZE=$(stat -c%s iso.bin); echo "[i] iso size: $SIZE"
[ "$SIZE" = "5842186240" ] || { echo "[x] iso size mismatch"; exit 1; }

MD5=$(md5sum iso.bin | cut -d' ' -f1); echo "[i] iso md5: $MD5"
[ "$MD5" = "6cbab0315c53ee61159b261a4d5845a0" ] || { echo "[x] iso md5 mismatch"; exit 1; }

if [ ! -f part.0000 ]; then
  echo "[>] splitting into 8MB chunks"
  split -b 8388608 -d -a 4 iso.bin part.
fi
N=$(ls part.* | wc -l); echo "[i] chunks: $N"

curl -s -H "Authorization: Bearer $TOKEN" "https://api.github.com/repos/fusagein/PICXY-OS-11/releases/$REL/assets?per_page=100&page=1" > assets1.json
curl -s -H "Authorization: Bearer $TOKEN" "https://api.github.com/repos/fusagein/PICXY-OS-11/releases/$REL/assets?per_page=100&page=2" > assets2.json
curl -s -H "Authorization: Bearer $TOKEN" "https://api.github.com/repos/fusagein/PICXY-OS-11/releases/$REL/assets?per_page=100&page=3" > assets3.json
python3 - <<'PY' > existing.txt
import json
for f in ('assets1.json','assets2.json','assets3.json'):
    try:
        for a in json.load(open(f)): print(a['name'])
    except Exception: pass
PY
echo "[i] existing assets: $(wc -l < existing.txt)"

export TOKEN REL
upload_one() {
  local f="$1" num="${1#part.}"
  local name="win11-22h2-en-x64v2.iso.part-$num"
  if grep -qx "$name" existing.txt; then echo "[=] $name exists"; return 0; fi
  local code=000 try
  for try in 1 2 3 4; do
    code=$(curl -s -o /dev/null -w "%{http_code}" -X POST \
      -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/octet-stream" \
      --data-binary @"$f" \
      "https://uploads.github.com/repos/fusagein/PICXY-OS-11/releases/$REL/assets?name=$name")
    if [ "$code" = "201" ] || [ "$code" = "422" ]; then break; fi
    sleep 4
  done
  echo "$name -> $code"
}
export -f upload_one

echo "[>] uploading $N chunks with 6 parallel streams"
ls part.* | xargs -P 6 -I{} bash -c 'upload_one "$@"' _ {}

echo "[i] verifying asset count"
python3 - <<'PY'
import json,urllib.request,os
token=open('/tmp/.ghtok').read().strip()
rel=open('/tmp/cache_rel_id.txt').read().strip()
names=set(); page=1
while True:
    req=urllib.request.Request(f"https://api.github.com/repos/fusagein/PICXY-OS-11/releases/{rel}/assets?per_page=100&page={page}", headers={'Authorization':'Bearer '+token})
    batch=json.load(urllib.request.urlopen(req))
    if not batch: break
    for a in batch: names.add(a['name'])
    page+=1
iso=[n for n in names if n.startswith('win11-22h2-en-x64v2.iso.part-')]
print(f"[i] iso chunks present: {len(iso)}")
if len(iso)>=697:
    manifest={"iso":{"file":"Win11_22H2_English_x64v2.iso","size":5842186240,"md5":"6cbab0315c53ee61159b261a4d5845a0","parts":len(iso),"prefix":"win11-22h2-en-x64v2.iso.part-"},
              "lcu":{"file":"kb5030219-x64.msu","size":420090383,"prefix":"kb5030219-x64.msu.lcu."}}
    open('/home/user/.cache/seediso/manifest.json','w').write(json.dumps(manifest))
    print("MANIFEST_READY")
else:
    print("INCOMPLETE")
PY
if [ -f manifest.json ]; then
  CODE=$(curl -s -o /dev/null -w "%{http_code}" -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" --data-binary @manifest.json "https://uploads.github.com/repos/fusagein/PICXY-OS-11/releases/$REL/assets?name=manifest.json")
  echo "[i] manifest upload -> $CODE"
  rm -f part.* iso.bin
  echo "ISO SEED DONE"
fi
