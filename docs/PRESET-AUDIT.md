# Audit — NTLite preset vs what the ISO actually does

منبع پریست: `preset/picxy-beta.json` (`schema: picxy-studio/2` · `preset: NTLite 2025.8.10552` · created 2026-12-14)
وضعیت پایپ‌لاین: `HEAD = 3b31a15` (بیلد بعدی هنوز اجرا نشده؛ آخرین بیلد = build-14)

> **ریشه مشکل:** پایپ‌لاین `preset/picxy-beta.json` را **نمی‌خواند**. فقط `config/*.txt` خوانده می‌شود.
> پس هر چیزی که در پریست هست ولی در `config/` ترجمه نشده = **اعمال نشده**.

## خلاصه

| بخش پریست | در پریست | اعمال شده | اعمال نشده |
|---|---|---|---|
| `removeComponents` | ۲۰۳ | ۲۹ (غیرمستقیم، از راه appx/capability/feature) | **۱۷۴ ≈ ۱۱۱۵MB** |
| `disableWindowsFeatures` | ۴۰ | ۳۲ (۲۸ فیچر + ۴ از راه package/capability) | **۸ ≈ ۲۴۴MB** |
| `servicesDisable` | ۱۳ | ۱۲ | **۱** |
| `scheduledTasksRemove` | ۹ | ۹ ✅ | ۰ |
| `removeFonts` (۶ پک) | ۹۸ فایل | ۲۶ فایل واقعی (۱۷۴.۷MB) | **۷۲ ورودی بی‌اثر** |
| `tweaks` (گیمینگ/سیستم) | ۱۲ مورد مشخص | ۳ | **۹** |
| `sizeLevers` | ۵ | ۲ کامل + ۱ نصفه | **۲** |
| `registryFiles` | ۶ | ۶ ✅ (به‌علاوه ۴ فایل جدید) | ۰ |
| `customization.identity` | کامل | ✅ | ۰ |
| `theme` | کامل | ✅ رجیستری + msstyles | 👁 recolor آیکون‌ها (atlas) |
| `beta.knownDeferred` | ۴ | ۲ ✅ | ۲ |

---

## ۱) کامپوننت‌ها — ۲۰۳ → ۱۷۴ اعمال‌نشده (≈۱۱۱۵MB)

پایپ‌لاین **هیچ حذف کامپوننتی در سطح WinSxS ندارد** (`Remove-WindowsPackage` روی کامپوننت‌ها نوشته نشده).
۲۹ مورد فقط چون پیلودشان با appx/capability/feature پاک می‌شود پوشش داده شده‌اند.

بزرگ‌ترین موارد اعمال‌نشده:

| MB | کامپوننت | توضیح |
|---|---|---|
| ۲۶۰ | `lcu` | کش Cumulative Update (بعد از نصب LCU باقی می‌ماند) |
| ۳۴ | `langime` | IME |
| ۳۰ | `mixedreality` | Windows Mixed Reality |
| ۲۴ | `naturallanglegacy` | Natural Language legacy |
| ۲۰ | `langimejp` | IME ژاپنی (ولی فونت ژاپنی می‌ماند) |
| ۱۴ | `rdpserver` | RDP **Server** (کلاینت می‌ماند) |
| ۱۴ | `tabletpc` | Tablet PC |
| ۱۲ | `aarsvc` | Agent Activation Runtime |
| ۱۲ | `copilotpwa` | Copilot |
| ۱۰ | `c5e2524a…` | File Explorer legacy |
| ۱۰ | `hwsupport_scanner` / `hwsupport_wia` | اسکنر / WIA |
| ۱۰ | `performancerecorder` | WPR |
| ۱۰ | `spellchecking` | غلط‌یاب |
| ۸ | `appv`, `devicemanagement`, `fciclient`, `perfmon`, `screensavers`, `sysprep`, `contentdeliverymanager`, `outlookpwa` | … |

## ۲) فیچرها — ۸ مورد اعمال‌نشده (≈۲۴۴MB)

| MB | فیچر | وضعیت |
|---|---|---|
| ۹۸ | `Printing-Foundation` + `PrintToPDF` + `XPSServices` (۸۸+۲۲+۲۶) | ⏸ **منتظر تصمیم تو** (چاپ) |
| ۴۴ | `WCF-Services45` | ❌ نه در Remove-Features نه هیچ‌جا |
| ۴۴ | `SMB1Protocol` + Client + Server (۲۴+۱۰+۱۰) | ❌ اعمال نشده |
| ۲۴ | `Hello-Face` | ⚠️ فقط payload با توکن `Hello-Face-Package`؛ خودِ فیچر disable نشده |
| — | `Internet-Explorer-Optional-amd64` | ✅ از راه `Remove-Package-Tokens` |
| — | `WindowsMediaPlayer` | ✅ از راه پکیج |
| — | `Language.Handwriting` / `Language.Speech` | ✅ از راه `Remove-Capabilities` |

## ۳) سرویس‌ها — ۱ مورد جا افتاده

`BcastDVRUserService` در لیست `Services-Disable.txt` نیست (بقیه ۱۲ مورد ✅).

## ۴) فونت‌ها — ۷۲ ورودی از ۹۸ بی‌اثر

لاگ build-14: `fonts deleted: 26 files / 174.7 MB` — یعنی ۷۲ نام فایل در `Remove-Fonts.txt` وجود خارجی ندارد
(نام‌ها با 22621 نمی‌خوانند). باید نگاشت نام‌خانواده → فایل واقعی بازنویسی شود.

## ۵) توییک‌های گیمینگ/سیستم پریست — ۹ مورد اعمال‌نشده

| توییک پریست | کلید | وضعیت |
|---|---|---|
| `hags` | `HwSchMode` | ✅ |
| `mmcssPriority` | `Tasks\Games` + `Win32PrioritySeparation=38` | ✅ |
| `gameBarOff` | GameBar keys | ✅ |
| `disableNagle` | `TcpAckFrequency` / `TCPNoDelay` | ❌ |
| `disableCoreParking` | `Power\…\CoreParking…` | ❌ |
| `disablePowerThrottling` | `PowerThrottlingOff` | ❌ |
| `fsoOff` | `SwapEffectUpgradeEnable=0` | ❌ |
| `ultimatePlan` | `Ultimate Performance` پاور‌پلن | ❌ |
| `disableLastAccess` | `NtfsDisableLastAccessUpdate` | ❌ |
| `disableSearchIndex` | `WSearch` + `SearchIndexer` | ❌ |
| `disableMemoryCompression` | `MemoryCompression=0` | ❌ (پیش‌فرض پریست false — بررسی تصمیم) |
| `pagefile` | System managed | ❌ تعیین‌نشده |

## ۶) اهرم‌های حجم — ۲ مورد اعمال‌نشده

| اهرم | وضعیت |
|---|---|
| ResetBase + StartComponentCleanup | ✅ |
| حذف WinRE | ✅ (۵۷۱.۶MB) |
| حذف زبان/فونت/OCR/Handwriting | ⚠️ نصفه (زبان=۰، فونت=۲۶ از ۹۸) |
| حذف کش LCU | ❌ (≈۲۶۰MB) |
| حذف کامپوننت‌های انتخابی با DISM | ❌ (≈۱۱۱۵MB) |

## ۷) تناقض داخل پریست (باید تصمیم بگیری)

`compatibility.keep` شامل **`Printing`** است، ولی `disableWindowsFeatures` همان پریست **۳ فیچر چاپ را حذف** می‌کند.
همچنین `keep` شامل `RDPServer` است ولی توییک‌های ما فقط کلاینت را نگه می‌دارند.

## ۸) موارد `beta.knownDeferred`

| مورد | وضعیت |
|---|---|
| msstyles theme patch (uxtheme) | ✅ انجام شد (فاز ۵۵ + گیت) |
| SecureUxTheme IFEO bake | ✅ انجام شد |
| glyph recolor requires atlas edit | ❌ نشده (داخل بانک آیکون‌ها) |
| laptop power profile | ❌ نشده |
