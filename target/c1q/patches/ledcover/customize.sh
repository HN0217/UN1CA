# Official Note20 LED View Cover: the S26 base keeps the cover feature xmls but has no LedCoverService.
# App and its privapp allowlist come together (a priv-app without its allowlist bootloops).
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/priv-app/LedCoverService" 0 0 755 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/privapp-permissions-com.sec.android.cover.ledcover.xml" 0 0 644 "u:object_r:system_file:s0"
