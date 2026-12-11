# ECU_Win10_Workbench — Ubuntu Setup & Handoff Guide

**Updated:** 2026-12-12  
**Goal:** Build and maintain a clean, portable, high-performance Windows 10 Pro x64 VM on Ubuntu for automotive ECU diagnostics, flashing, and remapping tools.

---

## 1. Recommended VM Specifications (VMware Workstation / KVM)
- **VM Name:** `ECU_Win10_Workbench`
- **OS:** Windows 10 Pro x64 (22H2)
- **Recommended Resources:**
  - **RAM:** `6144 MB` (6 GB) to `8192 MB` (8 GB)
  - **vCPUs:** 2 to 4 cores
  - **Disk:** 60 GB Dynamic (`lsisas1068` SCSI / VirtIO on KVM), EFI firmware
- **Guest Account Convention:** Username `ecu` / Password `2020` (offline local account)
- **Hardware & Time Settings:**
  - Enable USB 2.0 (`ehci`) & USB 3.0 (`usb_xhci`) passthrough for J2534 / K+DCAN / programmer cables
  - Disable VMware host time sync (`tools.syncTime = "FALSE"` and `time.synchronize.* = "FALSE"`) so tools requiring fixed dates do not drift

---

## 2. Ready Assets on Shared / External Drive (`E:`)
Mount the drive containing these folders on Ubuntu before starting:
- **Windows 10 ISO:** `04_OS_ISOs/Win10_22H2_EnglishInternational_x64v1.iso`
- **VMware Tools ISO (Windows):** `04_OS_ISOs/VMware-tools-windows-11.0.5-15389592.iso`
- **Offline Runtimes (`02_Software/Runtimes_Offline/`):**
  - `7z-x64.exe` (7-Zip)
  - `vc_redist.x64.exe` (Visual C++ 2015–2022 x64)
  - `vc_redist.x86.exe` (Visual C++ 2015–2022 x86)
  - `dotnet8-desktop-x64.exe` (.NET 8.0 Desktop Runtime x64)
  - `dotnet8-desktop-x86.exe` (.NET 8.0 Desktop Runtime x86)
- **ECU Software Library:** `02_Software/` (contains `DaVinci 5in1`, `ECM_Titanium`, `BMW_Tools`, `Alex Flasher Full Version`, `HPTuners`, `LSuite 1.03`, `Checksum Corrector`, `LinOLS`, `Software Simplo 2025`, `StarFinder 2024`, etc.)
- **ECU Files / Dumps / Damos:** `01_ECU_Files/`

---

## 3. Included Scripts in `ecu-vm-setup/`
- `ECU_Win10.vmx` — Reference VMware Workstation config template (update `sata0:1.fileName` and `sharedFolder*.hostPath` for Ubuntu paths)
- `Setup_ECU_VM.cmd` — Maps `Z:` (`Software`) and `Y:` (`ECU_Files`), sets High Performance power plan, disables Sleep/Hibernate, disables `wuauserv`, and adds Windows Defender exclusions
- `Debloat_Win10_ECU.cmd` + `Debloat_Win10_ECU.ps1` — Removes 28 unnecessary UWP bloatware apps (Xbox, Cortana, Skype, OneNote, Weather, Maps, YourPhone, etc.), disables Consumer Features, and uninstalls OneDrive
- `Install_Runtimes_ECU.cmd` — Silent/passive offline installer for `7-Zip`, `VC++ 2015–2022 (x64 & x86)`, and `.NET 8.0 Desktop Runtime (x64 & x86)` from `C:\Temp\Runtimes\`

---

## 4. Ordered Setup Checklist on Ubuntu
1. **Create & Install Fresh VM on Ubuntu:**
   - Install **Windows 10 Pro x64** directly on Ubuntu (VMware Workstation or KVM/QEMU) using `04_OS_ISOs/Win10_22H2_EnglishInternational_x64v1.iso`.
   - Create local offline user `ecu` / `2020`.
2. **Install Guest Tools & Configure Shared Folders:**
   - Mount `04_OS_ISOs/VMware-tools-windows-11.0.5-15389592.iso` (or VirtIO guest tools if using KVM) and reboot.
   - Disconnect the Windows 10 / Tools ISOs afterward.
   - Point VMware Shared Folders `Software` -> `<ubuntu-mount>/02_Software` and `ECU_Files` -> `<ubuntu-mount>/01_ECU_Files`.
3. **Optimize & Debloat Windows:**
   - Copy `Setup_ECU_VM.cmd`, `Debloat_Win10_ECU.cmd`, and `Debloat_Win10_ECU.ps1` into `C:\Temp\` inside the guest (do not run elevated `.cmd` files directly from UNC `\\vmware-host\...` paths).
   - Run `Setup_ECU_VM.cmd` and `Debloat_Win10_ECU.cmd` as Administrator.
4. **Enable .NET 3.5 & Install Offline Runtimes:**
   - Enable `.NET Framework 3.5 (NetFx3)` offline from the Windows 10 ISO (`sources/sxs`):
     `dism /online /enable-feature /featurename:NetFx3 /All /LimitAccess /Source:<ISO_DRIVE>:\sources\sxs`
   - Copy `02_Software/Runtimes_Offline/*` into `C:\Temp\Runtimes\` inside the guest and run `Install_Runtimes_ECU.cmd` as Administrator.
   - Clean up `C:\Temp\` afterward.
5. **Take Clean Base Snapshot (Powered Off):**
   - Fully **Shut Down** the VM (`Shut Down`, never Suspend).
   - Take a clean powered-off snapshot named `Clean_ECU_Base` (0 GB RAM `.vmem` overhead).
6. **Install ECU / Tuning Software & Verify USB:**
   - Install needed tools from `02_Software/` (e.g., `ECM Titanium`, `DaVinci`, `LSuite`, `BMW_Tools`, `Alex Flasher`, `HPTuners`, `WinOLS` with a complete installer + activation).
   - Test USB passthrough on Ubuntu (`vboxusers` / udev permissions if needed) with your diagnostic/programming cable.

---

## 5. Important Storage Warning
- **Do NOT store VM virtual disks on the Windows `D:` partition:** During earlier disk merging/copying, `D:` exhibited hardware **CRC / bad sector errors (`Data error - cyclic redundancy check`)**. Keep VM images on a healthy drive/partition on Ubuntu or `E:`.
