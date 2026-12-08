#!/usr/bin/env bash
# make_apex.sh <tethering capex or apex> <output .apex> <src dir>
# Rebuild the tethering apex with netbpfload's 25Q2+ kernel version checks bypassed.
# The payload is patched in place (4 instructions), then re-signed with the AOSP test keys
# the same way unica/patches/bluetooth re-signs com.android.bt.
set -e
IN="$1"; OUT="$2"; SRC="$3"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

if unzip -l "$IN" | grep -q ' original_apex$'; then
    unzip -q -o "$IN" original_apex -d "$T"
    APEX="$T/original_apex"
else
    APEX="$IN"
fi
mkdir "$T/x"
unzip -q -o "$APEX" -d "$T/x"
rm -rf "$T/x/META-INF"

P="$T/x/apex_payload.img"
SALT="$(avbtool info_image --image "$P" | awk '/Salt:/ {print $2; exit}')"
avbtool erase_footer --image "$P"
D="$SRC/target/c1q/patches/netbpfload_kver"
# 1. netbpfload: skip the 25Q2+/25Q4+/26Q3+/27Q2+ minimum kernel aborts
python3 "$D/nbpatch.py" "$P"
# 2. libnetd_updatable.so (netd): skip "25Q2+ platform with kernel version < 5.4.0 is unsupported"
python3 "$D/nbpatch.py" "$P" --lib
# 3. BPF objects: keep the 4.19 program variants (capped at 25Q2/25Q4) loadable on 26Q2
mkdir -p "$T/bpf"
debugfs -R "rdump /etc/bpf/mainline $T/bpf" "$P" > /dev/null 2>&1
python3 "$D/bpfdefs.py" "$T/bpf/mainline" --image "$P"
avbtool add_hashtree_footer --do_not_generate_fec --algorithm SHA256_RSA4096 --hash_algorithm sha256 \
    --key "$SRC/security/avb/testkey_rsa4096.pem" --prop "apex.key:com.android.tethering" \
    --salt "$SALT" --image "$P"
avbtool extract_public_key --key "$SRC/security/avb/testkey_rsa4096.pem" --output "$T/x/apex_pubkey"

# apex entries must be stored, not deflated; signapk aligns them to 4096
(cd "$T/x" && zip -q -0 -r -X "$T/unsigned.apex" .)
CERT_PREFIX="aosp"
[ -f "$SRC/security/unica_platform.pk8" ] && CERT_PREFIX="unica"
signapk -a 4096 --align-file-size "$SRC/security/${CERT_PREFIX}_platform.x509.pem" "$SRC/security/${CERT_PREFIX}_platform.pk8" \
    "$T/unsigned.apex" "$OUT"
avbtool verify_image --image <(unzip -p "$OUT" apex_payload.img) > /dev/null 2>&1 || true
echo "built $OUT"
