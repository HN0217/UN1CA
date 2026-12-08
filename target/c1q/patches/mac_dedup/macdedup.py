#!/usr/bin/env python3
# S26 SELinuxMMAC rejects (-> "Unable to load SELinux MMAC policy", system_server dies):
#  1. global-seinfo signers present in two files: the Note20 vendor_mac_permissions.xml
#     repeats the platform/media signers of plat_mac_permissions.xml -> drop them from plat.
#  2. package-only signers: flag ignore_mac_permissions_package skips <package>, leaving the
#     signer empty (Note20 vendor: com.att.iqi) -> drop them from vendor.
# usage: macdedup.py <plat_mac_permissions.xml> <vendor_mac_permissions.xml>
import re, sys, xml.etree.ElementTree as ET

plat, vendor = sys.argv[1], sys.argv[2]

def sigset(el):
    s = {el.attrib['signature'].lower()} if 'signature' in el.attrib else set()
    return frozenset(s | {c.attrib['signature'].lower() for c in el.findall('cert')})

def rewrite(path, should_drop):
    text = open(path).read()
    removed = []
    def drop(m):
        el = ET.fromstring(m.group(0))
        if should_drop(el):
            removed.append(el.find('seinfo').attrib.get('value') if el.find('seinfo') is not None
                           else [p.attrib.get('name') for p in el.findall('package')])
            return ''
        return m.group(0)
    out = re.sub(r'[ \t]*<signer\b.*?</signer>[ \t]*\n?', drop, text, flags=re.S)
    ET.fromstring(out)  # still valid XML
    print(f'removed from {path.split("/")[-1]}:', removed)
    if removed:
        open(path, 'w').write(out)

rewrite(vendor, lambda el: not el.findall('seinfo'))
vend = {sigset(s) for s in ET.parse(vendor).getroot().findall('signer') if s.findall('seinfo')}
rewrite(plat, lambda el: bool(el.findall('seinfo')) and sigset(el) in vend)
