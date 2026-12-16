#!/usr/bin/env python3
"""Wire preset level-0 (completely safe) components into the PICXY pipeline.

Reads preset/picxy-beta.json + the level metadata from tools/ISO-Build-Rules.html,
computes the level-0-not-applied set, and:
  1. writes config/Remove-Components.txt        (ledger: id | kind | target | note)
  2. appends targets to the real mechanism files (appx/sysapp/cap/svc/task/feat)
  3. writes config/Remove-Payloads.txt          (dir/file payloads, gated in phase 58)
Every ledger line is verified to exist in its mechanism file (same check phase 58 runs).
"""
import json, pathlib, re, sys

ROOT = pathlib.Path('/home/user/PICXY-OS-11')
CFG = ROOT / 'config'

# ---------------------------------------------------------------- level-0 set
# FROZEN baseline: the level-0-not-applied set computed BEFORE this wiring existed.
# It must not be recomputed from the configs (the configs now contain our own
# targets, which would shrink the set on re-runs and drop ledger lines).
LVL0_NOT = [
 'lcu', 'mixedreality', 'langimejp', 'tabletpc', 'rdpserver', 'copilotpwa', 'aarsvc',
 'performancerecorder', 'sysprep', 'screensavers', 'outlookpwa',
 'microsoft.windows.contentdeliverymanager', 'fciclient', 'appv', 'winrm', 'winocr',
 'uev', 'startexperiencesapp', 'retaildemo', 'remoteaccessservice', 'print3d32',
 'perftools', 'peertopeer', 'offlinefiles', 'mobiledevicemanagement',
 'microsoft.windows.secureassessmentbrowser', 'kerneldebug', 'iscsi', 'flipgridpwa',
 'enterprisedataprotection', 'devicesync', 'deviceexperience', 'branchcacheclient',
 'asimov', 'wwanautoconfig', 'textprediction', 'remoteassistance', 'printworkflow',
 'nfc', 'microsoft.windows.parentalcontrols', 'microsoft.windows.callingshellapp',
 'lpasvc', 'location', 'isoburn', 'clouddesktop', 'audit', 'wifinetworkmanager', 'wcn',
 'wallpaperdefault', 'universalprintsvc', 'tabletextservice', 'sustainabilityservice',
 'srumon', 'smartworkflows', 'sleepstudy', 'rotationmanager', 'remotefx',
 'reliabilityanalysis', 'rdpserverlic', 'pushtoinstall', 'proximity', 'projfs', 'pktmon',
 'phonesvc', 'payments', 'opclib', 'nettopology', 'ndu', 'ndiscap',
 'mobilepc_networkprojection', 'messagingsvc', 'mapcontrol', 'laps', 'ias',
 'hwsupport_telephony', 'hwsupport_infrared', 'folderredirection', 'exchangeactivesync',
 'entappsvc', 'embeddedexperience', 'dvdplay', 'dmwappushsvc', 'dmenrollmentsvc',
 'deviceupdatecenter', 'desktopimgdownldr', 'dcsvc', 'cloudnotifications', 'cloudid',
 'windows.devicesflow32', 'windows.cbspreview', 'wificloudstore', 'tzautoupdate',
 'targetedcontent32', 'stici', 'smsrouter', 'skypeortc', 'sharemediacpl', 'sharedpc',
 'remoteportredirector', 'remoteactivex32', 'rascmd', 'rasauto', 'pickerhost32',
 'photocodec32', 'ndisimplat', 'mobilepc_location', 'mmga',
 'microsoft.windows.printqueueactioncenter', 'imapiv232',
 'hwsupport_internetprintingclient', 'hbaapi', 'firstlogonanim',
 'filerevocationmanager', 'eventviewer32', 'embeddedmode', 'diskdiagnosis',
 'devicepicker', 'desktopactivitymoderator', 'compmgmt32', 'commmc32', 'accountscontrol',
 'wfmmc32', 'tpmmmc32', 'tftpclient', 'taskschdmsc32', 'servicesmmc32', 'sendmail',
 'rdmaping', 'lusrmgr32', 'la57', 'fsmgmt32', 'fontpreviewer32',
 'f46d4000-fd22-4db4-ac8e-4e1ddde828fe', 'eudcedit', 'certmgr32', 'azman32',
]

d = json.load(open(ROOT / 'preset/picxy-beta.json'))
s = (ROOT / 'tools/ISO-Build-Rules.html').read_text()
i = s.index('const DATA = {'); j = s.index('\n\nconst LV =', i)
DATA = json.loads(s[i + len('const DATA = '):j].rstrip().rstrip(';'))
meta = {c['id']: c for c in DATA['comps']}

lvl0_not = list(LVL0_NOT)
if len(lvl0_not) != 136 or len(set(lvl0_not)) != 136:
    print('frozen level-0 list is not 136 unique ids'); sys.exit(1)
preset_ids = set(d['removeComponents'])
bad = [c for c in lvl0_not if c not in preset_ids]
if bad:
    print('frozen ids missing from preset:', bad); sys.exit(1)
bad = [c for c in lvl0_not if c in meta and meta[c]['lvl'] != 0]
if bad:
    print('frozen ids not level-0:', bad); sys.exit(1)

# ---------------------------------------------------------------- dispositions
# applied: id -> [(kind, target), ...]
A = {
 'lcu': [('dir', r'Windows\SoftwareDistribution')],
 'sysprep': [('dir', r'Windows\System32\Sysprep')],
 'screensavers': [('file', r'Windows\System32\*.scr'), ('file', r'Windows\SysWOW64\*.scr')],
 'performancerecorder': [('file', r'Windows\System32\wpr.exe')],
 'isoburn': [('file', r'Windows\System32\isoburn.exe')],
 'eudcedit': [('file', r'Windows\System32\eudcedit.exe')],
 'remoteassistance': [('file', r'Windows\System32\msra.exe')],
 'pktmon': [('file', r'Windows\System32\pktmon.exe')],
 'langimejp': [('file', r'Windows\System32\InputMethod\*jp*')],
 'appv': [('file', r'Windows\System32\AppV*')],
 'uev': [('file', r'Windows\System32\Uev*')],
 'asimov': [('file', r'Windows\System32\Asimov*')],
 'srumon': [('dir', r'Windows\System32\sru'), ('file', r'Windows\System32\srum*')],
 'wcn': [('file', r'Windows\System32\Wcn*')],
 'dvdplay': [('file', r'Windows\System32\dvdplay*')],
 'desktopimgdownldr': [('file', r'Windows\System32\DesktopImgDownldr*')],
 'laps': [('file', r'Windows\System32\laps*')],
 'folderredirection': [('file', r'Windows\System32\fdeploy*')],
 'mobilepc_location': [('file', r'Windows\System32\location*')],
 'mmga': [('file', r'Windows\System32\mmga*')],
 'hbaapi': [('file', r'Windows\System32\hba*')],
 'filerevocationmanager': [('file', r'Windows\System32\*FileRevocation*')],
 'embeddedmode': [('file', r'Windows\System32\*EmbeddedMode*')],
 'devicepicker': [('file', r'Windows\System32\DevicePicker*')],
 'desktopactivitymoderator': [('file', r'Windows\System32\dam.dll')],
 'accountscontrol': [('file', r'Windows\System32\AccountsControl*')],
 'tftpclient': [('file', r'Windows\System32\tftp*')],
 'sendmail': [('file', r'Windows\System32\sendmail*')],
 'rdmaping': [('file', r'Windows\System32\rdmaping*')],
 'skypeortc': [('file', r'Windows\System32\skype*'), ('file', r'Windows\System32\ortc*')],
 'sharemediacpl': [('file', r'Windows\System32\ShareMedia*')],
 'sharedpc': [('file', r'Windows\System32\SharedPc*')],
 'payments': [('file', r'Windows\System32\Payment*')],
 'opclib': [('file', r'Windows\System32\opc*')],
 'mobiledevicemanagement': [('svc', 'DmEnrollmentSvc=4'), ('file', r'Windows\System32\mdm*')],
 'dmenrollmentsvc': [('svc', 'DmEnrollmentSvc=4')],
 'hwsupport_internetprintingclient': [('file', r'Windows\System32\httpprint*')],
 'ndiscap': [('file', r'Windows\System32\ndiscap*')],
 'mobilepc_networkprojection': [('file', r'Windows\System32\netproj*')],
 'deviceupdatecenter': [('file', r'Windows\System32\DeviceUpdate*')],
 'projfs': [('file', r'Windows\System32\prj*')],
 # 32-bit side (only SysWOW64 is touched - the x64 copies stay)
 'azman32': [('file', r'Windows\SysWOW64\azman*')],
 'certmgr32': [('file', r'Windows\SysWOW64\certmgr*')],
 'compmgmt32': [('file', r'Windows\SysWOW64\compmgmt*')],
 'eventviewer32': [('file', r'Windows\SysWOW64\eventvwr*')],
 'fsmgmt32': [('file', r'Windows\SysWOW64\fsmgmt*')],
 'lusrmgr32': [('file', r'Windows\SysWOW64\lusrmgr*')],
 'tpmmmc32': [('file', r'Windows\SysWOW64\tpm*')],
 'imapiv232': [('file', r'Windows\SysWOW64\imapi*')],
 'pickerhost32': [('file', r'Windows\SysWOW64\pickerhost*')],
 'windows.devicesflow32': [('file', r'Windows\SysWOW64\devicesflow*'), ('file', r'Windows\SysWOW64\deviceflow*')],
 'targetedcontent32': [('file', r'Windows\SysWOW64\targetedcontent*')],
 'fontpreviewer32': [('file', r'Windows\SysWOW64\fontview.exe')],
 'taskschdmsc32': [('file', r'Windows\SysWOW64\taskschd.msc')],
 'servicesmmc32': [('file', r'Windows\SysWOW64\services.msc')],
 'wfmmc32': [('file', r'Windows\SysWOW64\wf.msc')],
 # services (root: Start=4; absent service = ok, gated)
 'winrm': [('svc', 'WinRM=4')],
 'fciclient': [('svc', 'SRMSVC=4')],
 'peertopeer': [('svc', 'pnrpsvc=4')],
 'offlinefiles': [('svc', 'CscService=4')],
 'iscsi': [('svc', 'msiscsi=4')],
 'wwanautoconfig': [('svc', 'WwanSvc=4')],
 'branchcacheclient': [('svc', 'PeerDistSvc=4')],
 'hwsupport_telephony': [('svc', 'TapiSrv=4')],
 'hwsupport_infrared': [('svc', 'irmon=4')],
 'embeddedexperience': [('svc', 'EmbedController=4')],
 'ias': [('svc', 'IAS=4')],
 'remoteaccessservice': [('svc', 'RemoteAccess=4'), ('svc', 'RasAuto=4')],
 'rasauto': [('svc', 'RasAuto=4')],
 'tzautoupdate': [('svc', 'tzautoupdate=4')],
 'messagingsvc': [('svc', 'MessagingService=4')],
 'dcsvc': [('svc', 'dcsvc=4')],
 'entappsvc': [('svc', 'entappsvc=4')],
 'lpasvc': [('svc', 'lpasvc=4')],
 'location': [('svc', 'lfsvc=4')],
 'retaildemo': [('svc', 'RetailDemo=4'), ('dir', r'Windows\RetailDemo'),
                ('dir', r'ProgramData\Microsoft\Windows\RetailDemo')],
 'pushtoinstall': [('svc', 'PushToInstall=4')],
 'phonesvc': [('svc', 'PhoneSvc=4')],
 'dmwappushsvc': [('svc', 'dmwappushservice=4')],
 # appx / system apps
 'copilotpwa': [('appx', 'Microsoft.Copilot')],
 'flipgridpwa': [('appx', 'Microsoft.Flipgrid')],
 'microsoft.windows.callingshellapp': [('appx', 'Microsoft.Windows.Call')],
 'microsoft.windows.parentalcontrols': [
     ('appx', 'Microsoft.Windows.ParentalControls'),
     ('appx', 'MicrosoftCorporationII.MicrosoftFamily'),
     ('sysapp', '*ParentalControls*'),
     ('dir', r'ProgramData\Microsoft\Windows\ParentalControls'),
     ('svc', 'WpcMonSvc=4')],
 'microsoft.windows.secureassessmentbrowser': [
     ('appx', 'Microsoft.Windows.SecureAssessmentBrowser'),
     ('sysapp', '*SecureAssessmentBrowser*')],
 'microsoft.windows.printqueueactioncenter': [
     ('appx', 'Microsoft.Windows.PrintQueueActionCenter'),
     ('sysapp', '*PrintQueueActionCenter*')],
 'windows.cbspreview': [('appx', 'Microsoft.Windows.CBSPreview'), ('sysapp', '*CBSPreview*')],
 'startexperiencesapp': [('appx', 'Microsoft.Windows.StartExperiencesApp'),
                         ('sysapp', '*StartExperiencesApp*')],
 'mixedreality': [('appx', 'Microsoft.MixedReality.Portal'),
                  ('appx', 'Microsoft.Windows.HolographicFirstRun'),
                  ('sysapp', '*HolographicFirstRun*'), ('sysapp', '*MixedReality*')],
 'printworkflow': [('appx', 'Microsoft.Windows.PrintWorkflow'), ('sysapp', '*PrintWorkflow*')],
 'print3d32': [('appx', 'Microsoft.Print3D')],
 'mapcontrol': [('appx', 'Microsoft.WindowsMaps')],
 'outlookpwa': [('appx', 'Microsoft.OutlookForWindows')],
 'exchangeactivesync': [('appx', 'microsoft.windowscommunicationsapps')],
 # scheduled task
 'diskdiagnosis': [('task', r'Microsoft\Windows\DiskDiagnostic')],
 # already handled by an existing phase / config
 'microsoft.windows.contentdeliverymanager': [('phase', 'phase 45 spotlight payload removal')],
 'wallpaperdefault': [('phase', 'phase 45 Windows\\Web removal')],
 'winocr': [('cap', 'Language.OCR~~~en-US')],  # capability name, not an optional feature (build-22 fix)
}

EXCL = {
 'rdpserver': 'preset compatibility.keep = RDPServer',
 'rdpserverlic': 'preset compatibility.keep = RDPServer',
 'remoteactivex32': 'RDP client ActiveX dependency (mstsc)',
 'remoteportredirector': 'RDS stack - RDPServer keep',
 'remotefx': 'RDS graphics - RDPServer keep',
 'rascmd': 'RAS/VPN command line - VPN safety',
 'tabletpc': 'preset compatibility.keep = Recommended-Tablet',
 'tabletextservice': 'preset compatibility.keep = Recommended-Tablet',
 'nettopology': 'preset compatibility.keep = NetworkDiscovery',
 'stici': 'preset compatibility.keep = Scanning (WIA)',
 'wifinetworkmanager': 'preset compatibility.keep = WLAN',
 'wificloudstore': 'preset compatibility.keep = WLAN',
 'cloudnotifications': 'USER RULE: Windows notifications must keep working',
 'cloudid': 'Store sign-in / Activation cloud identity dependency',
 'aarsvc': 'USER RULE: AppReadiness agent - payload/service removal hangs first logon (build-29 black screen)',
}

DEFER = {
 'perftools': 'payload unknown - perfmon (lvl1) must stay functional',
 'kerneldebug': 'kernel-level binaries - needs image inventory first',
 'la57': 'ntdll/kernel level - never touch',
 'f46d4000-fd22-4db4-ac8e-4e1ddde828fe': 'unknown GUID component - needs inventory',
 'nfc': 'DriverStore driver stack - needs pnputil-aware pass',
 'ndu': 'DriverStore (ndu.sys)',
 'ndisimplat': 'NDIS driver stack',
 'photocodec32': 'WIC codec name unknown (WindowsCodecs.dll risk)',
 'smsrouter': 'service/file name unknown (sms* glob would hit smss.exe)',
 'firstlogonanim': 'OOBE keep + payload unknown',
 'commmc32': 'COM+ console file name unknown (comsvcs.dll risk)',
 'textprediction': 'typing suggestions - mechanism unknown',
 'devicesync': 'Sync Framework payload unknown',
 'deviceexperience': 'payload unknown',
 'enterprisedataprotection': 'policy-based (EDP/WIP) - no file/service known',
 'clouddesktop': 'payload unknown',
 'audit': 'auditpol.exe must stay - payload unknown',
 'universalprintsvc': 'service name unknown',
 'sustainabilityservice': 'service name unknown',
 'smartworkflows': 'payload unknown',
 'sleepstudy': 'powercfg must stay - payload unknown',
 'rotationmanager': 'service name unknown',
 'reliabilityanalysis': 'payload unknown',
 'proximity': 'payload unknown',
}

# extras driven by the user's notes (family / backup) and known gaps
EXTRA_APPX   = ['WindowsBackup']
EXTRA_SYSAPP = ['*WindowsBackup*']
EXTRA_SVC    = ['BcastDVRUserService=4', 'WpcMonSvc=4', 'fhsvc=4', 'VSS=4', 'swprv=4']
EXTRA_FEAT   = ['Printing-XPSServices-Features']          # level-0 feature from the risk report
EXTRA_PAYLOAD = [r'Windows\System32\sdclt.exe', r'Windows\System32\wbadmin.exe']  # Backup and Restore
KEEP_SVC_EXTRA = ['WpnService', 'WpnUserService']         # USER RULE: notifications must work

# ---------------------------------------------------------------- coverage check
missing = [c for c in lvl0_not if c not in A and c not in EXCL and c not in DEFER]
if missing:
    print('MISSING DISPOSITION:', missing); sys.exit(1)

applied = [c for c in lvl0_not if c in A]
covered_ids = [c for c in applied if any(k == 'phase' or
               (k, t) in [('feat', 'Language.OCR~~~en-US')] for k, t in A[c])
               or c in ('outlookpwa', 'print3d32', 'mapcontrol', 'pushtoinst',
                        'phonesvc', 'dmwappushsvc', 'location', 'retaildemo',
                        'exchangeactivesync', 'contentdeliverymanager', 'wallpaperdefault', 'winocr')]
print(f'level-0 not applied : {len(lvl0_not)}')
print(f'  -> applied now    : {len([c for c in applied if c not in ("microsoft.windows.contentdeliverymanager","wallpaperdefault","winocr")])}')
print(f'  -> pre-covered    : {len([c for c in applied if c in ("microsoft.windows.contentdeliverymanager","wallpaperdefault","winocr")])}')
print(f'  -> excluded       : {len([c for c in lvl0_not if c in EXCL])}')
print(f'  -> deferred       : {len([c for c in lvl0_not if c in DEFER])}')

# ---------------------------------------------------------------- 1) ledger
lines = [
 '# PICXY-OS 11 :: preset ledger - NTLite level-0 (completely safe) components',
 '# format: id | kind | target | note',
 '#   kind: appx sysapp cap pkg svc task feat dir file phase',
 '#   phase = handled by a hardcoded step of an existing phase (no config entry)',
 '#   every non-phase target MUST exist in its config file (gate: phase 58)',
 '# source: preset/picxy-beta.json removeComponents, level from tools/ISO-Build-Rules.html',
 f'# applied={len(applied)} excluded={len([c for c in lvl0_not if c in EXCL])} deferred={len([c for c in lvl0_not if c in DEFER])} total_level0={len(lvl0_not)}',
 '#',
 '# --- EXCLUDED (preset compatibility.keep / user rules) ---',
]
for cid in sorted(EXCL):
    if cid in lvl0_not:
        lines.append(f'# EXCLUDED {cid} | {EXCL[cid]}')
lines.append('#')
lines.append('# --- DEFERRED (needs the image inventory from the next build) ---')
for cid in sorted(DEFER):
    if cid in lvl0_not:
        lines.append(f'# DEFERRED {cid} | {DEFER[cid]}')
lines.append('#')
lines.append('# --- APPLIED ---')
for cid in sorted(applied):
    for kind, target in A[cid]:
        note = ''
        if cid in ('microsoft.windows.parentalcontrols',):
            note = 'user rule: family fully removed'
        lines.append(f'{cid} | {kind} | {target} | {note}')
lines.append('#')
lines.append('# --- user rules (family/backup/notifications) - non-component commitments ---')
lines.append('family-backup | appx | WindowsBackup | user rule: backup fully removed')
for t in EXTRA_SVC:
    if t.startswith('WpcMonSvc'):
        lines.append(f'family | svc | {t} | user rule: family fully removed')
    elif t in ('fhsvc=4', 'VSS=4', 'swprv=4'):
        lines.append(f'backup | svc | {t} | user rule: backup fully removed')
    elif t == 'BcastDVRUserService=4':
        lines.append(f'bcastdvr | svc | {t} | preset servicesDisable gap')
for t in EXTRA_PAYLOAD:
    lines.append(f'backup | file | {t} | user rule: backup fully removed')
for w in KEEP_SVC_EXTRA:
    lines.append(f'notifications | keep | {w} | user rule: windows notifications must work')
(CFG / 'Remove-Components.txt').write_text('\n'.join(lines) + '\n', encoding='utf-8')
print('wrote config/Remove-Components.txt :', len([l for l in lines if l and not l.startswith('#')]), 'entries')

# ---------------------------------------------------------------- 2) mechanism files
KIND_FILE = {
 'appx': 'Remove-Appx.txt', 'sysapp': 'SystemApps-Remove.txt', 'cap': 'Remove-Capabilities.txt',
 'pkg': 'Remove-Package-Tokens.txt', 'svc': 'Services-Disable.txt',
 'task': 'ScheduledTasks-Remove.txt', 'feat': 'Remove-Features.txt',
 'dir': 'Remove-Payloads.txt', 'file': 'Remove-Payloads.txt',
 'keep': 'Keep-Services.txt',
}

def append_unique(fname, targets):
    p = CFG / fname
    have = {l.strip().lower() for l in p.read_text(encoding='utf-8').splitlines()
            if l.strip() and not l.strip().startswith('#')}
    seen = set(have)
    add = []
    for t in targets:
        if t.lower() in seen:
            continue
        seen.add(t.lower())
        add.append(t)
    if add:
        with p.open('a', encoding='utf-8') as f:
            if p.read_text(encoding='utf-8').splitlines()[-1].strip():
                f.write('\n')
            f.write('\n'.join(add) + '\n')
    return add

# collect from ledger semantics (ids) + extras
by_kind = {}
for cid in applied:
    for kind, target in A[cid]:
        if kind == 'phase':
            continue
        by_kind.setdefault(kind, []).append(target)
for t in EXTRA_APPX:   by_kind.setdefault('appx', []).append(t)
for t in EXTRA_SYSAPP: by_kind.setdefault('sysapp', []).append(t)
for t in EXTRA_SVC:    by_kind.setdefault('svc', []).append(t)
for t in EXTRA_FEAT:   by_kind.setdefault('feat', []).append(t)
for t in EXTRA_PAYLOAD:by_kind.setdefault('file', []).append(t)

# Remove-Payloads.txt gets a fresh header (it is new)
payload_targets = []
for t in by_kind.get('dir', []) + by_kind.get('file', []):
    if t not in payload_targets:
        payload_targets.append(t)
pl_header = [
 '# PICXY-OS 11 :: component payload - root deletion list (phase 45 executes, phase 58 gates)',
 '# one relative path per line; * and ? wildcards allowed in the last segment',
 '# a line that matches nothing in the image is fine (absent = gone); a line that',
 '# matches but cannot be deleted = WARN = build stops.',
]
(CFG / 'Remove-Payloads.txt').write_text(
    '\n'.join(pl_header + payload_targets) + '\n', encoding='utf-8')
print('wrote config/Remove-Payloads.txt  :', len(payload_targets), 'targets')

report = {}
for kind, fname in KIND_FILE.items():
    if kind in ('dir', 'file'):
        continue  # written above
    added = append_unique(fname, by_kind.get(kind, []))
    report[fname] = added
for fname, added in report.items():
    print(f'appended to {fname}: {len(added)} -> {added if len(added) <= 6 else added[:6] + ["..."]}')

# Keep-Services (notifications protection)
append_unique('Keep-Services.txt', KEEP_SVC_EXTRA)
print('Keep-Services.txt += ', KEEP_SVC_EXTRA)

# ---------------------------------------------------------------- 3) self-check (same as gate 58)
bad = []
cache = {}
for line in (CFG / 'Remove-Components.txt').read_text(encoding='utf-8').splitlines():
    line = line.strip()
    if not line or line.startswith('#'):
        continue
    parts = [p.strip() for p in line.split('|', 3)]
    if len(parts) < 3:
        bad.append('bad line: ' + line); continue
    cid, kind, target = parts[0], parts[1].lower(), parts[2]
    if kind == 'phase':
        continue
    fname = KIND_FILE.get(kind)
    if not fname:
        bad.append(f'{cid}: unknown kind {kind}'); continue
    if fname not in cache:
        cache[fname] = {l.strip().lower() for l in (CFG / fname).read_text(encoding='utf-8').splitlines()
                        if l.strip() and not l.strip().startswith('#')}
    if target.lower() not in cache[fname]:
        bad.append(f'{cid} -> {target} missing from {fname}')
if bad:
    print('SELF-CHECK FAILED:'); [print('  ', b) for b in bad]; sys.exit(1)
print('self-check OK: every ledger target is present in its config file')
