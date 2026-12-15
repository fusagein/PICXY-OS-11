# گزارش ریسک پریست — از کاملاً بیخطر تا کاملاً مشکل‌ساز

> **✅ به‌روزرسانی ۲۰۲۶-۱۲-۱۴:** موج «کاملاً بیخطر» (سطح ۰) اعمال شد — ۹۵ مورد جدید + ۳ مورد از قبل
> پوشش‌شده از ۱۳۶ تا؛ **۱۴ مورد استثنا** (compatibility.keep + قاعده اعلان‌ها) و **۲۴ مورد deferred**
> (نیازمند inventory بیلد بعدی). جزئیات: `config/Remove-Components.txt` (دفترچه) و
> `config/Remove-Payloads.txt` (۶۵ هدف پیلود، گیت‌شده در فاز ۵۸). خانواده و پشتیبان‌گیری طبق دستور
> ارباب کامل حذف شدند؛ اعلان‌های ویندوز به لیست «حتماً باید کار کنند» اضافه و با گیت قفل شدند.

منبع: `preset/picxy-beta.json` · متادیتای سطح ریسک: بانک `tools/ISO-Build-Rules.html` (`lvl` هر آیتم)
وضعیت: HEAD=`7639c66` · بیلد بعدی اجرا نشده · این سطوح **قبل از اعمال** روی ISO

سطوح: **۰ = کاملاً بیخطر** · **۱ = کم‌ریسک (با احتیاط)** · **۲ = ریسک‌دار** · **۳ = پرریسک** · **۹ = بدون متادیتا (تصمیم قبلی لازم)**

---

## جدول کلی

| ردیف | دسته | تعداد | حجم | وضعیت |
|---|---|---|---|---|
| 🟢 | **کاملاً بیخطر** (سطح ۰) | ۱۳۶ کامپوننت + ۱ فیچر | **≈ ۹۲۳MB** | اعمال‌نشده — اضافه‌شدن بیخطر است |
| 🟡 | **کم‌ریسک** (سطح ۱) | ۳۱ کامپوننت + ۶ فیچر | **≈ ۴۱۲MB** | اعمال‌نشده — با بررسی کاربرد |
| 🟠 | **تصمیم لازم / تعارض داخل پریست** | ۴ بسته | **≈ ۱۸۰MB** | قفل نیست — باید تصمیم بگیری |
| 🔴 | **پرریسک / مشکل‌ساز** | ۵ مورد | — | قبل اعمال باید حل شود |
| ⚪ | **از قبل تصمیم‌گیری‌شده (locked)** | ۱۹ | — | نیازی به تصمیم ندارد |
| ❌ | **خراب/بی‌اثر (غلط، نه خطرناک)** | ۳ دسته | — | باید اصلاح شود |

---

## 🟢 ۱) کاملاً بیخطر — سطح ۰ — ۱۳۶ مورد ≈ ۸۹۷MB

حذفشان هیچ قابلیتی که استفاده می‌کنی را نمی‌شکند. بزرگ‌ترین‌ها:

| MB | آیتم | چرا بیخطر است |
|---|---|---|
| ۲۶۰ | `lcu` | کش بقایای بسته آپدیت بعد از نصب — فقط حجم |
| ۳۰ | `mixedreality` | واقعیت مجازی (Oculus/WMR مرده) |
| ۲۰ | `langimejp` | IME ژاپنی (تایپ ژاپنی نمی‌کنی) |
| ۱۴ | `tabletpc` | اجزای لمسی قدیمی (دستگاه دسکتاپ) |
| ۱۴ | `rdpserver` | سرور RDP (**کلاینت** RDP می‌ماند) |
| ۱۲ | `copilotpwa`, `aarsvc` | Copilot + فعال‌سازی صوتی |
| ۱۰ | `performancerecorder` | WPR |
| ۸ | `sysprep`, `screensavers`, `outlookpwa`, `appv`, `fciclient` | … |
| ۶ | `winrm`, `winocr`, `uev`, `retaildemo`, `remoteaccessservice`, `kerneldebug`, `iscsi`, `offlinefiles`, `peertopeer`, `flipgridpwa`, `asimov`, `branchcacheclient` | … |
| ۵–۲ | بقیه: `location`, `phonesvc`, `nfc`, `mapcontrol`, `payments`, `pktmon`, `projfs`, `remoteassistance`, `parentalcontrols`, `dvdplay`, `wallpaperdefault`, `iso burn`, تمام MMCهای ۳۲بیتی، `eudcedit`, `tftpclient`, `la57`, `sendmail` … (۱۱۸ مورد) | … |

+ فیچر `Printing-XPSServices` (۲۶MB، سطح ۰) — XPS Services بدون Viewer بی‌معناست.

**جمع: ≈ ۹۲۳MB بدون هیچ ریسکی روی میز است.**

---

## 🟡 ۲) کم‌ریسک — سطح ۱ — ۳۱ کامپوننت + ۶ فیچر ≈ ۴۱۲MB

### کامپوننت‌ها (۲۱۸MB)

| MB | آیتم | نکته |
|---|---|---|
| ۳۴ | `langime` | IME عمومی — تایپ فارسی با کیبورد `KbdPers` کار می‌کند، ولی اگر از پیش‌بینی/تبدیل متن استفاده کنی می‌رود |
| ۲۴ | `naturallanglegacy` | تشخیص زبان قدیمی |
| ۱۰ | `hwsupport_wia`, `hwsupport_scanner` | اسکنر — اگر اسکنر داری نگه‌دار |
| ۱۰ | `mobilepc`, `spellchecking`, `c5e2524a…` (Explorer قدیمی) | غلط‌یاب (Ctrl+Spell) از بین می‌رود |
| ۸ | `perfmon`, `hwsupport_smartcard`, `devicemanagement` | ابزارهای مدیریتی |
| ۶ | `windows.printdialog`, `pushnotificationssvc` ⚠️, `penservice`, `mobilepc_sensors` | ⚠️ `pushnotificationssvc` = اعلان‌های Toast — حذفش اعلان اپ‌ها (و حتی خود PICXY Tweaks) را می‌کُشد |
| ۵ | `rdpclient32`, `naturalauthentication`, `ikeext` ⚠️ | ⚠️ `ikeext` = IPsec/IKE — سازمانی/VPN‌های قدیمی |
| ۴ | `wpdbusenum` (MTP گوشی!), `wiredautoconfig` ⚠️, `webclient`, `picturepassword`, `photoviewer32`, `netqos`, `midi` ⚠️, `domainclientssvc` ⚠️ | ⚠️ اتصال گوشی با کابل (MTP) · ۸۰۲.۱x سیمی · صدای MIDI قدیمی · IPsec Policy Agent |
| ۳ | `afunix` ⚠️, `diskmgmt32`, `devmgmt32` | ⚠️ سوکت یونیکس — بعضی اپ‌ها (Docker/Node) لازمش دارند |
| ۲ | `taskmanager32`, `netsh32`, `netcmd32` | نسخه ۳۲بیتی — ۶۴بیتی می‌ماند ✅ |

### فیچرها (۱۹۴MB) — همگی سطح ۱

| MB | فیچر | نکته |
|---|---|---|
| ۴۰ | `WCF-Services45` | بعضی نرم‌افزارهای قدیمی/سازمانی WCF می‌خواهند |
| ۸۸ | `Printing-Foundation-Features` | 🟠 در بسته «چاپ» — جدول تصمیم پایین |
| ۲۲ | `Printing-PrintToPDFServices-Features` | 🟠 همان‌جا |
| ۲۴+۱۰+۱۰ | `SMB1Protocol` + Client + Server | 🟠 SMBv1 امنیت بد — ولی NAS/چاپگر قدیمی |

---

## 🟠 ۳) تصمیم لازم / تعارض داخل پریست — ≈ ۱۸۰MB

| # | مورد | حجم | تعارض |
|---|---|---|---|
| ۱ | **سه فیچر چاپ** | ۱۳۶MB | پریست هم `compatibility.keep: Printing` دارد **هم** حذف! یکی باید حذف شود. نسخه build-14 چاپ را نگه داشته |
| ۲ | **SMB1** (سه فیچر) | ۴۴MB | حذفش توصیه امنیتی است؛ ولی دستگاه قدیمی NAS/چاپگر شبکه‌ای ممکن است لازمش داشته باشد |
| ۳ | **WCF 4.5** | ۴۰MB | اپ‌های سازمانی قدیمی |
| ۴ | **`Hello-Face`** | ۲۴MB | فقط payload رفت (توکن)، فیچر disable نشد — اگر اثر انگشت/شناسایی چهره نمی‌خواهی، disable کاملش کن |

---

## 🔴 ۴) پرریسک / مشکل‌ساز — باید قبل اعمال حل شود

| # | مورد | مشکل | پیشنهاد |
|---|---|---|---|
| ۱ | **پک فونت `arabic` در `removeFonts`** | برای فارسی‌زبان خطرناک است: اگر فونت پیش‌فرض نمایش فارسی/عربی (Dubai، Traditional Arabic و …) حذف شود، متن فارسی **مربع/خراب** نمایش داده می‌شود. الان فقط ۲۶ فایل واقعاً حذف شده — باید مطمئن شویم فونت‌های فارسی در آن ۲۶ تا نیستند | قبل اعمال، لیست ۲۶ فایل حذف‌شده را بازبینی کن؛ `arabic` را از removeFonts بردار مگر مطمئنی |
| ۲ | **حذف `Microsoft-Hyper-V-All` + `HypervisorPlatform` + `VirtualMachinePlatform` (≈۶۳۰MB)** | ✅ برای **LDPlayer** عالی است (Hyper-V مزاحم LDPlayer است) — پروفایل ۱ قفل شده. ❌ ولی **Docker / WSL2 / Windows Sandbox** را می‌شکند | قفل فعلی (پروفایل ۱) نگه داشته شود — فقط بدان این پیامد را دارد |
| ۳ | **`pushnotificationssvc` حذف شود؟** | اعلان‌های Toast همه اپ‌ها + خود PICXY Tweaks از کار می‌افتد | یا حذف نکن، یا فقط در صورتی حذف کن که از اعلان بی‌نیازی |
| ۴ | **`langime` + `langimejp` حذف ↔ `keepFonts: [ja, ko]`** | پریست داخلی‌اش ناسازگار است: فونت ژاپنی/کره‌ای نگه می‌دارد ولی موتور تایپشان را حذف می‌کند | یا هر دو نگه، یا هر دو حذف |
| ۵ | **`winrm` + `sysprep` + `remoteaccessservice`** | حذفشان اتوماسیون از راه دور / ساخت تصویر را از ISO می‌گیرد | اگر ISO فقط برای نصب شخصی است → حذف بیخطر؛ وگرنه نگه‌دار |

---

## ⚪ ۵) از قبل تصمیم‌گیری‌شده (locked در HTML) — ۱۹ مورد، نیازی به تصمیم ندارد

`windowsupdate` · `microsoft.microsoftedge` · `microsoft.xboxgamecallableui` · `accessibility` + `magnifier` + `narrator` + `osk_acc` + `easeofaccessthemes` + `narratorquickstart` · `livecaptions` · `voiceaccess` · `microsoft.ecapp` · `systemrestore` · `biometric` + `facerecognition` + `microsoft.bioenrollment` · `wallet` · `winresume`

همه در لیست‌های قطعی (WU/Edge/Xbox/Accessibility/Restore/Biometric) حذف هستند ✅

---

## ❌ ۶) خراب/بی‌اثر — خطرناک نیستند، فقط باید اصلاح شوند

| دسته | جزئیات |
|---|---|
| ۷۲ ورودی فونت بی‌اثر | نام‌های `Remove-Fonts.txt` با فایل‌های واقعی 22621 نمی‌خوانند (فقط ۲۶/۹۸ اثر کرده) |
| `BcastDVRUserService` | در لیست سرویس‌ها جا افتاده |
| ۹ توییک نوشته‌نشده | Nagle · CoreParking · PowerThrottling · FSO · Ultimate Plan · LastAccess · SearchIndex · MemoryCompression · pagefile |
