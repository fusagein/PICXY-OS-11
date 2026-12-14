# Desktop vs laptop

One image, two machines. These are the differences to be aware of (the beta is desktop-tuned).

| Setting | Desktop | Laptop | Beta behaviour |
|---|---|---|---|
| Power plan | High performance | Balanced | **High performance** (battery drain) |
| Hibernate | removed | reduced (`powercfg -h -size 40`) | **removed** |
| CompactOS | on (SSD) | on (SSD) | **not in beta** |
| BitLocker | optional | recommended | **removed** — no disk encryption at all |
| Windows Hello | optional | convenient | **removed** |
| iGPU driver | optional | **required** | not bundled (use `pnputil`) |
| Wi-Fi driver | usually inbox | often missing | not bundled (use `pnputil`) |

## Practical notes

- **No Windows Update** means no driver delivery: keep a `Drivers` folder on the USB and run
  `pnputil /add-driver D:\Drivers\*.inf /subdirs /install` after install.
- **No hibernate** on a laptop means Modern Standby (S0) sleep drains the battery; shut down instead of closing the lid.
- **No encryption** means a stolen laptop is readable — set an account password before leaving the house.
- Sleep/lid behaviour: `powercfg /change standby-timeout-ac 15`, `powercfg /change standby-timeout-dc 5`.

A dedicated `laptop` profile is on the roadmap: keep hibernate (reduced), switch to Balanced, keep biometrics optional, force `PreventDeviceEncryption=1`.
