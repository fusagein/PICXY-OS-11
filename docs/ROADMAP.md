# Roadmap

## Next build (v0.2 beta)

- [ ] **uxtheme / msstyles patch** — edit `aero.msstyles` with msstyleEditor (accent, focus rings, links, logon screen), patch signature structure, optionally bake `SecureUxTheme` IFEO hooks offline, keep `aero.msstyles.stock` for rollback
- [ ] **CompactOS** in firstrun (`compact /compactos:always`, SSD-guarded)
- [ ] **Laptop profile** — reduced hibernate, Balanced plan, `PreventDeviceEncryption=1`
- [ ] remove the remaining hardcoded blue glyphs (atlas image edits)

## Later

- [ ] custom icon font (`SegoeIcons.ttf`) or per-part `GLYPHIMAGEFILE` overrides
- [ ] `imageres.dll.mun` icon pack + `DefaultIcon` overrides
- [ ] ISO under 2.5 GB (needs deeper WinSxS surgery / driver store trimming)
- [ ] optional 24H2 branch (would enable Windhawk "Explorer Command Bar" for per-button icons)
- [ ] signed release manifests + reproducible build hash

## Done

- [x] 22621.2283 base, Defender / Update / Edge removal
- [x] Xbox removal with Game Mode kept
- [x] accessibility, BitLocker, Hello, hibernate, restore, WinRE removal
- [x] font pack trimming (6 packs)
- [x] monochrome palette + icon tinting via `TEXTCOLOR`
- [x] preset studio (single-file HTML) + JSON export consumed by CI
