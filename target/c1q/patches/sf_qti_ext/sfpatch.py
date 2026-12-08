#!/usr/bin/env python3
# The S26 SurfaceFlinger turns on its QTI extensions unconditionally when
# ro.product.first_api_level is < 34 ("cmp w20, #34; b.lt enable"), otherwise only if
# vendor.display.enable_display_extensions is set. Those extensions expect the SM8850
# composer and crash (HwcSlotTracker::getSlot) against the Note20's 2020 composer, so drop
# the legacy shortcut: unset property -> QtiNullSurfaceFlingerExtension (plain AOSP path).
import struct, sys

path = sys.argv[1]
data = bytearray(open(path, 'rb').read())
u = lambda i: struct.unpack_from('<I', data, i)[0]
sites = []
for i in range(0, len(data) - 16, 4):
    c = u(i)
    # cmp wN, #0x22  (subs wzr, wN, #34)
    if (c & 0xffc0001f) != 0x7100001f or ((c >> 10) & 0xfff) != 0x22:
        continue
    bl = u(i + 4)
    if (bl & 0xff00001f) != 0x5400000b:          # b.lt
        continue
    # followed by adrp x1 / add x1 (property name) for enable_display_extensions
    if (u(i + 8) & 0x9f00001f) != 0x90000001 or (u(i + 12) & 0xffc003ff) != 0x91000021:
        continue
    sites.append(i)
print('sites:', [hex(i) for i in sites])
# SurfaceFlinger, RenderSurface, DisplaySurface and FramebufferSurface factories
if len(sites) != 4:
    sys.exit(f'expected 4 sites, found {len(sites)}')
if '--check' not in sys.argv:
    for s in sites:
        data[s + 4:s + 8] = struct.pack('<I', 0xd503201f)   # nop the b.lt
    open(path, 'wb').write(data)
    print('patched')
