#!/usr/bin/env python3
# Patch the tethering module's netbpfload so the Android 25Q2+ minimum kernel checks
# (5.4 / 5.10 / 5.15 / 6.1) do not abort on the Note20's 4.19 LTS kernel.
# Each check is "<cmp kver>; b.hi ok; ldrb flag; tb(n)z/cbz flag, ok; log; return N".
# The flag test is turned into an unconditional branch to the same "ok" label.
# Works on the netbpfload ELF or on a whole apex_payload.img (patterns are unique).
import struct, sys

def b(off):
    return struct.pack('<I', 0x14000000 | ((off // 4) & 0x3ffffff))

def find_sites(data):
    # flag test = tbz/cbz right after "ldrb wN, [xM, #276..292]" (the isAtLeastXX bools)
    # and right before "adrp x1" (log tag of the error message)
    sites = []
    for i in range(0, len(data) - 8, 4):
        ins = struct.unpack_from('<I', data, i)[0]
        prev = struct.unpack_from('<I', data, i - 4)[0] if i >= 4 else 0
        nxt = struct.unpack_from('<I', data, i + 4)[0]
        # previous: ldrb wN, [xM, #imm] with imm in 276..292 (unsigned offset form 0x39400000)
        if (prev & 0xffc00000) != 0x39400000:
            continue
        imm = (prev >> 10) & 0xfff
        if imm not in (276, 280, 284, 288, 292):
            continue
        rt = prev & 0x1f
        # next: adrp x1
        if (nxt & 0x9f00001f) != 0x90000001:
            continue
        if (ins & 0x7f000000) == 0x36000000 and (ins & 0x1f) == rt and ((ins >> 19) & 0x1f) == 0:
            off = ((ins >> 5) & 0x3fff) * 4       # tbz/tbnz imm14
        elif (ins & 0x7f000000) == 0x34000000 and (ins & 0x1f) == rt:
            off = ((ins >> 5) & 0x7ffff) * 4      # cbz imm19
        else:
            continue
        sites.append((i, imm, off))
    return sites

def find_lib_sites(data):
    # libnetd_updatable: "cmp wN, #0x140 (kver>>18 vs 5.4); b.hi ok; [adrp]; ldrb flag; tbz flag, ok"
    sites = []
    u = lambda i: struct.unpack_from('<I', data, i)[0]
    for i in range(0, len(data) - 24, 4):
        c = u(i)
        if (c & 0xffc0001f) != 0x7100001f or ((c >> 10) & 0xfff) != 0x140:
            continue
        bh = u(i + 4)
        if (bh & 0xff00001f) != 0x54000008:
            continue
        t = i + 4 + (((bh >> 5) & 0x7ffff) * 4)
        for j in range(i + 8, i + 20, 4):
            ins = u(j)
            if (ins & 0x7f000000) == 0x36000000 and j + ((ins >> 5) & 0x3fff) * 4 == t:
                sites.append((j, t - j))
                break
    return sites

def find_sockops_site(data):
    # libnetd_updatable BpfHandler::initPrograms: on 26Q2+ the sockops program is attached
    # unconditionally ("ldrb w8,[x21,#52]; tbnz w8,#0,attach"), but it only exists for 5.15+.
    # NOP the tbnz so it falls through to the existing "kernel >= 5.15" check.
    sites = []
    u = lambda i: struct.unpack_from('<I', data, i)[0]
    for i in range(4, len(data) - 12, 4):
        ins = u(i)
        if (ins & 0x7f000000) != 0x37000000 or ((ins >> 19) & 0x1f) != 0:
            continue                                  # tbnz wN, #0, ...
        prev = u(i - 4)
        if (prev & 0xffc00000) != 0x39400000 or ((prev >> 10) & 0xfff) != 52 or (prev & 0x1f) != (ins & 0x1f):
            continue                                  # ldrb wN, [xM, #52]
        if (u(i + 4) & 0x9f000000) != 0x90000000:
            continue                                  # adrp
        nx = u(i + 8)
        if (nx & 0xffc00000) != 0x39400000 or ((nx >> 10) & 0xfff) != 36:
            continue                                  # ldrb wK, [xL, #36]
        sites.append(i)
    return sites

def main(path, check_only=False):
    data = bytearray(open(path, 'rb').read())
    if '--lib' in sys.argv:
        sites = find_lib_sites(data)
        so = find_sockops_site(data)
        print('lib sites:', [(hex(i), hex(o)) for i, o in sites], 'sockops:', [hex(i) for i in so])
        # sockops gate appears twice (attach + its follow-up setup), both with the same 5.15 fallback
        if len(sites) != 1 or len(so) != 2:
            sys.exit(f'expected 1+2 libnetd_updatable sites, found {len(sites)}+{len(so)}')
        if not check_only:
            i, o = sites[0]
            data[i:i + 4] = b(o)
            for s in so:
                data[s:s + 4] = struct.pack('<I', 0xd503201f)   # nop
            open(path, 'wb').write(data)
            print('patched lib sites')
        return
    sites = find_sites(data)
    # 276 = "V requires 4.19" is satisfied by 4.19.331 and left alone
    todo = [s for s in sites if s[1] != 276]
    print('sites:', [(hex(i), imm, hex(off)) for i, imm, off in sites])
    if len(todo) != 4:
        # cbz for 276 shares the pattern only in its own block; we expect 25Q2,25Q4,26Q3,27Q2
        sys.exit(f'expected 4 kernel-check sites, found {len(todo)}')
    if check_only:
        return
    for i, imm, off in todo:
        data[i:i + 4] = b(off)
    open(path, 'wb').write(data)
    print('patched', len(todo), 'sites')

if __name__ == '__main__':
    main(sys.argv[1], '--check' in sys.argv)
