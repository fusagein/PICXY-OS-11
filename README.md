<div align="center">

# PICXY-OS 11

**A stripped, locked, monochrome Windows 11 22H2 for gaming — built entirely in CI.**

`22621.2283` · Windows 11 Pro x64 · pre-Moment 4 (no Copilot)

[![Build](https://img.shields.io/badge/build-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)](../../actions)
[![Channel](https://img.shields.io/badge/channel-beta-orange)]()
[![ISO](https://img.shields.io/badge/ISO%20target-%3C%203%20GB-success)]()
[![Base](https://img.shields.io/badge/base-22621.1702%20%2B%20KB5030219-blue)]()
[![Edition](https://img.shields.io/badge/edition-Pro%20x64-8b5cf6)]()

[Overview](#-overview) · [What is removed](#-what-is-removed) · [Size strategy](#-how-the-iso-gets-under-3-gb) · [Install](#-install) · [Repo layout](#-repository-layout) · [Preset studio](#-preset-studio) · [فارسی](#-خلاصه-فارسی)

</div>

> [!WARNING]
> **Beta.** This image removes security and recovery features on purpose (Defender, BitLocker, Windows Update, WinRE). It is a personal gaming image, not a hardened deployment. You need your own Windows license. Read [Known limits](#-known-limits-beta) before flashing.

---

## 🔭 Overview

PICXY-OS 11 is not a "tweak script on top of Windows" — it is a **build pipeline**. A stock Microsoft ISO is downloaded, patched to `22621.2283`, every unwanted component is removed from the image itself, and a new ISO is assembled and released by GitHub Actions. Nothing is installed after the fact, nothing can be re-enabled from Settings.

| | |
|---|---|
| **Base** | `Win11_22H2_English_x64v2.iso` (22621.1702) + KB5030219 → **22621.2283** |
| **Edition** | Windows 11 Pro x64 (single-edition image) |
| **Install** | fully unattended · user `ADMIN` · **no password** · computer `PICXY-OS` |
| **Volume label** | `OS` |
| **Look** | monochrome PICXY palette (`#101010` → `#F4F4F0`), dark by default — registry **and** `aero.msstyles` patched (SecureUxTheme hooks baked in) |
| **Build** | GitHub Actions, `windows-latest`, ~2–3 h, release per run |

---

## ✂️ What is removed

All of it at **image level** (DISM `Remove-WindowsPackage` / `Remove-WindowsCapability` / capability payload / provisioned AppX), so it is gone from the disk, not hidden.

<table>
<tr><th>Area</th><th>Removed</th></tr>
<tr><td>🔄 <b>Update</b></td><td>Windows Update stack, WaaSMedic, UpdateOrchestrator tasks, UsoSvc, delivery optimisation</td></tr>
<tr><td>🛡️ <b>Defender</b></td><td>Defender payload + services + SecurityHealth UI + AppX + policies</td></tr>
<tr><td>🌐 <b>Browsers</b></td><td>Edge, Internet Explorer 11</td></tr>
<tr><td>🎮 <b>Xbox</b></td><td>Xbox apps, `XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc`, Xbox Game UI, XblGameSave task — <b>Game Mode kept ON</b></td></tr>
<tr><td>📰 <b>Consumer</b></td><td>OneDrive, Teams/Chat, Copilot, Widgets, Weather/News/MSN, People, Feedback Hub, Maps, 3D Viewer/Print 3D, built-in games, ads & suggestions, web search in Start</td></tr>
<tr><td>♿ <b>Accessibility</b></td><td>Narrator, Magnifier, On-Screen Keyboard, Live Captions, Voice Access, Eye Control, Ease of Access themes, mouse pointers pack, Accessibility tools</td></tr>
<tr><td>🔐 <b>Security extras</b></td><td>BitLocker (FVE + SecureStartup), Windows Hello (biometrics, face, PIN/NGC), Wallet</td></tr>
<tr><td>💤 <b>Recovery</b></td><td>Hibernate (`hiberfil.sys`), Fast Startup, System Restore, WinRE</td></tr>
<tr><td>🖨️ <b>Input / media</b></td><td>Handwriting, Speech (voice-to-text)</td></tr>
<tr><td>🔤 <b>Fonts</b></td><td>Arabic, Chinese (Hans/Hant), Hebrew, Indic, Thai/Lao/Khmer/Myanmar, Ethiopic, Georgian, Armenian, Syriac packs — <b>kept:</b> Latin, emoji, symbol, Japanese, Korean</td></tr>
</table>

**Kept on purpose:** Microsoft Store · Calculator · Camera · .NET Framework 3.5 **and** 4.8 · DirectX / VC++ runtime · Game Mode · printing · Bluetooth · WLAN · RDP client · OpenSSH.

---

## 📉 How the ISO gets under 3 GB

The base image is ~4.6 GB. Four mechanisms bring it below 3 GB:

| Mechanism | Phase | Typical saving |
|---|---|---|
| Component / capability removal (`Remove-WindowsPackage`, `Remove-WindowsCapability`, language font packs) | `40` | 0.6 – 1.2 GB |
| WinRE removal + setup leftovers + `Logs` / `Panther` / `Temp` | `45` | ~450 MB |
| `DISM /Cleanup-Image /StartComponentCleanup /ResetBase` | `45` | 0.8 – 1.5 GB |
| Recompression: **LZX max**, then **LZMS solid** (wimlib) if still above target | `60` | 0.5 – 1.0 GB |

Phase `60` prints the size of every artefact and fails loudly (`::warning`) if the final ISO is above 3 GB, so a regression is visible in the run summary.

---

## 🚀 Install

1. Download the release asset: `PICXY-OS11-22621.2283-Pro-x64.iso` (single file) **or** all `.7z.part*` parts → extract part `.001` with 7-Zip.
2. Verify against `BUILD_INFO.txt` (size + SHA256).
3. Flash with **Rufus** → GPT / UEFI (Secure Boot can stay on).
4. Boot, wait for the unattended install. Machine name `PICXY-OS`, user `ADMIN`, blank password, auto-logon.
5. First logon runs `C:\PICXY\firstrun.ps1` (tweaks + registry payload) once; log in `C:\PICXY\firstrun.log`.

> The installer wipes nothing by itself — partitioning is still your choice in setup.

---

## 🗂 Repository layout

```
PICXY-OS-11/
├─ .github/workflows/build.yml      # download → debloat → compress → ISO → release
├─ config/                          # what gets removed / disabled (plain text, diff-friendly)
│  ├─ PICXY-Build.json              #   edition, keep_store, keep_xbox, target size
│  ├─ Remove-Appx*.txt              #   provisioned app patterns
│  ├─ Remove-Capabilities.txt       #   capability tokens (features + language font packs)
│  ├─ Remove-Package-Tokens.txt     #   DISM package-name tokens
│  ├─ Remove-Package-Whitelist.txt  #   never-touch list (safety net)
│  ├─ Remove-Fonts.txt              #   font files dropped from Windows\Fonts
│  ├─ Services-Disable*.txt         #   name=StartValue
│  └─ ScheduledTasks-Remove.txt
├─ scripts/                         # the pipeline itself
│  ├─ 10-analyze.ps1  20-extract.ps1  30-update.ps1  40-cleanup.ps1
│  ├─ 45-slim.ps1     50-registry.ps1 60-assemble.ps1 70-finalize.ps1
│  ├─ pipeline.ps1  common.ps1  download.sh  cache_io.py
├─ preset/
│  ├─ picxy-beta.json               # full machine-readable preset (source: preset studio)
│  └─ registry/*.reg                # 6 registry payloads shipped into the image
├─ tweaks/firstrun.ps1              # first-logon tuning + registry import
├─ oem/$OEM$/$$/Setup/Scripts/SetupComplete.cmd
├─ autounattend.xml                 # ADMIN / no password / PICXY-OS
├─ tools/
│  ├─ ISO-Build-Rules.html  # ⭐ preset studio (open in any browser)
│  └─ studio/                          # generator + data behind the studio
└─ docs/                            # build notes, preset reference, theme, roadmap
```

---

## 🎛 Preset studio

[`tools/ISO-Build-Rules.html`](tools/ISO-Build-Rules.html) is a single-file, offline app: it compares the NTLite preset with what this build actually does, and exports the exact JSON that drives the pipeline.

- 189 components · 42 Windows features · 74 custom options in 9 groups · 6 `.reg` payloads
- locked (unchangeable) removals are shown separately, so the JSON can never drift from the build
- branded with embedded Vazirmatn (no CDN, works offline)

```bash
# regenerate the studio from its data
python3 tools/studio/generate2.py
```

---

## ⚙️ Build it yourself

```powershell
# local (needs Windows + ADK + 7-Zip + ~40 GB free)
./scripts/pipeline.ps1
```

or push to `main` — the workflow in `.github/workflows/build.yml` does everything and publishes a release tagged `build-<run>`.

| Phase | Job |
|---|---|
| `10` | inspect ISO, pick edition |
| `20` | export single edition, copy payload, inject `$OEM$` + `autounattend.xml` |
| `30` | add KB5030219 → 22621.2283 |
| `40` | AppX / capabilities / packages / system apps |
| `45` | WinRE, fonts, leftovers, `ResetBase` |
| `50` | offline registry (HKLM/SOFTWARE/SYSTEM/COMPONENTS/DEFAULT) |
| `55` | theme: `aero.msstyles` colour patch + SecureUxTheme hooks + rollback helper |
| `60` | LZX → LZMS recompression, `oscdimg` |
| `70` | verify, SHA256, split, release |

---

## ⚠️ Known limits (beta)

- **Theme is patched but experimental:** `aero.msstyles` accent colours are rewritten to the PICXY grayscale and `SecureUxTheme` IFEO hooks are baked in so the modified style loads. `C:\PICXY\theme-rollback.cmd` restores the stock style and removes the hooks in one click.
- **Icon shape is stock** — only colour is changed (`TEXTCOLOR`). Replacing glyph shapes needs a custom icon font or atlas rebuild.
- **Laptop behaviour is desktop-tuned:** high-performance power plan, no hibernate. On battery this drains faster.
- **No encryption, no recovery, no Defender** — by design. Keep external backups.
- **`ADMIN` has no password** — set one before connecting to any network you do not own.

See [`docs/ROADMAP.md`](docs/ROADMAP.md) for what is queued for the next build.

---

## 📚 Docs

| Document | Content |
|---|---|
| [`docs/BUILD-NOTES.md`](docs/BUILD-NOTES.md) | why 22621.2283, sources, per-phase notes, removal semantics |
| [`docs/PRESET.md`](docs/PRESET.md) | every locked removal, the JSON schema, keep-list |
| [`docs/THEME.md`](docs/THEME.md) | monochrome palette, accent registry keys, msstyles plan |
| [`docs/DEVICES.md`](docs/DEVICES.md) | desktop vs laptop differences |
| [`docs/ROADMAP.md`](docs/ROADMAP.md) | next steps / deferred items |

---

## 🧾 License

Scripts and preset data: MIT. Windows itself is Microsoft's — this repository only automates working with an ISO you are licensed to use.

---

## 🇮🇷 خلاصه فارسی

**PICXY-OS 11** یک ویندوز ۱۱ ۲۲H2 پرو (`22621.2283`، آخرین بیلد قبل از Copilot) است که **از ریشه** سبک شده و کاملاً روی GitHub Actions ساخته می‌شود.

- 🗑️ حذف ریشه‌ای: Update، Defender، Edge، IE، Media Player، Xbox (با نگه‌داشتن Game Mode)، OneDrive، Teams، Copilot، Widgets، People، Maps، تبلیغات، تمام Accessibility، **BitLocker**، **Windows Hello/اثر انگشت**، Hibernate، System Restore، WinRE، Handwriting، Speech و ۶ بسته فونت (عربی/چینی/عبری/هندی/تایلندی/گرجی و…) — **بدون برگشت**.
- ✅ نگه‌داری: Store، Calculator، Camera، .NET 3.5 و 4.8، DirectX، VC++، فونت‌های اموجی/سیمبل/ژاپنی/کره‌ای، Game Mode.
- 🎨 ظاهر: پالت مونوکروم `#101010 → #F4F4F0` بدون هیچ آبی؛ آیکون‌ها با `TEXTCOLOR` رنگ می‌شوند (شکلشان دست‌نخورده).
- 💾 نصب: بی‌صدا، نام کامپیوتر `PICXY-OS`، کاربر `ADMIN`، **بدون رمز**، لیبل درایو `OS`.
- 📉 حجم: هدف ISO **زیر ۳ گیگ** با حذف کامپوننت‌ها + حذف WinRE + `ResetBase` + فشرده‌سازی LZX/LZMS.
- 🧪 این نسخه **بتا** است: پچ تم `uxtheme`/msstyles و پروفایل لپ‌تاپ در بیلد بعدی می‌آید.

## 🛡️ قوانین نصب سخت‌افزاری (TPM و محدودیت‌های Win11)

> هر دو مورد **کامل و ریشه‌ای** حذف شده‌اند: یک‌بار در WinPE قبل از اسکن سازگاری، یک‌بار داخل ایمیج آفلاین.

| محدودیت | نحوه حذف | محل اعمال |
|---|---|---|
| **TPM 2.0** | `BypassTPMCheck=1` · `BypassTPMControl=1` · `BypassSecureBootCheck=1` → `HKLM\SYSTEM\Setup\LabConfig` | `autounattend.xml` (WinPE) + فاز ۵۰ + `07-Hardware-Bypass.reg` |
| **سخت‌افزار Win11 (RAM/CPU/Storage/Disk)** | `BypassRAMCheck=1` · `BypassCPUCheck=1` · `BypassStorageCheck=1` · `BypassDiskCheck=1` | همان سه محل بالا |
| **ارتقای درجا روی TPM/CPU ناموجود** | `AllowUpgradesWithUnsupportedTPMOrCPU=1` → `HKLM\SYSTEM\Setup\MoSetup` | فاز ۵۰ + `.reg` |
| **اسکن سازگاری setup** | حذف فایل `sources\appraiserres.dll` | فاز ۶۰ |

### 🔒 قانون ثابت پروژه

> هر گزینه‌ای که تکلیفش در لیست‌های قطعی (locked / keep / remove / level-0 safe / DirectPlay و…) مشخص شده،
> **از بخش‌های پایین HTML حذف می‌شود** (نه قفل) و فقط در لیست‌های بالای صفحه دیده می‌شود.
> مقدارش همیشه در JSON خروجی اعمال می‌شود؛ هیچ چک‌باکسی برایش وجود ندارد.

پیاده‌سازی: `LOCKED_COMP` / `LOCKED_WINF` / `LOCKED_FEAT` / `LOCKED_SVC` — ردیف‌های قطعی‌شده با `.filter(...)`
از `renderComps` / `renderWinf` / `renderFeats` / `renderFonts` / `renderSvc` حذف می‌شوند و در کارت‌های بالای صفحه
(«قطعیت‌ها» و «حذف کامل موارد کاملاً بی‌خطر») فهرست می‌شوند.

### 🚦 گیت پذیرش (قانون: هیچ چیزی جا نمی‌ماند)

فاز `58-verify` بین تم و assemble تصویر را mount می‌کند و **هر آیتم را واقعاً می‌سنجد**؛
اگر چیزی حذف نشده باشد یا چیزی که باید بماند نباشد، بیلد همان‌جا می‌خوابد و
`VERIFY-REPORT.txt` دقیقاً می‌گوید چه چیزی مانده. جزئیات: `docs/QUALITY-GATES.md`.

### 🧨 پروفایل ۱ — حذف ریشه‌ای ماشین مجازی (قطعی)

| لایه | کاری که می‌شود |
|---|---|
| ویژگی‌های ویندوز | `Microsoft-Hyper-V-All` · `HypervisorPlatform` · `VirtualMachinePlatform` · `Containers` · `Containers-DisposableClientVM` · `Microsoft-Windows-Subsystem-Linux` → `Disable-WindowsOptionalFeature -Remove` (پیلود پاک) |
| باینری‌ها | `hvix64.exe` · `hvax64.exe` · `hvloader.dll` · `WinHvPlatform.dll` · `WinHvEmulation.dll` · `vmcompute.exe` · `vmms.exe` · `vmwp.exe` · `drivers\winhvr.sys` · `vmbus.sys` · `vmbusr.sys` · `vmbkmcl*.sys` · `vmsproxy.sys` · `vmsmp.sys` |
| سرویس‌ها | `vmms` · `vmcompute` · `HvHost` · `hvservice` · `vmic*` (۱۱ سرویس) → Start=4 (غیرفعال) |
| امنیتی | `VBS` · `HVCI/Memory Integrity` · `Credential Guard` · `System Guard` → خاموش + `LsaCfgFlags=0` |
| بوت | `bcdedit /set hypervisorlaunchtype off` (firstrun) |
| ماژول‌ها | `Hyper-V` PowerShell module + `System32\containers` |

✅ نتیجه: **هیچ ماشین مجازی‌ای در ویندوز باقی نمی‌ماند** — ولی `VT-x/SVM` سخت‌افزاری آزاد می‌ماند برای LDPlayer و لودر هایپروایزر بازی‌ها.

### 🟢 حذف کامل موارد «کاملاً بی‌خطر» (level 0)

| دسته | تعداد | حجم |
|---|---|---|
| کامپوننت‌های 🟢 | **۱۴۳** | **≈۹۵۵ MB** |
| فیچرهای ویندوز 🟢 | **۲۲** | **≈۷۱۶ MB** |
| ⏸ نگه‌داشته‌شده برای تصمیم بعدی | ۹ | — |

- در تاپ HTML کارت جدید **«🟢 حذف کامل موارد کاملاً بی‌خطر»** اولین کارت صفحه است: تفکیک‌شده بر اساس دسته، با حجم هر دسته.
- فیچرها واقعاً از ریشه حذف می‌شوند: `config/Remove-Features.txt` (۲۲ مورد) → فاز ۴۰ با
  `Disable-WindowsOptionalFeature -Remove` **قبل از ResetBase**؛ لیست `Keep-Features.txt` هم همیشه مستثنا می‌شود.
- نگه‌داشته‌شده‌ها (تصمیم با تو): `Microsoft-Windows-Subsystem-Linux` (WSL) · `Containers` · `Containers-DisposableClientVM` (Sandbox) · `Printing-XPSServices-Features` + ۵ کامپوننت چاپ.
- خروجی JSON پریست حالا `safeRemovals` را هم دارد: `components[]` · `features[]` · `heldBack[]`.

### 🧰 `PICXY Tweaks` on the desktop

English UI · **Inter** font (bundled in `tweaks/tools/fonts`, loaded with `PrivateFontCollection`) · PICXY palette · grouped by category.

| File | Role |
|---|---|
| `C:\PICXY\tools\tools.bat` | launcher (self-elevates to Administrator) |
| `C:\PICXY\tools\tools-gui.ps1` | **PICXY Tweaks** — dark WinForms panel, 22 actions in 6 categories |
| `C:\PICXY\tools\fonts\Inter-Regular.ttf` + `Inter-SemiBold.ttf` | embedded UI font (no install needed) |
| `C:\PICXY\tools\tools.ico` | monochrome gear icon (16–256 px) |
| `C:\PICXY\tools\install-shortcut.ps1` | creates `PICXY Tweaks.lnk` on the public + user desktop |
| `C:\PICXY\tools\tools.log` | every change is logged |

**Categories** — NETWORK: firewall, DNS (Cloudflare / Shecan / Automatic), flush DNS + winsock · APPEARANCE: dark mode, transparency, animations, theme rollback · EXPLORER: folder grouping, file extensions, hidden files, restart explorer · INPUT: mouse acceleration, NumLock, clipboard history · SYSTEM: clean temp, open `C:\PICXY`.

### 🧹 حذفیات ریشه‌ای جدید

| مورد | کاری که انجام می‌شود |
|---|---|
| 🖼️ **پس‌زمینه‌های ویندوز (همه)** | حذف `Windows\Web\Wallpaper` + `Windows\Web\4K` + `Windows\Web\Screen` · پس‌زمینه یکدست `#101010` · تم تیره قفل |
| 🗂️ **گروه‌بندی اکسپلورر** | هیچ پوشه‌ای Group شده نیست — `Bags\AllFolders\Shell` → `GroupView=0` + `GroupByKey=""` (هیو DEFAULT + لیو کاربر) |
| 🖱️ **موس‌های اضافی** | فقط ست استاندارد Aero می‌ماند؛ بقیه فایل‌ها حذف، کلید `Cursors\Schemes` پاک و طرح پیش‌فرض در رجیستری قفل می‌شود |
| 🔆 **Windows Spotlight** | حذف ریشه‌ای `Microsoft.Windows.ContentDeliveryManager` + `SystemData` + پالیسی‌های `CloudContent` + ۱۶ کلید `ContentDeliveryManager` |

### ✋ موارد «حتماً حفظ» (قفل‌شده — هرگز حذف نمی‌شوند)

| مورد | تضمین |
|---|---|
| 📋 **Clipboard** | `Microsoft.Windows.Clipboard` + سرویس `cbdhsvc` در لیست حفاظت · تاریخچه کلیپ‌بورد (Win+V) روشن |
| ✂️ **Snipping Tool (Win+Shift+S)** | `Microsoft.ScreenSketch` + سرویس `CaptureService` در لیست حفاظت |
| 🎮 **DirectPlay** | فیچر ویندوز در `config/Keep-Features.txt` — فاز ۴۰ آن را **روشن** میکند (قبل از ResetBase) و هرگز غیرفعال نمیشود |

این دو در `config/Keep-Appx.txt` و `config/Keep-Services.txt` قفل شده‌اند و فازهای ۴۰/۵۰ حتی اگر الگوی حذفی مچ شود، آن‌ها را رد می‌کنند (`appx kept (protected)`).

<div align="center"><sub>Built by PICXY Team · powered by GitHub Actions</sub></div>
