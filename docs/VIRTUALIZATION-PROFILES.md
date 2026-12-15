# PICXY-OS 11 · Virtualization profiles

Three build profiles. Everything below is a real switch inside the image (DISM feature + BCD + registry).

## Matrix

| Item | Category | 1 · No VM | 2 · Android emulators (LDPlayer / BlueStacks) | 3 · Full hypervisor |
|---|---|---|---|---|
| `Microsoft-Hyper-V-All` (420 MB) | Hypervisor | ⛔ removed | ⛔ removed (VirtualBox engine inside LDPlayer needs raw VT-x) | ✅ installed |
| `HypervisorPlatform` / WHPX (90 MB) | Hypervisor API | ⛔ removed | ⚠️ optional – only for BlueStacks **Hyper-V build** / VB7 / Android Studio | ✅ installed |
| `VirtualMachinePlatform` / VMP (120 MB) | Light VM platform | ⛔ removed | ⛔ removed | ✅ installed |
| `bcdedit hypervisorlaunchtype` | Boot | `off` | `off` | `auto` |
| VBS · HVCI (Memory Integrity) | Security hypervisor | ⛔ off | ⛔ best kept off (5–15 % fps) | ⚠️ your call |
| Credential Guard | Security hypervisor | ⛔ off | ⛔ off | ⚠️ optional |
| Windows Sandbox `Containers-DisposableClientVM` (300 MB) | Guest OS | ⛔ removed | ⛔ removed | ✅ installed |
| `Containers` (80 MB) | Guest OS | ⛔ removed | ⛔ removed | ✅ installed |
| App Guard (120 MB) | Guest OS | ⛔ removed | ⛔ removed | ⚠️ optional |
| WSL `Subsystem-Linux` (240 MB) | Subsystem | ⛔ removed | ⛔ removed | ✅ installed |
| WSA (Android subsystem) | Subsystem | — n/a on 22621 | — n/a | — n/a |
| App-V · UE-V · MSIX tool | App virtualization | ⛔ removed | ⛔ removed | ⛔ removed |
| RDPServer · RemoteFX · RemoteAssist · RDC | VDI | ⛔ removed | ⛔ removed | ⛔ removed |
| Hyper-V vSwitch · HNS · WSL NAT | Network virt | — gone with Hyper-V | — gone | ✅ installed with the platform |
| RDP Client (`rdpclient32` / mstsc) | Remote access | ✅ kept | ✅ kept | ✅ kept |

## Summary

| | 1 · No VM | 2 · Emulators | 3 · Full hypervisor |
|---|---|---|---|
| ISO effect | smallest (−1.0 GB vs full) | −0.8 GB | baseline (largest) |
| LDPlayer 9 | ❌ won't start (VT not exposed) | ✅ best case | ⚠️ slow / glitches (Hyper-V owns VT) |
| BlueStacks 5 | ❌ | ✅ VirtualBox build · ⚠️ Hyper-V build needs WHPX | ✅ Hyper-V build |
| Android Studio AVD | ❌ | ⚠️ needs WHPX | ✅ |
| VMware Workstation | ❌ | ✅ fastest (VT free) | ⚠️ needs Hyper-V-compatible build |
| VirtualBox 7 | ❌ | ✅ fastest | ⚠️ slow, needs WHPX |
| Windows Sandbox / Docker / WSL2 | ❌ | ❌ | ✅ |
| Gaming fps | best | best | −2 to −15 % (VBS + hypervisor) |

## Per-profile commands (already wired in the pipeline)

**1 · No VM**
```
Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -Remove -NoRestart
Disable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -Remove -NoRestart
Disable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -Remove -NoRestart
Disable-WindowsOptionalFeature -Online -FeatureName Containers -Remove -NoRestart
Disable-WindowsOptionalFeature -Online -FeatureName Containers-DisposableClientVM -Remove -NoRestart
Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -Remove -NoRestart
bcdedit /set hypervisorlaunchtype off
reg add "HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" /v Enabled /t REG_DWORD /d 0 /f
```

**2 · Android emulators**
```
Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -Remove -NoRestart
Disable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -Remove -NoRestart
bcdedit /set hypervisorlaunchtype off
:: BIOS/UEFI: Intel VT-x / AMD-V + SVM MUST be on
:: BlueStacks Hyper-V build only: enable HypervisorPlatform instead of Hyper-V-All
```

**3 · Full hypervisor**
```
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -All -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -All -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName Containers-DisposableClientVM -All -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -All -NoRestart
bcdedit /set hypervisorlaunchtype auto
```

## P1 vs P2 — the only real difference

| | P1 · remove payload | P2 · keep payload, hypervisor off | P3 · full |
|---|---|---|---|
| Hyper-V / WHPX / VMP files in the image | ❌ deleted | ✅ present, disabled | ✅ installed |
| Hypervisor running | ❌ off | ❌ off | ✅ auto |
| VBS / HVCI | ❌ off | ❌ off | your call |
| LDPlayer / BlueStacks (VirtualBox) | ✅ same speed | ✅ same speed | ⚠️ slower |
| FPS / RAM at idle | 100 % / ~0 | 100 % / ~0 | 95-98 % / +150-300 MB |
| Image size | smallest | +~630 MB raw (~+250-350 MB in the LZMS ISO) | largest |
| Can you enable VMs later? | ❌ needs a rebuild | ✅ one click, offline | ✅ already on |

So: **P1 and P2 run identically**. P2 only buys you the option to switch to VMs later
without rebuilding the ISO; P1 buys you the smaller image.
