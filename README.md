# PICXY-OS 11 🎮🪶

**Windows 11 22H2 Pro x64 — build `22621.2283`** (آخرین بیلد قبل از Moment 4 / Copilot)
نسخه‌ی گیمینگ / سبک — همه‌چیز از ریشه حذف، همه‌چیز خودکار روی GitHub Actions ساخته می‌شود.

> ⚠️ این پروژه فقط برای استفاده شخصی روی ISO اورجینال مایکروسافت است (نیاز به لایسنس خودتان دارد).

## ✂️ چه چیزهایی حذف می‌شود (از ریشه، غیرقابل برگشت)

| دسته | موارد |
|---|---|
| 🛡️ امنیت | Microsoft Defender (پکیج + سرویس + UI + تسک‌ها + پالیسی) · SecurityHealth · SmartScreen · AMSI |
| 🔄 آپدیت | Windows Update (سرویس + تسک + پالیسی + UI) — روی 22621.2283 قفل می‌ماند |
| 📰 Widgets/News/Weather | WebExperience، BingWeather، BingNews، کش‌های TaskbarDa |
| 👥 People/Chat | People، Chat، Teams، MeetNow |
| 🗣️ Cortana | اپ + سرویس + جستجوی وب |
| 🧹 Bloat | Store، Solitaire، Clipchamp، OfficeHub، GetHelp، FeedbackHub، YourPhone، Maps، 3D، News، ToDos و... |
| 📡 تله‌متری | DiagTrack، WER، CEIP، AppCompat، DeliveryOptimization |
| 🗂️ پکیج‌های ویندوز | Internet Explorer، Media Player، WordPad، QuickAssist، StepsRecorder، PowerShell ISE... |

## 🎮 تیونینگ گیمینگ
- GameDVR / Game Bar خاموش · Game Mode روشن
- اولویت GPU = 8 در `SystemProfile\Tasks\Games`
- پلن High Performance پیش‌فرض · Hibernate خاموش
- Win32PrioritySeparation=38 · Win32 worker threads بیشتر · NetworkThrottling خاموش · SystemResponsiveness=0
- شتاب ماوس خاموش · انیمیشن‌ها حداقلی · تم تیره
- سرویس‌های بلااستفاده Disabled (SysMain, WSearch, DiagTrack, WaaSMedic, DoSvc, ...)

## 🖥️ نصب
کاملاً خودکار با `autounattend.xml`:
- دیسک 0 پاک و EFI/MBR ساخته می‌شود (روی VM یا دیسک اختصاصی تست کنید!)
- یوزر `PICXY` / رمز `PICXY` (بعداً عوض کنید) · ورود خودکار · بدون سوال OOBE

## 🚀 ساخت (Build)

هر تغییری در `config/` یا `scripts/` پوش شود → وُرک‌فلوی **Build PICXY-OS 11** خودکار اجرا می‌شود.
دستی هم: Actions → Build PICXY-OS 11 → Run workflow.

جریان بیلد:
1. دانلود `Win11_22H2_English_x64v2.iso` (MD5 چک می‌شود)
2. دانلود `KB5030219` از سرور مایکروسافت (سایز دقیق چک می‌شود) → **22621.1702 به 22621.2283 آپدیت**
3. حذف Appx/کپبیلیتی/پکیج‌ها (فاز ۴۰)
4. رجیستری آفلاین: قفل Defender/Update + تیونینگ (فاز ۵۰)
5. تزریق `firstrun.ps1` + مونتاژ ISO با oscdimg (فاز ۶۰)
6. خروجی: `PICXY-OS11-22621.2283-x64.iso` + تقسیم به پارت‌های `.7z.part` → **Release** (۷ روز نگه‌داری artifact)

## 📁 ساختار
```
.github/workflows/build.yml   ← CI کامل
autounattend.xml              ← نصب بدون سوال
config/                       ← لیست‌های حذف/سرویس/پالیسی (قابل ویرایش)
scripts/                      ← فازهای بیلد 10..70
oem/$OEM$/                    ← اسکریپت SetupComplete
tweaks/firstrun.ps1           ← تیونینگ اولین لاگین
```

## 📥 دانلود خروجی
از تب **Releases** → همه‌ی `PICXY-OS11-22621.2283-x64.iso.7z.part*` را دانلود کنید → با 7-Zip روی پارت اول Extract → ISO کامل.
MD5/SHA256 در `BUILD_INFO.txt`.

## 🔍 تأیید نسخه
`winver` باید بگوید: **Version 22H2 (OS Build 22621.2283)** ✅

## ⚡ کش ورودیها (بازسازی سریع)
- ریلیز prerelease با تگ `iso-cache` توی همین ریپو، `Win11_22H2_English_x64v2.iso` و `KB5030219` رو بهصورت چانکهای 2MB/8MB نگه میداره (~۱۱۱۶ فایل asset).
- ورکفلو هنگام دانلود، **اول کش را ترمیم (restore) میکند** — یعنی بیلدهای بعدی در چند دقیقه شروع میشوند، نه چند ساعت.
- اگه کش خالی/ناقص باشه، از منبع اصلی میگیرد و بعد خودش کش را پر میکند (با `manifest.json` بهعنوان نشانگر کاملشدن).
- `PICXY_CACHE_MODE=off` → غیرفعالکردن کش برای آن اجرا (workflow_dispatch).
- ❌ این release را حذف/server نکنید؛ دوباره دانلود ۵.۸ گیگی لازم میشه.
