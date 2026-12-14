import json

t = json.load(open('/tmp/tweaks.json'))

meta = {
    "AutoLogger": ("لاگ‌های Autologger (۱۵ کانال)", 0, "none", "لاگ‌گیری هسته/درایور در بوت. خاموش‌کردنش کاملاً بی‌خطر و کمی سریع‌تر بوت می‌شود."),
    "CrashControl": ("Crash dump", 0, "none", "خاموش‌کردن نوشتن فایل dump در کرش — صرفه‌جویی چند صد مگ در درایو."),
    "DesktopTweaks": ("توییک‌های دسکتاپ/شل", 1, "partial", "آیکون ۳۲px، والپیپر Stretch، خاموش‌کردن افکت‌های متحرک. فقط ظاهری."),
    "EventLogs": ("خاموش‌کردن ۳۲۰ کانال Event Log", 0, "none", "بزرگ‌ترین گروه. صفر تأثیر روی گیم؛ فقط دیباگ سیستم سخت‌تر می‌شود."),
    "Explorer": ("توییک‌های Explorer", 1, "partial", "حذف Recent، خاموش‌کردن info-tip، پین‌نشدن OneDrive در نویگیشن."),
    "PowerAndShutdown": ("Fast Startup / Hibernate", 0, "none", "Fast Startup روشن، Hibernate خاموش ← حدود ۶GB فضای hiberfil.sys آزاد می‌شود."),
    "Privacy": ("حریم خصوصی و تلمتری (۳۸ مورد)", 0, "partial", "Telemetry=0، خاموش‌کردن Bing در استارت، Copilot، Activity Feed، Location، WiFi Sense."),
    "StartTweaks": ("استارت: پیشنهادها", 0, "none", "خاموش‌کردن Iris recommendations در استارت."),
    "System": ("تنظیمات سیستمی", 1, "partial", "حذف اکانت آنلاین مایکروسافت، خاموش‌کردن انیمیشن اولین لاگون، OneDrive غیرفعال، StickyKeys خاموش."),
    "WindowsUpdateTasks": ("تسک‌های آپدیتر Edge/IA/MAC/LXP", 0, "partial", "آپدیترهای Edge/Office/MAC خودکار خاموش."),
    "WindowsUpdate": ("سیاست‌های Windows Update", 0, "full", "جلوگیری از دانلود درایور از WU، خاموش‌کردن Continuous Innovation. (ما قوی‌تر: WU کامل قفل)"),
    "services": ("سرویس‌ها (۱۳ سرویس)", 2, "partial", "شامل خاموش‌کردن Xbox/BITS/SysMain/defrag/NGC — تضاد با keep_xbox و آپدیتر لانچرها."),
    "Tree\\Microsoft\\Windows\\AppListBackup": ("تسک AppListBackup", 0, "none", "بکاپ لیست اپ‌ها برای ریستارت ابری."),
    "Tree\\Microsoft\\Windows\\CloudRestore": ("تسک CloudRestore", 0, "none", "بازیابی ابری ویندوز."),
    "Tree\\Microsoft\\Windows\\Data Integrity Scan": ("تسک Data Integrity Scan", 0, "none", "اسکن یکپارچگی داده (ReFS)."),
    "Tree\\Microsoft\\Windows\\SettingSync": ("تسک SettingSync", 0, "none", "همگام‌سازی تنظیمات بین دستگاه‌ها."),
    "Tree\\Microsoft\\Windows\\Feedback\\Siuf": ("تسک Feedback/Siuf", 0, "partial", "ارسال بازخورد تلمتری."),
    "Tree\\Microsoft\\Windows\\Sysmain": ("تسک‌های SysMain", 0, "partial", "نگهداری پیشخوان SysMain."),
    "Tree\\Microsoft\\Windows\\UpdateOrchestrator": ("تسک‌های UpdateOrchestrator (۸)", 0, "partial", "زمان‌بندی آپدیت/نگهداری ویندوز."),
    "Tree\\Microsoft\\Windows\\Windows Error Reporting": ("تسک Windows Error Reporting", 0, "partial", "صف ارسال گزارش کرش به مایکروسافت."),
    "Tree\\Microsoft\\XblGameSave": ("تسک XblGameSave", 1, "none", "سیو ابری Xbox — اگر Xbox می‌خواهی نباید حذف شود."),
}

out = {}
for k, (fa, lvl, cov, note) in meta.items():
    items = t.get(k, [])
    out[k] = {"fa": fa, "level": lvl, "cover": cov, "note": note,
              "items": [[a, b] for a, b in items]}
json.dump(out, open('/tmp/tg.json', 'w'), ensure_ascii=False)
print({k: len(v['items']) for k, v in out.items()})
print("total", sum(len(v['items']) for v in out.values()))
