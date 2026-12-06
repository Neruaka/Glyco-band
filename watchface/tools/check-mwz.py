#!/usr/bin/env python3
"""Offline re-implementation of the Mi Fitness "Local watchface uploader" archive check.

Usage: python3 -I check-mwz.py <archive.zip>
Exit 0 and prints PASS when the archive would be accepted, exit 1 and prints FAIL otherwise.
Rules (docs/research/face-upload.md): some manifest.xml exists; its grandparent directory R
contains `preview`, `resources`, `uidmap.map` and at least one file ending in `.bin`.
Only names are checked. This script reads the archive, it never runs anything from it.
"""
import os
import sys
import tempfile
import zipfile


def found_manifest(d):
    for n in sorted(os.listdir(d)):
        p = os.path.join(d, n)
        if os.path.isdir(p):
            r = found_manifest(p)
            if r:
                return r
        elif n == "manifest.xml":
            return p
    return None


def safe_extract(z, root):
    root = os.path.realpath(root)
    for info in z.infolist():
        target = os.path.realpath(os.path.join(root, info.filename))
        if target != root and not target.startswith(root + os.sep):
            raise ValueError("unsafe path in archive: " + info.filename)
    z.extractall(root)


def main(argv):
    if len(argv) != 2:
        print("usage: check-mwz.py <archive.zip>", file=sys.stderr)
        return 2
    try:
        z = zipfile.ZipFile(argv[1])
    except (OSError, zipfile.BadZipFile) as e:
        print("FAIL: cannot read zip: %s" % e)
        return 1
    with tempfile.TemporaryDirectory() as t, z:
        root = os.path.join(t, "unzip")
        os.makedirs(root)
        try:
            safe_extract(z, root)
        except ValueError as e:
            print("FAIL: %s" % e)
            return 1
        m = found_manifest(root)
        if not m:
            print("FAIL: no manifest.xml -> 'Failed to decompress the file'")
            return 1
        g = os.path.dirname(os.path.dirname(m))
        if not os.path.realpath(g).startswith(os.path.realpath(root) + os.sep) \
                and os.path.realpath(g) != os.path.realpath(root):
            print("FAIL: manifest.xml at zip root")
            return 1
        names = os.listdir(g)
        bins = [n for n in names if n.endswith(".bin")]
        flags = {"preview": "preview" in names, "resources": "resources" in names,
                 "uidmap": "uidmap.map" in names, "bin": bool(bins)}
        print("check:", flags)
        if bins:
            with open(os.path.join(g, bins[0]), "rb") as f:
                head = f.read(0x34)
            print("bin header ok (5AA5):", head[:2] == b"\x5a\xa5",
                  "| id@0x28:", head[0x28:0x34])
        if all(flags.values()):
            print("PASS")
            return 0
        print("FAIL: lack of something")
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
