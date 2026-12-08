# S26 Knox apps run as vendor_kg (5959) / vendor_ker (5554), but the Note20 vendor passwd lacks
# those names, so bionic reports them as oem_5959 / oem_5554 and no seapp_contexts entry matches:
# zygote aborts kgclient on every start (RescueParty reboots), and removing KnoxGuard locks the
# device ("보안 문제 감지됨" 8135). Duplicate the vendor_* entries under the oem_* names.
LOG "- Mapping oem_5959/oem_5554 to the KnoxGuard/Knox ER seapp domains"
S="$WORK_DIR/system/system/system_ext/etc/selinux/system_ext_seapp_contexts"
grep -q "^user=oem_5959 " "$S" || \
    sed -n -e 's/^user=vendor_kg /user=oem_5959 /p' -e 's/^user=vendor_ker /user=oem_5554 /p' "$S" >> "$S"
grep -q "^user=oem_5959 " "$S" || return 1
