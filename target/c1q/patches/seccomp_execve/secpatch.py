#!/usr/bin/env python3
# The S26 arm64_system_filter (seccomp for uid < 10000 zygote children: system_server,
# com.android.phone, ...) denies execve. On the Note20 vendor those processes exec helpers
# (e.g. TelephonyProvider "chmod 701 ..."), get SIGSYS and loop -> soft reboots.
# The filter allows [220,221) and denies 221 via "jge #221" -> make it "jge #222" so only
# execve is let through. usage: secpatch.py libseccomp_policy.so [--check]
import struct, sys

path = sys.argv[1]
d = bytearray(open(path, 'rb').read())
sites = []
for i in range(0, len(d) - 24, 8):
    a = struct.unpack_from('<HBBI', d, i)        # jge #220, jt=1 jf=0
    b = struct.unpack_from('<HBBI', d, i + 8)    # jge #217
    c = struct.unpack_from('<HBBI', d, i + 16)   # jge #221
    if a[0] == 0x35 and a[3] == 220 and b[0] == 0x35 and b[3] == 217 and c[0] == 0x35 and c[3] == 221 \
            and c[1] == b[1] - 1 and c[2] == b[2] - 1:
        sites.append(i + 16)
print('sites:', [hex(s) for s in sites])
if len(sites) != 1:
    sys.exit(f'expected 1 site, found {len(sites)}')
if '--check' not in sys.argv:
    struct.pack_into('<I', d, sites[0] + 4, 222)
    open(path, 'wb').write(d)
    print('patched')
