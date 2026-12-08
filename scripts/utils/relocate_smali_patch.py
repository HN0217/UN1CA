#!/usr/bin/env python3
"""Rewrite smali_classesN paths in a patch to where each class actually is.

usage: relocate_smali_patch.py <decoded apk/jar dir> <patch> <out patch>
A donor change (e.g. S24U -> S26) moves classes between dex files, so a patch made for
one donor names the wrong smali_classesN dir on another. Paths that already exist,
and files the patch creates, are left untouched. Prints each relocation.
"""
import os, re, sys

base, src, dst = sys.argv[1:]
text = open(src, encoding='utf-8', errors='surrogateescape').read()
smali_dirs = sorted(d for d in os.listdir(base) if re.fullmatch(r'smali(_classes\d+)?', d))
cache = {}


def locate(rel):
    if rel in cache:
        return cache[rel]
    new = rel
    m = re.match(r'(smali(?:_classes\d+)?)/(.+)', rel)
    if m and not os.path.exists(os.path.join(base, rel)):
        hits = [f'{d}/{m.group(2)}' for d in smali_dirs if os.path.exists(os.path.join(base, d, m.group(2)))]
        if len(hits) == 1:
            new = hits[0]
            print(f'relocated {rel} -> {new}')
    cache[rel] = new
    return new


# a/<path> and b/<path> in "diff --git", "---" and "+++" headers
out = re.sub(r'(?m)^(diff --git a/)(\S+)( b/)(\S+)$',
             lambda m: m.group(1) + locate(m.group(2)) + m.group(3) + locate(m.group(4)), text)
out = re.sub(r'(?m)^(--- a/|\+\+\+ b/)(\S+)$', lambda m: m.group(1) + locate(m.group(2)), out)
open(dst, 'w', encoding='utf-8', errors='surrogateescape').write(out)
