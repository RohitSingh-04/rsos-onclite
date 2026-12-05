# Building & Packaging RSOS Flashable ZIP (`onclite`)

This guide documents the end-to-end workflow for capturing modified partition images from a provisioned **Xiaomi Redmi Y3 (`onclite`)** device and repacking them into a block-based, Brotli-compressed flashable ZIP for **OrangeFox Recovery**.

---

## Prerequisites

### On Device (`onclite`)
* Root access via Magisk (`su`) or **OrangeFox Recovery** terminal
* At least **4 GB of free space** on `/sdcard` or external microSD (`/sdcard1`) to hold raw partition dumps (`system.img` and `vendor.img` are uncompressed raw images)

### On Ubuntu Build Machine
* `brotli` and `zip` installed:
  ```bash
  sudo apt update && sudo apt install -y brotli zip python3
  ```
* `img2sdat` (`img2sdat.py` or `img2sdat` binary) available in your `$PATH`
* Base LineageOS installer files (`META-INF/` and `install/`) extracted from the base `onclite` build

---

## Phase 1: Capture Partition Images from the Device

Once RSOS modifications (`Bootstrap.apk`, `privapp-permissions-bootstrap.xml`, `magisk_install.apk`, rebranded system APKs, custom boot animation, and Magisk-patched `boot.img`) are verified on the device:

1. Push `scripts/dump_partitions.sh` to the phone:
   ```bash
   adb push scripts/dump_partitions.sh /sdcard/dump_partitions.sh
   ```
2. Execute the script as root via ADB or directly in **OrangeFox Recovery** terminal:
   ```bash
   adb shell "su -c 'sh /sdcard/dump_partitions.sh /sdcard/rsos_dump'"
   ```
3. Pull the dumped images to a clean working directory on Ubuntu:
   ```bash
   mkdir -p ~/rsos_build
   adb pull /sdcard/rsos_dump/. ~/rsos_build/
   ```

### Captured Partitions
| Image File | Block Device Source | Purpose |
| :--- | :--- | :--- |
| `system.img` | `/dev/block/bootdevice/by-name/system` | Modified Android 12 system partition with RSOS apps & branding |
| `vendor.img` | `/dev/block/bootdevice/by-name/vendor` | Device hardware HALs and vendor blobs |
| `boot.img` | `/dev/block/bootdevice/by-name/boot` | Kernel + ramdisk pre-patched with Magisk |
| `recovery.img` | `/dev/block/bootdevice/by-name/recovery` | OrangeFox Recovery image |
| `dtbo.img` | `/dev/block/bootdevice/by-name/dtbo` | Device Tree Blob Overlay |
| `vbmeta.img` | `/dev/block/bootdevice/by-name/vbmeta` | Verified Boot metadata |

---

## Phase 2: Compress Images & Create the Flashable ZIP on Ubuntu

1. Place the base LineageOS installer directories (`META-INF/` and `install/`) into the same directory (`~/rsos_build/`) alongside the six dumped `.img` files:
   ```text
   ~/rsos_build/
   ├── META-INF/
   ├── install/
   ├── system.img
   ├── vendor.img
   ├── boot.img
   ├── recovery.img
   ├── dtbo.img
   └── vbmeta.img
   ```
2. Run `scripts/pack_flashable_zip.sh`:
   ```bash
   chmod +x scripts/pack_flashable_zip.sh
   ./scripts/pack_flashable_zip.sh ~/rsos_build RSOS-v1-onclite-nogapps.zip
   ```
   The script automatically:
   * Verifies `system.img` is present first, followed by `vendor.img`, `boot.img`, `recovery.img`, `dtbo.img`, `vbmeta.img`, `META-INF/`, and `install/`.
   * Converts `system.img` and `vendor.img` into sparse data blocks (`*.new.dat`), transfer lists (`*.transfer.list`), and empty patch files (`*.patch.dat`) via `img2sdat`.
   * Compresses `system.new.dat` and `vendor.new.dat` using `brotli -q 6` into `system.new.dat.br` and `vendor.new.dat.br`.
   * Bundles all images, Brotli archives, `META-INF/`, and `install/` at the root level of `RSOS-v1-onclite-nogapps.zip`.

---

## Phase 3: Verify Before Publishing or Flashing

1. **Confirm root-level ZIP structure** (`META-INF/` and `system.new.dat.br` must not be nested inside a parent folder):
   ```bash
   unzip -l ~/rsos_build/RSOS-v1-onclite-nogapps.zip | head -n 25
   ```
2. **Generate a SHA-256 checksum** for the GitHub Release:
   ```bash
   cd ~/rsos_build
   sha256sum RSOS-v1-onclite-nogapps.zip > SHA256SUMS.txt
   ```
3. **Upload release assets** (`RSOS-v1-onclite-nogapps.zip` and `SHA256SUMS.txt`) to **GitHub Releases** rather than committing binary files over 100 MB to the Git repository.