# RSOS — Custom LineageOS-Based Firmware & Rooted Ecosystem (`onclite`)

**RSOS** is a customized, pre-rooted Android 12 distribution built on top of **LineageOS 19.1** for the **Xiaomi Redmi Y3 (`onclite`)**. It is designed as a self-provisioning developer environment that restores full Magisk root access, terminal tooling, and custom system utilities automatically after a full `Format Data` factory reset—without requiring PC tethering or manual ADB sideloading.

---

## Core System Modifications

* **Rebranded System UI & Setup Flow:** Customized core LineageOS system components (`Settings`, `SetupWizard`, `LineageParts`, launcher, and `build.prop`) with RSOS branding while preserving Android 12 SELinux contexts, `resources.arsc` alignment, and gesture navigation bindings.
* **Custom Boot & Recovery:** Ships with a custom RSOS boot animation, a Magisk-patched `boot.img`, and **OrangeFox Recovery** (`recovery.img`) bundled into a reproducible flashable image archive.
* **Zero-Touch Post-Reset Provisioning:** Uses a privileged system receiver (`com.rsos.bootstrap` in `/system/priv-app/`) whitelisted via `privapp-permissions` XML to detect Magisk's stub binary on `BOOT_COMPLETED` (after SetupWizard finishes) and silently install the full offline Magisk APK via Android's `PackageInstaller` session API.
* **Pre-Bundled CLI Environment:** Includes **Termux** pre-integrated as a system application so local shell, Git, and Python workflows are immediately available on first boot.

---

## RSOS Ecosystem Repositories

| Component | Repository | Role & Description |
| :--- | :--- | :--- |
| **Magisk Installer** | [RohitSingh-04/Magisk-Installer](https://github.com/RohitSingh-04/Magisk-Installer) | Privileged `/system/priv-app` `BroadcastReceiver` (`com.rsos.bootstrap`) that automatically upgrades Magisk's stub to the full offline APK after SetupWizard completes. |
| **RSOS Updater** | [RohitSingh-04/RSOS-Updater](https://github.com/RohitSingh-04/RSOS-Updater) | Dedicated app updater client for delivering updates to RSOS Browser, File Explorer, Updater itself, and optional modules like SSH Manager. |
| **SSH Manager** | [RohitSingh-04/SSH-Manager](https://github.com/RohitSingh-04/SSH-Manager) | Native Java root application (`com.rsos.sshmanager`) for one-tap OpenSSH (`sshd`) daemon management, SSH key setup, port configuration, and logs without CLI commands. |
| **Dual-Instance Browser** | [RohitSingh-04/Browser](https://github.com/RohitSingh-04/Browser) | Privacy-focused custom browser featuring two isolated browser instances for separated sessions. |
| **Root File Explorer** | [RohitSingh-04/FileExplorer](https://github.com/RohitSingh-04/FileExplorer) | Forked and modified open-source file manager deployed as a `/system` app with `REQUEST_INSTALL_PACKAGES` support for direct APK installation. |

---

## Partition & Directory Layout

* `/system/priv-app/Bootstrap/Bootstrap.apk` — Privileged post-boot Magisk provisioning service (`com.rsos.bootstrap`)
* `/system/etc/permissions/privapp-permissions-bootstrap.xml` — Android 12 `INSTALL_PACKAGES` permission whitelist
* `/system/etc/magisk_install.apk` — Offline full Magisk package installed into user space after setup
* `/system/app/` — Pre-installed Termux, modified Root File Explorer, Dual-Instance Browser, and RSOS Updater
* `/system/media/bootanimation.zip` — Custom RSOS boot animation

---

## Flashing Instructions (OrangeFox Recovery)

1. Boot the Redmi Y3 (`onclite`) into **OrangeFox Recovery**.
2. Wipe **Dalvik / ART Cache**, **Cache**, **System**, and **Data** (or perform **Format Data** if coming from another ROM).
3. Flash the RSOS release `.zip` from internal storage or microSD.
4. Reboot to **System** and complete the initial RSOS setup screens.
5. Wait ~5–10 seconds after reaching the home screen—`Magisk-Installer` will automatically install the full Magisk app over the stub in the background.
6. Open **RSOS Updater** to install **SSH Manager** or pull the latest updates for bundled RSOS apps.

---

## Disclaimer

This firmware and its companion root utilities are built specifically for the **Xiaomi Redmi Y3 (`onclite`)**. Always maintain a full partition backup (`boot`, `system`, `recovery`, `vendor`) in OrangeFox Recovery before flashing.
