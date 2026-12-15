# PICXY-OS 11 :: tools panel (GUI)
# Launched by C:\PICXY\tools\tools.bat (desktop shortcut "tools").
# English UI, Inter font (loaded from .\fonts), PICXY monochrome palette.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$ErrorActionPreference = 'SilentlyContinue'
$Here = $PSScriptRoot
$LogDir = 'C:\PICXY\tools'
$LogFile = Join-Path $LogDir 'tools.log'
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Force -Path $LogDir | Out-Null }

function WLog {
    param([string]$Msg)
    try { Add-Content -Path $LogFile -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $Msg) -Encoding UTF8 } catch { }
}

# ---------------------------------------------------------------- palette
$C_BG    = [System.Drawing.ColorTranslator]::FromHtml('#101010')
$C_CARD  = [System.Drawing.ColorTranslator]::FromHtml('#151515')
$C_CARD2 = [System.Drawing.ColorTranslator]::FromHtml('#1B1B1B')
$C_HOVER = [System.Drawing.ColorTranslator]::FromHtml('#202020')
$C_TX    = [System.Drawing.ColorTranslator]::FromHtml('#F4F4F0')
$C_SUB   = [System.Drawing.ColorTranslator]::FromHtml('#9A9A95')
$C_LINE  = [System.Drawing.ColorTranslator]::FromHtml('#E3E3DC')

# ---------------------------------------------------------------- font (Inter)
$FamRegular  = 'Segoe UI'
$FamSemiBold = 'Segoe UI'
try {
    $fc = New-Object System.Drawing.Text.PrivateFontCollection
    $fontDir = Join-Path $Here 'fonts'
    if (Test-Path $fontDir) {
        foreach ($f in @(Get-ChildItem -Path $fontDir -Filter '*.ttf' -ErrorAction SilentlyContinue)) { $fc.AddFontFile($f.FullName) }
    }
    foreach ($fam in $fc.Families) {
        if ($fam.Name -eq 'Inter') { $FamRegular = 'Inter'; $FamSemiBold = 'Inter' }
    }
} catch { WLog ('font load failed: ' + $_.Exception.Message) }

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
    Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -notlike '*Loopback*' } | Select-Object -First 1
}

function Restart-Shell {
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 900
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
}

$AdvKey  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$PersKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$BagsKey = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell'


function Get-HvLaunch {
    $o = (& bcdedit /enum '{current}' 2>$null | Out-String)
    if ($o -match 'hypervisorlaunchtype\s+(\w+)') { return $matches[1].ToLowerInvariant() }
    return 'off'
}

function Get-FeatureState {
    param([string]$Name)
    $f = Get-WindowsOptionalFeature -Online -FeatureName $Name -ErrorAction SilentlyContinue
    if (-not $f) { return 'absent' }
    return ([string]$f.State).ToLowerInvariant()
}

function Set-Profile {
    param([string]$Kind)
    $all3 = @('Microsoft-Hyper-V-All', 'HypervisorPlatform', 'VirtualMachinePlatform')
    if ($Kind -eq 'none') {
        # payload DELETED - cannot be turned back on without a rebuild
        foreach ($f in $all3) {
            if ((Get-FeatureState $f) -ne 'absent') {
                Disable-WindowsOptionalFeature -Online -FeatureName $f -Remove -NoRestart -ErrorAction SilentlyContinue | Out-Null
            }
        }
        & bcdedit /set '{current}' hypervisorlaunchtype off | Out-Null
        & reg.exe add 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' /v Enabled /t REG_DWORD /d 0 /f | Out-Null
        & reg.exe add 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard' /v EnableVirtualizationBasedSecurity /t REG_DWORD /d 0 /f | Out-Null
    } elseif ($Kind -eq 'emu') {
        # payload KEPT but hypervisor never launches: VT-x stays free for LDPlayer / BlueStacks
        foreach ($f in $all3) {
            if ((Get-FeatureState $f) -eq 'enabled') {
                Disable-WindowsOptionalFeature -Online -FeatureName $f -NoRestart -ErrorAction SilentlyContinue | Out-Null
            }
        }
        & bcdedit /set '{current}' hypervisorlaunchtype off | Out-Null
        & reg.exe add 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' /v Enabled /t REG_DWORD /d 0 /f | Out-Null
        & reg.exe add 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard' /v EnableVirtualizationBasedSecurity /t REG_DWORD /d 0 /f | Out-Null
    } else {
        foreach ($f in $all3) {
            if ((Get-FeatureState $f) -ne 'enabled') {
                Enable-WindowsOptionalFeature -Online -FeatureName $f -All -NoRestart -ErrorAction SilentlyContinue | Out-Null
            }
        }
        & bcdedit /set '{current}' hypervisorlaunchtype auto | Out-Null
    }
    WLog ('virtualization profile -> ' + $Kind)
}


function Get-NoIntegrity {
    $o = (& bcdedit /enum '{current}' 2>$null | Out-String)
    if ($o -match 'nointegritychecks\s+(\w+)') { return ($matches[1].ToLowerInvariant() -ne 'no' -and $matches[1].ToLowerInvariant() -ne 'false') }
    return $false
}

# ---------------------------------------------------------------- actions
$Items = @(
    # ---------- NETWORK ----------
    @{
        Cat = 'NETWORK'; Label = 'Windows Firewall'
        State = { $on = Get-FwOn; if ($null -eq $on) { '-' } elseif ($on) { 'On' } else { 'Off' } }
        Btn   = { if (Get-FwOn) { 'Turn off' } else { 'Turn on' } }
        Run   = {
            $on = Get-FwOn
            $target = -not $on
            Set-NetFirewallProfile -Profile Domain, Private, Public -Enabled $target
            WLog ('firewall -> ' + $target)
            if ($target) { 'Firewall enabled' } else { 'Firewall disabled' }
        }
    }
    @{
        Cat = 'NETWORK'; Label = 'DNS  Cloudflare'
        State = { $n = Get-ActiveNic; if ($n) { $n.Name } else { 'no adapter' } }
        Btn   = { 'Apply' }
        Run   = {
            $n = Get-ActiveNic
            if (-not $n) { return 'No active adapter' }
            Set-DnsClientServerAddress -InterfaceIndex $n.ifIndex -ServerAddresses @('1.1.1.1', '1.0.0.1')
            & ipconfig /flushdns | Out-Null
            WLog ('dns cloudflare -> ' + $n.Name)
            ('DNS set on ' + $n.Name)
        }
    }
    @{
        Cat = 'NETWORK'; Label = 'DNS  Shecan'
        State = { $n = Get-ActiveNic; if ($n) { $n.Name } else { 'no adapter' } }
        Btn   = { 'Apply' }
        Run   = {
            $n = Get-ActiveNic
            if (-not $n) { return 'No active adapter' }
            Set-DnsClientServerAddress -InterfaceIndex $n.ifIndex -ServerAddresses @('178.22.122.100', '185.51.200.2')
            & ipconfig /flushdns | Out-Null
            WLog ('dns shecan -> ' + $n.Name)
            ('DNS set on ' + $n.Name)
        }
    }
    @{
        Cat = 'NETWORK'; Label = 'DNS  Automatic'
        State = { 'from DHCP' }
        Btn   = { 'Reset' }
        Run   = {
            $n = Get-ActiveNic
            if (-not $n) { return 'No active adapter' }
            Set-DnsClientServerAddress -InterfaceIndex $n.ifIndex -ResetServerAddresses
            & ipconfig /flushdns | Out-Null
            WLog ('dns reset -> ' + $n.Name)
            ('DNS reset on ' + $n.Name)
        }
    }
    @{
        Cat = 'NETWORK'; Label = 'Flush DNS  + winsock'
        State = { '' }
        Btn   = { 'Run' }
        Run   = {
            & ipconfig /flushdns | Out-Null
            & ipconfig /registerdns | Out-Null
            & netsh winsock reset | Out-Null
            WLog 'network cache flushed'
            'DNS flushed, winsock reset'
        }
    }

    # ---------- APPEARANCE ----------
    @{
        Cat = 'APPEARANCE'; Label = 'Dark Mode'
        State = { if ((Get-RegInt $PersKey 'AppsUseLightTheme' 1) -eq 0) { 'Dark' } else { 'Light' } }
        Btn   = { if ((Get-RegInt $PersKey 'AppsUseLightTheme' 1) -eq 0) { 'Go light' } else { 'Go dark' } }
        Run   = {
            $light = Get-RegInt $PersKey 'AppsUseLightTheme' 1
            $v = if ($light -eq 1) { 0 } else { 1 }
            Set-Reg $PersKey 'AppsUseLightTheme' $v
            Set-Reg $PersKey 'SystemUsesLightTheme' $v
            WLog ('light mode -> ' + $v)
            if ($v -eq 0) { 'Dark mode on' } else { 'Light mode on' }
        }
    }
    @{
        Cat = 'APPEARANCE'; Label = 'Transparency'
        State = { if ((Get-RegInt $PersKey 'EnableTransparency' 1) -eq 1) { 'On' } else { 'Off' } }
        Btn   = { if ((Get-RegInt $PersKey 'EnableTransparency' 1) -eq 1) { 'Turn off' } else { 'Turn on' } }
        Run   = {
            $cur = Get-RegInt $PersKey 'EnableTransparency' 1
            $v = if ($cur -eq 1) { 0 } else { 1 }
            Set-Reg $PersKey 'EnableTransparency' $v
            WLog ('transparency -> ' + $v)
            if ($v -eq 1) { 'Transparency on' } else { 'Transparency off' }
        }
    }
    @{
        Cat = 'APPEARANCE'; Label = 'Window Animations'
        State = { if ((Get-RegInt 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' 1) -eq 1) { 'On' } else { 'Off' } }
        Btn   = { if ((Get-RegInt 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' 1) -eq 1) { 'Turn off' } else { 'Turn on' } }
        Run   = {
            $cur = Get-RegInt 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' 1
            $v = if ($cur -eq 1) { 0 } else { 1 }
            Set-Reg 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' $v 'String'
            Set-Reg $AdvKey 'TaskbarAnimations' $v
            WLog ('animations -> ' + $v)
            if ($v -eq 1) { 'Animations on' } else { 'Animations off' }
        }
    }
    @{
        Cat = 'APPEARANCE'; Label = 'Rollback Theme'
        State = { if (Test-Path 'C:\PICXY\theme-rollback.cmd') { 'available' } else { 'missing' } }
        Btn   = { 'Rollback' }
        Run   = {
            $rb = 'C:\PICXY\theme-rollback.cmd'
            if (-not (Test-Path $rb)) { return 'theme-rollback.cmd not found' }
            $a = [System.Windows.Forms.MessageBox]::Show('Restore the stock Windows theme?', 'PICXY Tweaks', 'YesNo', 'Question')
            if ($a -ne 'Yes') { return 'Cancelled' }
            Start-Process -FilePath 'cmd.exe' -ArgumentList ('/c "' + $rb + '"') -Wait -WindowStyle Hidden
            WLog 'theme rollback executed'
            'Stock theme restored, restart required'
        }
    }

    # ---------- EXPLORER ----------
    @{
        Cat = 'EXPLORER'; Label = 'Folder Grouping'
        State = { if ((Get-RegInt $BagsKey 'GroupView' 0) -eq 0) { 'Off' } else { 'On' } }
        Btn   = { 'Disable' }
        Run   = {
            Set-Reg $BagsKey 'GroupView' 0
            Set-Reg $BagsKey 'GroupByDirection' 0
            Set-Reg $BagsKey 'GroupByKey' '' 'String'
            Set-Reg $AdvKey 'GroupBy' '' 'String'
            Restart-Shell
            WLog 'explorer grouping disabled'
            'Grouping disabled, Explorer restarted'
        }
    }
    @{
        Cat = 'EXPLORER'; Label = 'File Extensions'
        State = { if ((Get-RegInt $AdvKey 'HideFileExt' 1) -eq 0) { 'Shown' } else { 'Hidden' } }
        Btn   = { if ((Get-RegInt $AdvKey 'HideFileExt' 1) -eq 0) { 'Hide' } else { 'Show' } }
        Run   = {
            $hide = Get-RegInt $AdvKey 'HideFileExt' 1
            $v = if ($hide -eq 1) { 0 } else { 1 }
            Set-Reg $AdvKey 'HideFileExt' $v
            Restart-Shell
            WLog ('hide file ext -> ' + $v)
            if ($v -eq 0) { 'Extensions shown' } else { 'Extensions hidden' }
        }
    }
    @{
        Cat = 'EXPLORER'; Label = 'Hidden Files'
        State = { if ((Get-RegInt $AdvKey 'Hidden' 2) -eq 1) { 'Shown' } else { 'Hidden' } }
        Btn   = { if ((Get-RegInt $AdvKey 'Hidden' 2) -eq 1) { 'Hide' } else { 'Show' } }
        Run   = {
            $cur = Get-RegInt $AdvKey 'Hidden' 2
            $v = if ($cur -eq 1) { 2 } else { 1 }
            Set-Reg $AdvKey 'Hidden' $v
            Restart-Shell
            WLog ('hidden files -> ' + $v)
            if ($v -eq 1) { 'Hidden files shown' } else { 'Hidden files hidden' }
        }
    }
    @{
        Cat = 'EXPLORER'; Label = 'Restart Explorer'
        State = { '' }
        Btn   = { 'Restart' }
        Run   = {
            Restart-Shell
            WLog 'explorer restarted'
            'Explorer restarted'
        }
    }

    # ---------- INPUT ----------
    @{
        Cat = 'INPUT'; Label = 'Mouse Acceleration'
        State = { if ((Get-ItemProperty 'HKCU:\Control Panel\Mouse' -Name MouseSpeed -ErrorAction SilentlyContinue).MouseSpeed -eq '0') { 'Raw' } else { 'On' } }
        Btn   = { if ((Get-ItemProperty 'HKCU:\Control Panel\Mouse' -Name MouseSpeed -ErrorAction SilentlyContinue).MouseSpeed -eq '0') { 'Enable' } else { 'Disable' } }
        Run   = {
            $raw = ((Get-ItemProperty 'HKCU:\Control Panel\Mouse' -Name MouseSpeed -ErrorAction SilentlyContinue).MouseSpeed -eq '0')
            if ($raw) {
                Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '1' 'String'
                Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '6' 'String'
                Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '10' 'String'
            } else {
                Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0' 'String'
                Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '0' 'String'
                Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '0' 'String'
            }
            & rundll32.exe user32.dll,UpdatePerUserSystemParameters | Out-Null
            WLog ('mouse accel raw -> ' + (-not $raw))
            if ($raw) { 'Acceleration on' } else { 'Acceleration off (raw)' }
        }
    }
    @{
        Cat = 'INPUT'; Label = 'NumLock Always On'
        State = { if ((Get-ItemProperty 'HKCU:\Control Panel\Keyboard' -Name InitialKeyboardIndicators -ErrorAction SilentlyContinue).InitialKeyboardIndicators -eq '2') { 'On' } else { 'Off' } }
        Btn   = { 'Force on' }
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
            'NumLock forced on'
        }
    }
    @{
        Cat = 'INPUT'; Label = 'Clipboard History'
        State = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' 0) -eq 1) { 'On' } else { 'Off' } }
        Btn   = { if ((Get-RegInt 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' 0) -eq 1) { 'Turn off' } else { 'Turn on' } }
        Run   = {
            $cur = Get-RegInt 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' 0
            $v = if ($cur -eq 1) { 0 } else { 1 }
            Set-Reg 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' $v
            WLog ('clipboard history -> ' + $v)
            if ($v -eq 1) { 'Clipboard history on' } else { 'Clipboard history off' }
        }
    }

    # ---------- VIRTUALIZATION ----------
    @{
        Cat = 'VIRTUALIZATION'; Label = 'Profile 1 · Remove payload'
        State = { 'bcd ' + (Get-HvLaunch) + ' · hyper-v ' + (Get-FeatureState 'Microsoft-Hyper-V-All') }
        Btn   = { 'Apply' }
        Run   = {
            Set-Profile 'none'
            'Profile 1 applied (hypervisor off, VBS off) - restart required'
        }
    }
    @{
        Cat = 'VIRTUALIZATION'; Label = 'Profile 2 · Keep payload, hv off'
        State = { 'bcd ' + (Get-HvLaunch) + ' · VT free' }
        Btn   = { 'Apply' }
        Run   = {
            Set-Profile 'emu'
            'Profile 2 applied (hypervisor off, WHPX kept) - restart required'
        }
    }
    @{
        Cat = 'VIRTUALIZATION'; Label = 'Profile 3 · Full hypervisor'
        State = { 'hyper-v ' + (Get-FeatureState 'Microsoft-Hyper-V-All') + ' · vmp ' + (Get-FeatureState 'VirtualMachinePlatform') }
        Btn   = { 'Apply' }
        Run   = {
            Set-Profile 'full'
            'Profile 3 applied (Hyper-V + WHPX + VMP on) - restart required'
        }
    }
    @{
        Cat = 'VIRTUALIZATION'; Label = 'Driver Signature Enforcement'
        State = { if (Get-NoIntegrity) { 'OFF · nointegrity' } else { 'ON · default' } }
        Btn   = { if (Get-NoIntegrity) { 'Turn on' } else { 'Turn off' } }
        Run   = {
            $cur = Get-NoIntegrity
            if ($cur) { & bcdedit /set '{current}' nointegritychecks off | Out-Null }
            else { & bcdedit /set '{current}' nointegritychecks on | Out-Null }
            WLog ('nointegritychecks -> ' + (-not $cur))
            if ($cur) { 'Driver signature enforcement ON - restart required' }
            else { 'Driver signature enforcement OFF (test mode) - restart required' }
        }
    }
    # ---------- SYSTEM ----------
    @{
        Cat = 'SYSTEM'; Label = 'Clean Temp Files'
        State = { '' }
        Btn   = { 'Clean' }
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
            ('Freed ' + [math]::Round($freed / 1MB) + ' MB')
        }
    }
    @{
        Cat = 'SYSTEM'; Label = 'Open C:\PICXY'
        State = { '' }
        Btn   = { 'Open' }
        Run   = { Start-Process 'explorer.exe' 'C:\PICXY'; 'Folder opened' }
    }
)

# ---------------------------------------------------------------- admin check
if (-not (Test-Admin)) {
    $r = [System.Windows.Forms.MessageBox]::Show('PICXY Tweaks needs Administrator rights. Elevate now?', 'PICXY Tweaks', 'YesNo', 'Warning')
    if ($r -eq 'Yes') {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"')
    }
    exit
}

# ---------------------------------------------------------------- UI
$form = New-Object System.Windows.Forms.Form
$form.Text = 'PICXY Tweaks'
$form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
$form.AutoScaleDimensions = New-Object System.Drawing.SizeF(96, 96)
$form.ClientSize = New-Object System.Drawing.Size(772, 862)
$form.MinimumSize = New-Object System.Drawing.Size(640, 480)
$form.StartPosition = 'CenterScreen'
$form.BackColor = $C_BG
$form.ForeColor = $C_TX
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.RightToLeft = 'No'
$form.Font = New-Object System.Drawing.Font($FamRegular, 9)

$title = New-Object System.Windows.Forms.Label
$title.Text = 'PICXY Tweaks'
$title.Font = New-Object System.Drawing.Font($FamSemiBold, 18)
$title.ForeColor = $C_TX
$title.Location = New-Object System.Drawing.Point(22, 16)
$title.Size = New-Object System.Drawing.Size(400, 34)
$form.Controls.Add($title)

$status = New-Object System.Windows.Forms.Label
$status.Text = ''
$status.Font = New-Object System.Drawing.Font($FamRegular, 9)
$status.ForeColor = $C_SUB
$status.BackColor = $C_CARD2
$status.Location = New-Object System.Drawing.Point(0, 832)
$status.Size = New-Object System.Drawing.Size(772, 30)
$status.Anchor = 'Bottom, Left, Right'
$status.TextAlign = 'MiddleLeft'
$status.Padding = New-Object System.Windows.Forms.Padding(22, 0, 0, 0)
$form.Controls.Add($status)

$panel = New-Object System.Windows.Forms.Panel
$panel.Location = New-Object System.Drawing.Point(14, 62)
$panel.Size = New-Object System.Drawing.Size(742, 760)
$panel.Anchor = 'Top, Bottom, Left, Right'
$panel.AutoScroll = $true
$panel.HorizontalScroll.Enabled = $false
$panel.BackColor = $C_BG
$form.Controls.Add($panel)

$y = 2
$cats = @($Items | ForEach-Object { $_.Cat } | Select-Object -Unique)
foreach ($cat in $cats) {
    $ch = New-Object System.Windows.Forms.Label
    $ch.Text = $cat
    $ch.Font = New-Object System.Drawing.Font($FamSemiBold, 8.5)
    $ch.ForeColor = $C_SUB
    $ch.Location = New-Object System.Drawing.Point(6, $y)
    $ch.Size = New-Object System.Drawing.Size(700, 22)
    $panel.Controls.Add($ch)
    $y += 26

    foreach ($it in @($Items | Where-Object { $_.Cat -eq $cat })) {
        $card = New-Object System.Windows.Forms.Panel
        $card.Location = New-Object System.Drawing.Point(4, $y)
        $card.Size = New-Object System.Drawing.Size(706, 54)
        $card.BackColor = $C_CARD
        $card.Tag = $it
        $panel.Controls.Add($card)

        $lab = New-Object System.Windows.Forms.Label
        $lab.Text = $it.Label
        $lab.Font = New-Object System.Drawing.Font($FamSemiBold, 10)
        $lab.ForeColor = $C_TX
        $lab.Location = New-Object System.Drawing.Point(16, 15)
        $lab.Size = New-Object System.Drawing.Size(268, 24)
        $lab.TextAlign = 'MiddleLeft'
        $lab.AutoEllipsis = $true
        $card.Controls.Add($lab)

        $st = New-Object System.Windows.Forms.Label
        $st.Text = [string](& $it.State)
        $st.Font = New-Object System.Drawing.Font($FamRegular, 9)
        $st.ForeColor = $C_SUB
        $st.Location = New-Object System.Drawing.Point(288, 15)
        $st.Size = New-Object System.Drawing.Size(226, 24)
        $st.TextAlign = 'MiddleRight'
        $st.AutoEllipsis = $true
        $card.Controls.Add($st)

        $btn = New-Object System.Windows.Forms.Button
        $btn.Text = [string](& $it.Btn)
        $btn.Font = New-Object System.Drawing.Font($FamSemiBold, 9)
        $btn.Size = New-Object System.Drawing.Size(160, 32)
        $btn.Location = New-Object System.Drawing.Point(530, 11)
        $btn.Anchor = 'Top, Right'
        $btn.FlatStyle = 'Flat'
        $btn.FlatAppearance.BorderColor = $C_LINE
        $btn.FlatAppearance.BorderSize = 1
        $btn.FlatAppearance.MouseOverBackColor = $C_HOVER
        $btn.BackColor = $C_CARD2
        $btn.ForeColor = $C_TX
        $btn.Cursor = 'Hand'
        $btn.Tag = @{ Item = $it; StateLabel = $st; Self = $btn }
        $btn.Add_Click({
            $bag = $this.Tag
            $this.Enabled = $false
            $status.Text = 'Working...'
            $status.ForeColor = $C_LINE
            try {
                $msg = & $bag.Item.Run
                $bag.StateLabel.Text = [string](& $bag.Item.State)
                $bag.Self.Text = [string](& $bag.Item.Btn)
                $status.Text = [string]$msg
                $status.ForeColor = $C_LINE
            } catch {
                $status.Text = ('Error: ' + $_.Exception.Message)
                $status.ForeColor = $C_TX
                WLog ('ERROR: ' + $_.Exception.Message)
            } finally {
                $this.Enabled = $true
                [System.Windows.Forms.Application]::DoEvents()
            }
        })
        $card.Controls.Add($btn)
        # hover tint: the card paints itself, the labels tint their parent card
        $card.Add_MouseEnter({ $this.BackColor = $C_HOVER })
        $card.Add_MouseLeave({ $this.BackColor = $C_CARD })
        foreach ($h in @($lab, $st)) {
            $h.Add_MouseEnter({ $this.Parent.BackColor = $C_HOVER })
            $h.Add_MouseLeave({ $this.Parent.BackColor = $C_CARD })
        }

        $y += 62
    }
    $y += 10
}

WLog 'tools panel opened'
[void]$form.ShowDialog()
