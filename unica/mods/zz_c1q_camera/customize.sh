# User request: no Single Take on the Note20 build (mode list only; camera libs untouched)
if [ "$TARGET_CODENAME" = "c1q" ]; then
    CF="$WORK_DIR/system/system/cameradata/camera-feature.xml"
    # Note20 camera-feature.xml names it SHOOTING_MODE_SINGLE_TAKE_VIDEO, S26 SHOOTING_MODE_SINGLE_TAKE
    if grep -q 'name="SHOOTING_MODE_SINGLE_TAKE' "$CF"; then
        LOG "- Hiding Single Take in /system/system/cameradata/camera-feature.xml"
        EVAL "sed -i -E '/name=\"SHOOTING_MODE_SINGLE_TAKE(_VIDEO)?\"/{s/enable=\"[a-z]+\"/enable=\"false\"/;s/more=\"[a-z]+\"/more=\"false\"/}' \"$CF\"" || return 1
    fi
    unset CF
fi
