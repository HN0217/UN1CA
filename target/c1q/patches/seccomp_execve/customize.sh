# Allow execve in the system-uid seccomp filter (see secpatch.py). zygote uses the copy
# statically linked into libandroid_runtime.so; libseccomp_policy.so is patched to match.
LOG "- Allowing execve for system processes in the seccomp system filter"
for f in lib64/libandroid_runtime.so lib64/libseccomp_policy.so; do
    EVAL "python3 \"$SRC_DIR/target/c1q/patches/seccomp_execve/secpatch.py\" \"$WORK_DIR/system/system/$f\"" || return 1
done
