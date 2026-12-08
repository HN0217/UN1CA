# S26 starts KnoxGuard30Service, which needs the vendor KG 3.0 AIDL HAL / TA that the Note20
# vendor does not have: knox.kg.state becomes "Error" and SystemUI shows the KnoxGuard lock
# ("보안 문제 감지됨" 8135). unica/mods/deknox only disables the old KnoxGuardSeService, so throw in
# this constructor too; SystemServer catches it and skips "knoxguard_service" (same as deknox).
APPLY_PATCH "system" "system/framework/services.jar" \
    "$SRC_DIR/target/c1q/patches/knoxguard30_disable/services.jar/0001-Disable-KnoxGuard30.patch"
