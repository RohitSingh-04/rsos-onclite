# RSOS System Modifications (`onclite`)

This document records the system-level changes made to RSOS compared with its LineageOS 19.1 (Android 12) base for the Xiaomi Redmi Y3 (`onclite`).

It is intended to provide release transparency, simplify maintenance, and help contributors identify which components are added, modified, replaced, or provisioned after first boot.

> **Maintenance rule:** Update this document whenever a release adds, removes, replaces, or materially changes a system component. Record exact APK versions, source commits, and hashes for each published build where available. Do not treat the examples below as a substitute for checking the actual release ZIP.

---

## 1. Base Firmware

| Property | Value |
|---|---|
| Project | RSOS |
| Target device | Xiaomi Redmi Y3 |
| Device codename | `onclite` |
| Android version | Android 12 |
| Base ROM | LineageOS 19.1 |
| Recovery distribution | OrangeFox Recovery |
| Root integration | Magisk |
| Package format | Recovery-flashable ZIP |
| System/vendor representation | Block-based OTA data with Brotli compression |
| Other partition images | Raw `.img` files |

The release is assembled from partition images captured from a provisioned device and packaged with the compatible recovery installation framework.

---

## 2. System Applications

RSOS includes additional or customized applications in the Android system image.

| Component | Package / identifier | Target location | Change |
|---|---|---|---|
| Termux | `com.termux` | `/system/app/` | Pre-integrated terminal and Linux environment |
| Root File Explorer | Verify package ID in release | `/system/app/` | Modified system application with APK installation support |
| Dual-Instance Browser | Verify package ID in release | `/system/app/` | Customized browser with two isolated instances |
| RSOS Updater | Verify package ID in release | `/system/app/` | System application update client for supported RSOS apps |
| Bootstrap | `com.rsos.bootstrap` | `/system/priv-app/Bootstrap/` | Privileged post-boot Magisk provisioning component |

**Package identifiers and APK versions should be verified against the actual APKs in each release.** Do not infer package IDs from application display names.

### Application maintenance record

For every bundled application, maintain the following information:

- Application display name.
- Android package name.
- Version name and version code.
- Original project or upstream repository.
- Source repository or fork.
- Whether the APK is original, modified, or independently developed.
- Installation path.
- Required permissions.
- License and redistribution requirements.

Suggested record:

| Field | Value |
|---|---|
| Application | Replace with application name |
| Package | `com.example.package` |
| Version | Actual version |
| Version code | Actual version code |
| Type | Added / Modified / Replaced |
| Source | Repository URL |
| License | Applicable license |
| System path | Actual installation path |

---

## 3. Magisk Integration and Bootstrap Provisioning

RSOS includes a Magisk provisioning mechanism intended to restore the full Magisk application after initial Android setup.

### Components

| File | Location | Purpose |
|---|---|---|
| `Bootstrap.apk` | `/system/priv-app/Bootstrap/Bootstrap.apk` | Privileged post-boot provisioning receiver |
| `privapp-permissions-bootstrap.xml` | `/system/etc/permissions/privapp-permissions-bootstrap.xml` | Privileged permission allowlist |
| `magisk_install.apk` | `/system/etc/magisk_install.apk` | Offline Magisk APK used by the provisioning process |
| Magisk-patched boot image | `boot.img` | Provides the boot-time Magisk integration |

### Provisioning flow

1. The device boots into Android.
2. SetupWizard completes its initial setup.
3. The Bootstrap component observes the relevant boot/setup state.
4. It detects the Magisk stub installation.
5. It uses Android's PackageInstaller session API to install the bundled full Magisk APK.
6. The user completes any required Magisk reboot action.

The exact behavior depends on the Bootstrap application implementation and the Magisk version bundled with the release.

### Important considerations

- The boot image must be compatible with the device and Android base.
- The Magisk APK must match the intended provisioning flow.
- The privileged permission XML must use the correct package name and permission declarations.
- SELinux contexts and file permissions must remain valid.
- The provisioning flow should be tested after a clean installation and after Format Data.

---

## 4. System Branding and User Interface

RSOS customizes selected LineageOS components to provide a consistent identity.

Documented customization areas include:

| Component | Modification |
|---|---|
| Settings | RSOS branding and presentation changes |
| SetupWizard | Customized setup experience |
| LineageParts | RSOS-related branding/customization |
| Launcher | Customized launcher presentation |
| `build.prop` / build properties | RSOS build identity and device configuration |
| System UI | Selected branding/customization |

When modifying framework or system APKs, preserve:

- Android resource consistency.
- APK signing and package installation requirements.
- `resources.arsc` integrity.
- Required framework references.
- SELinux labels and file permissions.
- Existing gesture navigation and system bindings.

Not every visual customization requires a framework modification. Record the exact files changed in each release.

---

## 5. Boot and Recovery Customization

### Boot animation

| File | Location | Purpose |
|---|---|---|
| `bootanimation.zip` | `/system/media/bootanimation.zip` | Custom RSOS startup animation |

### Boot image

`boot.img` contains the Linux kernel and boot ramdisk for the target device. RSOS distributes a Magisk-patched boot image as part of its root integration.

### Recovery image

`recovery.img` contains the OrangeFox Recovery image bundled by the release, where applicable.

### Device tree overlay

`dtbo.img` contains the Device Tree Blob Overlay used by the device's kernel to describe hardware configuration.

### Verified Boot metadata

`vbmeta.img` contains Android Verified Boot metadata. Its compatibility and flashing behavior must be reviewed carefully for the exact device firmware and installation method.

Do not flash these images independently unless the release instructions explicitly require it.

---

## 6. System Configuration and Permissions

RSOS may include configuration changes required by its added applications and provisioning components.

Relevant locations include:

| Location | Purpose |
|---|---|
| `/system/etc/permissions/` | Android permission and privileged permission XML files |
| `/system/etc/sysconfig/` | System configuration and feature allowlists |
| `/system/etc/` | Additional system-level configuration |
| `/system/app/` | Pre-installed non-privileged system applications |
| `/system/priv-app/` | Privileged system applications |

For every new XML configuration:

1. Validate the XML syntax.
2. Verify the package and permission names.
3. Confirm the target Android version supports the declarations.
4. Verify the file permissions and SELinux context.
5. Test the affected application after installation.

Privileged permissions should only be granted when required by the application and supported by the Android platform.

---

## 7. RSOS Companion Applications

RSOS uses separate projects for functionality that can be updated independently from the firmware.

| Project | Role |
|---|---|
| [Magisk Installer](https://github.com/RohitSingh-04/Magisk-Installer) | Bootstrap-based Magisk provisioning |
| [RSOS Updater](https://github.com/RohitSingh-04/RSOS-Updater) | Updates supported RSOS applications |
| [SSH Manager](https://github.com/RohitSingh-04/SSH-Manager) | Root-aware OpenSSH service and configuration management |
| [Browser](https://github.com/RohitSingh-04/Browser) | Dual-instance browser |
| [FileExplorer](https://github.com/RohitSingh-04/FileExplorer) | Modified file manager |

These applications have independent development and release cycles. Their versions included in a firmware release should be recorded separately.

The updater's ability to deliver a newer application version does not automatically update the underlying Android system partition.

---

## 8. Partition Packaging and Distribution

RSOS uses different distribution formats for filesystem partitions and raw boot-related partitions.

| Partition | Release representation |
|---|---|
| `system` | `system.new.dat.br` + `system.transfer.list` + `system.patch.dat` |
| `vendor` | `vendor.new.dat.br` + `vendor.transfer.list` + `vendor.patch.dat` |
| `boot` | `boot.img` |
| `recovery` | `recovery.img` |
| `dtbo` | `dtbo.img` |
| `vbmeta` | `vbmeta.img` |

The system and vendor images are converted using `img2sdat` and compressed with Brotli.

The other partition images remain raw images.

Refer to:

- [BUILD_AND_FLASH.md](BUILD_AND_FLASH.md)
- [RELEASE_VERIFICATION.md](RELEASE_VERIFICATION.md)

---

## 9. Release-to-Release Modification Tracking

Maintain a record for each release.

| Release | Android base | System app changes | Root changes | UI changes | Notes |
|---|---|---|---|---|---|
| v1.0.0 | LineageOS 19.1 / Android 12 | Record actual bundled versions | Record actual Magisk configuration | Record included branding | Initial release |

For subsequent releases, record:

- Added applications.
- Removed applications.
- Replaced applications.
- Application version updates.
- Changed permission XML files.
- Modified system properties.
- Boot animation changes.
- Boot/recovery image changes.
- Installer changes.
- Security patch level.
- Known regressions.

---

## 10. Third-Party Components and Licensing

RSOS incorporates or distributes components from external projects.

Maintain a `THIRD_PARTY_NOTICES.md` file containing:

- Project name and upstream URL.
- Author or maintainer.
- License.
- Modifications made.
- Redistribution requirements.
- Required copyright and license notices.

Pay particular attention to LineageOS, Magisk, OrangeFox, Termux, and any bundled open-source applications.

Do not assume that an application being publicly downloadable means its APK can be redistributed or modified without conditions.

---

## 11. Verification Before Release

Before publishing a firmware release, verify:

- [ ] System application inventory is up to date.
- [ ] Package names and versions have been checked.
- [ ] Modified APKs launch successfully.
- [ ] Privileged permission XML files are valid.
- [ ] System branding is consistent.
- [ ] Boot animation works.
- [ ] Magisk provisioning works after clean setup.
- [ ] Boot and recovery images are compatible.
- [ ] System and vendor partition data are valid.
- [ ] Installer scripts reference the correct files.
- [ ] Release verification passes.
- [ ] Actual device installation test passes.

---

## 12. Disclaimer

RSOS is an independently customized LineageOS-based firmware distribution for the Xiaomi Redmi Y3 (`onclite`).

It is not an official LineageOS release, nor is it affiliated with or endorsed by the upstream projects whose components it incorporates.

Always verify device compatibility, back up important data, and review the release-specific installation instructions before flashing.
