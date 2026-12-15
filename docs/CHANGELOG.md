# Changelog

## build 14 (in progress)

- **first full ISO delivered** in build 13: `PICXY-OS11-22621.2283-x64.iso` (3485 MB, split in 2 parts)
- phase 55 now really runs: `SecureUxTheme4.dll` hooked via IFEO on winlogon/LogonUI/explorer/SystemSettings
- **msstyles colour patch rewritten**: 3-byte BGR(A) scan instead of 4-byte COLORREF literals
  (alpha byte may be `00` or `FF`), 16 stock blues mapped, per-colour hit logging
- size work for the < 3 GB goal:
  - phase 45 prunes **language payload** (keeps `en-US`, `en-GB`, `fa-IR`)
  - phase 45 drops `WinSxS\Backup` + `WinSxS\ManifestCache`
  - font purge also matches list entries by name *stem* (catches `majallab.ttf` etc.)
  - install image exported as **LZMS:100 solid**

## v0.1-beta — first public beta
- pipeline: new phase `55-theme` — `aero.msstyles` accent colours rewritten to grayscale, SecureUxTheme 4.0.0 hooks baked offline, rollback helper
- firstrun: CompactOS (`/compactos:always`) with SSD guard
- pipeline: new phase `45-slim` (WinRE, leftovers, `ResetBase`)
- pipeline: `60` now exports **LZX max** and falls back to **LZMS solid** via wimlib when the image is still above the 3 GB target
- pipeline: `70` uploads a single ISO when it fits, splits into `.7z.part*` otherwise
- removal: accessibility stack, BitLocker, Windows Hello/biometrics, handwriting, speech, 6 language font packs, Xbox services/tasks
- keep: Store, Calculator, Camera, .NET 3.5 + 4.8, Game Mode, emoji/symbol/ja/ko fonts
- identity: computer `PICXY-OS`, user `ADMIN`, blank password, volume label `OS`, timezone Iran Standard Time
- theme: monochrome palette registry payload (accent + 26 classic colours + Explorer)
- repo: preset JSON + 6 registry payloads + preset studio; docs rewritten

## earlier internal builds
- `build-9` — base pipeline, Defender/Update/Edge removal (4.58 GB ISO, no recompression)
