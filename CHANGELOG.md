# Changelog

All notable changes to **RSOS (`onclite`)** are documented in this file.

## [1.0.0-onclite] - 2026-12-05

### Added
- **Zero-Touch Magisk Provisioning (`Magisk-Installer`):** Integrated `com.rsos.bootstrap` in `/system/priv-app/Bootstrap/Bootstrap.apk` with `privapp-permissions-bootstrap.xml` (`INSTALL_PACKAGES`) and uncompressed `resources.arsc` (`noCompress += "arsc"`) to silently upgrade Magisk's stub to `/system/etc/magisk_install.apk` via `PackageInstaller.Session` after SetupWizard completes.
- **Custom System Applications:** Pre-bundled Termux, modified Root File Explorer (`FileExplorer` with `REQUEST_INSTALL_PACKAGES` support), Dual-Instance Secret Browser (`Browser`), and `RSOS-Updater` directly into `/system/app/`.
- **System Branding & Setup Flow:** Rebranded LineageOS 19.1 `SetupWizard`, `Settings`, `LineageParts`, launcher, `build.prop`, and `/system/media/bootanimation.zip` for RSOS while maintaining Android 12 SELinux contexts and gesture navigation.
- **Recovery & Flashable Packaging:** Bundled Magisk-patched `boot.img`, OrangeFox Recovery (`recovery.img`), `dtbo.img`, `vbmeta.img`, and Brotli-compressed `system.new.dat.br` / `vendor.new.dat.br` images into an OrangeFox-compatible flashable ZIP.
- **Build & Dump Automation:** Added `scripts/dump_partitions.sh` for on-device partition capture and `scripts/pack_flashable_zip.sh` for Ubuntu `img2sdat` + `brotli` packaging, documented in `docs/BUILD_AND_FLASH.md`.