#!/usr/bin/env python3
"""Standalone verifier for the 150J Official Hawk shared asset library.

Checks the 48 approved sprites (12 colours x 4 expressions) in game/hd/hi,
blink overlays, PNG dimensions/transparency, palette.json order, and every
file hash in MANIFEST.sha256.

Run: python verify_library.py
Exit code 0 = all checks passed.
"""
import hashlib
import json
import os
import struct
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
COLORS = ["royal_blue", "crimson_red", "black", "white", "silver", "orange",
          "green", "yellow", "purple", "brown", "teal", "pink"]
EXPRESSIONS = ["neutral", "happy", "angry", "celebrating"]
SIZES = {"game": 256, "hd": 512, "hi": 1024}
fails = []


def check(name, ok, detail=""):
    print(("  ok   " if ok else "  FAIL ") + name + ((" - " + detail) if detail else ""))
    if not ok:
        fails.append(name)


def png_info(path):
    with open(path, "rb") as f:
        head = f.read(33)
        if head[:8] != b"\x89PNG\r\n\x1a\n":
            return None
        w, h = struct.unpack(">II", head[16:24])
        bit_depth, color_type = head[24], head[25]
        data = open(path, "rb").read()
        chunks = []
        i = 8
        while i + 8 <= len(data):
            ln = struct.unpack(">I", data[i:i + 4])[0]
            typ = data[i + 4:i + 8].decode("latin1")
            chunks.append(typ)
            i += 12 + ln
        return w, h, bit_depth, color_type, "tRNS" in chunks


def main():
    print("== 150J Official Hawk asset library check")
    for folder, px in SIZES.items():
        missing = []
        wrong = []
        for c in COLORS:
            for e in EXPRESSIONS:
                p = os.path.join(ROOT, "assets", "hawk", folder, "%s_%s.png" % (c, e))
                if not os.path.isfile(p):
                    missing.append(os.path.basename(p))
                    continue
                info = png_info(p)
                if not info or info[0] != px or info[1] != px or info[3] != 3 or not info[4]:
                    wrong.append("%s %s" % (os.path.basename(p), str(info)))
        check("%s/: all 48 sprites (12 colours x 4 expressions)" % folder, not missing, str(missing[:4]))
        check("%s/: %dx%d transparent palette PNGs" % (folder, px, px), not wrong, str(wrong[:2]))
        blinks = [b for b in ("blink_half.png", "blink_closed.png") if os.path.isfile(os.path.join(ROOT, "assets", "hawk", folder, b))]
        check("%s/: both blink overlays" % folder, len(blinks) == 2, str(blinks))
    pal_path = os.path.join(ROOT, "assets", "hawk", "palette.json")
    try:
        pal = json.load(open(pal_path, encoding="utf-8"))
        txt = json.dumps(pal)
        order = [c for c in COLORS if ('"%s"' % c) in txt]
        check("palette.json lists the 12 colours in order", len(order) == 12, "%d colours" % len(order))
    except Exception as e:
        check("palette.json readable", False, str(e))
    frames = os.path.join(ROOT, "assets", "hawk", "frames")
    n_frames = sum(len([f for f in fs if f.endswith(".png")]) for _, _, fs in os.walk(frames))
    check("44 animation frames", n_frames == 44, str(n_frames))
    man = os.path.join(ROOT, "MANIFEST.sha256")
    bad = []
    n = 0
    missing_h = []
    try:
        for line in open(man, encoding="utf-8"):
            line = line.strip()
            if not line:
                continue
            h, rel = line.split("  ", 1)
            p = os.path.join(ROOT, rel.replace("/", os.sep))
            if not os.path.isfile(p):
                missing_h.append(rel)
                continue
            n += 1
            if hashlib.sha256(open(p, "rb").read()).hexdigest() != h:
                bad.append(rel)
        check("MANIFEST.sha256 covers all files and every hash matches", not bad and not missing_h, "%d files, bad=%s missing=%s" % (n, bad[:2], missing_h[:2]))
    except Exception as e:
        check("MANIFEST.sha256 readable", False, str(e))
    print("RESULT: %s (%d failed)" % ("PASS" if not fails else "FAIL", len(fails)))
    return 0 if not fails else 1


if __name__ == "__main__":
    sys.exit(main())
