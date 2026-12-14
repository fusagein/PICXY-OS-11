# Build Notes — PICXY-OS 11

## چرا 22621.2283؟
- 22621.2283 = آپدیت امنیتی سپتامبر ۲۰۲۳ (KB5030219) — آخرین بیلد پایدار 22H2 قبل از انتشار رسمی Copilot / Moment 4 (اکتبر ۲۰۲۳).
- مبنای پروژه: `Win11_22H2_English_x64v2.iso` (بیلد 22621.1702) + KB5030219 → دقیقاً 22621.2283.

## لینک‌های منبع (دائمی)
- ISO: `https://archive.org/download/win-11-22-h-2-english-x-64v-2_20230624/Win11_22H2_English_x64v2.iso` (MD5 `6cbab0315c53ee61159b261a4d5845a0`)
- LCU: `https://catalog.s.download.windowsupdate.com/d/msdownload/update/software/secu/2023/09/windows11.0-kb5030219-x64_659d407821da654d564a3108bf493594bd143ab1.msu` (420,090,383 bytes)

## فازها
| فاز | کار |
|---|---|
| 10 | تحلیل ISO و انتخاب ادیشن (index 6 = Pro) |
| 20 | Export تک‌ادیشن + کپی payload به `work/iso` + `$OEM$` و autounattend |
| 30 | Add-WindowsPackage → KB5030219 → 22621.2283 |
| 40 | حذف provisioned Appx / capabilities / DISM packages / SystemApps |
| 45 | حذف WinRE + باقی‌مانده‌ها + فونت‌های حذفی + `StartComponentCleanup /ResetBase` |
| 50 | رجیستری آفلاین: Kill-Switchها، Defender، Update lock، Services، Tasks، Gaming |
| 60 | تزریق firstrun + `preset/registry/*.reg` · خروجی **LZX max** و در صورت نیاز **LZMS solid** با wimlib · oscdimg ISO |
| 70 | پاکسازی نهایی + BUILD_INFO + تقسیم 7z → Release |

## ملاحظات
- Defender به‌صورت کامل (پالیسی + سرویس Start=4 + پکیج WinSxS + فایل‌ها + SecHealthUI) حذف می‌شود.
- بعد از حذف Defender هیچ گزینه‌ای برای بازگشت نیست (پکیج‌ها و فایل‌ها واقعاً پاک شده‌اند).
- Windows Update به‌صورت چندلایه قفل است: سرویس‌ها (wuauserv/bits/UsoSvc/WaaSMedic/DoSvc/InstallService = Disabled) + پالیسی‌ها + حذف تسک‌های UpdateOrchestrator/WaaSMedic.
- `keep_store` / `keep_xbox` در `config/PICXY-Build.json` قابل تغییر است.
- اکانت: `ADMIN` / بدون رمز · نام کامپیوتر `PICXY-OS` · لیبل درایو `OS` · منطقه زمانی `Iran Standard Time`.

## معنای «حذف ریشه‌ای»
هر آیتم در ستون «حذف» با `Remove-WindowsPackage` / `Remove-WindowsCapability` + حذف payload انجام می‌شود؛
هیچ‌کدام فقط «غیرفعال» نمی‌شوند. در JSON خروجی هم `removal.mode = "root"` و `removal.reversible = false` است.

## هدف حجم (بتا)
`PICXY_TARGET_ISO_GB=3` در ورک‌فلو ست می‌شود؛ فاز ۶۰ اندازه هر خروجی را لاگ می‌کند و اگر ISO بالای ۳ گیگ بماند
`::warning` می‌دهد تا در خلاصه ران دیده شود.

## ریسک‌های بتا
- حذف WinRE یعنی Recovery Environment در دسترس نیست؛ بازگشت فقط با فلش نصب.
- حذف BitLocker/Hello یعنی رمزنگاری دیسک نداریم.
- پچ `aero.msstyles` در این نسخه نیست؛ نتیجه: چند گلیف آبی داخل تم باقی می‌ماند.
