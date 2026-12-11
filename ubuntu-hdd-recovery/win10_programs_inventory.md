# Win10 VM (`win10.qcow2`) — Complete Software & Tools Inventory

- **Source Image:** `/var/lib/libvirt/images/win10.qcow2` (`~31.4 GB` actual / `100 GB` virtual, 4 vCPUs, 8 GB RAM)
- **Extracted On:** 2026-12-11 (offline read-only inspection via `qemu-nbd`)

---

## 1. Main Automotive / ECU & Desktop Applications (Installed)

| Application | Version | Publisher | Install Date | Arch |
| :--- | :--- | :--- | :--- | :--- |
| **WinOLS** | `4.74.00` | EVC electronic | 2026-10-25 | x64 |
| **EVC Electronic GmbH (FTDIBUS) USB Driver** | `2.12.06` (`07/10/2015`) | EVC Electronic GmbH | — | x64 |
| **HP Tuners VCM Suite** | `5.2.3.0` | HP Tuners | 2026-11-08 | x64 |
| **FuelTech Vision** | `00.03.10.00` | FuelTech | — | x86 |
| **TunerPro** | `v5.00` (`500_10018`) | TunerPro | 2026-10-27 | x86 |
| **Hex Editor Neo** | — | HHD Software (Desktop shortcut + `hex-editor-neo.exe`) | — | — |
| **OpenSSL Light** | `3.4.0` | OpenSSL Win64 Installer Team | 2026-11-10 | x64 |
| **WinRAR** | `7.23.0` | win.rar GmbH | — | x64 |
| **Brave Browser** | `156.1.98.60` | Brave Software Inc | 2026-10-24 | x86 |
| **Microsoft Edge + WebView2** | `156.0.4314.42` | Microsoft Corporation | 2026-10-24 | x86 |

---

## 2. Portable Tools, Scripts & Files on Desktop (`C:\Users\visper\Desktop`)

- **WinOLS & Unlockers:**
  - `A-GOLDEN WinOLS 4.7` (+ `.rar`), `WinOLS 4.7.rar`, `winols/`
  - `WinOls file Unlock.exe`, `LinOLS.exe`
  - `BMW N20 - 2.0T-184HP-BOSCH MEV1746.ols`
  - `WinOLS (BMW N20 Engine (Original) - ).hex` & `.hex.converted`, `7982780B.hex`
- **BMW & Bosch Utilities:**
  - `BMW Dr. Gini B022` (E/F/G-Series fast diagnostics, folder + `.rar`)
  - `BMW Immo Off BTT EWS Deleter v1.1` (folder + `.rar`)
  - `Bosch ECU Database v0.3` (`BoschECUDatabase.exe` + folder + `.rar`)
  - `AutotunerFileConverter.exe`
  - `ecuisnv26.exe`
  - `seedkey/`
- **XDF to A2L Converter Scripts:**
  - `xdf/`
  - `xdf_to_a2l_winols_v3.1.2.py`, `INICIAR_XDF_A2L_v3.1.2.bat`, `INICIAR_XDF_A2L_v3.1.2.pyw`, `selftest_v3.1.2.py`
- **Installers on Desktop / Downloads:**
  - `Install_VisionFT_v00.03.10.00.exe`, `SetupTunerProFree_v500_10018.exe`, `VCM Suite.msi`, `hex-editor-neo.exe`
  - `windowsdesktop-runtime-5.0.17-win-x64.exe`, `windowsdesktop-runtime-8.0.33-win-x64.exe`
  - `Visual-C-Runtimes-All-in-One-Jun-2026` (`2005` through `2022/2026` x86 & x64)
  - `winrar-7-23-0.exe`, `BraveBrowserSetup-BRV040.exe`

---

## 3. Runtimes & Virtualization Drivers Installed

- **.NET Runtimes (x64):** `.NET 5.0.17` (Runtime + Windows Desktop Runtime) and `.NET 8.0.33` (Runtime + Windows Desktop Runtime)
- **Visual C++ Redistributables (x86 & x64):** `2005`, `2008`, `2010`, `2012`, `2013`, `2022 / v14 (14.51.36247)`, plus `Visual Studio 2010 Tools for Office Runtime (x64)`
- **KVM / QEMU Guest Drivers:** `Virtio-win-driver-installer 0.1.302`, `Virtio-win-guest-tools 0.1.302`, `QEMU guest agent 110.2.3`, `Spice Agent 0.10.5`, `Red Hat QXL controller 0.21.2.0`
