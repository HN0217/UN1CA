MODEL=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 1)
REGION=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 2)

if [ -d "$FW_DIR/${MODEL}_${REGION}/system/system/media/audio/pensounds" ]; then
    LOG_STEP_IN "- Adding SPen stack"

    # dm3qxxx (S23 Ultra) ships only its fs_config/file_context in this tree, no system blobs;
    # b0qxxx (S22 Ultra, One UI 8, Bluetooth S Pen with Air actions like the Note20) has the full set.
    SPEN_SOURCE="dm3qxxx"
    [ -d "$SRC_DIR/prebuilts/samsung/$SPEN_SOURCE/system" ] || SPEN_SOURCE="b0qxxx"
    LOG "- S Pen apps from prebuilts/samsung/$SPEN_SOURCE"

    # Platform/device modules are applied before ROM-wide modules. Locate a
    # compatibility package supplied by either layer and make it authoritative
    # again after importing the generic stack below.
    AIRCOMMAND_OVERRIDE="$(find \
        "$SRC_DIR/platform/$TARGET_PLATFORM/patches" \
        "$SRC_DIR/target/$TARGET_CODENAME/patches" \
        -type f -path '*/system/priv-app/AirCommand/AirCommand.apk' \
        -print -quit 2> /dev/null)"

    # An S Pen device without its S Pen stack is not shippable: stop on any missing piece.
    for f in \
        system/app/AirGlance \
        system/app/LiveDrawing \
        system/etc/default-permissions/default-permissions-com.samsung.android.service.aircommand.xml \
        system/etc/permissions/privapp-permissions-com.samsung.android.app.readingglass.xml \
        system/etc/permissions/privapp-permissions-com.samsung.android.service.aircommand.xml \
        system/etc/permissions/privapp-permissions-com.samsung.android.service.airviewdictionary.xml \
        system/etc/public.libraries-smps.samsung.txt \
        system/etc/sysconfig/airviewdictionaryservice.xml \
        system/lib/libsmpsft.smps.samsung.so \
        system/lib64/libsmpsft.smps.samsung.so \
        system/media/audio/pensounds \
        system/priv-app/AirReadingGlass \
        system/priv-app/SmartEye; do
        if [[ "$f" == system/lib/* ]] && [ ! -e "$SRC_DIR/prebuilts/samsung/$SPEN_SOURCE/$f" ]; then
            continue
        fi
        ADD_TO_WORK_DIR "$SPEN_SOURCE" "system" "$f" || { ABORT "S Pen: missing $f in $SPEN_SOURCE"; return 1; }
    done
    if [ "$AIRCOMMAND_OVERRIDE" ]; then
        AIRCOMMAND_OVERRIDE_ROOT="${AIRCOMMAND_OVERRIDE%/system/priv-app/AirCommand/AirCommand.apk}"
        LOG "- Installing platform/device AirCommand compatibility package as final override"
        ADD_TO_WORK_DIR "$AIRCOMMAND_OVERRIDE_ROOT" "system" \
            "system/priv-app/AirCommand/AirCommand.apk" \
            0 0 644 "u:object_r:system_file:s0" || { ABORT "S Pen: AirCommand override failed"; return 1; }
    else
        ADD_TO_WORK_DIR "$SPEN_SOURCE" "system" "system/priv-app/AirCommand" \
            || { ABORT "S Pen: missing AirCommand in $SPEN_SOURCE"; return 1; }
    fi

    # Target's own S Pen feature declaration (com.sec.feature.spen_usp, version from the target), which
    # apps query to tell an S Pen device. The SPenSDK framework library already comes with the source.
    if [ -f "$FW_DIR/${MODEL}_${REGION}/system/system/etc/permissions/com.sec.feature.spen_usp_level40.xml" ]; then
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/com.sec.feature.spen_usp_level40.xml" \
            0 0 644 "u:object_r:system_file:s0" || return 1
    fi
    LOG_STEP_OUT
else
    LOG "- SPen support not detected in target device. Ignoring."
fi

unset MODEL REGION AIRCOMMAND_OVERRIDE AIRCOMMAND_OVERRIDE_ROOT SPEN_SOURCE f
