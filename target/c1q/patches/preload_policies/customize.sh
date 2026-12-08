# DevicePolicyManagerService looks up CrossDevice policy metadata that is only registered by
# CrossDevicePolicies.<clinit>. Stock S26 initializes it in the prebuilt boot image; here the
# boot image is compiled on device, so make zygote preload it (system_server dies otherwise).
LOG "- Preloading android.app.admin.metadata.CrossDevicePolicies"
P="$WORK_DIR/system/system/etc/preloaded-classes"
grep -qx "android.app.admin.metadata.CrossDevicePolicies" "$P" || \
    echo "android.app.admin.metadata.CrossDevicePolicies" >> "$P"
