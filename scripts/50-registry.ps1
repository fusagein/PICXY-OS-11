# PICXY-OS 11 :: phase 50 - offline registry: bloat lockdown + gaming tuning + services
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 50 :: offline registry ==='
Mount-PhaseImage $P.BaseWim
$ok = $false
try {
    # DISM package ops MUST run before offline hives are loaded (loaded hives lock the image's registry files)
    Log 'Defender :: WinSxS package cleanup (pre-hive)'
    try {
        $pkgs = @(Get-WindowsPackage -Path $P.Mount -ErrorAction Stop | Where-Object { $_.PackageName -match 'Windows-Defender|Windows-Mp|Windows-Sense|SecHealth' })
        if ($pkgs.Count -eq 0) { Log 'no Defender package left in the image' }
        foreach ($pkg in $pkgs) {
            try { Remove-WindowsPackage -Path $P.Mount -PackageName $pkg.PackageName -NoRestart -ErrorAction Stop | Out-Null; Log ('defender pkg removed: ' + $pkg.PackageName) }
            catch { Warn ('defender pkg kept: ' + $pkg.PackageName) }
        }
    } catch { Warn ('package enumeration failed (already stripped in phase 40): ' + $_.Exception.Message) }
    Mount-OfflineHives

    $SYS = 'HKLM:\PICXY_SYSTEM'
    $SW  = 'HKLM:\PICXY_SOFTWARE'
    $CMP = 'HKLM:\PICXY_COMPONENTS'

    # ================= hardware requirements : full bypass =================
    # TPM 2.0 / Secure Boot / CPU / RAM / storage checks must never block setup
    Log 'Hardware bypass :: LabConfig + MoSetup (offline SYSTEM hive)'
    foreach ($n in @('BypassTPMCheck', 'BypassTPMControl', 'BypassSecureBootCheck',
                     'BypassRAMCheck', 'BypassCPUCheck', 'BypassStorageCheck', 'BypassDiskCheck')) {
        Set-RegValue "$SYS\Setup\LabConfig" $n 1
    }
    Set-RegValue "$SYS\Setup\MoSetup" 'AllowUpgradesWithUnsupportedTPMOrCPU' 1
    Log 'Hardware bypass :: registry done'

    # ================= Defender : nuclear removal =================
    Log 'Defender :: policies + disable'
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows Defender' 'DisableAntiSpyware' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows Defender' 'DisableAntiVirus' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows Defender' 'AllowFastServiceStartup' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows Defender' 'ServiceKeepAlive' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection' 'DisableRealtimeMonitoring' 1
    Set-RegValue 'HKLM:\PICXY_COMPONENTS\AMSI' 'AmsiEnable' 0
    $dd = 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows Defender'
    foreach ($n in @('DisableAntiSpyware','DisableAntiVirus','ServiceStartState','Start')) { Set-RegValue $dd $n 1 }
    Set-RegValue "$dd\Real-Time Protection" 'DisableRealtimeMonitoring' 1
    Log 'Defender :: scheduled tasks removed'
    $tdPath = Join-Path $P.Mount 'Windows\System32\Tasks\Microsoft\Windows\Windows Defender'
    Remove-DirIfExists $tdPath
    Log 'Defender :: files + services'
    $ws = Join-Path $P.Mount 'ProgramData\Microsoft\Windows Defender'
    Remove-DirIfExists $ws
    $pf = Join-Path $P.Mount 'Program Files\Windows Defender'
    $pfAdv = Join-Path $P.Mount 'Program Files\Windows Defender Advanced Threat Protection'
    Remove-DirIfExists $pfAdv
    Remove-DirIfExists $pf
    Remove-DirIfExists (Join-Path $P.Mount 'ProgramData\Microsoft\Windows Defender Advanced Threat Protection')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\MpSvc.dll')
    Remove-DirIfExists (Join-Path $P.Mount 'Program Files (x86)\Windows Defender')
    Remove-DirIfExists (Join-Path $P.Mount 'Windows\SystemApps\Microsoft.Windows.SecHealthUI_cw5n1h2txyewy')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\SecurityHealthSystray.exe')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\SecurityHealthService.exe')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\SecurityHealthAgent.dll')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\SecurityHealthSSO.dll')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\SecurityHealthHost.exe')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\SecurityHealthProxyStub.dll')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\smartscreen.exe')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\smartscreenps.dll')
    Remove-FileIfExists (Join-Path $P.Mount 'Windows\System32\SecurityHealthCore.dll')
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' 'SmartScreenEnabled' 'Off' 'String'
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\System' 'EnableSmartScreen' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Edge' 'SmartScreenEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\WTDS\Components' 'ServiceEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\WTDS\Components' 'ServiceEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\WTDS\Components' 'Notification_Enabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows Defender Security Center\Notifications' 'DisableNotifications' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications' 'DisableNotifications' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\System' 'EnableMpEngine' 0
    # clipboard history (Win+V) is a user-rule keep -> enable the policy for real
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\System' 'AllowClipboardHistory' 1

    # ================= Windows Update : locked =================
    Log 'Windows Update :: locked'
    $wu = 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
    Set-RegValue $wu 'DoNotConnectToWindowsUpdateInternetLocations' 1
    Set-RegValue $wu 'DisableWindowsUpdateAccess' 1
    Set-RegValue $wu 'SetDisableUXWUAccess' 1
    Set-RegValue $wu 'ExcludeWUDriversInQualityUpdate' 1
    Set-RegValue "$wu\AU" 'NoAutoUpdate' 1
    Set-RegValue "$wu\AU" 'AUOptions' 1
    Set-RegValue "$wu\AU" 'NoAutoRebootWithLoggedOnUsers' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update' 'AUOptions' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update' 'NoAutoUpdate' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' 'SearchOrderConfig' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata' 'PreventDeviceMetadataFromNetwork' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Appx' 'BlockNonAdminUserInstall' 1
    $uif = 'HKLM:\PICXY_SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
    Set-RegValue $uif 'RestartNotificationsAllowed2' 0
    Set-RegValue $uif 'IsExpedited' 0
    Set-RegValue $uif 'AllowMUUpdateService' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'SettingsPageVisibility' 'hide:windowsupdate;maps;gaming-broadcasting' 'String'

    # ================= Weather / Widgets / News / People / Copilot kill-switches =================
    Log 'Bloat kill-switches'
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'EnableDynamicContentInWSB' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Windows Feeds' 'EnableFeeds' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Windows Chat' 'ChatIcon' 3
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarDa' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarMn' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Explorer' 'HideSCAMeetNow' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Search' 'CortanaConsent' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowCortana' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowSearchToUseLocation' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'DisableWebSearch' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'ConnectedSearchUseWeb' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'DisableCloudSearch' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\Shell\Bags\1\Desktop' 'FOLDERID_AppsFolder' '{00000000-0000-0000-0000-000000000000}' 'String'
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\Shell\Copilot' 'IsCopilotAvailable' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\Shell\Copilot' 'CopilotDisabled' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings' 'CopilotButtonEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableWindowsConsumerFeatures' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableConsumerAccountStateContent' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableCloudOptimizedContent' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-338388Enabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-338389Enabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-353694Enabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-353696Enabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SystemPaneSuggestionsEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SoftLandingEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'RotatingLockScreenEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SilentInstalledAppsEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE' 'PrivacyConsentStatus' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE' 'DisablePrivacyExperience' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\OOBE' 'DisablePrivacyExperience' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'DisableAutomaticRestartSignOn' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo' 'DisabledByGroupPolicy' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0

    # ================= Diagnostics / telemetry OFF =================
    Log 'Telemetry OFF'
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'DoNotShowFeedbackNotifications' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Diagnostics\Performance' 'Disabled' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\AppCompat' 'AITEnable' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\AppCompat' 'DisableInventory' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\AppCompat' 'DisableUAR' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\SQMClient\Windows' 'CEIPEnable' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\SQMClient\Windows' 'CEIPEnable' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\WDI' 'ScenarioExecutionEnabled' 0
    Remove-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' 'StartupApproved'
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Appraiser' 'HaveUploadedForTarget' 1

    # ================= Explorer / gaming QoL =================
    Log 'Explorer + gaming QoL'
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarSmallIcons' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarGlomLevel' 2
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'HideFileExt' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Hidden' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'LaunchTo' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowSyncProviderNotifications' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowTaskViewButton' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowCortanaButton' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowCopilotButton' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoBluetoothOperations' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoLowDiskSpaceChecks' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoInstrumentation' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoResolveTrack' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoResolveSearch' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoRecentDocsHistory' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoStartMenuMFUprogramsList' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoSMHelp' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoUseStoreOpenWith' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'ExplorerNoAutoPlay' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'ShowSuperHidden' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'DisableSearchBoxSuggestions' 1
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'ShowWeather' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'HideSCAWeather' 1
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Mouse' 'MouseHoverTime' 100
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Mouse' 'MouseSpeed' '0' 'String'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Mouse' 'MouseThreshold1' '0' 'String'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Mouse' 'MouseThreshold2' '0' 'String'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Desktop' 'MenuShowDelay' '0' 'String'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Desktop' 'WaitToKillAppTimeout' '1500' 'String'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Desktop' 'AutoEndTasks' '1' 'String'
    Set-RegValue 'HKLM:\PICXY_SYSTEM\ControlSet001\Control' 'WaitToKillServiceTimeout' '1500' 'String'
    Set-RegValue 'HKLM:\PICXY_SYSTEM\ControlSet001\Control\Session Manager\Executive' 'AdditionalCriticalWorkerThreads' 32
    Set-RegValue 'HKLM:\PICXY_SYSTEM\ControlSet001\Control\Session Manager\Executive' 'AdditionalDelayedWorkerThreads' 32

    # ================= Games : GameDVR off + GPU priority + timer resolution =================
    Log 'Games profile'
    $g = 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    Set-RegValue $g 'NetworkThrottlingIndex' 4294967295
    Set-RegValue $g 'SystemResponsiveness' 0
    Set-RegValue "$g\Tasks\Games" 'Affinity' 0
    Set-RegValue "$g\Tasks\Games" 'Background Only' 'False' 'String'
    Set-RegValue "$g\Tasks\Games" 'Clock Rate' 10000
    Set-RegValue "$g\Tasks\Games" 'GPU Priority' 8
    Set-RegValue "$g\Tasks\Games" 'Priority' 6
    Set-RegValue "$g\Tasks\Games" 'Scheduling Category' 'High' 'String'
    Set-RegValue "$g\Tasks\Games" 'SFIO Priority' 'High' 'String'
    Set-RegValue 'HKLM:\PICXY_SYSTEM\ControlSet001\Control\PriorityControl' 'Win32PrioritySeparation' 38
    Set-RegValue 'HKLM:\PICXY_SYSTEM\ControlSet001\Control\GraphicsDrivers' 'HwSchMode' 2
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' 'HistoricalCaptureEnabled' 0

    # ================= VBS / HVCI / Credential Guard : off =================
    Log 'VBS :: DeviceGuard + HVCI + Credential Guard off'
    $dg = 'HKLM:\PICXY_SYSTEM\ControlSet001\Control\DeviceGuard'
    Set-RegValue $dg 'EnableVirtualizationBasedSecurity' 0
    Set-RegValue $dg 'RequirePlatformSecurityFeatures' 0
    Set-RegValue ($dg + '\Scenarios\HypervisorEnforcedCodeIntegrity') 'Enabled' 0
    Set-RegValue ($dg + '\Scenarios\CredentialGuard') 'Enabled' 0
    Set-RegValue ($dg + '\Scenarios\SystemGuard') 'Enabled' 0
    Set-RegValue 'HKLM:\PICXY_SYSTEM\ControlSet001\Control\Lsa' 'LsaCfgFlags' 0
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\DeviceGuard' 'EnableVirtualizationBasedSecurity' 0
    Log 'VBS :: done'

    # ================= Windows Spotlight : root removal =================
    Log 'Spotlight :: policies + ContentDeliveryManager off'
    $cc = 'HKLM:\PICXY_SOFTWARE\Policies\Microsoft\Windows\CloudContent'
    Set-RegValue $cc 'DisableWindowsSpotlightFeatures' 1
    Set-RegValue $cc 'DisableSpotlightCollectionOnDesktop' 1
    Set-RegValue $cc 'DisableWindowsConsumerFeatures' 1
    Set-RegValue $cc 'DisableSoftLanding' 1
    Set-RegValue $cc 'DisableThirdPartySuggestions' 1
    $cdm = 'HKLM:\PICXY_DEFAULT\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    foreach ($n in @('ContentDeliveryAllowed', 'OemPreInstalledAppsEnabled', 'PreInstalledAppsEnabled',
                     'SilentInstalledAppsEnabled', 'SoftLandingEnabled', 'RotatingLockScreenEnabled',
                     'RotatingLockScreenOverlayEnabled', 'SystemPaneSuggestionsEnabled',
                     'SubscribedContent-310093Enabled', 'SubscribedContent-338387Enabled',
                     'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled',
                     'SubscribedContent-338393Enabled', 'SubscribedContent-353694Enabled',
                     'SubscribedContent-353696Enabled', 'SubscribedContent-353698Enabled')) {
        Set-RegValue $cdm $n 0
    }
    Log 'Spotlight :: registry done'

    # ================= NumLock : always on =================
    Log 'NumLock :: InitialKeyboardIndicators = 2 (logon screen + new profiles)'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' 'String'
    Set-RegValue 'HKLM:\PICXY_SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' 'PICXY-NumLock' 'powershell -NoProfile -WindowStyle Hidden -Command "[console]::NumberLock=$true"' 'String'
    Log 'NumLock :: registry done'

    # ================= Explorer : folders are never grouped =================
    Log 'Explorer :: disable folder grouping (Group by = None)'
    $bags = 'HKLM:\PICXY_DEFAULT\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell'
    Set-RegValue $bags 'GroupView' 0
    Set-RegValue $bags 'GroupByDirection' 0
    Set-RegValue $bags 'GroupByKey' '' 'String'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'GroupBy' '' 'String'
    Log 'Explorer :: grouping disabled'

    # ================= mouse cursors : stock scheme only =================
    Log 'Cursors :: pin Windows default scheme, drop extra schemes'
    $cur = 'HKLM:\PICXY_DEFAULT\Control Panel\Cursors'
    Set-RegValue $cur 'Scheme Source' 1
    $null = Invoke-RegExe (@('add', 'HKLM\PICXY_DEFAULT\Control Panel\Cursors', '/ve', '/t', 'REG_SZ', '/d', 'Windows Default', '/f'))
    $curMap = @{
        'Arrow'       = 'aero_arrow.cur'
        'Help'        = 'aero_helpsel.cur'
        'AppStarting' = 'aero_working.ani'
        'Wait'        = 'aero_busy.ani'
        'NWPen'       = 'aero_pen.cur'
        'No'          = 'aero_unavail.cur'
        'SizeNS'      = 'aero_ns.cur'
        'SizeWE'      = 'aero_ew.cur'
        'SizeNWSE'    = 'aero_nwse.cur'
        'SizeNESW'    = 'aero_nesw.cur'
        'SizeAll'     = 'aero_move.cur'
        'UpArrow'     = 'aero_up.cur'
        'Hand'        = 'aero_link.cur'
    }
    foreach ($k in $curMap.Keys) {
        Set-RegValue $cur $k $curMap[$k] 'String'
    }
    $null = Invoke-RegExe (@('delete', 'HKLM\PICXY_DEFAULT\Control Panel\Cursors\Schemes', '/f'))
    Log 'Cursors :: registry done'

    # ================= wallpapers gone -> flat PICXY background =================
    Log 'Desktop :: no wallpaper, solid #101010'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Desktop' 'Wallpaper' '' 'String'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Control Panel\Colors' 'Background' '16 16 16' 'String'
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' 0
    Set-RegValue 'HKLM:\PICXY_DEFAULT\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'SystemUsesLightTheme' 0
    Log 'Desktop :: registry done'

    # ================= Services =================
    Log 'Services disabled'
    $keepSvc = @(Get-CfgList 'Keep-Services.txt' | ForEach-Object { $_.ToLowerInvariant() })
    Log ('protected services (never touched): ' + $keepSvc.Count)
    $svcLines = @(Get-CfgList 'Services-Disable.txt')
    if (-not $P.KeepXbox) { $svcLines += @(Get-CfgList 'Services-Disable-NoXbox.txt') }
    foreach ($line in $svcLines) {
        $parts = $line -split '='
        if ($parts.Count -eq 2) {
            $svcName = $parts[0].Trim()
            if ($keepSvc -contains $svcName.ToLowerInvariant()) { Log ('service kept (protected): ' + $svcName); continue }
            Set-SvcStart $svcName ([int]$parts[1].Trim())
        }
    }
    Set-SvcStart 'msiserver' 3
    Set-SvcStart 'TrustedInstaller' 3
    Set-SvcStart 'DeviceInstall' 3
    Set-SvcStart 'gpsvc' 2

    # ================= Scheduled tasks =================
    Log 'Scheduled tasks pruned'
    $tasksRoot = Join-Path $P.Mount 'Windows\System32\Tasks'
    foreach ($t in (Get-CfgList 'ScheduledTasks-Remove.txt')) {
        $full = Join-Path $tasksRoot $t
        if (Test-Path -LiteralPath $full) { Remove-DirIfExists $full; continue }
        # preset entries are Tree\... paths -> fall back to a leaf-name search anywhere
        $leaf = Split-Path $t -Leaf
        $hits = @()
        if ($leaf -and (Test-Path -LiteralPath $tasksRoot)) {
            $hits = @(Get-ChildItem -LiteralPath $tasksRoot -Recurse -Force -ErrorAction SilentlyContinue |
                      Where-Object { $_.Name -ieq $leaf })
        }
        if ($hits.Count -gt 0) {
            foreach ($h in $hits) { Remove-DirIfExists $h.FullName }
            Log ('task removed by leaf match: ' + $leaf + ' (' + $hits.Count + ')')
        } else {
            Log ('task dir not present (ok): ' + $t)
        }
    }
    $cu = Join-Path $tasksRoot 'Microsoft\Windows\Customer Experience Improvement Program'
    Remove-DirIfExists $cu

    # ================= First-run + SetupComplete markers =================
    Log 'First run scripts'
    $setupDir = 'Windows\Setup\Scripts'
    New-Item -ItemType Directory -Force -Path (Join-Path $P.Mount $setupDir) | Out-Null
    Copy-Item -Path (Join-Path $P.Oem '$OEM$\$$\Setup\Scripts\SetupComplete.cmd') -Destination (Join-Path $P.Mount $setupDir) -Force

    $ok = $true
}
catch {
    Log ('PHASE 50 ERROR: ' + $_.Exception.Message)
    Log ($_.ScriptStackTrace)
}
finally {
    try { Dismount-OfflineHives } catch { Warn ('hive dismount issue: ' + $_.Exception.Message) }
    if ($ok) { Save-PhaseImage } else { Log 'phase failed -> discard'; try { Dismount-WindowsImage -Path $P.Mount -Discard } catch { Warn ('discard failed: ' + $_.Exception.Message) } }
}
Log '=== Phase 50 done ==='
if (-not $ok) { throw 'phase-50-failed' }
