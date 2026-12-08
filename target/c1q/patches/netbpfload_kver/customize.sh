# The S26 (Android 17) tethering module's netbpfload refuses kernels older than 5.4
# ("Android 25Q2 requires kernel 5.4."), and init then reboots with "bpfloader-failed".
# The Note20 runs the 4.19 LTS kernel, so ship a copy of the module with those checks bypassed.
# Programs/maps the kernel cannot back are still skipped by netbpfload's own per-program version ranges.
TETHERING_CAPEX="$WORK_DIR/system/system/apex/com.google.android.tethering_compressed.apex"
TETHERING_APEX="$WORK_DIR/system/system/apex/com.google.android.tethering.apex"

if [ -f "$TETHERING_CAPEX" ]; then
    LOG "- Bypassing netbpfload 5.4+ kernel checks in com.google.android.tethering"
    EVAL "bash \"$SRC_DIR/target/c1q/patches/netbpfload_kver/make_apex.sh\" \"$TETHERING_CAPEX\" \"$TETHERING_APEX\" \"$SRC_DIR\"" || return 1
    DELETE_FROM_WORK_DIR "system" "system/apex/com.google.android.tethering_compressed.apex" || return 1
    SET_METADATA "system" "system/apex/com.google.android.tethering.apex" 0 0 644 "u:object_r:system_file:s0" || return 1
fi

unset TETHERING_CAPEX TETHERING_APEX
