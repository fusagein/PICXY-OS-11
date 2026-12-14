#!/usr/bin/env bash
# seeds KB5030219 into the iso-cache release as 2MB chunks so CI can restore it in seconds
set -u
TOKEN=$(cat /tmp/.ghtok)
REL=$(cat /tmp/cache_rel_id.txt)
URL="https://catalog.s.download.windowsupdate.com/d/msdownload/update/software/secu/2023/09/windows11.0-kb5030219-x64_659d407821da654d564a3108bf493594bd143ab1.msu"
W=/home/user/.cache/seedwork; mkdir -p $W; cd $W

if [ ! -s lcu.msu ]; then
  echo "[>] downloading lcu"
  curl -fsSL --retry 5 -o lcu.msu "$URL" || { echo "[x] lcu download failed"; exit 1; }
fi
SIZE=$(stat -c%s lcu.msu); echo "[i] lcu size: $SIZE"
[ "$SIZE" = "420090383" ] || { echo "[x] size mismatch"; exit 1; }

# existing assets map
curl -s -H "Authorization: Bearer $TOKEN" "https://api.github.com/repos/fusagein/PICXY-OS-11/releases/$REL/assets?per_page=100" > assets.json
python3 - <<'PY' > existing.txt
import json
try:
    for a in json.load(open('assets.json')):
        print(a['name'])
except Exception: pass
PY
wc -l existing.txt

split -b 2097152 -d -a 3 lcu.msu lcu.
N=$(ls lcu.[0-9][0-9][0-9] 2>/dev/null | wc -l); echo "[i] $N chunks to upload"

i=0
for f in lcu.[0-9][0-9][0-9]; do
  i=$((i+1))
  num="${f#lcu.}"
  name="kb5030219-x64.msu.lcu.$num"
  if grep -qx "$name" existing.txt; then continue; fi
  code=$(curl -s -o /dev/null -w "%{http_code}" -X POST \
    -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/octet-stream" \
    --data-binary @"$f" \
    "https://uploads.github.com/repos/fusagein/PICXY-OS-11/releases/$REL/assets?name=$name")
  echo "[$i/$N] $name -> $code"
  if [ "$code" != "201" ] && [ "$code" != "422" ]; then sleep 3; fi
done
echo "SEED DONE"
