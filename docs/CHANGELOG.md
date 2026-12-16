# Changelog

## build-24: belts identified their own bugs - full package name is the key (queued fix)

- **belt 0 failed on the NAME, not the capability:** `Remove-AppxProvisionedPackage -PackageName Microsoft.SecHealthUI` -> "The parameter is incorrect" - the cmdlet wants the **full** package name (`Microsoft.SecHealthUI_1000.22621.1.0_x64__8wekyb3d8bbwe`).
- **belt 1 (DISM) failed on the host:** `Error 87: The remove-provisionedpackage option is unknown` - the runner's Server-2025 DISM (10.0.26100) opened the image fine (Image Version printed) but does not support the option; DISM is now diagnostic-only (`/Get-ProvisionedAppxPackages` listing).
- **belt 2 produced the real header:** `AppxProvisionList` with an `<EndOfLife>` section - `hasTarget=False` for both System32 and SysWOW64: **SecHealthUI is simply NOT in any AppxProvisioning.xml** (belt 2 now inventories every copy in the whole image: entries count + sample + hasSecHealth flag, and still strips structure-agnostically when present).
- **belt 3 was vacuous:** hives are not loaded in phase 45, so "key absent" proved nothing. Now: guarded `Mount-OfflineHives` -> probe both hives' `CurrentVersion\Appx` -> bounded full-name hunt in the SOFTWARE hive only (COMPONENTS walk would be minutes) -> **`Dismount-OfflineHives`** so phase 50's own mount stays clean.
- **Primary bet for build-25:** belt 0 with the FULL name - the same cmdlet the gate uses for reading, so a successful remove is guaranteed to satisfy the gate. Phases 60/70 statically reviewed for their first-ever run (all `$P` paths, tweaks/oem/autounattend payloads, targetBytes, wimlib step, oscdimg, release split steps present).

## build-33 lesson: first-logon decoupled from the desktop (symptom persisted - awaiting logs)

- **Honest status:** build-33's4 anti-regression gates all passed (AarSvc binary present, AppReadiness/AarSvc enabled, AutoLogon path, Store kept) **yet the user hit the same black screen + blinking cursor after install** - AarSvc was NOT the (only) root cause. Definitive fix now waits on `setupact.log` from the machine.
- **Desktop-guarantee hardening (ships regardless):**
  1. `tweaks/firstrun.ps1` is now a **launcher only**: it spawns `tweaks/firstrun-worker.ps1` detached (`Start-Process`, no `-Wait`) and exits immediately - FirstLogonCommands can never block the desktop again; a hang in Remove-AppxPackage/compact/AppXSvc now happens invisibly in the background with a transcript at `C:\PICXY\firstrun.log` + `FIRST_RUN_STARTED/DONE` markers.
  2. `SetupComplete.cmd` slimmed: the pre-OOBE `powershell install-shortcut` call removed (shortcut now made by the worker post-desktop) and `EnableFirstLogonAnimation=0` moved here so it is set BEFORE the first logon.
  3. Phase-45 XML belt also strips `SecHealthUI`-family entries (the `Microsoft.Windows.SecHealthUI` name with the `Windows.` infix in `AppxProvisionList/EndOfLife` never matched before).
  4. Phase-58 Store keep-rule gate now scans launcher AND worker.

## ledger reconciliation: aarsvc moved to EXCLUDED at the source (gen-level0-wiring)

- build-32 failed on the OLD `preset ledger wired` gate (correctly): the frozen level-0 wiring still demanded `AarSvc=4` + `AarSvc*` in the configs. **All 4 new first-logon gates passed** in the same run.
- Fix at the SOURCE: `tools/gen-level0-wiring.py` - `aarsvc` moved from applied `A` to `EXCL` with the user-rule reason; `winocr` kind fixed to `cap` in `A` (the generator run had reverted it to `feat` and appended `Language.OCR~~~en-US` to Remove-Features - undone, feature line stays commented as absent-in-base). Regenerated ledger: `applied=97 excluded=15 deferred=24`, 127 live entries, self-check OK, payload=64 (no AarSvc), Services-Disable untouched (keep comment intact).

## anti-regression gates: first-logon must reach the desktop (4 new phase-58 gates)

- **User requirement:** new build, guaranteed never to repeat the black-screen hang, and install must land **on the desktop**.
- **Four new phase-58 gates (build fails on any repeat):**
  1. `first-logon agent present (AarSvc binary)` - `System32\AarSvc*` must exist in the image.
  2. `AppReadiness/AarSvc enabled (first logon must not hang)` - both service Start values read from the offline SYSTEM hive must not be `0x4`.
  3. `install lands on desktop (AutoLogon + OOBE skip + ADMIN)` - answer file must keep `<AutoLogon>` enabled + `SkipUserOOBE` + the ADMIN local account.
  4. `Store keep-rule (Keep-Appx + firstrun)` - `Microsoft.WindowsStore` in the hard-keep list AND never in firstrun's per-user kill list.
- **Belt additions:** `Microsoft.WindowsStore` added to `Keep-Appx.txt`; firstrun's `Remove-Item ...\WindowsPowerShell\v1.0\Modules\*` wipe **removed** (it broke every future PowerShell tool call after first logon).

## first-boot hang fix: keep the App Readiness agent (AarSvc) + Store keep-rule violation

- **User report (VMware, build-29 install):** setup finished, logo showed for seconds, then **black screen with a blinking white cursor forever** (no OOBE, no desktop).
- **Root cause found in our lists:** `Remove-Payloads.txt` deleted `Windows\System32\AarSvc*` (the **App Readiness agent** binary) AND `Services-Disable.txt` set `AarSvc=4` - at first logon `AppReadiness` waits on that agent to prepare apps and **hangs exactly like this** (black screen + cursor, infinite).
- **Rule violation caught in the same pass:** `tweaks/firstrun.ps1` removed `Microsoft.WindowsStore` per-user - the keep-rule says **Store stays**; removed it from the kill list.
- **Changes:** AarSvc line commented out of Remove-Payloads.txt (kept), `AarSvc=4` removed from Services-Disable.txt (kept), Store dropped from firstrun kill list. Recovery for the stuck VM: from ISO repair CMD - `sc config AppReadiness start= disabled && sc stop AppReadiness` then reboot (or confirm with `setupact.log` tail first).

## install UX: STOP at the disk selection page (user rule) - remove auto-wipe from autounattend

- **User report (VMware):** `Windows cannot be installed to this disk. The selected disk is of the GPT partition style.` twice-rooted: (1) the VM was booting **Legacy BIOS while the disk is GPT** (firmware must be UEFI for GPT - host-side fix, the ISO cannot change it), (2) our `autounattend.xml` carried a `DiskConfiguration` block (`WillWipeDisk=true` + EFI/MSR layout + `InstallTo`) which **auto-skips the disk selection page** whenever it succeeds.
- **Change:** removed `DiskConfiguration` and `InstallTo` entirely and set `OSImage/WillShowUI=Always` - Setup now **must stop at the disk selection page** and the user picks the target (edition still pinned to Windows 11 Pro via `InstallFrom`; EULA/key/OOBE/admin/LabConfig bypasses untouched).
- On UEFI machines the user just selects the unallocated drive and Next (Setup builds GPT+EFI itself); on Legacy BIOS the disk must be MBR (diskpart clean + convert mbr) - documented to the user.

## build-27: phase 45 GREEN end-to-end (unmount fixed!) - hunt parse bug left the store intact (queued fix)

- **The EAP fix worked:** `hives unloaded: True`, full flow completed, **phase 45 passed for the first time since b24** (phases 10-55 all green, WARN=0), and the WIM unmount no longer fails.
- **Hunt `deleted=0`:** `Invoke-Cmd` **flattens newlines (joins with spaces)**, so line-splitting produced ONE giant line, one concatenated key path, and a single `rc=1` delete - the AppxAllUserStore keys stayed.
- **XML still `zero-match` on the live files** (WinSxS copies now correctly skipped): `hasSecHealth` is true in the raw text but not inside any `PackageName`/`PackageFamilyName` leaf or `*Package*` container that the strip logic sees - need the exact context.
- **build-28 fix:** key hunt calls `reg.exe` directly with EAP lowered (multiline preserved), plus a **data hunt** (`/f <target> /d /s`) that deletes VALUES whose data contains the target, and a 340-char **context dump around `SecHealth`** on zero-match for ground truth.

## build-26: reg.exe writes landed, but native stderr threw under EAP=Stop mid-hunt (queued fix)

- **Both AppxAllUserStore keys deleted again** (this time via `reg.exe`), hives loaded cleanly.
- **The phase died 53 ms after the second delete** - the third hunt line (the Staged CHILD key whose parent was already gone) made `reg.exe` print to **stderr**, and `2>&1` under the global `$ErrorActionPreference='Stop'` (common.ps1:2) turned that into a **terminating error**, skipping: the hunt summary, the hive unload, the re-query, and everything after - so the WIM dismount again found loaded hives.
- **XML strip still `zero-match` x6:** entries are bare `<PackageFamilyName>` leaves under `<EndOfLife>` (container matcher looked only at `*Package*` containers; `EndOfLife` is not one), and `hasSecHealth` was true for all six files including component-store copies.
- **build-27 fix:** all native `reg.exe` calls in belt 3 now go through the existing EAP-safe helpers (`Invoke-Cmd` for query output, `Invoke-RegExe` for deletes); belt 2 additionally strips **leaf `PackageName`/`PackageFamilyName` nodes** whose text matches, and **skips writes to WinSxS copies** (component-store integrity) while still inventorying them.

## build-25: THE store found and deleted (AppxAllUserStore keys) - but hive handles killed the unmount (queued fix)

- **cmdlet with full name:** `Removal failed. Please contact your software vendor.` (offline removal blocked by design) - DISM stays demoted to diagnostic (`Error 87` on the host's 26100 DISM).
- **All six AppxProvisioning.xml: `entries=47 :: hasSecHealth=True`** - and the registry hunt **found and deleted the real store keys**: `SOFTWARE\...\Appx\AppxAllUserStore\Applications\Microsoft.SecHealthUI_1000...` + `AppxAllUserStore\Staged\Microsoft.SecHealthUI_8wekyb3d8bbwe` (one child delete failed because its parent was already gone - benign). **This also proved the b24 "key absent" probes were VACUOUS (hives were never loaded in that phase).**
- **Phase 45 then died at unmount:** `The directory could not be completely unmounted` - root cause chain: (1) `Remove-Item` on `HKLM:\PICXY_*` (PowerShell provider) **pins the loaded hive file**, (2) the post-hunt `Get-AppxProvisionedPackage` re-query ran **while hives were loaded**, opened the hive files, waited ~60s and threw, (3) the exception skipped `Dismount-OfflineHives`, so the WIM dismount found open handles.
- **XML strip also matched zero nodes:** the files store `<Package FamilyName="...">` (attribute form), not `<PackageName>` children.
- **build-26 fix:** belt 2 strip now matches any `*Package*` CONTAINER whose text OR attribute values reference the target (plus a zero-match log); belt 3 does ALL registry writes via `reg.exe` only (no provider), **unloads hives (verified, 3 retries + GC) BEFORE the cmdlet re-query**, and a final GC runs before the WIM dismount.

## build-23: diagnostics nailed the store - six AppxProvisioning.xml found, structure mismatch (queued fix)

- **DISM `/Image` failed with `Error 2: Unable to access the image`** even with a proven-valid path - path/arg form needs trimming/quoting.
- **The recursive search FOUND the store: `Windows\System32\AppxProvisioning.xml` (+ SysWOW64 + 4 WinSxS copies)** - so the file exists; the b22 `AppxPackage` XPath matched **zero nodes** (structure mismatch, no exception), and the registry store `CurrentVersion\Appx` is absent in both hives.
- **build-24 fix (four verified belts, each re-queried with phase 58's exact cmdlet):** (0) `Remove-AppxProvisionedPackage -Path` - the offline cmdlet (Get works offline, so Remove should too), (1) DISM with trimmed path + quoted args + path logging, (2) **structure-agnostic XML strip: remove the PARENT of any `PackageName` node matching the target** (works regardless of wrapper element), scoped to live stores only (WinSxS copies skipped) with a 300-char header dump + `hasTarget` flag for ground truth, (3) registry probe of SOFTWARE+COMPONENTS `CurrentVersion\Appx` with content-matched deletion.

## build-22: 7 of 8 gates GREEN - only SecHealthUI provisioned remains (queued store-strip)

- **All seven other gates passed:** UBR hex parse (`0x8eb` -> 2283), `cbdhsvc` present, `WpnService/WpnUserService` present, `AllowClipboardHistory` enabled, `leftover paths are gone` (hv=8 files removed, `WinSxS\Backup` deleted AFTER ResetBase), services-disabled now a REAL check (ControlSet001) and green, protected files green.
- **Ground truth from the new probes:** `base probe: Windows\System32\SnippingTool.exe = False` - the base ISO never had it (Win11 22H2 ships snipping as the ScreenSketch appx only) - removing it from strict mustExist was correct.
- **Last gate: `appx provisioned packages removed :: Microsoft.SecHealthUI`.** The build-22 XML strip found no `AppxProvisioning.xml` at either candidate path (silent), and it turned out **no script had ever attempted a real removal** (only queries existed; b20's planned DISM call was never committed).
- **build-23 fix (belt-and-braces in the phase-45 force block):** (1) proper offline `dism /Image:$P.Mount /Remove-ProvisionedPackage`, (2) verify with the exact `Get-AppxProvisionedPackage` query phase 58 uses, (3) belt 1: bounded recursive search for the real `AppxProvisioning.xml` + node strip, (4) belt 2: deep probe of `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx` (subkeys + values incl. data) deleting SecHealthUI matches, each step re-verified and fully logged.

## build-21: phases 10-55 GREEN (zero warns) + phase 58's first full run -> 8 gates (queued fixes)

- **takeown fix landed:** `ACL FAIL = 0`, `WARN = 0`, phase 45 down from ~13 min to ~4 min, **phase 55 passed** (`aero.msstyles patched (theme)`), and the **zero-warn acceptance gate passed**.
- **Phase 58 ran for the first time and reported exactly 8 gate failures:**
  1. **UBR gate was wrong, not the image:** `ubr=0x8eb` = **2283 decimal** - the update IS applied; gate now converts hex (`0x*` -> `ToInt32(x,16)`).
  2. **cbdhsvc / WpnService / WpnUserService "absent" + vacuous services gate:** all offline queries used `CurrentControlSet`, a **volatile key that does not exist in a loaded offline hive** - `reg add` silently created a phantom key (losing the 7 phase-50 tweaks) and every `CurrentControlSet` gate either failed or passed vacuously (`continue` on absent). **All offline paths switched to `ControlSet001`** (50: 7 sites, 58: 5 sites).
  3. **AllowClipboardHistory never written:** gate existed but no setter - added `Set-RegValue ...AllowClipboardHistory 1` to phase 50 (user-rule keep).
  4. **hv binaries stayed** (`virtualization binaries removed: 0`): phase-45 block used raw attrib+Remove-Item with no ACL handling and no warn - now `Remove-ForceDir` + `Warn` on failure.
  5. **WinSxS\Backup recreated:** the cleanup ran BEFORE ResetBase - moved to right after `ResetBase OK`.
  6. **SecHealthUI still provisioned:** forced payload removal deleted folders but not the registration - phase 45 now strips the package node from `Windows\System32\AppxProvisioning.xml` (both candidate paths).
  7. **winocr ledger wiring:** entry changed `feat -> cap` (Language.OCR is a capability name, not a feature) + `Language.OCR~~~en-US`/`Language.TextToSpeech~~~en-US` added to Remove-Capabilities.txt (silent when absent).
  8. **SnippingTool.exe in strict mustExist:** Win11 22H2 ships snipping as the ScreenSketch appx only (it stayed protected+present; the functional `Win+Shift+S` gate passes) - exe removed from the strict list; phase 40 now logs **base presence probes** (SnippingTool/dwm/emoji font) for ground truth.

## build-20: THE one-line root cause - takeown /D without /R (queued fix)

- The new `ACL FAIL` evidence line paid off immediately:
  `takeown=1 [ERROR: /D should be specified only with /R.] icacls=0 [Access is denied ... Failed processing 1 files]`
- **Root cause of every file-delete failure since day one:** the file branch ran `takeown /F <file> /A /D Y` - takeown rejects `/D` unless `/R` is present, so it exited 1 EVERY TIME, ownership was never taken, `icacls /grant` then hit "Access is denied" (no WRITE_DAC), the DACL stayed `TrustedInstaller:(F)/Administrators:(RX)`, and all file deletes died. The directory branch has `/R` (valid with `/D`) - which is exactly why locale dirs (80/80) and payload dirs always worked while 141 cursors + 114 payload files + 9 files never did.
- **Fix:** drop `/D Y` from the single-file takeown (no confirmation prompt occurs without `/R`); dir branch unchanged.
- Also in build-20: `Enable-ImagePrivileges` compiled clean (no `privilege helper unavailable` in the log) and `Invoke-Cmd` delivered exact codes+messages as designed.

## build-19: takeown/icacls never ran -> EAP-safe native execution (queued fix)

- **takeown-first did not help:** stage log + the new ACL verify showed the DACL after the "grant" was still `TrustedInstaller:(F) / Administrators:(RX)` -> **the tools were never actually applying anything** (1194 ACL-verify failures across Cursors/System32/Themes; locale dirs still fine because their image ACLs are already permissive).
- **ROOT CAUSE: PowerShell 5.1 + `$ErrorActionPreference='Stop'` + `2>$null` on native calls = terminating `NativeCommandError` on any stderr -> the try/catch swallowed the real takeown/icacls errors.** The project already knew this class of bug: `Invoke-RegExe` exists with exactly that comment - `Clear-Restrictions` and the raw `attrib`/`rd` calls never got the same treatment.
- **Fix:** new `Invoke-Cmd` helper (runs through `cmd.exe /c ... 2>&1` with EAP lowered to Continue, returns `@{Code; Out}`) used by every ACL/attrib/rd call; `Enable-ImagePrivileges` (P/Invoke `AdjustTokenPrivileges`: SeTakeOwnership/SeBackup/SeRestore, compiled once) as the belt for genuine privilege failures; `Clear-Restrictions` now takes ownership first, grants second, and on verify failure logs **the real exit codes + tool messages** (`ACL FAIL ... takeown=... icacls=...`) so the next failure is diagnosable from one line.
- All `try { ... 2>$null ... } catch {}` sites eliminated from scripts (0 left).

## build-18: phase 55 root cause = ACL order in Clear-Restrictions (queued fix)

- **build-17 died at phase 10** (`ISO drive letter not found`, 3s sleep flake) -> `Mount-IsoWithLetter` helper: poll 30s via Get-Volume + Get-Partition, assign a letter explicitly if auto-mount lags (fixes phases 10 AND 20). Verified green in build-18.
- **build-18 reached phase 55 again; stage-tagged log pinpointed `[replace]` = `Access denied` on `File.Delete`.**
- **ROOT CAUSE (explains all 264 warns):** `Clear-Restrictions` ran `icacls /grant` BEFORE `takeown` - granting needs WRITE_DAC (owner-only), so the grant silently failed, takeown then handed over ownership but the grant was never re-applied -> DACL untouched -> every FILE delete in the mount died with access denied (141 cursor + 114 payload + 9 file + aero.msstyles). Directories survived because their image ACLs are already permissive enough for rd/Remove-Item (locale = 80/80 removed, payload dirs OK).
- **Fix:** takeown FIRST, then icacls grant, then attrib, then verify (`icacls` output must show an `(F)`/`(M)` ace for Administrators/S-1-5-32-544, inherit-flag tolerant regex; failure logs `ACL verify: no F/M ace ...` with the actual ACL text). Void function (no stray `True` output).
- **aero.msstyles belt:** if `File.Delete` is still blocked, fall back to in-place `[IO.File]::WriteAllBytes` (needs write-data only) + discard the tmp; stage tag `replace-inplace` keeps diagnosis exact.
- **build-18 also proved:** Defender workspace exclusion applied; zero feature warns (29->20 list); zero version warn; phases 10/20/30/40/45/50 all green.

## build-16: phase 45 passed; first run of phases 50/55 (queued fixes)

- **build-15 roots fixed (push 9f69058):** matcher output item-wise (no `,@()` wrap -> no `LiteralPath null` crash), `Clear-Restrictions` empty-guard + file mode, `Remove-ForceDir` `\\?\` bullet, locale step via `Remove-ForceDir` (**`language folders removed: 80 / 14.1 MB`**, was 0), cursor Clear-Restrictions+Warn, payload `payload present` log + tripwire.
- **Phase 45 PASSED:** `ResetBase OK`; `payload pruned: 6 items / 1.7 MB; absent entries: 17`; backgrounds 25.8 MB; cursors 2.5 MB.
- **Phase 50 (first ever): PASSED** — ledger/task gates green.
- **Phase 55 (first ever) FAILED:** `Move-Item -Force` cannot replace read-only/ACL'd `aero.msstyles` ("file already exists") → fix: per-attempt `Clear-Restrictions` + stage-tagged errors + **delete-then-`[IO.File]::Move`**.
- **274 WARNs root-caused (phase-58 zero-warn gate demands zero):** 141 cursor + 114 payload + 9 file deletes blocked by **live Defender on the runner holding handles inside the mount** (SecurityHealth*/smartscreen* are its own binaries) → `Add-MpPreference -ExclusionPath <workspace>` at pipeline start + hard-path routing (`Remove-FileIfExists` re-clears ACLs per attempt, payload items → `Remove-ForceDir`, cursor fallback → `Remove-ForceDir`); 9 `feature not found` = absent in base image (FoD/not shipped) → commented out of `Remove-Features.txt` (**29 → 20 active**); 1 `version !=` = null `Get-WindowsImage -Mounted` filter (empty since build-14) → phase 30 falls back and logs; authoritative `22621.2283` gate already runs at phase 58 via offline SOFTWARE hive.
- **Untested until next run:** phases 58/60/70 + zero-warn gate.

## build-15 first-run fixes (queued)

- **payload matcher crash**: `return ,@()` wrapped empty arrays reached phase 45 as one
  bogus element -> `$h.FullName` was null -> `Remove-Item -LiteralPath $null` killed the
  phase (and `Clear-Restrictions` walked the cwd with attrib for ~100 s). The matcher now
  outputs items directly (never wraps), phase 45 logs every present entry and trips a clear
  Warn on any non-filesystem match, and `Remove-ImagePayloadItem` rejects null items.
- **locale dirs: 0 of 40 deleted** (TrustedInstaller ACL / locked attributes - plain
  `Remove-Item` never wins; build-14's old regex matched 0 so it was never visible):
  the locale step now clears the directory's own attributes and goes through
  `Remove-ForceDir` (takeown + icacls + rd /s/q + retries).
- **extra cursors: 0 of 2.5 MB deleted** (same class, silent): cursor deletion now runs
  `Clear-Restrictions` first and Warns if a cursor survives.
- `Clear-Restrictions` is file-aware (icacls/takeown/attrib without /T for files, self
  attrib for dirs, empty-path guard) and `Remove-ForceDir` gained a `\\?\` .NET final pass
  (MAX_PATH bypass).
- build-15 log also proved: `Printing-XPSServices-Features` removed cleanly and there were
  zero warnings outside the locale step.

## preset level-0 wave + family/backup/notifications rules (queued)

- **ledger** `config/Remove-Components.txt` — all 136 level-0 (completely safe) preset
  components with an explicit disposition: 95 applied now + 3 already covered,
  14 excluded (preset `compatibility.keep` = RDPServer/Recommended-Tablet/NetworkDiscovery/
  Scanning/WLAN + RDP/VPN safety + user rule notifications), 24 deferred (payload name needs
  the image inventory). Generator: `tools/gen-level0-wiring.py` (idempotent, self-checking).
- **new** `config/Remove-Payloads.txt` (65 targets) — root payload deletion executed by
  phase 45 after ResetBase (hardened `Remove-ImagePayloadItem`: takeown/icacls/attrib/retries)
  and **gated** in phase 58: every entry must be absent.
- wiring into the existing mechanisms: +12 appx tokens (Copilot, Flipgrid, Call, ParentalControls,
  SecureAssessmentBrowser, PrintQueueActionCenter, CBSPreview, StartExperiencesApp,
  MixedReality Portal, HolographicFirstRun, PrintWorkflow, WindowsBackup),
  +9 SystemApps patterns, +25 services (incl. `BcastDVRUserService` — the missing preset service),
  +1 feature (`Printing-XPSServices-Features`), +1 task (`Microsoft\Windows\DiskDiagnostic`).
- **task removal fixed**: entries like `UpdateOrchestrator` never matched
  `Tasks\Microsoft\Windows\UpdateOrchestrator` (silent no-op). Phase 50 now falls back to a
  leaf-name search (files and dirs), and phase 58 gates that no leaf name remains.
- **user rule — family fully removed**: appx `MicrosoftCorporationII.MicrosoftFamily` +
  `Microsoft.Windows.ParentalControls` + SystemApps `*ParentalControls*` + payload
  `ProgramData\Microsoft\Windows\ParentalControls` + service `WpcMonSvc`.
- **user rule — backup fully removed**: appx `WindowsBackup` + SystemApps `*WindowsBackup*` +
  `fhsvc` (File History) + `sdclt.exe`/`wbadmin.exe` payload + `VSS`/`swprv` shadow copies
  (preset compatibility.drop already lists VSS).
- **user rule — windows notifications must work**: `WpnService` + `WpnUserService` added to
  `Keep-Services.txt`, runtime gate in 58 (present + Start<>4 + protected), locked.keep entry
  in ISO-Build-Rules.html. `cloudnotifications`/`pushnotificationssvc` are excluded from removal.
- **inventory dump** in phase 40 (`work/inventory/{packages,capabilities,appx,features}.txt`,
  copied to `out/` in phase 70) — feeds the next mapping pass for the 24 deferred components.
- new acceptance gates in 58: payload-absent, ledger-consistency (>=100 entries), task-leaf,
  notification services.

## rename: tools panel -> PICXY Tweaks (queued)

- window title, header and message boxes now say **PICXY Tweaks**
- desktop shortcut is `PICXY Tweaks.lnk` (stale `tools.lnk` is removed on install)
- the preview file is `tools/PICXY-Tweaks-Preview.html`
- internal paths stay stable (`C:\PICXY\tools\tools.bat`) so nothing breaks on upgrade

## quality gates: nothing is left undone (queued)

- new phase `58-verify` between theme and assemble: mounts the image and checks every
  removal/keep item, the offline registry (UBR 2283, clipboard history, cbdhsvc, VBS off,
  disabled services), the delivery payloads and the theme marker
- `Warn()` now records every warning; the gate fails the build when the warning count is not zero
- hardened `Remove-ForceDir` (icacls + takeown + attrib + rd /s/q + 4 passes) fixes the build-14
  leftovers: Program Files\Windows Defender, Windows Defender ATP, WinSxS\Backup,
  SystemApps\PeopleExperienceHost, Sysprep\ActionFiles
- apps the servicing stack rejects (SecHealthUI) are queued in work/appx-force.txt and their
  payload is deleted directly in phase 45
- `aero.msstyles` write is retried through a temp file and is now fatal instead of "non-fatal"
- base build number is read with `dism /Get-WimInfo` instead of the always-empty WIM Version
- services missing from the SKU are no longer warnings ("already absent")
- `VERIFY-REPORT.txt` is published next to the ISO and enforced by the workflow

## virtualization profile 1 locked (queued)

- six virtualization features are now in `config/Remove-Features.txt` and removed with payload:
  Hyper-V-All, HypervisorPlatform, VirtualMachinePlatform, Containers,
  Containers-DisposableClientVM, Subsystem-Linux
- phase 45 deletes the hypervisor binaries (hvix64/hvax64/hvloader/WinHvPlatform/WinHvEmulation/
  vmcompute/vmms/vmwp + winhvr/vmbus/vmbusr/vmbkmcl/vmsproxy/vmsmp drivers) and the Hyper-V
  PowerShell module
- phase 50 turns VBS, HVCI, Credential Guard and System Guard off (DeviceGuard + LsaCfgFlags=0)
- 11 virtualization services set to Start=4; firstrun applies `bcdedit hypervisorlaunchtype off`
- studio: the six features moved from "held back" to the decided list (locked + remove pill)

## decided items live only in the top lists (queued)

- decided options are **filtered out** of the lower sections instead of being locked in place:
  `renderComps` / `renderWinf` / `renderFeats` / `renderFonts` / `renderSvc` skip everything in
  `LOCKED_COMP` / `LOCKED_WINF` / `LOCKED_FEAT` / `LOCKED_SVC` / `locked fonts`.
- everything still visible at the top: «🟢 حذف کامل موارد کاملاً بی‌خطر» + a new
  «🔒 تصمیم قطعی» block that lists the permanently decided components, features, services and fonts.

## locked options are read-only (queued)

- anything already decided (locked list, keep list, level-0 safe removals, DirectPlay, fonts,
  listed services) no longer renders a checkbox in the studio: it shows 🔒 plus a
  `remove` / `keep` pill, and its value is always part of the exported JSON.
- sets: `LOCKED_COMP`, `LOCKED_WINF`, `LOCKED_FEAT`, `LOCKED_SVC`.
- legend added to the header: 🔒 = decided, not editable.

## safe (level-0) mass removal (queued)

- the preset studio now starts with a **"🟢 حذف کامل موارد کاملاً بی‌خطر"** card:
  143 components (~955 MB) and 22 optional features (~716 MB), grouped per category,
  with a separate "held back" list (WSL, Containers, Windows Sandbox, printing stack).
- safe items are always part of the removal payload even with every checkbox untouched
  (`compsRm` / `winfRmAll` now union the level-0 lists); exported as `safeRemovals`.
- phase 40 removes the 22 features for real through `config/Remove-Features.txt` +
  `Disable-WindowsOptionalFeature -Remove`, still honouring `config/Keep-Features.txt`.

## tools panel v2 (queued)

- panel is **English only**, no descriptions or footer text
- **Inter** ships with the image (`tweaks/tools/fonts/Inter-Regular.ttf`, `Inter-SemiBold.ttf`)
  and is loaded at runtime with `PrivateFontCollection` - nothing is installed system-wide
- rows are **grouped into sections**: NETWORK / APPEARANCE / EXPLORER / INPUT / SYSTEM
- palette unchanged (`#101010` → `#F4F4F0`)

## numlock (queued)

- **NumLock is always on**: `Control Panel\Keyboard\InitialKeyboardIndicators = 2` is written
  into the DEFAULT hive (logon screen + every new profile, phase 50), applied by
  `preset/registry/10-NumLock-Always.reg` at first logon, and a one-shot `RunOnce` entry sets
  the indicator live for the first session.
- tools panel row «NumLock همیشه روشن» can force it again at any time (18 rows now).
- note: if the firmware turns NumLock off *before* Windows starts, that part is a BIOS/UEFI
  setting and cannot be changed from the image.

## explorer grouping (queued)

- **no folder is grouped in Explorer**: `Bags\AllFolders\Shell` gets `GroupView=0`,
  `GroupByKey=""`, `GroupByDirection=0` and `Explorer\Advanced\GroupBy=""`.
  Written into the DEFAULT user hive (phase 50) and applied by
  `preset/registry/09-Explorer-NoGroup.reg` at first logon.
- tools panel gained a 17th row: «گروه‌بندی اکسپلورر» which re-applies the setting and
  restarts Explorer.

## tools panel (queued)

- new desktop item **`tools`**: `tweaks/tools/` ships `tools.bat` (self-elevating launcher),
  `tools-gui.ps1` (dark WinForms panel, 16 actions), `tools.ico` (monochrome gear icon,
  7 sizes) and `install-shortcut.ps1` (creates `tools.lnk` on the public + user desktop).
- shortcut is created twice: `SetupComplete.cmd` (before first logon) and `firstrun.ps1`.
- every action is logged to `C:\PICXY\tools\tools.log`; firewall/DNS/theme actions are
  reversible from the same window.

## features update (queued)

- **DirectPlay is kept**: `config/Keep-Features.txt` lists it, phase 40 enables the feature
  right after the strip phase (payload still present, before ResetBase) and logs
  `feature state: DirectPlay = Enabled`.
- preset studio: `DirectPlay` is now `locked: true` + `keep: true` in the Windows Features
  list, so it cannot be unchecked and never reaches `disableWindowsFeatures`.

## removals update (queued)

- **all Windows backgrounds removed**: `Windows\Web\Wallpaper`, `Windows\Web\4K`,
  `Windows\Web\Screen` (+ solid `#101010` desktop colour, dark theme)
- **extra mouse cursors removed**: only the stock Aero/standard cursor files survive,
  `Control Panel\Cursors\Schemes` is deleted and the default scheme is pinned in the
  DEFAULT user hive so a pointer always resolves
- **Windows Spotlight removed at the root**: `Microsoft.Windows.ContentDeliveryManager`
  system app folder, `ProgramData\...\ContentDeliveryManager`, `SystemData`, CloudContent
  policies and 16 `ContentDeliveryManager` values

## rules update (queued)

- preset studio renamed to **`tools/ISO-Build-Rules.html`** (page title: «ایزو بیلد رولز»)
- **hard keep list** (`config/Keep-Appx.txt`) — these appx are never removed even if a removal
  pattern matches: `Microsoft.ScreenSketch` (Snipping Tool), `Microsoft.SnippingTool`,
  `Microsoft.Windows.Clipboard`, `Microsoft.Windows.ShellExperienceHost`
- **hard keep list** (`config/Keep-Services.txt`) — services never disabled:
  `cbdhsvc` (Clipboard User Service), `CaptureService` (backs Win+Shift+S)
- phase 40 logs `appx kept (protected)`, phase 50 logs `service kept (protected)`
- `preset/registry/08-Clipboard-Snip.reg`: clipboard history ON (`EnableClipboardHistory=1`,
  `AllowClipboardHistory=1`), cloud clipboard OFF

## build 15 (queued — not started yet)

- **TPM 2.0 requirement removed at the root**: `HKLM\SYSTEM\Setup\LabConfig` ->
  `BypassTPMCheck`, `BypassTPMControl`, `BypassSecureBootCheck` written in the WinPE pass
  (`autounattend.xml`), baked into the offline SYSTEM hive (phase 50) and re-applied by
  `preset/registry/07-Hardware-Bypass.reg`.
- **every Windows 11 hardware check removed**: `BypassRAMCheck`, `BypassCPUCheck`,
  `BypassStorageCheck`, `BypassDiskCheck` + `HKLM\SYSTEM\Setup\MoSetup\AllowUpgradesWithUnsupportedTPMOrCPU=1`
- phase 60 deletes `sources\appraiserres.dll` so setup cannot re-run the compatibility scan
- Windows partition is now labelled `OS` directly in `autounattend.xml`
- preset HTML: new locked block + "قوانین نصب سخت‌افزاری" table, exported as `hardwareBypass` in JSON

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
