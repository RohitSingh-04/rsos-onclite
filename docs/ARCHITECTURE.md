# RSOS System Architecture (`onclite`)

**RSOS** is engineered to survive full `/data` wipes (`Format Data`) as a self-provisioning Android 12 (LineageOS 19.1) environment on the **Xiaomi Redmi Y3 (`onclite`)**. Rather than relying on mutable `/data` state or manual post-flash ADB commands, all core tooling, root hooks, and provisioning agents reside on immutable system and boot partitions.

---

## 1. Partition & Storage Topology

| Partition | Key Artifacts | Persistence Across `Format Data` |
| :--- | :--- | :--- |
| **`boot`** | Linux kernel + Magisk-patched `ramdisk` (`magiskinit` & stub daemon) | **Persists** — provides root daemon (`su`) from early boot |
| **`recovery`** | OrangeFox Recovery (`recovery.img`) | **Persists** — enables direct partition backup, flashing, and terminal access |
| **`system`** | Rebranded LineageOS 19.1 framework, `SetupWizard`, `Settings`, `Bootstrap.apk`, pre-installed `/system/app/` APKs, `magisk_install.apk`, `bootanimation.zip` | **Persists** — read-only system image survives user data wipes |
| **`vendor`** | Qualcomm SDM632 HALs, blobs, and firmware configuration | **Persists** — hardware abstraction layer |
| **`userdata` (`/data`)** | User-installed apps (upgraded Magisk manager, SSH Manager), Termux `$HOME` bootstrap, app databases | **Wiped on reset** — automatically re-provisioned on next boot |

---

## 2. Zero-Touch Post-Reset Provisioning Flow

On Android 12, early `init` shell scripts (`u:r:init:s0`) cannot invoke `pm install` over Binder due to strict SELinux domain isolation, and `system_server` blocks direct package installs from `/sdcard`. RSOS solves this cleanly in user-space framework context:

1. **Early Boot (`boot.img`):** Magisk's patched ramdisk initializes `magiskd` and exposes the root interface and Magisk stub app.
2. **System Server Startup (`PackageManagerService`):**
   - Loads `/system/priv-app/Bootstrap/Bootstrap.apk` (`com.rsos.bootstrap`), built with uncompressed `resources.arsc` (`noCompress += "arsc"`) to satisfy Android 12 `/system` APK alignment rules.
   - Reads `/system/etc/permissions/privapp-permissions-bootstrap.xml` and grants `android.permission.INSTALL_PACKAGES` without triggering `ro.control_privapp_permissions=enforce` bootloops.
3. **First-Boot Setup (`SetupWizard`):** The rebranded RSOS SetupWizard runs on initial boot; `Bootstrap` defers installation until user setup completes (`USER_SETUP_COMPLETE` / `BOOT_COMPLETED`).
4. **Silent Magisk Installation (`Magisk-Installer`):**
   - `Bootstrap`'s `BroadcastReceiver` triggers after setup finishes and verifies whether the full Magisk manager (`com.topjohnwu.magisk`) is installed in `/data/app/`.
   - It opens an Android `PackageInstaller.Session`, streams `/system/etc/magisk_install.apk` directly into the session, and commits the install silently using its whitelisted `INSTALL_PACKAGES` privilege.
5. **Environment Completion:**
   - Opening Magisk prompts once to finalize environment setup and reboot.
   - Pre-bundled **Termux**, **FileExplorer**, and **Browser** are immediately usable from `/system/app/`, while **RSOS-Updater** delivers on-demand updates and optional modules such as **SSH-Manager**.

---

## 3. Component Interaction Map

```text
+-------------------------------------------------------------------+
|                        boot.img (Magisk)                          |
|                 Kernel + magiskinit + su daemon                   |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                     system.img (Android 12)                       |
|                                                                   |
|  /system/priv-app/Bootstrap/Bootstrap.apk  <--- privapp XML       |
|         |                                                         |
|         |  (streams /system/etc/magisk_install.apk                |
|         |   via PackageInstaller.Session post-SetupWizard)        |
|         v                                                         |
|  [User Space: Full Magisk Manager Installed in /data/app]         |
|                                                                   |
|  /system/app/                                                     |
|   ├── Termux           (Local CLI, Python, Git environment)       |
|   ├── FileExplorer     (System file manager + APK installer)      |
|   ├── Browser          (Dual-instance isolated web browser)       |
|   └── RSOS-Updater     (Self-updating OTA app client)             |
|            |                                                      |
|            +--> Installs / Updates: SSH-Manager (com.rsos.sshmanager)
+-------------------------------------------------------------------+
```

---

## 4. Modular Repository Breakdown

- **[`RSOS-onclite`](https://github.com/RohitSingh-04/RSOS-onclite):** Umbrella firmware repository containing partition dump/pack scripts, Edify installer metadata, permission whitelists, and release artifacts.
- **[`Magisk-Installer`](https://github.com/RohitSingh-04/Magisk-Installer):** Privileged `com.rsos.bootstrap` receiver responsible for zero-touch Magisk APK provisioning after factory resets.
- **[`RSOS-Updater`](https://github.com/RohitSingh-04/RSOS-Updater):** Client application for checking, downloading, and installing updates for RSOS apps and optional tools.
- **[`SSH-Manager`](https://github.com/RohitSingh-04/SSH-Manager):** Root-powered OpenSSH (`sshd`) controller for one-tap SSH server toggling, key setup, port configuration, and log export.
- **[`Browser`](https://github.com/RohitSingh-04/Browser):** Custom Android browser supporting two isolated instances for separated browsing sessions.
- **[`FileExplorer`](https://github.com/RohitSingh-04/FileExplorer):** Modified open-source file manager deployed as a `/system` app with direct package installation capabilities.