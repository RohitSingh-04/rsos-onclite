# Building & Packaging RSOS Flashable ZIP (`onclite`)

This guide documents the end-to-end workflow for capturing modified partition images from a provisioned **Xiaomi Redmi Y3 (`onclite`)** device and repacking them into a block-based, Brotli-compressed flashable ZIP for **OrangeFox Recovery**.

RSOS is based on LineageOS 19.1 (Android 12) and includes system-level application customizations, additional system applications, Magisk integration, custom boot animation, and other device configurations.

The packaging process uses:

- `dd` to capture raw partition images from the device.
- `img2sdat` to convert Android filesystem images into block-based OTA data files.
- Brotli to compress the generated block data.
- ZIP to package the installation framework, partition images, and supporting files.

---

## 1. Understanding the Partition Images

Before building the flashable ZIP, it is important to understand the purpose of each partition and why different packaging formats are used.

Android devices divide their internal storage into partitions. Each partition serves a specific purpose during the boot process or Android runtime.

RSOS captures six partitions from the provisioned device.

### Partition overview

| Partition | Image | Purpose |
|---|---|---|
| `system` | `system.img` | Contains the Android operating system, framework, system applications, libraries, and RSOS customizations |
| `vendor` | `vendor.img` | Contains device-specific hardware components, vendor libraries, HALs, and hardware configuration files |
| `boot` | `boot.img` | Contains the Linux kernel and boot ramdisk; RSOS uses a Magisk-patched image for pre-rooted provisioning |
| `recovery` | `recovery.img` | Contains the recovery environment used for firmware installation, maintenance, and recovery operations |
| `dtbo` | `dtbo.img` | Contains Device Tree Blob Overlays used to describe hardware configuration to the Linux kernel |
| `vbmeta` | `vbmeta.img` | Contains Android Verified Boot metadata and verification configuration |

### Why are `system` and `vendor` treated differently?

The `system` and `vendor` partitions contain Android filesystem data. Instead of packaging their complete raw images directly, RSOS converts them into Android block-based OTA data files.

This process reduces the size of the distribution package and allows the recovery installer to apply the partition data through block-level operations.

The conversion produces:

| Generated file | Description |
|---|---|
| `system.new.dat` | Block-based data representation of the system partition |
| `system.new.dat.br` | Brotli-compressed system data |
| `system.transfer.list` | Instructions describing the blocks to write to the system partition |
| `system.patch.dat` | Patch data associated with the transfer-list format; may be empty when no patches are required |
| `vendor.new.dat` | Block-based data representation of the vendor partition |
| `vendor.new.dat.br` | Brotli-compressed vendor data |
| `vendor.transfer.list` | Instructions describing the blocks to write to the vendor partition |
| `vendor.patch.dat` | Patch data associated with the transfer-list format; may be empty when no patches are required |

The remaining partitions are packaged as raw `.img` files because they are distributed and installed as complete partition images rather than converted into the block-based system/vendor data format.

### Packaging format

| Partition | Final ZIP representation |
|---|---|
| system | `system.new.dat.br` + `system.transfer.list` + `system.patch.dat` |
| vendor | `vendor.new.dat.br` + `vendor.transfer.list` + `vendor.patch.dat` |
| boot | `boot.img` |
| recovery | `recovery.img` |
| dtbo | `dtbo.img` |
| vbmeta | `vbmeta.img` |

**Important:** The recovery installation scripts must support the corresponding formats. The presence of an image or data file in the ZIP does not automatically mean it will be flashed. The installation framework determines which files are actually written to the device.

---

## 2. Prerequisites

### On Device (`onclite`)

- Root access through Magisk (`su`) or OrangeFox Recovery terminal.
- At least 4 GB of free storage on `/sdcard` or external microSD (`/sdcard1`) to hold raw partition dumps.
- RSOS modifications must already be installed and verified.

The captured `system.img` and `vendor.img` are uncompressed raw images. Their actual storage requirements depend on the partition sizes, not the amount of data currently used inside Android.

### On Ubuntu Build Machine

Install the required packages:

```bash
sudo apt update
sudo apt install -y brotli zip unzip python3
```

Additional requirements:

- `img2sdat` (`img2sdat.py` or `img2sdat` executable) available in `$PATH`.
- Base LineageOS installer files (`META-INF/` and `install/`) extracted from the compatible `onclite` build.
- RSOS partition dumping and packaging scripts.
- Sufficient disk space for raw images, intermediate data files, and the final ZIP.

Verify the required tools:

```bash
brotli --version
zip -v
python3 --version
img2sdat --help
```

---

## 3. Phase 1: Capture Partition Images from the Device

Once RSOS modifications have been applied and verified on the device, capture the partition images.

Examples of included modifications:

- `Bootstrap.apk`
- `privapp-permissions-bootstrap.xml`
- `magisk_install.apk`
- Rebranded or replaced system applications
- Custom boot animation
- Magisk-patched `boot.img`
- Other RSOS system configurations

### Step 1: Push the partition dumping script

```bash
adb push scripts/dump_partitions.sh /sdcard/dump_partitions.sh
```

### Step 2: Execute the script with root privileges

```bash
adb shell "su -c 'sh /sdcard/dump_partitions.sh /sdcard/rsos_dump'"
```

Alternatively, execute the script directly from the OrangeFox Recovery terminal with the appropriate storage path and permissions.

### Step 3: Pull the captured images

Create a clean working directory on Ubuntu:

```bash
mkdir -p ~/rsos_build
```

Pull the captured partition images:

```bash
adb pull /sdcard/rsos_dump/. ~/rsos_build/
```

### Step 4: Confirm the captured images

```bash
cd ~/rsos_build
ls -lh *.img
```

Expected files:

```text
system.img
vendor.img
boot.img
recovery.img
dtbo.img
vbmeta.img
```

Check that all images are non-empty and that their sizes are consistent with the corresponding device partitions.

Do not proceed if a dump is incomplete or an expected partition is missing.

---

## 4. Phase 2: Prepare the Build Directory

Extract the base LineageOS installer framework into the same directory as the captured images.

Expected working directory:

```text
~/rsos_build/
│
├── META-INF/
├── install/
│
├── system.img
├── vendor.img
├── boot.img
├── recovery.img
├── dtbo.img
└── vbmeta.img
```

The `META-INF/` directory contains the recovery installation entry points and installer metadata.

The `install/` directory contains the supporting installation utilities and scripts used by the recovery installer.

These directories are required for the flashable ZIP and must be compatible with the partition packaging format generated by the build process.

---

## 5. Phase 3: Convert and Compress Partition Images

Run the RSOS packaging script from the repository root:

```bash
chmod +x scripts/pack_flashable_zip.sh

./scripts/pack_flashable_zip.sh \
    ~/rsos_build \
    RSOS-v1-onclite-nogapps.zip
```

The script performs the following operations.

### Step 1: Validate build inputs

The script checks for the required files and directories:

- `system.img`
- `vendor.img`
- `boot.img`
- `recovery.img`
- `dtbo.img`
- `vbmeta.img`
- `META-INF/`
- `install/`

### Step 2: Convert system and vendor images

The raw filesystem images are converted using `img2sdat`.

Conceptually:

```bash
img2sdat system.img
img2sdat vendor.img
```

Use the arguments and version expected by your installed `img2sdat` implementation and packaging script.

The conversion produces block-based data files and their corresponding transfer lists.

### Step 3: Compress block data using Brotli

The generated `.new.dat` files are compressed:

```bash
brotli -q 6 system.new.dat
brotli -q 6 vendor.new.dat
```

The resulting files are:

```text
system.new.dat.br
vendor.new.dat.br
```

Brotli compression is applied to the block data rather than the raw filesystem image.

The original `.new.dat` files are intermediate build artifacts and do not necessarily need to be included in the final release ZIP.

### Step 4: Package remaining partition images

The following raw images are retained:

```text
boot.img
recovery.img
dtbo.img
vbmeta.img
```

### Step 5: Generate the flashable ZIP

The packaging script bundles the required files at the ZIP root.

Expected final structure:

```text
RSOS-v1-onclite-nogapps.zip
│
├── META-INF/
├── install/
│
├── system.new.dat.br
├── system.transfer.list
├── system.patch.dat
│
├── vendor.new.dat.br
├── vendor.transfer.list
├── vendor.patch.dat
│
├── boot.img
├── recovery.img
├── dtbo.img
└── vbmeta.img
```

The exact contents must match the files referenced by the recovery installer.

---

## 6. Phase 4: Verify the Build

Before publishing or flashing, perform the following checks.

### Check ZIP integrity

```bash
unzip -t RSOS-v1-onclite-nogapps.zip
```

### Inspect ZIP structure

```bash
unzip -l RSOS-v1-onclite-nogapps.zip
```

Confirm that `META-INF/`, `install/`, and the partition files are at the archive root rather than nested inside another directory.

### Check Brotli archives

```bash
brotli -t system.new.dat.br
brotli -t vendor.new.dat.br
```

### Generate SHA-256 checksum

```bash
sha256sum RSOS-v1-onclite-nogapps.zip \
    > SHA256SUMS.txt
```

For the complete release validation process, see [RELEASE_VERIFICATION.md](RELEASE_VERIFICATION.md).

---

## 7. Phase 5: Flash RSOS Using OrangeFox Recovery

**Warning:** Flashing incompatible partition images can result in a bootloop or an unbootable device. Verify the device model, partition compatibility, and firmware requirements before installation.

### Before installation

1. Confirm that the device is Xiaomi Redmi Y3 (`onclite`).
2. Ensure that OrangeFox Recovery is compatible with the package.
3. Back up important data and existing partitions.
4. Ensure sufficient battery charge.
5. Verify the release ZIP checksum.

### Installation

1. Transfer the RSOS ZIP to internal storage or an external microSD card.
2. Boot into OrangeFox Recovery.
3. Locate the RSOS ZIP.
4. Select the package and review the installation log.
5. Wait for the installer to complete successfully.
6. Reboot the device.

The ZIP's actual installation behavior is controlled by its `META-INF/` and `install/` scripts. Do not manually flash individual images in addition to installing the ZIP unless the installation instructions explicitly require it.

### After installation

Verify:

- Android boots successfully.
- System applications are present.
- RSOS branding and boot animation are working.
- Magisk is available and root access works as intended.
- The updater can detect supported application updates.
- Device hardware functionality is intact.

---

## 8. Publishing the Release

Do not commit large firmware binaries or intermediate build images to the Git repository.

Publish the final ZIP and checksum as GitHub Release assets.

Recommended release assets:

```text
RSOS-v1-onclite-nogapps.zip
SHA256SUMS.txt
```

Recommended release information:

- RSOS version
- Android version and LineageOS base
- Security patch level
- Build date
- Included system applications
- Root configuration
- Installation instructions
- Known issues
- SHA-256 checksum

---

## 9. Important Notes

- Always capture partition images from a verified and working RSOS installation.
- Do not mix partition images from different Android builds or device variants.
- Keep the base LineageOS installation framework compatible with the generated data format.
- Preserve the correct partition sizes and transfer-list metadata.
- Do not flash `vbmeta.img`, `recovery.img`, or other raw images blindly.
- Keep intermediate `.img`, `.new.dat`, and temporary files outside the Git repository.
- Test every release on the target device before publishing.

---

**RSOS Build Workflow**

```text
Provisioned onclite Device
          |
          v
   Apply RSOS Changes
          |
          v
   Verify Device Setup
          |
          v
   Capture Partition Images
          |
          v
       system.img
       vendor.img
       boot.img
       recovery.img
       dtbo.img
       vbmeta.img
          |
          v
    Ubuntu Build Machine
          |
          v
   img2sdat Conversion
          |
          v
   system.new.dat
   vendor.new.dat
          |
          v
     Brotli Compression
          |
          v
   system.new.dat.br
   vendor.new.dat.br
          |
          v
    Package Installer Files
          |
          v
       Flashable ZIP
          |
          v
    Release Verification
          |
          v
      GitHub Release
```
