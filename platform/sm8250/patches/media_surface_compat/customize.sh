# shellcheck shell=bash
# shellcheck disable=SC2034
SKIPUNZIP=1

[ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ] || return 0

APPLY_PATCH "system" "system/framework/framework.jar" \
    "$MODPATH/0001-Do-not-advertise-detached-Surface-support.patch" || return 1

# shortcut: preserve_generation is hand-assembled for the S928N libgui.so; S26 (S942*) differs, so skip
# (Surface generation preservation on legacy OMX missing) until it is ported
if [[ "$SOURCE_FIRMWARE" == SM-S942* ]]; then
    LOGW "libgui.so of the S26 donor is not supported by preserve_generation, skipping"
else
    # shellcheck source=/dev/null
    source "$MODPATH/preserve_generation.sh" || return 1
fi
