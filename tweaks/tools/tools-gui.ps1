# PICXY-OS 11 :: tools panel (GUI)
# Dark monochrome WinForms panel. Launched by C:\PICXY\tools\tools.bat (desktop shortcut "tools").
# Everything here is reversible from the same window.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$ErrorActionPreference = 'SilentlyContinue'
$LogDir = 'C:\PICXY\tools'
$LogFile = Join-Path $LogDir 'tools.log'
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Force -Path $LogDir | Out-Null }

function WLog {
    param([string]$Msg)
    try { Add-Content -Path $LogFile -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $Msg) -Encoding UTF8 } catch { }
}

# ---------------------------------------------------------------- palette
$C_BG   = [System.Drawing.ColorTranslator]::FromHtml('#101010')
$C_CARD = [System.Drawing.ColorTranslator]::FromHtml('#151515')
$C_CARD2= [System.Drawing.ColorTranslator]::FromHtml('#1B1B1B')
$C_HOVER= [System.Drawing.ColorTranslator]::FromHtml('#202020')
$C_TX   = [System.Drawing.ColorTranslator]::FromHtml('#F4F4F0')
$C_SUB  = [System.Drawing.ColorTranslator]::FromHtml('#9A9A95')
$C_LINE = [System.Drawing.ColorTranslator]::FromHtml('#E3E3DC')

# ---------------------------------------------------------------- helpers
function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Set-Reg {
    param([string]$Path, [string]$Name, $Value, [string]$Type = 'DWord')
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

function Get-RegInt {
    param([string]$Path, [string]$Name, $Default = 0)
    $v = (Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue).$Name
    if ($null -eq $v) { return $Default }
    return [int]$v
}

function Get-FwOn {
    $p = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue)
    if ($p.Count -eq 0) { return $null }
    $on = @($p | Where-Object { $_.Enabled -eq $true })
    return ($on.Count -gt 0)
}

function Get-ActiveNic {
    $n = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -notlike '*Loopback*' } | Select-Object -First 1
    return $n
}

# ---------------------------------------------------------------- actions
$Items = @(
    @{
        Fa = 'فایروال ویندوز'; En = 'Windows Firewall'
        State = { $on = Get-FwOn; if ($null -eq $on) { '' } elseif ($on) { 'روشن' } else { 'خاموش' } }
        Btn   = { $on = Get-FwOn; if ($on) { 'خاموش کن' } else { 'روشن کن' } }
        Run   = {
            $on = Get-FwOn
            $target = -not $on
            Set-NetFirewallProfile -Profile Domain, Private, Public -Enabled $target
            WLog ('firewall -> ' + $target)
            "فایروال " + $(if ($target) { 'روشن' } else { 'خاموش' }) + ' شد'
        }
    }
    @{
        Fa = 'تاریخچه کلیپ‌بورد'; En = 'Clipboard history (Win+V)'
        State = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' 0) -eq 1) { 'روشن' } else { 'خاموش' } }
        Btn   = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' 0) -eq 1) { 'خاموش کن' } else { 'روشن کن' } }
        Run   = {
            $cur = Get-RegInt 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' 0
            $new = if ($cur -eq 1) { 0 } else { 1 }
            Set-Reg 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' $new
            WLog ('clipboard history -> ' + $new)
            'تاریخچه کلیپ‌بورد ' + $(if ($new -eq 1) { 'روشن' } else { 'خاموش' }) + ' شد'
        }
    }
    @{
        Fa = 'حالت تیره'; En = 'Dark mode'
        State = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' 1) -eq 0) { 'روشن' } else { 'خاموش' } }
        Btn   = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' 1) -eq 0) { 'روشن کن' } else { 'تیره کن' } }
        Run   = {
            $light = Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' 1
            $v = if ($light -eq 1) { 0 } else { 1 }
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' $v
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'SystemUsesLightTheme' $v
            WLog ('light mode -> ' + $v)
            'حالت ' + $(if ($v -eq 0) { 'تیره' } else { 'روشن' }) + ' شد (اعمال کامل بعد از ری‌استارت اکسیلورر)'
        }
    }
    @{
        Fa = 'افکت شفافیت'; En = 'Transparency effects'
        State = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 1) -eq 1) { 'روشن' } else { 'خاموش' } }
        Btn   = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 1) -eq 1) { 'خاموش کن' } else { 'روشن کن' } }
        Run   = {
            $cur = Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 1
            $v = if ($cur -eq 1) { 0 } else { 1 }
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' $v
            WLog ('transparency -> ' + $v)
            'شفافیت ' + $(if ($v -eq 1) { 'روشن' } else { 'خاموش' }) + ' شد'
        }
    }
    @{
        Fa = 'انیمیشن پنجره‌ها'; En = 'Window animations'
        State = { if ((Get-RegInt 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' 1) -eq 1) { 'روشن' } else { 'خاموش' } }
        Btn   = { if ((Get-RegInt 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' 1) -eq 1) { 'خاموش کن' } else { 'روشن کن' } }
        Run   = {
            $cur = Get-RegInt 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' 1
            $v = if ($cur -eq 1) { 0 } else { 1 }
            Set-Reg 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' $v 'String'
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAnimations' $v
            WLog ('animations -> ' + $v)
            'انیمیشن ' + $(if ($v -eq 1) { 'روشن' } else { 'خاموش' }) + ' شد'
        }
    }
    @{
        Fa = 'شتاب ماوس'; En = 'Mouse acceleration (raw aim)'
        State = { if ((Get-ItemProperty 'HKCU:\Control Panel\Mouse' -Name MouseSpeed -ErrorAction SilentlyContinue).MouseSpeed -eq '0') { 'خاموش (خام)' } else { 'روشن' } }
        Btn   = { if ((Get-ItemProperty 'HKCU:\Control Panel\Mouse' -Name MouseSpeed -ErrorAction SilentlyContinue).MouseSpeed -eq '0') { 'روشن کن' } else { 'خاموش کن' } }
        Run   = {
            $raw = ((Get-ItemProperty 'HKCU:\Control Panel\Mouse' -Name MouseSpeed -ErrorAction SilentlyContinue).MouseSpeed -eq '0')
            if ($raw) { Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '1' 'String'; Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '6' 'String'; Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '10' 'String' }
            else { Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0' 'String'; Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '0' 'String'; Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '0' 'String' }
            & rundll32.exe user32.dll,UpdatePerUserSystemParameters | Out-Null
            WLog ('mouse accel raw -> ' + (-not $raw))
            'شتاب ماوس ' + $(if ($raw) { 'روشن' } else { 'خاموش' }) + ' شد'
        }
    }
    @{
        Fa = 'NumLock همیشه روشن'; En = 'NumLock always on'
        State = { if ((Get-ItemProperty 'HKCU:\Control Panel\Keyboard' -Name InitialKeyboardIndicators -ErrorAction SilentlyContinue).InitialKeyboardIndicators -eq '2') { 'روشن' } else { 'خاموش' } }
        Btn   = { 'روشن کن' }
        Run   = {
            Set-Reg 'HKCU:\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' 'String'
            try { [console]::NumberLock = $true } catch { }
            try {
                $def = Join-Path $env:WINDIR 'System32\config\DEFAULT'
                & reg.exe load 'HKLM\PICXY_DEFAULT_TMP' $def 2>$null | Out-Null
                & reg.exe add 'HKLM\PICXY_DEFAULT_TMP\Control Panel\Keyboard' /v InitialKeyboardIndicators /t REG_SZ /d 2 /f | Out-Null
                & reg.exe unload 'HKLM\PICXY_DEFAULT_TMP' | Out-Null
            } catch { }
            WLog 'numlock forced on'
            'NumLock همیشه روشن شد (از این پس در بوت و صفحه ورود هم روشن است)'
        }
    }
    @{
        Fa = 'گروه‌بندی اکسپلورر'; En = 'Explorer grouping (off)'
        State = { $b = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell'; if ((Get-RegInt $b 'GroupView' 0) -eq 0) { 'گروه‌بندی خاموش' } else { 'گروه‌بندی روشن' } }
        Btn   = { $b = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell'; if ((Get-RegInt $b 'GroupView' 0) -eq 0) { 'بررسی/اصلاح' } else { 'خاموش کن' } }
        Run   = {
            $b = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell'
            Set-Reg $b 'GroupView' 0
            Set-Reg $b 'GroupByDirection' 0
            Set-Reg $b 'GroupByKey' '' 'String'
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'GroupBy' '' 'String'
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 900
            if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
            WLog 'explorer grouping disabled'
            'گروه‌بندی پوشه‌ها خاموش شد · اکسپلورر ری‌استارت شد'
        }
    }
    @{
        Fa = 'پسوند فایل‌ها'; En = 'Show file extensions'
        State = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'HideFileExt' 1) -eq 0) { 'نمایش' } else { 'مخفی' } }
        Btn   = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'HideFileExt' 1) -eq 0) { 'مخفی کن' } else { 'نمایش بده' } }
        Run   = {
            $hide = Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'HideFileExt' 1
            $v = if ($hide -eq 1) { 0 } else { 1 }
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'HideFileExt' $v
            WLog ('hide file ext -> ' + $v)
            'پسوند فایل‌ها ' + $(if ($v -eq 0) { 'نمایش داده می‌شود' } else { 'مخفی شد' }) + ' (پس از ری‌استارت اکسیلورر)'
        }
    }
    @{
        Fa = 'فایل‌های مخفی'; En = 'Show hidden files'
        State = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Hidden' 2) -eq 1) { 'نمایش' } else { 'مخفی' } }
        Btn   = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Hidden' 2) -eq 1) { 'مخفی کن' } else { 'نمایش بده' } }
        Run   = {
            $cur = Get-RegInt 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Hidden' 2
            $v = if ($cur -eq 1) { 2 } else { 1 }
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Hidden' $v
            WLog ('hidden files -> ' + $v)
            'فایل‌های مخفی ' + $(if ($v -eq 1) { 'نمایش داده می‌شود' } else { 'مخفی شد' }) + ' (پس از ری‌استارت اکسیلورر)'
        }
    }
    @{
        Fa = 'DNS — کلادفلر'; En = 'DNS 1.1.1.1 (Cloudflare)'
        State = { $nic = Get-ActiveNic; if ($nic) { ($nic.InterfaceDescription) } else { 'آداپتور فعال نیست' } }
        Btn   = { 'تنظیم کن' }
        Run   = {
            $nic = Get-ActiveNic
            if (-not $nic) { return 'هیچ آداپتور فعالی پیدا نشد' }
            Set-DnsClientServerAddress -InterfaceIndex $nic.ifIndex -ServerAddresses @('1.1.1.1', '1.0.0.1')
            & ipconfig /flushdns | Out-Null
            WLog ('dns cloudflare on ' + $nic.Name)
            'DNS روی ' + $nic.Name + ' به کلادفلر تغییر کرد'
        }
    }
    @{
        Fa = 'DNS — شکن'; En = 'DNS 178.22.122.100 (Shecan)'
        State = { $nic = Get-ActiveNic; if ($nic) { ($nic.InterfaceDescription) } else { 'آداپتور فعال نیست' } }
        Btn   = { 'تنظیم کن' }
        Run   = {
            $nic = Get-ActiveNic
            if (-not $nic) { return 'هیچ آداپتور فعالی پیدا نشد' }
            Set-DnsClientServerAddress -InterfaceIndex $nic.ifIndex -ServerAddresses @('178.22.122.100', '185.51.200.2')
            & ipconfig /flushdns | Out-Null
            WLog ('dns shecan on ' + $nic.Name)
            'DNS روی ' + $nic.Name + ' به شکن تغییر کرد'
        }
    }
    @{
        Fa = 'DNS — خودکار'; En = 'DNS back to DHCP'
        State = { 'دریافت خودکار از روتر' }
        Btn   = { 'برگردان' }
        Run   = {
            $nic = Get-ActiveNic
            if (-not $nic) { return 'هیچ آداپتور فعالی پیدا نشد' }
            Set-DnsClientServerAddress -InterfaceIndex $nic.ifIndex -ResetServerAddresses
            & ipconfig /flushdns | Out-Null
            WLog ('dns reset -> dhcp on ' + $nic.Name)
            'DNS به حالت خودکار برگشت'
        }
    }
    @{
        Fa = 'پاک‌سازی فایل‌های موقت'; En = 'Clean temp files'
        State = { 'Temp + Windows Temp' }
        Btn   = { 'پاک کن' }
        Run   = {
            $freed = 0
            foreach ($p in @($env:TEMP, 'C:\Windows\Temp')) {
                if (Test-Path $p) {
                    $sz = (Get-ChildItem -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
                    if ($sz) { $freed += $sz }
                    Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
            WLog ('temp cleaned ' + [math]::Round($freed / 1MB) + ' MB')
            ('پاک شد: ' + [math]::Round($freed / 1MB) + ' مگابایت')
        }
    }
    @{
        Fa = 'فلاش DNS و کش شبکه'; En = 'Flush DNS + reset network cache'
        State = { 'ipconfig /flushdns' }
        Btn   = { 'اجرا' }
        Run   = {
            & ipconfig /flushdns | Out-Null
            & ipconfig /registerdns | Out-Null
            & netsh winsock reset | Out-Null
            WLog 'network cache flushed'
            'کش DNS فلاش شد و winsock ری‌ست شد (بعد از ری‌استارت اعمال می‌شود)'
        }
    }
    @{
        Fa = 'ری‌استارت اکسپلورر'; En = 'Restart Explorer'
        State = { 'پوسته ویندوز' }
        Btn   = { 'ری‌استارت' }
        Run   = {
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 800
            if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
            WLog 'explorer restarted'
            'اکسپلورر ری‌استارت شد'
        }
    }
    @{
        Fa = 'برگشت به تم استوک'; En = 'Rollback theme (stock aero.msstyles)'
        State = { if (Test-Path 'C:\PICXY\theme-rollback.cmd') { 'فایل rollback موجود است' } else { 'فایل rollback نیست' } }
        Btn   = { 'برگردان' }
        Run   = {
            $rb = 'C:\PICXY\theme-rollback.cmd'
            if (-not (Test-Path $rb)) { return 'فایل theme-rollback.cmd پیدا نشد' }
            $ans = [System.Windows.Forms.MessageBox]::Show('تم استوک ویندوز برگردد؟ (بعد از ری‌استارت اعمال می‌شود)', 'PICXY tools', 'YesNo', 'Question')
            if ($ans -ne 'Yes') { return 'لغو شد' }
            Start-Process -FilePath 'cmd.exe' -ArgumentList ('/c "' + $rb + '"') -Wait -WindowStyle Hidden
            WLog 'theme rollback executed'
            'تم استوک برگشت — یک‌بار ری‌استارت کن'
        }
    }
    @{
        Fa = 'پوشه PICXY'; En = 'Open C:\PICXY'
        State = { 'پیکربندی و فایل‌های بیلد' }
        Btn   = { 'باز کن' }
        Run   = { Start-Process 'explorer.exe' 'C:\PICXY'; 'پوشه باز شد' }
    }
)

# ---------------------------------------------------------------- admin check
if (-not (Test-Admin)) {
    $r = [System.Windows.Forms.MessageBox]::Show('این پنل به دسترسی Administrator نیاز دارد. بالا بردن دسترسی؟', 'PICXY tools', 'YesNo', 'Warning')
    if ($r -eq 'Yes') {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"')
    }
    exit
}

# ---------------------------------------------------------------- UI
$form = New-Object System.Windows.Forms.Form
$form.Text = 'PICXY tools'
$form.Size = New-Object System.Drawing.Size(780, 860)
$form.StartPosition = 'CenterScreen'
$form.BackColor = $C_BG
$form.ForeColor = $C_TX
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.RightToLeft = 'Yes'
$form.RightToLeftLayout = $true
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

$head = New-Object System.Windows.Forms.Label
$head.Text = 'PICXY tools'
$head.Font = New-Object System.Drawing.Font('Segoe UI', 18, [System.Drawing.FontStyle]::Bold)
$head.ForeColor = $C_TX
$head.Location = New-Object System.Drawing.Point(24, 18)
$head.Size = New-Object System.Drawing.Size(700, 34)
$form.Controls.Add($head)

$sub = New-Object System.Windows.Forms.Label
$sub.Text = 'پنل ابزار PICXY-OS 11 · همه‌چیز از همین‌جا برمی‌گردد'
$sub.ForeColor = $C_SUB
$sub.Location = New-Object System.Drawing.Point(24, 52)
$sub.Size = New-Object System.Drawing.Size(700, 22)
$form.Controls.Add($sub)

$status = New-Object System.Windows.Forms.Label
$status.Text = 'آماده'
$status.ForeColor = $C_LINE
$status.BackColor = $C_CARD2
$status.Location = New-Object System.Drawing.Point(24, 78)
$status.Size = New-Object System.Drawing.Size(716, 26)
$status.TextAlign = 'MiddleRight'
$status.Padding = New-Object System.Windows.Forms.Padding(8, 0, 8, 0)
$form.Controls.Add($status)

$panel = New-Object System.Windows.Forms.Panel
$panel.Location = New-Object System.Drawing.Point(18, 112)
$panel.Size = New-Object System.Drawing.Size(730, 690)
$panel.AutoScroll = $true
$panel.BackColor = $C_BG
$form.Controls.Add($panel)

$y = 4
foreach ($it in $Items) {
    $card = New-Object System.Windows.Forms.Panel
    $card.Location = New-Object System.Drawing.Point(6, $y)
    $card.Size = New-Object System.Drawing.Size(690, 62)
    $card.BackColor = $C_CARD
    $card.Tag = $it
    $panel.Controls.Add($card)

    $t = New-Object System.Windows.Forms.Label
    $t.Text = $it.Fa
    $t.ForeColor = $C_TX
    $t.Font = New-Object System.Drawing.Font('Segoe UI', 10.5, [System.Drawing.FontStyle]::Bold)
    $t.Location = New-Object System.Drawing.Point(190, 10)
    $t.Size = New-Object System.Drawing.Size(480, 24)
    $t.TextAlign = 'MiddleRight'
    $card.Controls.Add($t)

    $s = New-Object System.Windows.Forms.Label
    $s.Text = ($it.En + '  ·  ' + (& $it.State))
    $s.ForeColor = $C_SUB
    $s.Location = New-Object System.Drawing.Point(190, 33)
    $s.Size = New-Object System.Drawing.Size(480, 20)
    $s.TextAlign = 'MiddleRight'
    $card.Controls.Add($s)

    $b = New-Object System.Windows.Forms.Button
    $b.Text = (& $it.Btn)
    $b.Size = New-Object System.Drawing.Size(160, 36)
    $b.Location = New-Object System.Drawing.Point(16, 13)
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderColor = $C_LINE
    $b.FlatAppearance.BorderSize = 1
    $b.FlatAppearance.MouseOverBackColor = $C_HOVER
    $b.BackColor = $C_CARD2
    $b.ForeColor = $C_TX
    $b.Cursor = 'Hand'
    $b.Tag = @{ Item = $it; StateLabel = $s; Self = $b }
    $b.Add_Click({
        $bag = $this.Tag
        $this.Enabled = $false
        $status.Text = 'در حال اجرا…'
        try {
            $msg = & $bag.Item.Run
            $bag.StateLabel.Text = ($bag.Item.En + '  ·  ' + (& $bag.Item.State))
            $bag.Self.Text = (& $bag.Item.Btn)
            $status.Text = [string]$msg
        } catch {
            $status.Text = ('خطا: ' + $_.Exception.Message)
            WLog ('ERROR: ' + $_.Exception.Message)
        } finally {
            $this.Enabled = $true
            [System.Windows.Forms.Application]::DoEvents()
        }
    })
    $card.Controls.Add($b)

    $y += 70
}

$foot = New-Object System.Windows.Forms.Label
$foot.Text = 'PICXY-OS 11 · tools panel v1 · log: C:\PICXY\tools\tools.log'
$foot.ForeColor = $C_SUB
$foot.Location = New-Object System.Drawing.Point(24, 812)
$foot.Size = New-Object System.Drawing.Size(716, 20)
$foot.TextAlign = 'MiddleCenter'
$form.Controls.Add($foot)

WLog 'tools panel opened'
[void]$form.ShowDialog()
