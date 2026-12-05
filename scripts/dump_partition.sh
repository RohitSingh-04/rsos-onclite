#!/system/bin/sh
set -eu

OUT_DIR="${1:-/sdcard/rsos_dump}"
BY_NAME="/dev/block/bootdevice/by-name"

if [ ! -d "$BY_NAME" ]; then
    echo "ERROR: Partition by-name path not found: $BY_NAME" >&2
    exit 1
fi

mkdir -p "$OUT_DIR"

dump_part() {
    PART_NAME="$1"
    SRC="$BY_NAME/$PART_NAME"
    DST="$OUT_DIR/${PART_NAME}.img"

    if [ ! -e "$SRC" ]; then
        echo "ERROR: Missing partition node: $SRC" >&2
        exit 1
    fi

    echo "Dumping $PART_NAME -> $DST ..."
    dd if="$SRC" of="$DST" bs=4M conv=fsync 2>/dev/null || dd if="$SRC" of="$DST" bs=1048576
    sync
    ls -lh "$DST"
}

dump_part "boot"
dump_part "recovery"
dump_part "dtbo"
dump_part "vbmeta"
dump_part "system"
dump_part "vendor"

echo ""
echo "Done. All partition images saved to: $OUT_DIR"