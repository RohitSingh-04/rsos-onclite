#!/usr/bin/env bash
set -euo pipefail

WORK_DIR="${1:-.}"
OUT_ZIP="${2:-RSOS-v1-onclite-nogapps.zip}"
TMP_DIR="$(mktemp -d)"

cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

cd "$WORK_DIR"
WORK_DIR="$(pwd)"

echo "============================================================"
echo " Step 1: Check for system.img first"
echo "============================================================"
if [ ! -f "$WORK_DIR/system.img" ]; then
    echo "ERROR: 'system.img' was not found in: $WORK_DIR" >&2
    echo "Get/place 'system.img' in '$WORK_DIR' first, then run this script again." >&2
    exit 1
fi
echo "Found system.img ($(du -h "$WORK_DIR/system.img" | cut -f1))"

echo ""
echo "============================================================"
echo " Step 2: Verify other required files are in the same directory"
echo "============================================================"
REQUIRED_FILES=(
    "vendor.img"
    "boot.img"
    "recovery.img"
    "dtbo.img"
    "vbmeta.img"
    "META-INF/com/google/android/updater-script"
    "META-INF/com/google/android/update-binary"
    "install/bin/backuptool.functions"
    "install/bin/backuptool.sh"
    "META-INF/com/android/metadata"
    "META-INF/com/android/metadata.pb"
    "META-INF/com/android/otacert"
    "vendor.new.dat.br"
    "vendor.patch.dat"
    "vendor.transfer.list"
)

MISSING=0
for item in "${REQUIRED_FILES[@]}"; do
    if [ ! -e "$WORK_DIR/$item" ]; then
        echo "ERROR: Missing '$item' in '$WORK_DIR'" >&2
        MISSING=1
    fi
done

if [ "$MISSING" -ne 0 ]; then
    echo "Place all missing files/folders in '$WORK_DIR' alongside system.img and re-run." >&2
    exit 1
fi

for cmd in brotli zip; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: Required command '$cmd' is not installed on Ubuntu." >&2
        exit 1
    fi
done

IMG2SDAT_BIN=""
for candidate in img2sdat img2sdat.py /usr/local/bin/img2sdat /usr/bin/img2sdat; do
    if command -v "$candidate" >/dev/null 2>&1 || [ -x "$candidate" ]; then
        IMG2SDAT_BIN="$candidate"
        break
    fi
done

if [ -z "$IMG2SDAT_BIN" ]; then
    echo "ERROR: 'img2sdat' not found in PATH. Install/add img2sdat to convert .img to .new.dat." >&2
    exit 1
fi

echo "All required files found in '$WORK_DIR'."

compress_partition() {
    local part="$1"
    local img_path="$WORK_DIR/${part}.img"
    local stage_dir="$TMP_DIR/$part"

    mkdir -p "$stage_dir"
    echo ""
    echo "--- Processing ${part}.img -> ${part}.new.dat.br ---"
    "$IMG2SDAT_BIN" "$img_path" "$stage_dir" "$part"

    if [ ! -f "$stage_dir/${part}.new.dat" ] || [ ! -f "$stage_dir/${part}.transfer.list" ]; then
        echo "ERROR: img2sdat did not produce expected outputs for '$part'." >&2
        exit 1
    fi

    : > "$stage_dir/${part}.patch.dat"
    brotli -q 6 -j -f "$stage_dir/${part}.new.dat" -o "$stage_dir/${part}.new.dat.br"

    cp "$stage_dir/${part}.new.dat.br" "$WORK_DIR/${part}.new.dat.br"
    cp "$stage_dir/${part}.transfer.list" "$WORK_DIR/${part}.transfer.list"
    cp "$stage_dir/${part}.patch.dat" "$WORK_DIR/${part}.patch.dat"
}

# Compress system.img first, then vendor.img
compress_partition "system"
compress_partition "vendor"

echo ""
echo "============================================================"
echo " Step 3: Build flashable ZIP"
echo "============================================================"
rm -f "$WORK_DIR/$OUT_ZIP"

ZIP_INPUTS=(
    "META-INF"
    "boot.img"
    "recovery.img"
    "dtbo.img"
    "vbmeta.img"
    "system.new.dat.br"
    "system.transfer.list"
    "system.patch.dat"
    "vendor.new.dat.br"
    "vendor.transfer.list"
    "vendor.patch.dat"
)

if [ -d "$WORK_DIR/install" ]; then
    ZIP_INPUTS+=("install")
fi

zip -r "$WORK_DIR/$OUT_ZIP" "${ZIP_INPUTS[@]}"

echo ""
echo "Created flashable archive: $WORK_DIR/$OUT_ZIP"
ls -lh "$WORK_DIR/$OUT_ZIP"