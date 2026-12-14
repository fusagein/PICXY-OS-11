# Theme & look

PICXY-OS 11 ships a **monochrome shell** — no blue anywhere the OS lets us reach.

## Palette (locked in the studio)

| Role | Hex | Where |
|---|---|---|
| Main background | `#101010` | `Window`, `ItemsView`, file list, dialogs |
| Secondary background | `#151515` | `NavigationPane`, `DetailsPane`, menus |
| Cards / panels | `#1B1B1B` | `CommandModule`, `Toolbar`, Settings cards |
| Inner surface | `#202020` | `Rebar`, `Header`, status bar, inputs |
| Main white | `#F4F4F0` | `TEXTCOLOR`, `WindowText`, Explorer glyphs |
| Secondary white | `#EDEDE8` | sub-labels, hover |
| Soft white | `#E3E3DC` | `GrayText`, `HotTracking`, hover borders |

## What the registry does (shipped, works today)

`preset/registry/Mono-Accent-Explorer.reg`:

- `HKCU\SOFTWARE\Microsoft\Windows\DWM` → `AccentColor`, `AccentColorInactive`, `ColorizationColor`, `ColorizationAfterglow`, `AccentPalette` (8 shades: `f4f4f0 · d3d3d0 · b3b3b0 · 929290 · 727270 · 515150 · 1f1f1e · 101010`)
- `HKCU\...\Explorer\Accent` → same palette + `StartColorMenu`, `AccentColorMenu`
- `HKCU\...\Themes\Personalize` → dark mode forced, `ColorPrevalence=1`, transparency off
- `HKCU\Control Panel\Colors` → 26 classic shell colours (`Window`, `WindowText`, `Hilight`, `HilightText`, `HotTrackingColor`, `GrayText`, `Menu`, `ActiveTitle`, …)

## Icon colouring

Command-bar icons (`New / Cut / Copy / Paste / Rename / Share / Delete / Sort / View`) are **font glyphs** from *Segoe Fluent Icons*, not bitmaps — so their colour comes from `TEXTCOLOR`:

| Class | Properties |
|---|---|
| `Explorer::CommandModule` | `TEXTCOLOR`, `TEXTCOLOR HOT`, `TEXTCOLOR PRESSED`, `TEXTCOLOR DISABLED` |
| `Toolbar`, `Rebar` | `TEXTCOLOR` (+ HOT) |
| `Menu / Menu::Item` | `TEXTCOLOR` (+ HOT) |
| `ItemsView::ItemView`, `ListView`, `TreeView` | `TEXTCOLOR` (+ SELECTED) |
| `TaskDialog`, `ToolTip` | `TEXTCOLOR` |

Values: `#F4F4F0` normal · `#EDEDE8` hover · `#E3E3DC` pressed · `#9A9A95` disabled. Semantic colours (error/warning/success) are deliberately left alone.

Glyphs that are real PNGs inside `aero.msstyles` (`IMAGEFILE` / `GLYPHIMAGEFILE`) cannot be recoloured by a property — they need an atlas image edit. Those will be listed after the first themed build.

## msstyles patch (phase 55)

`aero.msstyles` is patched **offline in the image** by rewriting accent colour entries (COLORREF little-endian `R,G,B,00`):

| Original | Replaced by | Used for |
|---|---|---|
| `#2899F5` `#4CC2FF` `#60CDFF` `#99EBFF` | `#F4F4F0` | light accent tints |
| `#0078D4` `#0067C0` `#005FB8` `#106EBE` `#0F6CBD` `#2B88D8` | `#E3E3DC` | main accent |
| `#005A9E` `#004E8C` `#1A6FC4` `#00B7C3` | `#9A9A95` | dark accent |

The stock file is kept as `aero.msstyles.stock` and `VSCache` is removed so stale glyph caches do not survive.

Because Windows requires a Microsoft signature on visual styles, the phase also bakes **SecureUxTheme 4.0.0** in memory-only mode: `SecureUxTheme4.dll` into `System32` (plus a `SecureUxTheme.dll` alias) plus `VerifierDlls`/`GlobalFlag=0x100` under `Image File Execution Options` for `winlogon.exe`, `LogonUI.exe`, `explorer.exe`, `SystemSettings.exe`. No driver, no Secure Boot change.

**Rollback:** run `C:\PICXY\theme-rollback.cmd` (restores the stock style and deletes the four IFEO values).

## Still queued

- custom icon font (`SegoeIcons.ttf`) or per-part `GLYPHIMAGEFILE` overrides
- `imageres.dll.mun` icon packs

See [`ROADMAP.md`](ROADMAP.md).
