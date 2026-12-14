#!/usr/bin/env python3
"""
PICXY-OS 11 :: iso-cache <-> work/dl (release assets as chunked storage)

Usage:
  cache_io.py restore  <dl_dir>   # download + reassemble ISO & LCU from the iso-cache release
  cache_io.py save     <dl_dir>   # upload inputs into the iso-cache release (idempotent)

Env: GITHUB_REPOSITORY, GH_TOKEN (or GITHUB_TOKEN). Repo must be public OR token must have repo rights.
Exit codes: 0 = success (fully restored/saved), 1 = partial/failed (caller falls back to upstream).
"""
import concurrent.futures as cf
import hashlib
import json
import os
import sys
import time
import urllib.request

REPO = os.environ.get("GITHUB_REPOSITORY", "")
TOKEN = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN") or ""
TAG = "iso-cache"

ISO_NAME = "Win11_22H2_English_x64v2.iso"
ISO_SIZE = 5842186240
ISO_MD5 = "6cbab0315c53ee61159b261a4d5845a0"
LCU_NAME = "kb5030219-x64.msu"
LCU_SIZE = 420090383

ISO_PREFIX = "win11-22h2-en-x64v2.iso.part-"
LCU_PREFIX = "kb5030219-x64.msu.lcu."
ISO_CHUNK = 8 * 1024 * 1024  # 8 MB
LCU_CHUNK = 2 * 1024 * 1024  # 2 MB

API = "https://api.github.com"


def log(*a):
    print("[cache]", *a, flush=True)


def api_get(url):
    req = urllib.request.Request(url, headers={
        "Authorization": "Bearer " + TOKEN,
        "Accept": "application/vnd.github+json",
    })
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode())


def release_assets():
    rel = api_get(f"{API}/repos/{REPO}/releases/tags/{TAG}")
    assets, page = [], 1
    while True:
        batch = api_get(f"{API}/repos/{REPO}/releases/{rel['id']}/assets?per_page=100&page={page}")
        if not batch:
            break
        assets += batch
        page += 1
    return rel["id"], assets


def download_asset(asset, dest):
    """Download one release asset (follows redirects). Retries."""
    url = asset["browser_download_url"]
    size = asset["size"]
    last = None
    for attempt in range(5):
        try:
            # public repo: browser_download_url works WITHOUT auth (S3 signed URL rejects double-auth)
            hdrs = {"Authorization": "Bearer " + TOKEN} if attempt >= 3 else {}
            req = urllib.request.Request(url, headers=hdrs)
            with urllib.request.urlopen(req, timeout=300) as r, open(dest, "wb") as f:
                while True:
                    block = r.read(1024 * 256)
                    if not block:
                        break
                    f.write(block)
            got = os.path.getsize(dest)
            if got == size:
                return True
            last = f"size mismatch {got} != {size}"
        except Exception as e:  # noqa
            last = repr(e)
        time.sleep(2 + attempt * 2)
    log("download failed:", asset["name"], "::", last)
    return False


def try_remove(p):
    try:
        os.remove(p)
    except OSError:
        pass


def md5_file(path):
    h = hashlib.md5()
    with open(path, "rb") as f:
        while True:
            b = f.read(8 * 1024 * 1024)
            if not b:
                break
            h.update(b)
    return h.hexdigest()


def restore_chunkset(assets, prefix, out_path, want_size, chunk_dir, workers=8, want_md5=None):
    """Download all chunk assets matching prefix, reassemble to out_path, verify."""
    if os.path.exists(out_path) and os.path.getsize(out_path) == want_size:
        if want_md5 is None or md5_file(out_path) == want_md5:
            log(f"{os.path.basename(out_path)} already present and valid")
            return True

    chunks = sorted([a for a in assets if a["name"].startswith(prefix)], key=lambda a: a["name"])
    if not chunks:
        log("no chunks in cache for", prefix)
        return False
    log(f"restoring {len(chunks)} chunks -> {os.path.basename(out_path)}")

    os.makedirs(chunk_dir, exist_ok=True)
    for f in os.listdir(chunk_dir):
        try_remove(os.path.join(chunk_dir, f))

    ok = 0
    t0 = time.time()
    with cf.ThreadPoolExecutor(max_workers=workers) as ex:
        futs = {ex.submit(download_asset, a, os.path.join(chunk_dir, a["name"])): a for a in chunks}
        for fut in cf.as_completed(futs):
            a = futs[fut]
            if fut.result():
                ok += 1
            if (ok + 0) and ok % 100 == 0:
                log(f"  progress: {ok}/{len(chunks)} chunks ({int(time.time()-t0)}s)")
    log(f"downloaded {ok}/{len(chunks)} chunks in {int(time.time()-t0)}s")
    if ok != len(chunks):
        return False

    log("reassembling ...")
    with open(out_path + ".part", "wb") as out:
        for a in chunks:
            with open(os.path.join(chunk_dir, a["name"]), "rb") as f:
                while True:
                    b = f.read(4 * 1024 * 1024)
                    if not b:
                        break
                    out.write(b)
    os.replace(out_path + ".part", out_path)

    got = os.path.getsize(out_path)
    if got != want_size:
        log(f"reassembled size mismatch: {got} != {want_size}")
        try_remove(out_path)
        return False
    if want_md5:
        got_md5 = md5_file(out_path)
        if got_md5 != want_md5:
            log(f"md5 mismatch: {got_md5} != {want_md5}")
            try_remove(out_path)
            return False
        log("md5 OK")
    log(f"restored OK: {os.path.basename(out_path)} ({got} bytes)")
    return True


def restore(dl_dir):
    rid, assets = release_assets()
    names = {a["name"] for a in assets}
    if "manifest.json" not in names:
        log("no manifest.json -> cache incomplete")
        return 1
    # LCU first (small), then ISO
    ok_lcu = restore_chunkset(assets, LCU_PREFIX, os.path.join(dl_dir, LCU_NAME), LCU_SIZE,
                              os.path.join(dl_dir, ".lcu_chunks"))
    ok_iso = restore_chunkset(assets, ISO_PREFIX, os.path.join(dl_dir, ISO_NAME), ISO_SIZE,
                              os.path.join(dl_dir, ".iso_chunks"), want_md5=ISO_MD5)
    for d in (".lcu_chunks", ".iso_chunks"):
        p = os.path.join(dl_dir, d)
        if os.path.isdir(p):
            for f in os.listdir(p):
                try_remove(os.path.join(p, f))
            try:
                os.rmdir(p)
            except OSError:
                pass
    return 0 if (ok_lcu and ok_iso) else 1


def upload_asset(rid, name, path, existing):
    if name in existing:
        return True
    url = f"https://uploads.github.com/repos/{REPO}/releases/{rid}/assets?name={name}"
    data = open(path, "rb").read()
    req = urllib.request.Request(url, data=data, method="POST", headers={
        "Authorization": "Bearer " + TOKEN,
        "Content-Type": "application/octet-stream",
        "Content-Length": str(len(data)),
    })
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            return r.status in (201, 422)
    except Exception as e:  # noqa
        log("upload failed:", name, "::", repr(e))
        return False


def upload_chunkset(rid, src, chunk_size, fmt, existing):
    n = 0
    total = 0
    tmp = src + ".upchunk"
    with open(src, "rb") as f:
        i = 0
        while True:
            b = f.read(chunk_size)
            if not b:
                break
            total += 1
            name = fmt % i
            if name in existing:
                n += 1
            else:
                with open(tmp, "wb") as t:
                    t.write(b)
                if upload_asset(rid, name, tmp, existing):
                    n += 1
                if n % 50 == 0:
                    log(f"  uploaded {n}/{total}...")
            i += 1
    try_remove(tmp)
    log(f"chunkset {fmt}: {n}/{total}")
    return n, total


def save(dl_dir):
    rid, assets = release_assets()
    existing = {a["name"] for a in assets}
    if "manifest.json" in existing:
        log("cache already complete -> skip save")
        return 0
    lcu_path = os.path.join(dl_dir, LCU_NAME)
    iso_path = os.path.join(dl_dir, ISO_NAME)
    if not (os.path.exists(lcu_path) and os.path.exists(iso_path)):
        log("inputs missing -> cannot save")
        return 1
    log("uploading LCU chunks...")
    n1, t1 = upload_chunkset(rid, lcu_path, LCU_CHUNK, LCU_PREFIX + "%03d", existing)
    log("uploading ISO chunks...")
    n2, t2 = upload_chunkset(rid, iso_path, ISO_CHUNK, ISO_PREFIX + "%04d", existing)
    expected_lcu = (LCU_SIZE + LCU_CHUNK - 1) // LCU_CHUNK
    expected_iso = (ISO_SIZE + ISO_CHUNK - 1) // ISO_CHUNK
    if n1 == expected_lcu and n2 == expected_iso:
        mpath = os.path.join(dl_dir, ".manifest.json")
        with open(mpath, "w") as f:
            json.dump({
                "iso": {"file": ISO_NAME, "size": ISO_SIZE, "md5": ISO_MD5, "parts": expected_iso},
                "lcu": {"file": LCU_NAME, "size": LCU_SIZE, "parts": expected_lcu},
                "note": "managed by PICXY-OS-11 build pipeline",
            }, f)
        ok = upload_asset(rid, "manifest.json", mpath, existing)
        try_remove(mpath)
        log("manifest upload:", ok)
        return 0 if ok else 1
    log(f"incomplete: lcu {n1}/{expected_lcu} iso {n2}/{expected_iso} — next run continues")
    return 1


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in ("restore", "save"):
        print(__doc__)
        return 2
    if not REPO or not TOKEN:
        log("missing GITHUB_REPOSITORY / GH_TOKEN")
        return 1
    mode, dl_dir = sys.argv[1], sys.argv[2]
    os.makedirs(dl_dir, exist_ok=True)
    try:
        return restore(dl_dir) if mode == "restore" else save(dl_dir)
    except Exception as e:  # noqa
        log("fatal:", repr(e))
        return 1


if __name__ == "__main__":
    sys.exit(main())
