CERT_PREFIX="aosp"
$ROM_IS_OFFICIAL && CERT_PREFIX="unica"

if [ ! -f "$SRC_DIR/security/${CERT_PREFIX}_platform.x509.pem" ]; then
    ABORT "File not found: security/${CERT_PREFIX}_platform.x509.pem"
fi

if [[ "$SOURCE_FIRMWARE" == SM-S942* ]]; then
    # S26 InstallPackageHelper moved again; anchor-based port of the oneui85 patch
    LOG "- Applying \"Allow custom platform signature\" (S26) to /system/system/framework/services.jar"
    DECODE_APK "system" "system/framework/services.jar" || return 1
    EVAL "python3 \"$MODPATH/s26_sig.py\" \"$APKTOOL_DIR/system/framework/services.jar\"" || return 1
elif [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 36 ]; then
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0002-Allow-custom-platform-signature-oneui85.patch"
else
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0001-Allow-custom-platform-signature.patch"
fi

CERT_SIGNATURE="$(sed "/CERTIFICATE/d" "$SRC_DIR/security/${CERT_PREFIX}_platform.x509.pem" | tr -d "\n" | base64 -d | xxd -p -c 0)"
SMALI_PATCH "system" "system/framework/services.jar" \
    "smali_classes2/com/android/server/pm/InstallPackageHelper.smali" "replace" \
    '<init>(Lcom/android/server/pm/PackageManagerService;Lcom/android/server/pm/AppDataHelper;Lcom/android/server/pm/RemovePackageHelper;Lcom/android/server/pm/DeletePackageHelper;Lcom/android/server/pm/BroadcastHelper;)V' \
    'CONFIG_CUSTOM_PLATFORM_SIGNATURE' \
    "$CERT_SIGNATURE" \
    > /dev/null

unset CERT_PREFIX CERT_SIGNATURE
