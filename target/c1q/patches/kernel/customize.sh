# Galaxy Note 20 (Snapdragon, c1q) kernel: prebuilt boot.img/dtbo.img from
# ssch71/not_samsung.sm8250-4.19 (same kernel tree x1q uses as its boot base).
# Checked against the release's SHA256SUMS.txt before use.
KERNEL_TAG="boot-c1q-20261129-020434"
KERNEL_URL="https://github.com/ssch71/not_samsung.sm8250-4.19/releases/download/$KERNEL_TAG"

LOG_STEP_IN "- Adding c1q kernel ($KERNEL_TAG)"
mkdir -p "$TMP_DIR" "$WORK_DIR/kernel"
KERNEL_TMP="$(mktemp -d "$TMP_DIR/kernel-c1q.XXXXXX")"

# Cached per tag in out/ so a rebuild doesn't depend on GitHub; still checked below.
KERNEL_CACHE="$OUT_DIR/kernel-cache/$KERNEL_TAG"
mkdir -p "$KERNEL_CACHE"
for IMG in boot.img dtbo.img SHA256SUMS.txt; do
    if [ ! -s "$KERNEL_CACHE/$IMG" ]; then
        _TRY=0
        until DOWNLOAD_FILE "$KERNEL_URL/$IMG" "$KERNEL_CACHE/$IMG.part"; do
            _TRY=$((_TRY + 1))
            [ "$_TRY" -ge 5 ] && { ABORT "Failed to download $IMG ($KERNEL_TAG)"; return 1; }
            LOG "- download of $IMG failed, retrying ($_TRY/5)"
            sleep 5
        done
        mv -f "$KERNEL_CACHE/$IMG.part" "$KERNEL_CACHE/$IMG"
    fi
    cp -a "$KERNEL_CACHE/$IMG" "$KERNEL_TMP/$IMG" || return 1
done
unset _TRY
for IMG in boot.img dtbo.img; do
    EXPECTED="$(grep -E "[ *]$IMG\$" "$KERNEL_TMP/SHA256SUMS.txt" | cut -d " " -f 1)"
    ACTUAL="$(sha256sum "$KERNEL_TMP/$IMG" | cut -d " " -f 1)"
    if [ ! "$EXPECTED" ] || [ "$EXPECTED" != "$ACTUAL" ]; then
        rm -rf "$KERNEL_CACHE"
        ABORT "$IMG checksum mismatch ($KERNEL_TAG)"
    fi
done
if [ "$(wc -c < "$KERNEL_TMP/boot.img")" -gt "$TARGET_BOOT_PARTITION_SIZE" ]; then
    ABORT "boot.img exceeds the target boot partition size"
fi
if [ "$(wc -c < "$KERNEL_TMP/dtbo.img")" -gt "$TARGET_DTBO_PARTITION_SIZE" ]; then
    ABORT "dtbo.img exceeds the target DTBO partition size"
fi
EVAL "mv -f \"$KERNEL_TMP/boot.img\" \"$KERNEL_TMP/dtbo.img\" \"$WORK_DIR/kernel/\"" || return 1
EVAL "rm -rf \"$KERNEL_TMP\""

unset KERNEL_TAG KERNEL_URL KERNEL_TMP IMG EXPECTED ACTUAL
LOG_STEP_OUT
