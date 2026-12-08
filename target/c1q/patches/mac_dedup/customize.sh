# Avoid duplicate MMAC signers between S26 system and Note20 vendor (see macdedup.py).
LOG "- Removing MMAC signers duplicated by vendor_mac_permissions.xml"
EVAL "python3 \"$SRC_DIR/target/c1q/patches/mac_dedup/macdedup.py\" \"$WORK_DIR/system/system/etc/selinux/plat_mac_permissions.xml\" \"$WORK_DIR/vendor/etc/selinux/vendor_mac_permissions.xml\"" || return 1
