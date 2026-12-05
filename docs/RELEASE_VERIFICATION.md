# RSOS Release Verification (`onclite`)

This document defines the verification procedure for RSOS flashable ZIP releases.

The objective is to ensure that every published release contains valid partition data, correctly compressed block images, complete recovery installation files, and a reproducible SHA-256 checksum.

Verification should be performed on the final ZIP after packaging and before publishing it to GitHub Releases.

---

## 1. Verification Scope

RSOS distributes a combination of block-based OTA data files and raw partition images.

The verification process covers:

| Component | Verification |
|---|---|
| `system.new.dat.br` | Brotli integrity and decompression |
| `system.transfer.list` | Transfer-list presence and format |
| `system.patch.dat` | Patch data presence |
| `vendor.new.dat.br` | Brotli integrity and decompression |
| `vendor.transfer.list` | Transfer-list presence and format |
| `vendor.patch.dat` | Patch data presence |
| `boot.img` | Image presence, size, and provenance |
| `recovery.img` | Image presence, size, and provenance |
| `dtbo.img` | Image presence, size, and provenance |
| `vbmeta.img` | Image presence, size, and provenance |
| `META-INF/` | Recovery installation framework |
| `install/` | Supporting installation utilities |
| Final ZIP | Archive integrity and directory structure |
| SHA-256 | Release file integrity |

**Important:** A successful checksum or archive test does not prove that a firmware image is compatible with the target device. Device compatibility and actual installation behavior must be tested separately.

---

## 2. Required Tools

Install the required Ubuntu packages:

```bash
sudo apt update

sudo apt install -y \
    brotli \
    zip \
    unzip \
    python3 \
    coreutils \
    file
```

Ensure that `img2sdat` is available if you intend to perform full source-image comparison.

Verify tool availability:

```bash
brotli --version
zip -v
unzip -v
python3 --version
sha256sum --version
file --version
```

---

## 3. Expected Release Structure

The final release ZIP should contain the following files at its root:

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

The exact required files depend on the recovery installer implementation.

If the installer expects additional configuration files or scripts, they must also be present.

---

## 4. Verification Phase 1: ZIP Integrity

Move to the release build directory:

```bash
cd ~/rsos_build
```

Run:

```bash
unzip -t RSOS-v1-onclite-nogapps.zip
```

Expected result:

```text
No errors detected in compressed data
```

This verifies that the ZIP archive can be read and its entries pass the archive integrity test.

### Inspect the archive

```bash
unzip -l RSOS-v1-onclite-nogapps.zip
```

Verify:

- `META-INF/` is at the root.
- `install/` is at the root.
- System and vendor block data are present.
- Transfer lists are present.
- All expected raw images are present.
- No unexpected parent directory contains the entire package.
- No intermediate build files have accidentally been included.

### Check for nested archive structure

```bash
unzip -Z1 RSOS-v1-onclite-nogapps.zip | head -n 40
```

The output should begin with entries similar to:

```text
META-INF/
install/
system.new.dat.br
system.transfer.list
system.patch.dat
vendor.new.dat.br
vendor.transfer.list
vendor.patch.dat
boot.img
recovery.img
dtbo.img
vbmeta.img
```

Directory ordering is not important. The archive paths are.

---

## 5. Verification Phase 2: Required File Validation

Extract the archive into a temporary directory:

```bash
VERIFY_DIR=$(mktemp -d)

unzip -q RSOS-v1-onclite-nogapps.zip -d "$VERIFY_DIR"
```

Define the required files:

```bash
REQUIRED_FILES=(
    "system.new.dat.br"
    "system.transfer.list"
    "system.patch.dat"
    "vendor.new.dat.br"
    "vendor.transfer.list"
    "vendor.patch.dat"
    "boot.img"
    "recovery.img"
    "dtbo.img"
    "vbmeta.img"
)
```

Check for missing or empty files:

```bash
for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -s "$VERIFY_DIR/$file" ]; then
        echo "[FAIL] Missing or empty file: $file"
    else
        echo "[PASS] $file"
    fi
done
```

Note that an empty patch file may be legitimate for a package that does not require patch operations.

If your packaging script intentionally produces empty patch files, validate their presence separately rather than treating their zero size as an automatic failure.

Check the installer directories:

```bash
test -d "$VERIFY_DIR/META-INF" \
    && echo "[PASS] META-INF directory" \
    || echo "[FAIL] META-INF directory missing"

test -d "$VERIFY_DIR/install" \
    && echo "[PASS] install directory" \
    || echo "[FAIL] install directory missing"
```

Inspect the installation entry points and supporting scripts to ensure they reference the correct filenames.

---

## 6. Verification Phase 3: Brotli Compression Integrity

The system and vendor block data must be valid Brotli archives.

Test both compressed files:

```bash
brotli -t "$VERIFY_DIR/system.new.dat.br"
brotli -t "$VERIFY_DIR/vendor.new.dat.br"
```

Expected result: both commands should complete successfully.

### Verify decompression

Create temporary decompressed files:

```bash
brotli -d -c "$VERIFY_DIR/system.new.dat.br" \
    > "$VERIFY_DIR/system.new.dat"

brotli -d -c "$VERIFY_DIR/vendor.new.dat.br" \
    > "$VERIFY_DIR/vendor.new.dat"
```

Check their sizes:

```bash
ls -lh \
    "$VERIFY_DIR/system.new.dat" \
    "$VERIFY_DIR/vendor.new.dat"
```

Neither decompressed file should be empty.

### Verify decompression reproducibility

If the original generated `.new.dat` files are still available in the build directory, compare them:

```bash
cmp system.new.dat "$VERIFY_DIR/system.new.dat"
cmp vendor.new.dat "$VERIFY_DIR/vendor.new.dat"
```

Both comparisons should return exit code `0`.

This confirms that Brotli decompression reproduces the original block data exactly.

---

## 7. Verification Phase 4: Transfer List Validation

Transfer lists describe the block operations needed to write the corresponding data to a partition.

They are essential to the installation process.

Inspect the system transfer list:

```bash
head -n 5 "$VERIFY_DIR/system.transfer.list"
```

Inspect the vendor transfer list:

```bash
head -n 5 "$VERIFY_DIR/vendor.transfer.list"
```

For the conventional block-based OTA transfer-list format, the first line contains the transfer-list version.

Subsequent header lines describe operation counts and, depending on the version, additional metadata such as the stash size.

### What to check

- Transfer-list files are present.
- The header is readable.
- The version is supported by the installer.
- Operation counts and block ranges are valid.
- The data files correspond to the transfer lists generated from the same source images.
- The recovery installer supports the transfer-list version.

Do not assume that a valid-looking transfer list is sufficient to prove that the data file matches it.

### Compare generated transfer lists

If the original build artifacts are available:

```bash
cmp system.transfer.list \
    "$VERIFY_DIR/system.transfer.list"

cmp vendor.transfer.list \
    "$VERIFY_DIR/vendor.transfer.list"
```

Both comparisons should succeed.

This verifies that the transfer-list files inside the release ZIP match the files generated during packaging.

---

## 8. Verification Phase 5: Raw Partition Image Validation

The following images are distributed as raw partition images:

```text
boot.img
recovery.img
dtbo.img
vbmeta.img
```

Check their presence and sizes:

```bash
ls -lh \
    "$VERIFY_DIR/boot.img" \
    "$VERIFY_DIR/recovery.img" \
    "$VERIFY_DIR/dtbo.img" \
    "$VERIFY_DIR/vbmeta.img"
```

Check their file identification:

```bash
file \
    "$VERIFY_DIR/boot.img" \
    "$VERIFY_DIR/recovery.img" \
    "$VERIFY_DIR/dtbo.img" \
    "$VERIFY_DIR/vbmeta.img"
```

The `file` command is only a basic identification aid. It is not a complete Android boot image or partition validator.

### Compare with original captured images

If the raw source images are still available:

```bash
cmp boot.img "$VERIFY_DIR/boot.img"
cmp recovery.img "$VERIFY_DIR/recovery.img"
cmp dtbo.img "$VERIFY_DIR/dtbo.img"
cmp vbmeta.img "$VERIFY_DIR/vbmeta.img"
```

All comparisons should succeed.

### Validate image sizes against partition sizes

Where the original partition metadata is available, compare the image sizes against the corresponding partition capacities.

On the device:

```bash
adb shell su -c '
for p in system vendor boot recovery dtbo vbmeta; do
    echo "=== $p ==="
    readlink -f /dev/block/bootdevice/by-name/$p
    blockdev --getsize64 /dev/block/bootdevice/by-name/$p
done
'
```

This helps detect incomplete partition dumps.

For raw partition captures, verify that the captured image size matches the expected partition capacity when the dumping procedure is intended to capture the entire block device.

Do not confuse the compressed file size with the original partition capacity.

---

## 9. Verification Phase 6: System and Vendor Data Consistency

A valid Brotli archive only confirms that the compressed data can be decompressed. It does not establish that the resulting data represents the intended Android filesystem.

For stronger validation, retain the original captured `system.img` and `vendor.img` until the release is approved.

### Compare generated block data

If the original `.new.dat` files are available:

```bash
cmp system.new.dat "$VERIFY_DIR/system.new.dat"
cmp vendor.new.dat "$VERIFY_DIR/vendor.new.dat"
```

### Reconstruct filesystem images

For an additional verification step, use a compatible `sdat2img` implementation to reconstruct images from:

- The decompressed `.new.dat` file.
- Its corresponding transfer list.

Conceptually:

```bash
sdat2img.py \
    "$VERIFY_DIR/system.transfer.list" \
    "$VERIFY_DIR/system.new.dat" \
    "$VERIFY_DIR/system_reconstructed.img"

sdat2img.py \
    "$VERIFY_DIR/vendor.transfer.list" \
    "$VERIFY_DIR/vendor.new.dat" \
    "$VERIFY_DIR/vendor_reconstructed.img"
```

The exact command-line interface depends on the installed `sdat2img` version.

Compare the reconstructed images against the original captures:

```bash
sha256sum \
    system.img \
    "$VERIFY_DIR/system_reconstructed.img"

sha256sum \
    vendor.img \
    "$VERIFY_DIR/vendor_reconstructed.img"
```

**Important:** Direct byte-for-byte image equality is not guaranteed for every conversion workflow. Filesystem metadata, image padding, sparse representations, and partition sizing can affect the result. If hashes differ, investigate the image layout and filesystem contents rather than assuming the package is invalid.

A filesystem-level comparison or mount-based inspection can provide additional evidence of consistency.

---

## 10. Verification Phase 7: Installer Validation

The recovery installer is responsible for applying the partition data.

A structurally correct ZIP can still fail during installation if its scripts reference missing files or use incompatible commands.

Inspect the installation scripts:

```bash
find "$VERIFY_DIR/META-INF" "$VERIFY_DIR/install" \
    -type f -maxdepth 5 -print
```

Search for references to partition data:

```bash
grep -RniE \
    'system.new.dat|vendor.new.dat|transfer.list|boot.img|recovery.img|dtbo.img|vbmeta.img' \
    "$VERIFY_DIR/META-INF" \
    "$VERIFY_DIR/install"
```

Check that:

- All referenced filenames exist.
- System and vendor installation routines support Brotli-compressed data.
- The installer uses the correct transfer-list files.
- Raw image flashing routines target the intended partitions.
- Installation commands handle failures correctly.
- The installer checks device compatibility.
- The recovery environment has the necessary utilities.

### Device compatibility

Verify that the package targets:

```text
Device: Xiaomi Redmi Y3
Codename: onclite
Base: LineageOS 19.1
Android: 12
Recovery: Compatible OrangeFox build
```

Do not rely exclusively on a ZIP filename to identify the device.

The installer should perform an appropriate device assertion before writing partitions.

### Flashing behavior

Inspect the installer carefully to determine whether it:

- Writes system and vendor using block-based OTA operations.
- Writes boot and other raw images.
- Installs or provisions Magisk.
- Performs any wipe or formatting operations.
- Modifies boot-related configuration.

Do not assume that all files included in the ZIP are flashed.

---

## 11. Verification Phase 8: Generate Release Checksums

After the archive passes verification, generate a SHA-256 checksum.

```bash
sha256sum RSOS-v1-onclite-nogapps.zip \
    > SHA256SUMS.txt
```

Display the checksum:

```bash
cat SHA256SUMS.txt
```

Example format:

```text
<64-character-sha256>  RSOS-v1-onclite-nogapps.zip
```

### Verify the checksum

```bash
sha256sum -c SHA256SUMS.txt
```

Expected result:

```text
RSOS-v1-onclite-nogapps.zip: OK
```

The checksum file should be generated after the ZIP is finalized. Any modification to the ZIP requires generating a new checksum.

For additional provenance, individual partition image hashes can also be retained in a build manifest.

---

## 12. Verification Phase 9: Installation Testing

Automated archive checks are not a replacement for an actual device installation test.

Before publishing a release, test it on a compatible Xiaomi Redmi Y3 (`onclite`).

### Pre-installation checks

- [ ] Correct device model and codename.
- [ ] Compatible OrangeFox Recovery.
- [ ] Compatible base firmware.
- [ ] Sufficient battery charge.
- [ ] Important user data backed up.
- [ ] Release checksum verified.
- [ ] No unexpected installer operations.

### Installation checks

- [ ] ZIP installation completes without errors.
- [ ] System partition is written successfully.
- [ ] Vendor partition is written successfully.
- [ ] Raw image installation completes successfully where applicable.
- [ ] Magisk provisioning behaves as intended.
- [ ] No unexpected recovery errors.

### Post-installation checks

- [ ] Device boots successfully.
- [ ] Android version and build fingerprint are correct.
- [ ] System applications are present.
- [ ] Modified applications launch successfully.
- [ ] Custom boot animation works.
- [ ] Magisk is available and root access works.
- [ ] RSOS Bootstrap functionality works.
- [ ] RSOS Updater works.
- [ ] Wi-Fi and mobile connectivity work.
- [ ] Camera, audio, sensors, and other device hardware work.
- [ ] No critical system crashes or bootloops.

Record any failures in the release notes or issue tracker.

---

## 13. Release Verification Checklist

Use this checklist before publishing each release.

### Package integrity

- [ ] ZIP archive passes `unzip -t`.
- [ ] Required files are present.
- [ ] No unexpected nested parent directory.
- [ ] Installer directories are present.
- [ ] No accidental intermediate files included.

### Partition integrity

- [ ] System Brotli archive passes validation.
- [ ] Vendor Brotli archive passes validation.
- [ ] System transfer list is valid and supported.
- [ ] Vendor transfer list is valid and supported.
- [ ] Patch files are present where required.
- [ ] Raw partition images are non-empty.
- [ ] Image sizes and provenance are checked.
- [ ] Original build artifacts are compared where available.

### Installer integrity

- [ ] Installer references valid filenames.
- [ ] Device compatibility checks are present.
- [ ] Correct installation commands are used.
- [ ] Partition-writing operations are reviewed.
- [ ] Magisk provisioning is reviewed.
- [ ] Destructive operations are documented.

### Release integrity

- [ ] SHA-256 checksum generated.
- [ ] SHA-256 checksum verified.
- [ ] Device installation test completed.
- [ ] Release notes prepared.
- [ ] Known issues documented.

---

## 14. Publishing to GitHub Releases

After all verification stages pass, publish the release.

Recommended release assets:

```text
RSOS-v1-onclite-nogapps.zip
SHA256SUMS.txt
```

Recommended release metadata:

| Field | Description |
|---|---|
| Release version | RSOS release identifier |
| Device | Xiaomi Redmi Y3 (`onclite`) |
| Android version | Android 12 |
| Base ROM | LineageOS 19.1 |
| Build date | Actual build date |
| Security patch | Actual security patch level |
| Root | Magisk configuration |
| Recovery | Tested OrangeFox version |
| GApps | Included or not included |
| Checksum | SHA-256 |

Do not commit large firmware ZIPs or intermediate partition images into the Git repository. Use GitHub Releases for binary distribution.

---

## 15. Verification Limitations

The checks in this document establish different levels of confidence:

| Verification | What it proves |
|---|---|
| ZIP integrity | Archive can be read |
| Brotli test | Compressed streams are valid |
| File presence | Expected package components exist |
| Transfer-list inspection | Metadata is readable and structurally plausible |
| Source comparison | Packaged artifacts match retained build artifacts |
| Reconstruction | Block data can be applied to recreate an image |
| Installer inspection | Installation logic references the expected components |
| Device testing | Firmware works on the tested hardware and recovery environment |

Passing an earlier verification stage does not guarantee that later stages will pass.

In particular, successful decompression does not prove filesystem correctness, and successful image reconstruction does not prove that the recovery installer can safely flash the resulting package.

**A release should only be considered ready after package validation, installer review, and successful device testing.**

---

**RSOS Release Verification Flow**

```text
          Final Flashable ZIP
                  |
                  v
           ZIP Integrity
                  |
                  v
         Required File Check
                  |
                  v
       Brotli Decompression Test
                  |
                  v
       Transfer List Validation
                  |
                  v
        Raw Image Validation
                  |
                  v
       Source Data Comparison
                  |
                  v
         Installer Inspection
                  |
                  v
         SHA-256 Generation
                  |
                  v
         OrangeFox Testing
                  |
                  v
        Device Boot Validation
                  |
                  v
          GitHub Release
```
