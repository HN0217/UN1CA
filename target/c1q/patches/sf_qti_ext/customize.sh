# S26 SurfaceFlinger: don't force QTI display extensions on the legacy (API 30) vendor.
# See sfpatch.py. vendor.display.enable_display_extensions stays unset on c1q.
LOG "- Using AOSP SurfaceFlinger extension path on the Note20 composer"
EVAL "python3 \"$SRC_DIR/target/c1q/patches/sf_qti_ext/sfpatch.py\" \"$WORK_DIR/system/system/bin/surfaceflinger\"" || return 1
