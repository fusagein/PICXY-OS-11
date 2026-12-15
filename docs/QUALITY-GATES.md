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

1. **۲۸ فیچر حذفی** (`Remove-Features.txt`) → وضعیت باید `Absent` / `Disabled` / `DisabledWithPayloadRemoved` باشد
2. **فیچرهای محافظت‌شده** (`Keep-Features.txt`) → باید `Enabled` باشند (DirectPlay)
3. **Appx** → هیچ پکیج provisioned که در لیست حذف است و در `Keep-Appx.txt` نیست
4. **مسیرهای ممنوع** → WinRE، هر سه پوشه Defender، smartscreen، `Windows\Web\Wallpaper`، ۱۲ فایل هایپروایزر، ماژول Hyper-V، `SystemApps\PeopleExperienceHost`، `Sysprep\ActionFiles`، `WinSxS\Backup`، `Windows\Panther`، `SoftwareDistribution\Download`
5. **پیلود محافظت‌شده** → ScreenSketch (Win+Shift+S)، `seguiemj.ttf`، `malgun.ttf`، `dwm.exe`
6. **رجیستری آفلاین** → `CurrentBuild=22621` + `UBR=2283` · `AllowClipboardHistory=1` · `cbdhsvc` موجود · `EnableVirtualizationBasedSecurity=0` · همه سرویس‌های `Services-Disable.txt` روی `Start=4`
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

## ۴) تعریف Done

یک بیلد فقط وقتی «تمام» است که:
- همه فازها OK
- `58-verify` بدون هیچ چکِ ردشده
- `Get-WarningCount == 0`
- `VERIFY-REPORT.txt` در ریلیز باشد

اگر بیلدی به‌خاطر گیت بخوابد، کار درست **رفع علت** است، نه شل کردن گیت.
