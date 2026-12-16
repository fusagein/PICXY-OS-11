# PICXY OS 11 — Quality gates (قانون «هیچ چیزی جا نمی‌ماند»)

> قانون ثابت پروژه (دستور ارباب، ۲۰۲۶-۱۲-۱۴):
> «اگر چیزی حذف یا نصب نشد، نمی‌شود رهایش کرد. هر خطایی باید همان‌جا درست شود.»
> پس هیچ WARN بی‌صاحب و هیچ آیتم «تلاش‌شد ولی نشد» در بیلد باقی نمی‌ماند.

## ۱) چطور اجرا می‌شود

| لایه | مکانیزم |
|---|---|
| ضبط | `Warn()` در `scripts/common.ps1` هر اخطار را در `$global:PICXY_WARNINGS` ثبت می‌کند + `::warning::` به اکشن می‌فرستد |
| گیت | فاز جدید **`58-verify`** (بین `55-theme` و `60-assemble`) تصویر را mount می‌کند و هر آیتم را **واقعاً** می‌سنجد |
| حکم | اگر یک چک رد شود → `Gate-Report` استثنا می‌دهد → پایپ‌لاین همان‌جا می‌ایستد و نام دقیق آیتم در لاگ می‌آید |
| گزارش | `work/verify-report.txt` ساخته و در ریلیز به‌عنوان **`VERIFY-REPORT.txt`** کنار ISO منتشر می‌شود |

## ۲) چک‌های فاز ۵۸

1. **۲۰ فیچر حذفی** (`Remove-Features.txt`؛ ۹ مورد غایب در base از لیست فعال خارج شدند) → وضعیت باید `Absent` / `Disabled` / `DisabledWithPayloadRemoved` باشد
2. **فیچرهای محافظت‌شده** (`Keep-Features.txt`) → باید `Enabled` باشند (DirectPlay)
3. **Appx** → هیچ پکیج provisioned که در لیست حذف است و در `Keep-Appx.txt` نیست
4. **مسیرهای ممنوع** → WinRE، هر سه پوشه Defender، smartscreen، `Windows\Web\Wallpaper`، ۱۲ فایل هایپروایزر، ماژول Hyper-V، `SystemApps\PeopleExperienceHost`، `Sysprep\ActionFiles`، `WinSxS\Backup`، `Windows\Panther`، `SoftwareDistribution\Download`
4b. **پیلود کامپوننت‌ها** (`Remove-Payloads.txt` — ۶۵ هدف، فاز ۴۵) → هر مسیر/الگو باید **غایب** باشد
4c. **دفترچه پریست** (`Remove-Components.txt` — ≥۱۰۰ ردیف) → هر هدف باید در فایل مکانیزم خودش موجود باشد (اتصال ledger ↔ config)
4d. **تسک‌های زمانبندی** (`ScheduledTasks-Remove.txt`) → هیچ فایل/پوشه‌ای با آن نامِ آخر زیر `Tasks` نمانده باشد
5. **پیلود محافظت‌شده** → ScreenSketch (Win+Shift+S)، `seguiemj.ttf`، `malgun.ttf`، `dwm.exe`
6. **رجیستری آفلاین** → `CurrentBuild=22621` + `UBR=2283` · `AllowClipboardHistory=1` · `cbdhsvc` موجود · `EnableVirtualizationBasedSecurity=0` · همه سرویس‌های `Services-Disable.txt` روی `Start=4` · **`WpnService`/`WpnUserService` موجود و `Start≠4`** (اعلان‌های ویندوز باید کار کنند) · `Keep-Services.txt` شامل آن دو سرویس
7. **پیلود تحویل** → `$OEM$\$$\Setup\Scripts\SetupComplete.cmd` · `autounattend.xml` · `boot.wim` · مارکر پچ تم
8. **صفر اخطار** → `Get-WarningCount == 0`؛ یعنی هر WARN باید یا رفع شود یا اصلاً تولید نشود

## ۳) اصلاح‌هایی که همین قانون ایجاب کرد

| مشکل واقعی در build-14 | رفع |
|---|---|
| `Microsoft.SecHealthUI` — «Removal failed. Please contact your software vendor.» | سرویس‌دهی رد می‌کند → به صف `work/appx-force.txt` می‌رود و فاز ۴۵ پیلود `SystemApps`/`WindowsApps` را با `Remove-ForceDir` پاک می‌کند |
| `Program Files\Windows Defender` و `... Advanced Threat Protection` پاک نشدند | `Remove-ForceDir` (icacls + takeown + attrib + `rd /s /q` + ۴ تلاش) |
| `Windows\WinSxS\Backup` — «not fully deleted» | همان هلپر سخت‌شده |
| `SystemApps\PeopleExperienceHost` پاک نشد | همان هلپر سخت‌شده |
| `Sysprep\ActionFiles` پاک نشد | همان هلپر سخت‌شده |
| `aero.msstyles` — «Access to the path is denied» | `Clear-Restrictions` + نوشتن روی فایل موقت و `Move-Item -Force` + ۳ تلاش؛ دیگر «non-fatal» نیست و خطا بیلد را می‌خواباند |
| `WARN version != 22621.2283` | نسخه با `dism /Get-WimInfo` پارس می‌شود؛ نبود عدد هم خودش اخطار می‌شود |
| سرویس‌هایی که در SKU نیستند WARN می‌دادند | «already absent (ok)» — نبودن یعنی هدف محقق شده |
| `Remove-FileIfExists` بدون تأیید حذف لاگ «deleted» می‌داد | حالا با ۳ تلاش و بررسی نهایی: یا حذف می‌شود یا WARN می‌دهد |
| **build-15:** پوشه‌های لوکیل (۰ از ۴۰) و کیورسورها (۰ از ۲.۵MB) زیر `Remove-Item` خام نمی‌مردند (ACL/اتریبیوت) | مسیر حذف از `Remove-ForceDir` (takeown+icacls+rd) + `Clear-Restrictions` فایل‌محور + گلوله نهایی `\\?\` در .NET |
| **build-15:** بازگشت `,@()` در matcher پیلود → آرایه تو‌در‌تو → `LiteralPath null` و کرش فاز ۴۵ | matcher حالا آیتم‌ها را مستقیم خروجی می‌دهد؛ فاز ۴۵ هر هدف موجود را لاگ می‌کند و روی هر آیتم غیرفایل‌سیستمی WARN می‌دهد |
| **build-16:** ۲۷۴ WARN (۱۴۱ کیورسور + ۱۱۴ پیلود + ۹ فایل) از قفلِ Defender زندهٔ runner روی فایل‌های mount (SecurityHealth/smartscreen) + ۹ فیچر غایب در base + WARN تکراری ورژن در فاز ۳۰ | افزودن `Add-MpPreference -ExclusionPath <workspace>` در start پایپ‌لاین، مسیر حذف‌ها از `Remove-ForceDir`/`Clear-Restrictions` در هر attempt، خروج ۹ فیچر غایب از لیست فعال (۲۹→۲۰)، و تبدیل چک ورژن فاز ۳۰ به Log (گیت مرجع = هایوی آفلاین در فاز ۵۸) |
| **build-18:** ۲۶۴ WARN حذف فایل (کیورسور/پیلود/فایل) + Access denied در جایگزینی `aero.msstyles` با وجود صفر بودن مشکل Defender (exclusion اعمال شد) | **ترتیب ACL در `Clear-Restrictions`**: `icacls /grant` قبل از `takeown` بدون WRITE_DAC شکست می‌خورد و دیگر تکرار نمی‌شد → حالا takeown اول، سپس icacls، سپس attrib، سپس **verify** خروجی icacls ((F)/(M) با تحمل inherit flag)؛ گلیچ فاز ۱۰/۲۰ هم با `Mount-IsoWithLetter` (poll ۳۰ ثانیه + افزودن صریح letter) رفع شد |
| **build-19:** verify ACL نشان داد grant هرگز اعمال نشده (۱۱۹۴ شکست) با وجود takeown-first؛ فایل‌ها همچنان Access denied | **ریشه: PS5.1 + `EAP=Stop` + `2>$null` روی فراخوانی بومی = `NativeCommandError` کشنده که در try/catch بلعیده می‌شد** (همان باگی که `Invoke-RegExe` برایش وجود داشت) → هلپر `Invoke-Cmd` (cmd.exe + EAP پایین + کد خروجی/پیام)، `Enable-ImagePrivileges` (P/Invoke SeTakeOwnership/Backup/Restore)، و لاگ `ACL FAIL` با کد+پیام ابزارها؛ حذف کامل الگوی `2>$null` از اسکریپت‌ها |
| **build-20:** لاگ `ACL FAIL` پیام واقعی ابزار را آورد: `takeown=1 [ERROR: /D should be specified only with /R.]` → **باگ قدیمی: `/D Y` فقط با `/R` مجاز است** → در شاخهٔ فایل takeown همیشه شکست می‌خورد، مالکیت هرگز گرفته نمی‌شد، icacls همیشه Access denied → DACL دست‌نخورده و همهٔ حذف فایل‌ها مرده (پوشه‌ها با `/R` سالم بودند) | حذف `/D Y` از شاخهٔ فایل (`takeown /F <file> /A`)؛ شاخهٔ پوشه دست‌نخورده |
| **build-21:** فازهای ۱۰-۵۵ سبز با صفر WARN و گیت صفر-هشدار سبز؛ اولین اجرای کامل فاز ۵۸ = ۸ گیت شکست | (۱) UBR سراسر هگز بود `0x8eb`=2283 → تبدیل هگز در گیت؛ (۲) **`CurrentControlSet` آفلاین volatile/غایب** → تمام مسیرهای آفلاین به `ControlSet001` (۵۰:۷ سایت، ۵۸:۵ سایت)؛ (۳) setter برای `AllowClipboardHistory` اضافه شد؛ (۴) بلاک hv با `Remove-ForceDir`+Warn؛ (۵) پاک‌سازی `WinSxS\Backup` بعد از ResetBase؛ (۶) حذف نود SecHealthUI از `AppxProvisioning.xml`؛ (۷) winocr feat→cap + OCR/TTS به capabilities؛ (۸) SnippingTool.exe از mustExist سخت‌گیرانه حذف (گیت عملکردی Win+Shift+S پابرجا) + پروب presence پایه در فاز ۴۰ |
| **build-22:** ۷ از ۸ گیت سبز + صفر WARN؛ فقط SecHealthUI provisioned ماند | پروب پایه ثابت کرد `SnippingTool.exe=False` در ISO پایه (درست بود از mustExist حذفش کنیم)؛ XML strip فایلی در دو مسیر نیافت و معلوم شد هیچ اسکریپتی قبلاً حذف واقعی نزده بود → فاز ۴۵: DISM آفلاین `/Image` + راستی‌آزمایی با همان کوئری فاز ۵۸ + کمربند XML (جست‌وجوی بازگشتی و strip نود) + کمربند رجیستری `CurrentVersion\Appx` (زیرکلید/مقدار/داده با تطبیق SecHealthUI) |
| **build-23:** همه سبز به‌جز همان یک گیت؛ DIAGNOSTIC کامل | DISM خطای `Error 2 Unable to access the image` داد؛ جست‌وجو **۶ فایل `AppxProvisioning.xml` پیدا کرد (System32/SysWOW64/4×WinSxS)** ولی XPath من صفر نود زد (عدم تطابق ساختار، بدون exception)؛ رجیستری `CurrentVersion\Appx` در هر دو hive غایب → فاز ۴۵: کمربند۰ `Remove-AppxProvisionedPackage` آفلاین + کمربند۱ DISM با مسیر trim و آرگومان quote + کمربند۲ **strip بدون ساختارشناسی (حذف مادرِ گرهٔ PackageName تطابق‌دار، فقط storeهای زنده، با dump سر header و پرچم hasTarget) + کمربند۳ رجیستری SOFTWARE+COMPONENTS — هر کمربند با کوئری دقیق فاز۵۸ راستی‌آزمایی می‌شود |
| **build-25:** store پیدا و حذف شد ولی unmount فاز۴۵ شکست | cmdlet با نام کامل: `Removal failed`؛ هر۶ فایل XML: `entries=47 hasSecHealth=True`؛ **hunt رجیستری دو کلید `AppxAllUserStore\Applications\` و `Staged\` سلامت‌امنیت را حذف کرد** (و ثابت شد probeهای b24 به‌خاطر غلطنبودن hiveها vacuous بود)؛ اما `Remove-Item` روی `HKLM:\PICXY_*` hive را پین کرد + کوئری `$q` هنگام لودبودن hive ~۶۰ثانیه hang خورد و استثناء پرتاب شد → Dismount-OfflineHives جا افتاد → **unmount ویندوز شکست**؛ و strip XML صفر زد چون ساختار `<Package FamilyName>` است نه `<PackageName>` → فاز۴۵: matcher ظرف‌محور (متن+attribute)، نوشتن فقط با reg.exe، تخلیهٔ hive (۳ تلاش+GC) **قبل از** کوئری مجدد، GC قبل از dismount ویندوز |
| **build-26:** دو کلید با reg.exe حذف شد ولی شکار وسط کار مرد | **۵۳ میلی‌ثانیه بعد از حذف دوم**: خط سوم hunt (فرزند Staged) → reg.exe خطا روی stderr → `2>&1` با `EAP=Stop` (common.ps1:2) = استثناء تمام‌شونده → خلاصه hunt + تخلیه hive + کوئری مجدد همه جا افتاد → unmount دوباره شکست؛ strip هم zero-match چون ورودی‌ها `<PackageFamilyName>` زیر `<EndOfLife>`اند نه ظرف `Package*` → فاز۴۵: reg.exe فقط از طریق `Invoke-Cmd`/`Invoke-RegExe` (امن‌شده EAP)، strip برگ‌ها (PackageName/PackageFamilyName) + ممنوعیت نوشتن در کپی‌های WinSxS |
| **build-27:** **فاز ۴۵ برای اولین بار سبز تا انتها** (unmount حل شد) ولی شکار پارس نشد | `hives unloaded: True` + همه فازهای ۱۰-۵۵ سبز + WARN=0؛ **`Invoke-Cmd` نیوبلاین‌ها را با فاصله flatten می‌کند** → یک خط غول‌پیکر → یک delete خراب → `deleted=0` (کلیدها ماندند)؛ XML live هنوز zero-match (SecHealth در leaf/container دیده نمی‌شود) → فاز۴۵: فراخوانی مستقیم reg.exe با EAP پایین (چندخطی)، + شکار داده `/d /s` (حذف valueها)، + dump ۳۴۰کاراکتری context اطراف SecHealth |
| **build-32 (anti-repeat):** ۴ گیت جدید فاز۵۸ علیه تکرار صفحهٔ سیاه + تضمین رسیدن به دسکتاپ | (۱) باینری `AarSvc*` باید در System32 باشد؛ (۲) `AppReadiness`/`AarSvc` نباید `Start=4` باشند (hive آفلاین)؛ (۳) answer-file باید AutoLogon فعال + SkipUserOOBE + اکانت ADMIN داشته باشد (نصب مستقیم به دسکتاپ)؛ (۴) Keep-Appx حاوی `Microsoft.WindowsStore` و firstrun هرگز آن را حذف نکند + حذف wipe ماژولهای PowerShell از firstrun |
| **build-34 (desktop-guarantee):** گیت‌های build-33 سبز بود ولی مشکل ماند (صادقانه: AarSvc تنها ریشه نبود) → انتظار setupact.log از دستگاه | فیرست‌ران به launcher+worker تفکیک شد (FirstLogonCommands هرگز دسکتاپ را نگه نمی‌دارد؛ hang پس‌زمینه با transcript)؛ SetupComplete سبک شد (shortcut به worker رفت + EnableFirstLogonAnimation قبل از اولین ورود)؛ کمربند XML فاز۴۵ خانواده `Microsoft.Windows.SecHealthUI` را هم strip می‌کند؛ گیت Store هر دو فایل را می‌خواند |
| **build-24:** همان یک گیت؛ هر کمربند باگ خودش را لو داد | cmdlet با نام کوتاه = «parameter is incorrect» → **نام کامل پکیج**؛ DISM میزبان = `Error 87 option unknown` (سروری، فقط diagnostic)؛ header فایل = `AppxProvisionList` با `EndOfLife` و **hasTarget=False (SecHealthUI در هیچ XML نیست)**؛ رجیستری = probe شل (hive لود نبود) → کمربند۳ با Mount/Dismount محافظت‌شده + شکار نام در SOFTWARE (بدون پیمایش COMPONENTS)؛ شرط اصلی build-25: **کمربند۰ با نام کامل** — بازبینی استاتیک فازهای ۶۰/۷۰ برای اولین اجرا هم انجام شد (همه مسیرها/پیش‌نیازها موجود) |
| تسک‌ها هیچ‌وقت حذف نمی‌شدند — `UpdateOrchestrator` به‌جای `Microsoft\Windows\UpdateOrchestrator` (مسیر نادرست، بدون WARN) | فاز ۵۰ بعد از مسیر دقیق، جست‌وجوی **leaf name** را اجرا می‌کند (فایل یا پوشه) + گیت 4d |

## ۴) تعریف Done

یک بیلد فقط وقتی «تمام» است که:
- همه فازها OK
- `58-verify` بدون هیچ چکِ ردشده
- `Get-WarningCount == 0`
- `VERIFY-REPORT.txt` در ریلیز باشد

اگر بیلدی به‌خاطر گیت بخوابد، کار درست **رفع علت** است، نه شل کردن گیت.
