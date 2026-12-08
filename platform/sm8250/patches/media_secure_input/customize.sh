# shellcheck shell=bash
# shellcheck disable=SC2034
SKIPUNZIP=1

[ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ] || return 0

# shortcut: the hooks are hand-assembled for the S928N EZK1 libstagefright.so offsets; S26 (S942*)
# ships a different one, so skip (secure OMX input length clamp missing) until it is ported
if [[ "$SOURCE_FIRMWARE" == SM-S942* ]]; then
    LOGW "libstagefright.so of the S26 donor is not supported by this patch, skipping"
    return 0
fi

# shellcheck source=/dev/null
source "$MODPATH/secure_input.sh" || return 1
PATCH_MEDIA_SECURE_INPUT \
    "$WORK_DIR/system/system/lib64/libstagefright.so" || return 1
unset -f PATCH_MEDIA_SECURE_INPUT
