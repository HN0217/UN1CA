#!/usr/bin/env bash
# Re-derive a smali git patch against the pristine S26 decode (~/fw/s26pristine/<jar>)
# and store it as <patchdir>/s26/<name>, which APPLY_PATCH prefers for SM-S942* donors.
# usage: regen_s26_patch.sh <patch> <jar dir name, e.g. services.jar> [sed expr applied to the patch first]
set -e
P="$(realpath "$1")"; D="$HOME/fw/s26pristine/$2"; SED="${3:-}"
[ -d "$2" ] && D="$2"  # or an explicit decoded dir
[ -d "$D" ] || { echo "no pristine decode: $D" >&2; exit 1; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
python3 "$(dirname "$0")/relocate_smali_patch.py" "$D" "$P" "$T/p.patch"
[ -n "$SED" ] && sed -i -e "$SED" "$T/p.patch"
mkdir -p "$T/a" "$T/b"
for f in $(grep -oP '^\+\+\+ b/\K\S+' "$T/p.patch"); do
    # file created by the patch itself
    grep -qxF -- "--- /dev/null" <(grep -B1 -xF -- "+++ b/$f" "$T/p.patch") && continue
    [ -f "$D/$f" ] || { echo "missing in pristine: $f" >&2; exit 1; }
    mkdir -p "$T/a/$(dirname "$f")" "$T/b/$(dirname "$f")"
    cp "$D/$f" "$T/a/$f"; cp "$D/$f" "$T/b/$f"
done
(cd "$T/b" && patch -p1 -F"${FUZZ:-3}" -l --no-backup-if-mismatch -r - < "$T/p.patch")
mkdir -p "$(dirname "$P")/s26"
OUT="$(dirname "$P")/s26/$(basename "$P")"
sed '/^diff --git/,$d' "$P" > "$OUT"
(cd "$T" && git diff --no-index a b || true) | sed -e 's#^diff --git a/a/#diff --git a/#' -e 's# b/b/# b/#' \
    -e 's#^--- a/a/#--- a/#' -e 's#^+++ b/b/#+++ b/#' >> "$OUT"
echo "-- " >> "$OUT"
# verify it applies strictly to the pristine tree
(cd "$D" && git apply --check --unsafe-paths "$OUT") && echo "ok: ${OUT#$HOME/UN1CA9/}"
