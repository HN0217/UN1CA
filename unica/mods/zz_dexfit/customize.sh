# S26 framework.jar classes.dex is at the 65535 method-ref limit; the UN1CA hooks
# added to Instrumentation push it over. Move that class to the last (least full) dex.
FW="$APKTOOL_DIR/system/framework/framework.jar"
CLS="android/app/Instrumentation.smali"
if [ -f "$FW/smali/$CLS" ]; then
    LAST="$(find "$FW" -maxdepth 1 -type d -name 'smali_classes*' | sort -V | tail -n 1)"
    LOG "- Moving $CLS to $(basename "$LAST")"
    mkdir -p "$LAST/$(dirname "$CLS")"
    mv "$FW/smali/$CLS" "$LAST/$CLS" || return 1
fi
unset FW CLS LAST
