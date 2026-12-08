# Disable app compaction
# Guard the patch as the source firmware might have this already disabled
LOG "- Applying \"Disable app compaction\" to /system/system/framework/services.jar"
APPLY_PATCH "system" "system/framework/services.jar" \
    "$MODPATH/appcompactor/services.jar/0001-Disable-app-compaction.patch" &> /dev/null || true

# Fix PM haptics for DC motors (S26: labels moved, smali-37 patch does not apply)
if [[ "$SOURCE_FIRMWARE" == SM-S942* ]]; then
    LOG "- Applying \"Fix PM haptics for DC motors\" (S26) to /system/system/framework/services.jar"
    DECODE_APK "system" "system/framework/services.jar" || return 1
    EVAL "python3 - \"$APKTOOL_DIR/system/framework/services.jar/smali_classes2/com/android/server/vibrator/HapticFeedbackVibrationProvider.smali\" <<'EOF'
import re, sys
f = sys.argv[1]; t = open(f).read()
if 'const/16 v0, 0x2713\n\n    if-eq p0, v0' in t: sys.exit(0)
t, n = re.subn(r'(    if-eqz p0, (:cond_\d+)\n\n)(    const v0, 0xc3d4\n)', r'\1    const/16 v0, 0x2713\n\n    if-eq p0, v0, \2\n\n\3', t)
if n != 1: sys.exit('anchor hits: %d' % n)
open(f, 'w').write(t)
EOF" || return 1
fi

# Disable FM Radio country restrictions
if [[ "$(GET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_FMRADIO_CONFIG_CHIP_VENDOR")" != "0" ]]; then
    SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_FMRADIO_CONFIG_AVOID_REGION" --delete

    SMALI_PATCH "system" "system/framework/samsungfmradiolib.jar" \
        "smali/com/samsung/frameworks/fmradio/FMRadioImpl.smali" "return" \
        'isRadioNotSupportedInRegion()Z' \
        'false'
fi
