# -*- coding: utf-8 -*-
# Windows optional features (DISM /FeatureName) — level: 0 safe 1 caution 2 risky 3 keep
# (featureName, fa, level, mb, defaultDisable, note)
WINFEATURES = [
    ("MediaPlayback", "Media Playback (کدک‌های رسانه)", 2, 290, False, "Media Foundation قدیمی؛ برای پخش ویدیو در برخی اپ‌ها لازم است."),
    ("MicrosoftWindowsPowerShellISE", "PowerShell ISE (محیط گرافیکی)", 0, 28, True, "فقط ادیتور گرافیکی PS؛ خود PowerShell می‌ماند."),
    ("MicrosoftWindowsPowerShellV2Root", "موتور PowerShell 2.0", 1, 18, False, "بعضی نصاب‌های قدیمی به آن تکیه می‌کنند — نگه‌داشتن امن‌تر است."),
    ("WCF-Services45", "WCF Services 4.5", 1, 40, True, "فقط برای سرویس‌های WCF."),
    ("WCF-TCP-PortSharing45", "WCF TCP Port Sharing", 0, 8, True, ""),
    ("Printing-Foundation-Features", "زیرساخت چاپ (Printing Foundation)", 1, 88, True, "بدون آن هیچ پرینتری کار نمی‌کند."),
    ("Printing-PrintToPDFServices-Features", "چاپ به PDF", 1, 22, True, "دیگر «Print to PDF» نداری."),
    ("Printing-XPSServices-Features", "سرویس XPS", 0, 26, True, ""),
    ("FaxService", "فکس", 0, 12, True, ""),
    ("XPS-Viewer", "XPS Viewer", 0, 18, True, ""),
    ("SMB1Protocol", "SMBv1 (پروتکل قدیمی اشتراک)", 1, 24, True, "حفره امنیتی؛ ولی بعضی NAS/بازی‌های LAN قدیمی به آن نیاز دارند."),
    ("SMB1Protocol-Client", "SMBv1 Client", 1, 10, True, ""),
    ("SMB1Protocol-Server", "SMBv1 Server", 1, 10, True, ""),
    ("SmbDirect", "SMB Direct (RDMA)", 0, 16, True, ""),
    ("Microsoft-Hyper-V-All", "Hyper-V (مجازی‌سازی)", 1, 420, True, "اگر اندروید‌امولاتور/WSL2 با مجازی‌ساز داخلی کار می‌کنی نگه‌دار."),
    ("HypervisorPlatform", "Windows Hypervisor Platform", 1, 90, True, "لازم برای بعضی امولاتورها (LDPlayer/BlueStacks بعضی نسخه‌ها)."),
    ("VirtualMachinePlatform", "Virtual Machine Platform", 1, 120, True, "پایه WSL2."),
    ("Microsoft-Windows-Subsystem-Linux", "Windows Subsystem for Linux (WSL)", 0, 240, True, "اگر لینوکس لازم نداری حذف کن."),
    ("Containers", "Containers", 0, 80, True, ""),
    ("Containers-DisposableClientVM", "Windows Sandbox", 0, 300, True, ""),
    ("TelnetClient", "Telnet Client", 0, 6, True, ""),
    ("SimpleTCP", "Simple TCP/IP Services", 0, 8, True, ""),
    ("SNMP", "SNMP", 0, 14, True, ""),
    ("WorkFolders-Client", "Work Folders Client", 0, 12, True, ""),
    ("NFS-Client", "NFS Client (Client for NFS)", 0, 30, True, ""),
    ("IIS-WebServerRole", "IIS (وب‌سرور)", 0, 210, True, ""),
    ("IIS-FTPServer", "IIS FTP Server", 0, 30, True, ""),
    ("MSMQ-Container", "Message Queuing (MSMQ)", 0, 40, True, ""),
    ("MSRDC-Infrastructure", "Remote Differential Compression", 0, 14, True, ""),
    ("WirelessNetworking", "Wireless Networking (Wi-Fi)", 3, 60, False, "بدون آن Wi-Fi کار نمی‌کند — نگه‌دار."),
    ("Hello-Face", "Windows Hello Face", 1, 24, True, "تشخیص چهره؛ ما Hello را کلاً کنار می‌گذاریم."),
    ("Windows-Defender-ApplicationGuard", "Defender Application Guard", 0, 120, True, ""),
    ("Microsoft.Windows.Sense.Client", "Defender for Endpoint", 0, 60, True, ""),
    ("WMIC", "WMIC (ابزار مدیریت WMI)", 1, 10, False, "خیلی از «گیمینگ‌توییک»ها و اسکریپت‌ها از wmic استفاده می‌کنند."),
    ("DirectPlay", "DirectPlay (بازی‌های قدیمی)", 1, 14, False, "بازی‌های قدیمی DX8/DX9 برای شبکه/صدا لازم دارند — برای گیمر نگه‌دار."),
    ("LegacyComponents", "Legacy Components (DirectX قدیمی)", 1, 16, False, "همراه DirectPlay؛ برای بازی‌های قدیمی نگه‌دار."),
    ("Language.OCR~~~en-US", "OCR (تشخیص متن تصویر)", 0, 16, True, "بعضی ابزارهای اسکرین‌شات/ترجمه از آن استفاده می‌کنند."),
    ("Language.TextToSpeech~~~en-US", "Text to Speech", 0, 22, True, "بعضی برنامه‌های خواندن متن."),
    ("Client-DeviceLockdown", "Device Lockdown (Shell Launcher)", 0, 12, True, ""),
    ("AppServerClient", "App Server Client", 0, 10, True, ""),
    ("Windows-Identity-Foundation", "Windows Identity Foundation", 0, 16, True, ""),
    ("MSIX-PackagingTool", "MSIX Packaging Tool", 0, 14, True, ""),
]

# ---- customization groups ----
# item: (id, fa, type, default, level, note, options?)
CUSTOM = [
    ("identity", "🖥 هویت و نصب", [
        ("compName", "نام کامپیوتر", "text", "PICXY-PC", 0, "در unattend اعمال می‌شود."),
        ("userName", "نام کاربر", "text", "PICXY", 0, ""),
        ("password", "رمز عبور", "text", "PICXY", 1, "خالی = بدون رمز (لاگین خودکار)."),
        ("autoLogon", "ورود خودکار بعد از نصب", "bool", True, 0, ""),
        ("tz", "منطقه زمانی", "select", "Iran Standard Time", 0, "", ["Iran Standard Time", "Amsterdam Standard Time", "UTC", "Turkey Standard Time", "Arabian Standard Time"]),
        ("locale", "زبان و لایوت کیبورد", "select", "en-US / US", 0, "", ["en-US / US", "en-US / US + fa-IR", "en-GB / UK", "fa-IR / Persian"]),
        ("region", "منطقه (Region)", "select", "Iran", 0, "", ["Iran", "Netherlands", "United States", "Turkey", "UAE"]),
        ("wipeDisk", "پاک‌کردن کامل دیسک صفر در نصب", "bool", True, 2, "بازگشت‌ناپذیر — دیسک ۰ کامل فرمت می‌شود."),
        ("skipOOBE", "رد کردن OOBE و سوالات مایکروسافت", "bool", True, 0, ""),
        ("firstRunScript", "اجرای firstrun.ps1 در اولین لاگین", "bool", True, 0, "بعد از نصب یک‌بار اجرا می‌شود."),
        ("driveLabel", "لیبل درایو ویندوز", "text", "OS", 0, "قطعی: label %SystemDrive% OS — در فاز پاک‌سازی بعد از نصب اعمال می‌شود."),
    ]),
    ("look", "🎨 ظاهر و تجربه کاربری", [
        ("darkMode", "تم تاریک پیش‌فرض", "bool", True, 0, ""),
        ("accentColor", "رنگ تاکید", "select", "آبی", 0, "", ["آبی", "فیروزه‌ای", "سبز", "بنفش", "قرمز", "نارنجی", "خاکستری"]),
        ("wallpaperStyle", "حالت والپیپر", "select", "Fill", 0, "", ["Fill", "Fit", "Stretch", "Center", "Tile"]),
        ("taskbarLeft", "نوار وظیفه چپ‌چین (کلاسیک)", "bool", True, 0, ""),
        ("hideSearchBox", "حذف جعبه جستجو از نوار وظیفه", "bool", True, 0, "جستجو با Win+S باقی می‌ماند."),
        ("hideTaskView", "حذف دکمه Task View", "bool", False, 0, ""),
        ("hideWidgetsButton", "حذف دکمه ویجت‌ها", "bool", True, 0, ""),
        ("showFileExt", "نمایش پسوند فایل‌ها", "bool", True, 0, ""),
        ("showHiddenFiles", "نمایش فایل‌های مخفی", "bool", False, 1, ""),
        ("classicContextMenu", "منوی راست‌کلیک کلاسیک ویندوز ۱۰", "bool", True, 0, "خیلی‌ها ترجیح می‌دهند؛ یک‌بار ری‌استارت Explorer."),
        ("disableAnimations", "خاموش‌کردن انیمیشن‌ها", "bool", True, 0, "کمی سریع‌تر و سبک‌تر."),
        ("disableTransparency", "خاموش‌کردن شفافیت (Transparency)", "bool", True, 0, ""),
        ("smallTaskbarIcons", "آیکون‌های کوچک نوار وظیفه", "bool", False, 0, ""),
        ("startRecommendationsOff", "حذف پیشنهادها از منوی استارت", "bool", True, 0, ""),
        ("showSecondsClock", "نمایش ثانیه در ساعت", "bool", True, 0, ""),
        ("disableNotificationCenter", "خاموش‌کردن مرکز اعلان‌ها", "bool", True, 1, "اعلان برنامه‌ها هم خاموش می‌شود."),
        ("classicBootMenu", "منوی بوت کلاسیک (بدون لوگوی ویندوز)", "bool", False, 0, ""),
    ]),
    ("gaming", "🎮 گیمینگ", [
        ("gameDvrOff", "خاموش‌کردن Game DVR / ضبط پس‌زمینه", "bool", True, 0, "به‌طور محسوس فریم می‌گیرد."),
        ("gameBarOff", "خاموش‌کردن Xbox Game Bar و اورلی", "bool", True, 0, "پاپ‌آپ Win+G هم می‌رود."),
        ("hags", "Hardware-Accelerated GPU Scheduling", "bool", True, 1, "کاهش تأخیر؛ روی درایورهای جدید خوب کار می‌کند."),
        ("fsoOff", "خاموش‌کردن Fullscreen Optimizations", "bool", True, 1, "بعضی بازی‌ها با آن جیت‌تر می‌شوند."),
        ("mouseAccelOff", "خاموش‌کردن شتاب موس (Raw Input)", "bool", True, 0, ""),
        ("ultimatePlan", "پلن قدرت Ultimate Performance", "bool", True, 1, "مصرف برق بیشتر."),
        ("disableNagle", "خاموش‌کردن الگوریتم Nagle (پینگ TCP)", "bool", True, 1, "برای بازی‌های آنلاین مفید؛ در شبکه‌های بد می‌تواند مضر باشد."),
        ("disableCoreParking", "خاموش‌کردن Core Parking", "bool", True, 0, ""),
        ("disablePowerThrottling", "خاموش‌کردن Power Throttling", "bool", True, 0, ""),
        ("mmcssPriority", "اولویت MMCSS برای بازی‌ها", "bool", True, 0, ""),
        ("msiModeForGpu", "فعال‌کردن MSI Mode برای کارت گرافیک", "bool", False, 2, "روی بعضی مادربردها کرش می‌دهد."),
        ("disableFullscreenOptExe", "اعمال NoFullscreenOptimize روی همه exeها", "bool", False, 1, ""),
    ]),
    ("system", "⚡ بهینه‌سازی سیستم", [
        ("pagefile", "فایل پیجینگ", "select", "System managed", 0, "", ["System managed", "۸ گیگ ثابت", "۱۶ گیگ ثابت", "بدون پیج‌فایل"]),
        ("disableLastAccess", "خاموش‌کردن Last Access Timestamp", "bool", True, 0, ""),
        ("trimOn", "TRIM برای SSD فعال بماند", "bool", True, 0, "برای عمر SSD لازم است."),
        ("disableVBS", "خاموش‌کردن VBS / HVCI / Memory Integrity", "bool", True, 2, "چند درصد فریم در بعضی بازی‌ها؛ امنیت کمتر (Defender را هم برمی‌داریم)."),
        ("disableMitigations", "خاموش‌کردن Spectre/Meltdown Mitigations", "bool", False, 3, "سرعت بیشتر، امنیت خیلی کمتر — پیشنهاد نمی‌کنم."),
        ("disableMemoryCompression", "خاموش‌کردن Memory Compression", "bool", False, 2, "در سیستم‌های ۸GB ریسکی."),
        ("disableSearchIndex", "خاموش‌کردن ایندکس جستجوی فایل", "bool", True, 1, "جستجو کندتر می‌شود، I/O کمتر."),
        ("disableSuperfetch", "خاموش‌کردن SysMain (Superfetch)", "bool", True, 1, "روی SSD معمولاً بهتر است."),
        ("longPaths", "فعال‌کردن مسیرهای طولانی (۲۶۰+ کاراکتر)", "bool", True, 0, ""),
        ("disableUpdateAll", "قفل کامل Windows Update (مثل بیلد فعلی)", "bool", True, 0, "هدف پروژه ✅"),
        ("disableReservedStorage", "آزادسازی Reserved Storage (~۷GB)", "bool", True, 0, ""),
        ("compactOS", "CompactOS با XPRESS4K (خودکار: فقط روی SSD)", "bool", True, 0, "compact /compactos:always — ۱.۵ تا ۳GB صرفه‌جویی دیسک، بدون آسیب: فایل‌ها برای ویندوز/آپدیت کاملاً خوانا می‌مانند. فقط پوشه Windows. روی SSD تقریباً بی‌هزینه؛ روی HDD خودکار رد می‌شود. ۱۰ تا ۴۰ دقیقه در بوت اول."),
        ("disableWER", "خاموش‌کردن Windows Error Reporting", "bool", True, 0, ""),
        ("disableDiagTrack", "خاموش‌کردن DiagTrack (تلمتری)", "bool", True, 0, ""),
    ]),
    ("post", "📦 بعد از نصب (FirstRun)", [
        ("install7zip", "نصب 7-Zip", "bool", True, 0, "برای باز کردن پارت‌های ISO هم لازم است."),
        ("installVCRedist", "نصب VC++ 2015-2022", "bool", True, 0, ""),
        ("installWingetApps", "نصب اپ‌های انتخابی با winget", "bool", False, 0, "لیست در فایل config قابل تعریف است."),
        ("gpuDriverPrompt", "یادآوری نصب درایور GPU در اولین بوت", "bool", True, 0, ""),
        ("setHighPerfPlan", "تنظیم پلن قدرت High/Ultimate", "bool", True, 0, ""),
        ("enableRDPClient", "نگه‌داشتن کلاینت RDP (mstsc) برای ریموت", "bool", True, 0, ""),
        ("firstRunLog", "ذخیره لاگ firstrun در C:\\PICXY\\log", "bool", True, 0, ""),
    ]),
    ("reg", "📜 رجیستری‌های سفارشی", [
        ("gamebar", "۱️⃣ Xbox Game Bar — خاموش‌کردن شورتکات دسته + fallback systray", "bool", True, 0,
         "UseNexusForGameBarEnabled=0 (دکمه Xbox روی دسته دیگر Game Bar را باز نمی‌کند) + هندلر ms-gamebar و ms-gamebarservices به systray.exe تا خطای «app not found» نیاید. HKCU → در فاز firstrun برای ADMIN اعمال می‌شود."),
        ("oem", "۲️⃣ OEM Information — PICXY Team / PICXY-OS 11", "bool", True, 0,
         "در winver و System Properties برند خودمان دیده می‌شود: Manufacturer=PICXY Team، Model=PICXY-OS 11، Support 24/7."),
        ("console", "۳️⃣ ظاهر کنسول — Consolas + رنگ‌بندی تیره", "bool", True, 0,
         "فونت Consolas، FontWeight 700، اندازه ۲۰×۲۰، متن نقره‌ای روی پس‌زمینه 0x111111، ColorTable سفارشی."),
        ("lockdown", "۵️⃣ BitLocker + Windows Hello — خاموشی ریشه‌ای", "bool", True, 0,
         "FVE: UseAdvancedStartup=0 / UseTPM=0 / PreventDeviceEncryption=1 · PassportForWork=0 (PIN و Hello) · Biometrics=0. همراه با حذف کامپوننت‌ها و سرویس‌های BDESVC/WbioSrvc/NgcSvc/NgcCtnrSvc."),
        ("mono", "۶️⃣ Accent مونوکروم + پالت Explorer (سفید/مشکی — بدون آبی)", "bool", True, 0,
         "AccentPalette هشت‌سایه خاکستری در DWM و Explorer\\Accent · AccentColor/ColorizationColor · Control Panel Colors: Window 27 27 27، Hilight سفید، متن 242. آبی از کل شل حذف می‌شود."),
        ("txt", "۴️⃣ برگرداندن New → Text Document", "bool", True, 0,
         "اگر منوی راست‌کلیک › New › Text Document حذف شده باشد با ShellNew\\NullFile و txtfilelegacy برمی‌گردد."),
    ]),
    ("palette", "🎨 پالت PICXY (قفل — همان چیزی که خواستی)", [
        ("bgMain",     "پس‌زمینه اصلی",      "color", "#101010", 0, "Window · ItemsView · لیست فایل · Dialogs"),
        ("bgAlt",      "پس‌زمینه ثانویه",    "color", "#151515", 0, "NavigationPane · DetailsPane · منوها"),
        ("card",       "کارت‌ها و پنل‌ها",    "color", "#1B1B1B", 0, "CommandModule · Toolbar · کارت‌های Settings"),
        ("surface",    "سطح داخلی",          "color", "#202020", 0, "Rebar · Header · Status bar · ورودی‌ها"),
        ("whiteMain",  "سفید اصلی",          "color", "#F4F4F0", 0, "TEXTCOLOR اصلی · WindowText · آیکون‌های Explorer"),
        ("white2",     "سفید ثانویه",        "color", "#EDEDE8", 0, "متن دوم · زیرنویس‌ها · آیکون غیرفعال"),
        ("whiteSoft",  "سفید ملایم",         "color", "#E3E3DC", 0, "GrayText · HotTracking · border hover"),
    ]),
    ("icons", "🖼 رنگ آیکون‌ها (گلیف‌ها)", [
        ("tint", "رنگ اصلی آیکون", "color", "#F4F4F0", 0,
         "TEXTCOLOR کلاس‌های Explorer::CommandModule / Toolbar / Rebar / Menu / ItemsView — گلیف‌های نوار فرمان، منوها و لیست فایل."),
        ("hover", "رنگ آیکون در hover", "color", "#EDEDE8", 0, "TEXTCOLOR (HOT) — همان آیکون وقتی موس روی دکمه است."),
        ("pressed", "رنگ آیکون در کلیک/انتخاب", "color", "#E3E3DC", 0, "TEXTCOLOR (PRESSED/SELECTED)."),
        ("disabled", "رنگ آیکون غیرفعال", "color", "#9A9A95", 0, "TEXTCOLOR (DISABLED) — جای خاکستری پیش‌فرض ویندوز."),
        ("mono", "حذف هر تینت آبی از آیکون‌ها", "bool", True, 1,
         "AccentPalette خاکستری + TEXTCOLOR تک‌رنگ → آیکون‌های Settings/سیستم هم خاکستری می‌شوند، نه آبی."),
        ("scope", "دامنه اعمال", "select", "همه (نوار فرمان + منوها + تم)", 0,
         "همه = بیشترین یکدستی. فقط تم = گلیف‌های داخل msstyles، بدون دست‌زدن به رجیستری accent.",
         ["همه (نوار فرمان + منوها + تم)", "فقط نوار فرمان Explorer", "فقط تم (msstyles)"]),
        ("keepSemantic", "نگه‌داشتن رنگ آیکون‌های وضعیت (خطا/هشدار/تأیید)", "bool", True, 0,
         "آیکون‌های سبز/زرد/قرمزِ هشدار دست نمی‌خورند تا خطا را از دست ندهی."),
    ]),
    ("theme", "🎨 تم مونوکروم + پالت Explorer", [
        ("monoAccent", "حذف کامل آبی: همه accent های uxtheme سفید/مشکی", "bool", True, 1,
         "AccentPalette هشت‌سایه خاکستری + AccentColor / ColorizationColor / SystemAccentColor* + کلاس‌های Button/Link/Progress/TaskDialog در aero.msstyles."),
        ("accentTone", "تن اکسنت", "select", "سفید در دارک / مشکی در لایت", 0,
         "سفید = تم دارک، مشکی = تم لایت. هیچ آبی در هیچ حالتی نمی‌ماند.",
         ["سفید در دارک / مشکی در لایت", "سفید خالص (#FFFFFF)", "مشکی خالص (#000000)", "خاکستری ۵۰٪ (#808080)"]),
        ("explorerPalette", "پالت Explorer (نوار ناوبری، لیست فایل، Command bar)", "select", "PICXY · #101010 (اصلی)", 0,
         "روی کلاس‌های Explorer::NavigationPane / ItemsView / CommandModule / DetailsPane / Rebar / Listview اعمال می‌شود.",
         ["PICXY · #101010 (اصلی)", "PICXY · #151515 (ثانویه)", "PICXY · #1B1B1B (کارت)", "PICXY · #202020 (سطح)"]),
        ("explorerText", "رنگ متن Explorer", "color", "#F4F4F0", 0,
         "به TEXTCOLOR تم و WindowText/ButtonText ویندوز هم می‌رود."),
        ("explorerSelect", "رنگ انتخاب (Hilight) در Explorer", "color", "#F4F4F0", 0,
         "با متن مشکی = انتخاب سفید/مشکی خالص به‌جای آبی ویندوز."),
        ("method", "روش اعمال", "select", "رجیستری + msstyles + SecureUxTheme (IFEO)", 1,
         "رجیستری = AccentPalette/Colors · msstyles = رنگ‌های داخل تم · SecureUxTheme = اجازه لود تم مودشده (آفلاین pre-baked).",
         ["رجیستری فقط", "رجیستری + msstyles", "رجیستری + msstyles + SecureUxTheme (IFEO)"]),
        ("rollback", "نگه‌داشتن aero.msstyles.stock برای بازگشت فوری", "bool", True, 0,
         "اگر تم مشکل ساخت با یک rename برمی‌گردد؛ VSCache هم پاک می‌شود."),
    ]),
]

BUILD_PROFILES = [
    ("max_slim", "🥷 حداکثر سبکی", "همه 🟢 و 🟡 فعال، اهرم‌های حجم کامل، ریسک‌ها خاموش — هدف ISO ~۲.۱GB",
     {"comps": "safe+caution", "feats": "all", "tweaks": "all", "svc": "nonxbox", "prof": "slim"}),
    ("balanced", "⚖️ توصیه‌شده (متعادل)", "پیش‌فرض من: سبک و سالم — گیمینگ، VPN، USB و درایور سالم می‌مانند",
     {"comps": "safe+caution", "feats": "safe", "tweaks": "all", "svc": "nonxbox", "prof": "balanced"}),
    ("compat", "🛡 حداکثر سازگاری", "فقط موارد کاملاً بی‌خطر — ISO بزرگ‌تر (~۳.۲GB)، همه‌چیز کار می‌کند",
     {"comps": "safe", "feats": "keep", "tweaks": "safe", "svc": "none", "prof": "compat"}),
]


# ---- fonts / language packs ----
# (id, fa, lvl, mb, keep, locked, note)
FONTS = [
    ("latin", "فونت‌های پایه لاتین (Segoe UI، Arial، Tahoma، Calibri، Verdana…)", 0, 0, True,
     "ستون فقرات رابط ویندوز — حذف‌شدنی نیست."),
    ("emoji", "Segoe UI Emoji (اموجی)", 0, 0, True, "برای اموجی در مرورگر/چت/بازی لازم است."),
    ("symbol", "سیمبل‌ها (Segoe UI Symbol، Segoe MDL2، Marlett، Wingdings…)", 0, 0, True,
     "آیکون‌های خود ویندوز از این‌ها ساخته می‌شوند."),
    ("ja", "فونت‌های ژاپنی (ja-JP)", 0, 58, True, "طبق دستور تو نگه داشته می‌شود."),
    ("ko", "فونت‌های کره‌ای (ko-KR)", 0, 34, True, "طبق دستور تو نگه داشته می‌شود."),
]
REMOVED_FONTS = [
    ("arabic", "عربی/فارسی تزئینی (Arabic Typesetting، Aldhabi، Sakkal Majalla، Simplified Arabic…)", 26),
    ("hans", "چینی ساده (Hans)", 118),
    ("hant", "چینی سنتی (Hant)", 96),
    ("hebrew", "عبری", 12),
    ("indic", "هندی/بنگالی/تامیل/تلوگو/گجراتی/کانادا/مالایالام/اوریا/سینهالا/تایلندی/لائو/خمیر/میانمار", 62),
    ("other", "گرجی/ارمنی/سریانی/اتیوپیک/چروکی/دانه (Thaana)", 18),
]
IDENTITY_LOCKED = {"compName": "PICXY-OS", "userName": "ADMIN", "password": "", "driveLabel": "OS"}
LOCKED_WINF_REMOVE = ["Internet-Explorer-Optional-amd64", "WindowsMediaPlayer",
                      "Language.Handwriting~~~en-US", "Language.Speech~~~en-US"]
LOCKED_SERVICES = ["XblAuthManager", "XblGameSave", "XboxNetApiSvc", "XboxGipSvc",
                   "BDESVC", "WbioSrvc", "NgcSvc", "NgcCtnrSvc", "WalletService"]
LOCKED_TASKS = ["Tree\\Microsoft\\XblGameSave"]

LOCKED_KEEP = [
    "Microsoft Store", "Calculator (ماشین‌حساب)", "Camera (دوربین)",
    ".NET Framework 3.5 (NetFx3)", ".NET Framework 4.8 (NetFx4 — کامل)",
    "Game Mode (حالت بازی) — روشن می‌ماند",
    "Segoe UI Emoji", "Symbol fonts", "فونت ژاپنی", "فونت کره‌ای",
]
LOCKED_REMOVE = [
    "Windows Update (کامل، از ریشه)",
    "Windows Defender (کامل، از ریشه)",
    "Microsoft Edge (کامل)",
    "Xbox — همه‌چیز: اپ‌ها، Xbox Game UI، ۴ سرویس (Auth / GameSave / NetApi / Gip)، سیو ابری، تسک XblGameSave (Game Mode جدا حفظ می‌شود)",
    "Accessibility — همه اجزا: Narrator، Magnifier، On-Screen Keyboard، Live Captions، Voice Access، Eye Control، Ease of Access Themes، Mouse Pointers، Accessibility tools، Narrator Quickstart (۱۰ کامپوننت)",
    "Hibernate — hiberfil.sys + Fast Startup + winresume (از ریشه)",
    "System Restore — بازگردانی سیستم و Restore Point (از ریشه)",
    "Windows Media Player (فیچر ویندوز)",
    "Internet Explorer 11 (فیچر ویندوز)",
    "Handwriting — هند‌رایتینگ (فیچر ویندوز)",
    "Speech — ویس به متن (فیچر ویندوز)",
    "دیبلوت: OneDrive، Teams/Chat، Copilot، Widgets، Weather/News/MSN، People، Feedback Hub، Maps، بازی‌های داخلی، Print 3D / 3D Viewer، تبلیغات و پیشنهادها، جستجوی وب در استارت (۱۳ مورد)",
    "فونت‌ها: عربی/فارسی تزئینی، چینی ساده و سنتی، عبری، هندی/تایلندی/خمیر/میانمار، گرجی/ارمنی/سریانی — ۶ بسته (~۳۳۲MB)",
]
LOCKED_INSTALL = [
    "DirectX کامل (9/10/11 + June 2010 + runtime)",
    "Visual C++ کامل (2005→2022 x86/x64، همه نسخه‌ها)",
]
LOCKED_UNATTEND = [
    "نام کامپیوتر: PICXY-OS",
    "نام کاربر: ADMIN",
    "رمز: بدون رمز (ورود خودکار)",
    "لیبل درایو ویندوز: OS",
]
LOCKED_COMPS_REMOVE = [
    "windowsupdate", "microsoft.microsoftedge", "microsoft.xboxgamecallableui",
    "accessibility", "accessibility_cursors", "accessibility_magnifier", "accessibility_narrator",
    "easeofaccessthemes", "osk_acc", "livecaptions", "voiceaccess",
    "microsoft.ecapp", "microsoft.windows.narratorquickstart",
    "winresume", "systemrestore",
    "biometric", "facerecognition", "microsoft.bioenrollment", "wallet",
]


REG_FILES = [
    {"id": "gamebar", "fa": "GameBar-Controller-Off.reg", "reg": r"""Windows Registry Editor Version 5.00

; Disable the controller button shortcut for Xbox Game Bar
[HKEY_CURRENT_USER\Software\Microsoft\GameBar]
"UseNexusForGameBarEnabled"=dword:00000000

; Add a per-user fallback handler so missing Game Bar links do not show an app error
[HKEY_CURRENT_USER\Software\Classes\ms-gamebar]
@="URL:ms-gamebar"
"URL Protocol"=""
"NoOpenWith"=""

[HKEY_CURRENT_USER\Software\Classes\ms-gamebar\shell\open\command]
@="%SystemRoot%\\System32\\systray.exe"

[HKEY_CURRENT_USER\Software\Classes\ms-gamebarservices]
@="URL:ms-gamebarservices"
"URL Protocol"=""
"NoOpenWith"=""

[HKEY_CURRENT_USER\Software\Classes\ms-gamebarservices\shell\open\command]
@="%SystemRoot%\\System32\\systray.exe"
"""},
    {"id": "oem", "fa": "OEM-Information.reg", "reg": r"""Windows Registry Editor Version 5.00

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation]
"Manufacturer"="PICXY Team"
"Model"="PICXY-OS 11"
"SupportHours"="24/7"
"SupportURL"="https://picxystudio.com/support"
"""},
    {"id": "console", "fa": "Console-Look.reg", "reg": r"""Windows Registry Editor Version 5.00

[HKEY_CURRENT_USER\Console]
"FaceName"="Consolas"
"FontFamily"=dword:00000036
"FontWeight"=dword:000002bc
"FontSize"=dword:00140000
"ScreenColors"=dword:0000000f
"WindowSize"=dword:001900fa
"WindowPosition"=dword:00050000
"ColorTable00"=dword:00111111
"ColorTable07"=dword:00c0c0c0
"""},
    {"id": "lockdown", "fa": "No-BitLocker-No-Hello.reg", "reg": r"""Windows Registry Editor Version 5.00

; BitLocker / Device Encryption off from the root
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE]
"UseAdvancedStartup"=dword:00000000
"EnableBDEWithNoTPM"=dword:00000000
"UseTPM"=dword:00000000
"UseTPMPIN"=dword:00000000
"UseTPMKey"=dword:00000000

[HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\BitLocker]
"PreventDeviceEncryption"=dword:00000001

; Windows Hello / PIN / biometrics off
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\PassportForWork]
"Enabled"=dword:00000000
"DisablePostLogonProvisioning"=dword:00000001

[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Biometrics]
"Enabled"=dword:00000000

[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System]
"AllowDomainPINLogon"=dword:00000000
"""},
    {"id": "mono", "fa": "Mono-Accent-Explorer.reg", "reg": r"""Windows Registry Editor Version 5.00

; PICXY mono accent - no blue anywhere in the shell
; palette: #101010 #151515 #1B1B1B #202020 / #F4F4F0 #EDEDE8 #E3E3DC
[HKEY_CURRENT_USER\SOFTWARE\Microsoft\Windows\DWM]
"AccentColor"=dword:ff727270
"AccentColorInactive"=dword:ff505151
"ColorizationColor"=dword:c4727270
"ColorizationAfterglow"=dword:c4727270
"ColorizationColorBalance"=dword:00000059
"ColorizationAfterglowBalance"=dword:0000000a
"ColorizationBlurBalance"=dword:00000001
"ColorizationGlassAttribute"=dword:00000001
"EnableWindowColorization"=dword:00000001
"ColorPrevalence"=dword:00000001
"AccentPalette"=hex:f4,f4,f0,00,d3,d3,d0,00,b3,b3,b0,00,92,92,90,00,\
  72,72,70,00,51,51,50,00,1f,1f,1e,00,10,10,10,00

[HKEY_CURRENT_USER\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Accent]
"AccentPalette"=hex:f4,f4,f0,00,d3,d3,d0,00,b3,b3,b0,00,92,92,90,00,\
  72,72,70,00,51,51,50,00,1f,1f,1e,00,10,10,10,00
"StartColorMenu"=dword:ff101010
"AccentColorMenu"=dword:ff202020

[HKEY_CURRENT_USER\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize]
"AppsUseLightTheme"=dword:00000000
"SystemUsesLightTheme"=dword:00000000
"ColorPrevalence"=dword:00000001
"EnableTransparency"=dword:00000000

; Explorer + classic shell palette
[HKEY_CURRENT_USER\Control Panel\Colors]
"Window"="16 16 16"
"WindowText"="244 244 240"
"Menu"="16 16 16"
"MenuText"="244 244 240"
"MenuHilight"="244 244 240"
"MenuBar"="21 21 21"
"ButtonFace"="27 27 27"
"ButtonText"="244 244 240"
"ButtonHilight"="32 32 32"
"ButtonShadow"="16 16 16"
"ButtonDkShadow"="16 16 16"
"3DLight"="32 32 32"
"Hilight"="244 244 240"
"HilightText"="16 16 16"
"HotTrackingColor"="227 227 220"
"GrayText"="227 227 220"
"Scrollbar"="32 32 32"
"InfoWindow"="21 21 21"
"InfoText"="244 244 240"
"ActiveTitle"="16 16 16"
"InactiveTitle"="16 16 16"
"GradientActiveTitle"="16 16 16"
"GradientInactiveTitle"="16 16 16"
"TitleText"="244 244 240"
"InactiveTitleText"="227 227 220"
"ActiveBorder"="32 32 32"
"InactiveBorder"="27 27 27"
"AppWorkspace"="16 16 16"
"""},
    {"id": "txt", "fa": "New-Text-Document.reg", "reg": r"""Windows Registry Editor Version 5.00

[HKEY_CLASSES_ROOT\.txt\ShellNew]
"NullFile"=""

[HKEY_CLASSES_ROOT\txtfilelegacy]
@="Text File"
"""},
]

CUSTOM_LOCKED = {"reg." + r["id"] for r in REG_FILES} | {"palette." + k for k in
    ("bgMain", "bgAlt", "card", "surface", "whiteMain", "white2", "whiteSoft")}

LOCKED_SEC = [
    "BitLocker کامل: کامپوننت‌های bitlocker / bitlockerdeviceencryption / securestartup",
    "سرویس BDESVC + رجیستری FVE (UseAdvancedStartup=0، PreventDeviceEncryption=1)",
    "Windows Hello کامل: biometric + facerecognition + bioenrollment + wallet",
    "سرویس‌های WbioSrvc / NgcSvc / NgcCtnrSvc + PassportForWork=0",
]

LOCKED_REG = [
    "۱️⃣ Game Bar Off: شورتکات دسته خاموش + ms-gamebar → systray.exe",
    "۲️⃣ OEM Info: PICXY Team / PICXY-OS 11",
    "۳️⃣ Console: Consolas، ۲۰×۲۰، تیره",
    "۴️⃣ New → Text Document برگشت",
    "۵️⃣ BitLocker + Hello Off: FVE/PassportForWork/Biometrics=0",
    "۶️⃣ Mono Accent: AccentPalette خاکستری + پالت Explorer گرافیت",
]
