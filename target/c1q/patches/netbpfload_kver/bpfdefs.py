#!/usr/bin/env python3
# bpfdefs.py <dir with *.o> [--patch]
# Mainline BPF objects carry, per program/map variant, a kernel range and a bpfloader
# (platform) range. The 4.19 variants stop at 25Q2, so on Android 17 a 4.19 kernel gets
# none of them and netd aborts. For every program/map that has NO variant valid for
# (this kernel, this platform) but has one valid for this kernel on an older platform,
# extend that variant's platform range to "no max".
import os, re, struct, subprocess, sys

KVER = (4 << 24) | (19 << 16) | 331  # 4.19.331, KVER() layout used by the bpf_*_def structs
BLVER = 0xe74                        # 26Q2 (Android 17) bpfloader version
NOMAX = 0x10000

def defs(path, secname):
    sec = subprocess.run(['readelf', '-SW', path], capture_output=True, text=True).stdout
    S = {}
    for l in sec.splitlines():
        m = re.match(r'\s*\[\s*(\d+)\]\s+(\S+)\s+\S+\s+[0-9a-f]+\s+([0-9a-f]+)\s+([0-9a-f]+)', l)
        if m: S[m.group(2)] = (int(m.group(1)), int(m.group(3), 16))
    if secname not in S: return []
    idx, base = S[secname]
    out = []
    for l in subprocess.run(['readelf', '-sW', path], capture_output=True, text=True).stdout.splitlines():
        p = l.split()
        if len(p) >= 8 and p[6] == str(idx) and p[7].endswith('_def'):
            out.append((p[7], base + int(p[1], 16), int(p[2])))
    return out

def main(d, patch, image=None):
    total = 0
    img = bytearray(open(image, 'rb').read()) if image else None
    for f in sorted(os.listdir(d)):
        if not f.endswith('.o'): continue
        path = os.path.join(d, f)
        data = bytearray(open(path, 'rb').read())
        changed = []
        for secname, kmin_i, kmax_i, blmin_i, blmax_i in (('.android_progs', 4, 5, 7, 8),):
            groups = {}
            for name, off, size in defs(path, secname):
                w = struct.unpack_from('<9I', data, off)
                base = re.sub(r'_(\d+_\d+)(_[a-z0-9]+)?_def$', '', name)
                groups.setdefault(base, []).append((name, off, w))
            for base, vs in groups.items():
                kok = [v for v in vs if v[2][kmin_i] <= KVER < v[2][kmax_i]]
                both = [v for v in kok if v[2][blmin_i] <= BLVER < v[2][blmax_i]]
                if kok and not both:
                    # newest platform range among kernel-valid variants
                    v = max(kok, key=lambda v: v[2][blmax_i])
                    changed.append((v[0], hex(v[2][blmin_i]), hex(v[2][blmax_i])))
                    if img is not None:
                        # the def struct (incl. its name/selinux strings) is patched where it sits in the image
                        size = [s for n, o, s in defs(path, secname) if o == v[1]][0]
                        blob = bytes(data[v[1]:v[1] + size])
                        new = bytearray(blob)
                        struct.pack_into('<I', new, 4 * blmax_i, NOMAX)
                        hits, k = 0, img.find(blob)
                        while k != -1:
                            img[k:k + size] = new
                            hits += 1
                            k = img.find(blob, k + size)
                        if not hits:
                            sys.exit(f'{v[0]} not found in image')
                    if patch:
                        struct.pack_into('<I', data, v[1] + 4 * blmax_i, NOMAX)
        if changed:
            print(f, changed)
            total += len(changed)
            if patch:
                open(path, 'wb').write(data)
    print('variants extended:', total)
    if img is not None:
        if total != 6:
            sys.exit(f'expected 6 variants (netd stats x2, offload tether x4), got {total}')
        open(image, 'wb').write(img)

if __name__ == '__main__':
    image = sys.argv[sys.argv.index('--image') + 1] if '--image' in sys.argv else None
    main(sys.argv[1], '--patch' in sys.argv, image)
