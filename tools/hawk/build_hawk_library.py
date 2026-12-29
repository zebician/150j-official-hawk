#!/usr/bin/env python
"""Builds the 150J Official Hawk asset library from the rendered masters.

Inputs (rendered by tools/hawk/render_hawks.tscn and render_animations.tscn):
  <temp>/hawk_master/<id>_<expr>.png            48 bust sprites, 2048 px, transparent
  <temp>/hawk_full/royal_blue_<expr>_full.png   4 full-body sprites, 2048 px
  <temp>/hawk_blink/<id>_<blink|neutral>.png    blink frames, 1024 px
  <temp>/hawk_frames/<anim>_<nn>.png            44 animation frames, 512 px
  <temp>/hawk_frames_<sheet>                     n/a

Outputs:
  assets/hawk/{game,hd,hi,logo,frames,sheets,reference}/...  (repo asset library)
  <local path>)

Run:  python tools/hawk/build_hawk_library.py
"""
import os
import shutil
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MASTER = "<temp>/hawk_master"
FULL = "<temp>/hawk_full"
BLINK = "<temp>/hawk_blink"
FRAMES = "<temp>/hawk_frames"
ASSETS = os.path.join(ROOT, "assets", "hawk")
DESKTOP = "<local path>"
FFMPEG = "ffmpeg"
FONT_BOLD = "C:/Windows/Fonts/bahnschrift.ttf"
FONT_FALLBACK = "C:/Windows/Fonts/segoeuib.ttf"
FONT_REGULAR = "C:/Windows/Fonts/segoeui.ttf"

NAVY = (16, 36, 92)
NAVY_DARK = (10, 22, 58)
GOLD = (245, 197, 24)
GOLD_LIGHT = (255, 228, 107)
CRIMSON = (200, 32, 47)
WHITE = (247, 248, 250)
MUTED = (170, 186, 214)

COLORS = [
    dict(id="royal_blue", name="Royal Blue", main="C8202F", dark="8A1220", light="E8474F", wing="2A5FD6", wing_dark="163B99", wing_light="5B87EC", mark="circle", ink="FFFFFF", note="Official 150J colourway: crimson crest and tail, royal blue wings."),
    dict(id="crimson_red", name="Crimson Red", main="C8202F", dark="8A1220", light="E8474F", wing="D62B3A", wing_dark="961826", wing_light="F05A62", mark="triangle", ink="FFFFFF", note="Crimson plumage with deeper crimson wings."),
    dict(id="black", name="Black", main="23262B", dark="101216", light="4A505C", wing="33373F", wing_dark="15171C", wing_light="5E6675", mark="diamond", ink="F5C518", note="Charcoal black plumage; gold ink on the badge."),
    dict(id="white", name="White", main="F2F4F7", dark="C3CCD8", light="FFFFFF", wing="EEF1F6", wing_dark="BCC6D4", wing_light="FFFFFF", mark="square", ink="1B1F24", note="Bright white plumage with cool grey shadows."),
    dict(id="silver", name="Silver", main="A9B2BD", dark="6F7A87", light="DCE2EA", wing="8E99A6", wing_dark="5D6773", wing_light="C6CED8", mark="ring", ink="1B1F24", note="Steel silver plumage, darker and cooler than White; ring badge."),
    dict(id="orange", name="Orange", main="F07818", dark="A94E0A", light="FF9A45", wing="F07818", wing_dark="A94E0A", wing_light="FFA45A", mark="chevron", ink="1B1F24", note="Bright orange plumage."),
    dict(id="green", name="Green", main="2E9E4F", dark="1B6B34", light="5CCB7D", wing="2E9E4F", wing_dark="1B6B34", wing_light="66D489", mark="cross", ink="FFFFFF", note="Leaf green plumage."),
    dict(id="yellow", name="Yellow", main="F5C518", dark="B38A07", light="FFE466", wing="F5C518", wing_dark="B38A07", wing_light="FFEA7A", mark="star", ink="1B1F24", note="Golden yellow plumage."),
    dict(id="purple", name="Purple", main="7A3FB8", dark="4E247C", light="A66EE0", wing="7A3FB8", wing_dark="4E247C", wing_light="B27DEB", mark="crescent", ink="FFFFFF", note="Royal purple plumage."),
    dict(id="brown", name="Brown", main="7B4A2B", dark="4F2C16", light="A8704B", wing="7B4A2B", wing_dark="4F2C16", wing_light="B37A54", mark="bars1", ink="FFFFFF", note="Earth brown plumage."),
    dict(id="teal", name="Teal", main="12938E", dark="0A5F5C", light="3FC4BE", wing="12938E", wing_dark="0A5F5C", wing_light="4DD1CB", mark="bars2", ink="FFFFFF", note="Ocean teal plumage."),
    dict(id="pink", name="Pink", main="E85D9E", dark="9E3064", light="FF8FC2", wing="E85D9E", wing_dark="9E3064", wing_light="FFA2CE", mark="dots", ink="1B1F24", note="Bubblegum pink plumage."),
]
EXPRESSIONS = ["neutral", "happy", "angry", "celebrating"]
EXPR_LABELS = {
    "neutral": ("Neutral", "Relaxed, friendly, confident. Default board state."),
    "happy": ("Happy", "Smiling face and bright eyes. After correct placements."),
    "angry": ("Angry (Wrong Move)", "Lowered brows, narrowed eyes, puffed crest, frustrated pose."),
    "celebrating": ("Celebrating (Level Complete!)", "Raised wings, open smiling beak, sparkles."),
}
ANIMS = [
    ("idle_breathing", "Idle breathing", 6, "2.6 s loop", "Gentle breathing scale. Menus, guides, selected tiles."),
    ("blink", "Blink", 5, "0.18 s, every 3.5-5 s", "Eyelid overlay on the neutral face."),
    ("selection", "Selection", 5, "0.24 s once", "Quick pop when a hawk is picked."),
    ("correct_placement", "Correct placement", 6, "0.55 s once", "Happy face, hop and pop, then neutral."),
    ("angry_reaction", "Angry reaction", 6, "0.55 s once", "Angry face shakes, then stays angry until fixed."),
    ("mistake_correction", "Mistake correction", 8, "0.85 s once", "Happy face, two hops, then neutral."),
    ("victory_celebration", "Victory celebration", 8, "0.8 s per bounce, loop", "Celebrating face bounces with the wings raised."),
]
MARKS = ["circle", "triangle", "diamond", "square", "ring", "chevron", "cross", "star", "crescent", "bars1", "bars2", "dots"]

_font_cache = {}


def font(size, bold=True):
    key = (size, bold)
    if key in _font_cache:
        return _font_cache[key]
    path = FONT_BOLD if bold else FONT_REGULAR
    try:
        f = ImageFont.truetype(path, size)
    except Exception:
        try:
            f = ImageFont.truetype(FONT_FALLBACK, size)
        except Exception:
            f = ImageFont.load_default()
    _font_cache[key] = f
    return f


def hexc(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def open_rgba(path):
    return Image.open(path).convert("RGBA")


def master(cid, expr, size=2048):
    return open_rgba(f"{MASTER}/{cid}_{expr}.png")


def load_scaled(path, px):
    return open_rgba(path).resize((px, px), Image.LANCZOS)


def save_quantized(img, path, colors=256):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    q = img.convert("RGBA").quantize(colors=colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    q.save(path, optimize=True)


def text(draw, xy, s, size, fill, bold=True, anchor="la", shadow=False, spacing=4):
    f = font(size, bold)
    if shadow:
        draw.text((xy[0] + max(2, size // 24), xy[1] + max(2, size // 24)), s, font=f, fill=(0, 0, 0, 150), anchor=anchor, spacing=spacing)
    draw.text(xy, s, font=f, fill=fill, anchor=anchor, spacing=spacing)


def wrap(draw, s, size, max_w, bold=False):
    f = font(size, bold)
    words = s.split()
    lines, cur = [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if draw.textlength(t, font=f) <= max_w:
            cur = t
        else:
            if cur:
                lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def draw_wrapped(draw, xy, s, size, fill, max_w, bold=False, line_gap=6, anchor_center=False):
    f = font(size, bold)
    lines = wrap(draw, s, size, max_w, bold)
    y = xy[1]
    for ln in lines:
        if anchor_center:
            draw.text((xy[0], y), ln, font=f, fill=fill, anchor="ma")
        else:
            draw.text((xy[0], y), ln, font=f, fill=fill)
        y += size + line_gap
    return y


def navy_bg(w, h, rays=True):
    img = Image.new("RGB", (w, h), NAVY_DARK)
    d = ImageDraw.Draw(img, "RGBA")
    # Vertical gradient.
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(NAVY_DARK[i] + (NAVY[i] - NAVY_DARK[i]) * (0.35 + 0.65 * abs(1 - 2 * t) * 0.5 + 0.3 * (1 - t))) for i in range(3))
        d.line([(0, y), (w, y)], fill=(min(c[0], 26), min(c[1], 54), min(c[2], 128)))
    if rays:
        ray = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        rd = ImageDraw.Draw(ray)
        stripe = max(60, w // 26)
        x = -h
        while x < w + h:
            rd.polygon([(x, 0), (x + stripe, 0), (x + stripe + h, h), (x + h, h)], fill=(60, 96, 200, 26))
            x += stripe * 2 + 40
        img = Image.alpha_composite(img.convert("RGBA"), ray)
    return img.convert("RGBA")


def paste_center(canvas, im, cx, cy):
    canvas.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))


def circle_mask(size):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).ellipse((0, 0, size - 1, size - 1), fill=255)
    return m


def grayscale_rgba(im):
    im = im.convert("RGBA")
    r, g, b, a = im.split()
    gray = Image.merge("RGB", (r, g, b)).convert("L")
    out = Image.merge("RGBA", (gray, gray, gray, a))
    return out


def save_rgb(img, path, quality=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    rgb = Image.new("RGB", img.size, NAVY_DARK)
    if img.mode == "RGBA":
        rgb.paste(img, (0, 0), img)
    else:
        rgb = img.convert("RGB")
    if quality:
        rgb.save(path, quality=quality, optimize=True, subsampling=1)
    else:
        rgb.save(path, optimize=True)


# ------------------------------------------------------------------ library textures

def build_textures():
    print("textures...")
    for c in COLORS:
        for e in EXPRESSIONS:
            src = f"{MASTER}/{c['id']}_{e}.png"
            hi = load_scaled(src, 1024)
            hd = load_scaled(src, 512)
            game = load_scaled(src, 256)
            save_quantized(hi, f"{ASSETS}/hi/{c['id']}_{e}.png")
            save_quantized(hd, f"{ASSETS}/hd/{c['id']}_{e}.png")
            save_quantized(game, f"{ASSETS}/game/{c['id']}_{e}.png")
        for suffix, name in (("blink_half", "blink_half"), ("blink_closed", "blink_closed")):
            src = f"{BLINK}/{c['id']}_{suffix}.png"
            save_quantized(load_scaled(src, 512), f"{ASSETS}/hd/{name}.png")
            save_quantized(load_scaled(src, 256), f"{ASSETS}/game/{name}.png")
    for suffix in ("blink_half", "blink_closed"):
        save_quantized(load_scaled(f"{BLINK}/royal_blue_{suffix}.png", 1024), f"{ASSETS}/hi/{suffix}.png")
    # Full body official mascot.
    os.makedirs(f"{ASSETS}/logo", exist_ok=True)
    for e in EXPRESSIONS:
        full_hi = load_scaled(f"{FULL}/royal_blue_{e}_full.png", 1024)
        save_quantized(full_hi, f"{ASSETS}/logo/official_hawk_full_{e}.png")
    # Animation frames.
    for anim, label, n, dur, desc in ANIMS:
        for i in range(n):
            src = f"{FRAMES}/{anim}_{i:02d}.png"
            save_quantized(load_scaled(src, 512), f"{ASSETS}/frames/{anim}/{anim}_{i:02d}.png")
    # Reference images (compressed for repo docs).
    os.makedirs(f"{ASSETS}/reference", exist_ok=True)
    ref = Image.open(os.path.join(ASSETS, "reference", "hawkdoku_approved_reference.png")).convert("RGB")
    ref.save(os.path.join(ASSETS, "reference", "hawkdoku_approved_reference.jpg"), quality=90, optimize=True)


# ------------------------------------------------------------------ logos

def build_logos():
    print("logos...")
    logo_dir = f"{ASSETS}/logo"
    os.makedirs(logo_dir, exist_ok=True)
    full = open_rgba(f"{FULL}/royal_blue_neutral_full.png")
    full1024 = full.resize((1024, 1024), Image.LANCZOS)
    save_quantized(full1024, f"{logo_dir}/150j_hawk_logo.png")

    # Emblem: gold ring, royal blue disc, official hawk bust, 150J ribbon.
    S = 1024
    em = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(em)
    cx = cy = S // 2
    d.ellipse((18, 18, S - 18, S - 18), fill=(20, 24, 38, 255))
    d.ellipse((30, 30, S - 30, S - 30), fill=GOLD + (255,))
    d.ellipse((72, 72, S - 72, S - 72), fill=hexc("16337F") + (255,))
    disc = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dd = ImageDraw.Draw(disc)
    dd.ellipse((88, 88, S - 88, S - 88), fill=(26, 58, 148, 255))
    for k in range(24):
        import math
        a = k * math.pi * 2 / 24
        x1 = cx + math.cos(a) * 110
        y1 = cy + math.sin(a) * 110
        x2 = cx + math.cos(a) * 430
        y2 = cy + math.sin(a) * 430
        dd.line((x1, y1, x2, y2), fill=(46, 86, 190, 70), width=26)
    disc.putalpha(Image.composite(disc.split()[3], Image.new("L", (S, S), 0), circle_mask(S).point(lambda v: v)))
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse((88, 88, S - 88, S - 88), fill=255)
    em = Image.alpha_composite(em, Image.composite(disc, Image.new("RGBA", (S, S), (0, 0, 0, 0)), m))
    bust = master("royal_blue", "neutral").resize((820, 820), Image.LANCZOS)
    paste_center(em, bust, cx, cy - 26)
    d = ImageDraw.Draw(em)
    # Ribbon plate.
    d.rounded_rectangle((188, 822, 836, 952), radius=40, fill=GOLD + (255,), outline=(20, 24, 38, 255), width=10)
    text(d, (cx, 884), "150J OFFICIAL HAWK", 64, (20, 24, 38), anchor="mm")
    save_quantized(em, f"{logo_dir}/150j_hawk_emblem.png")

    # Horizontal lockup (transparent): text left, full-body hawk right.
    W, H = 2400, 1200
    lock = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lock)
    d.text((110, 300), "150J", font=font(330, True), fill=GOLD + (255,), stroke_width=18, stroke_fill=(20, 24, 38, 255))
    d.text((118, 640), "OFFICIAL HAWK", font=font(122, True), fill=WHITE + (255,), stroke_width=10, stroke_fill=(20, 24, 38, 255))
    d.rounded_rectangle((118, 800, 1210, 812), radius=6, fill=CRIMSON + (255,))
    d.text((118, 846), "150Jayhawkers Studios", font=font(76, True), fill=hexc("9FBBFF") + (255,))
    d.text((118, 946), "BrainHawk  •  HawkDoku  •  Sort150", font=font(52, False), fill=WHITE + (230,))
    hawk = full.resize((1050, 1050), Image.LANCZOS)
    lock.alpha_composite(hawk, (1280, 70))
    lock.save(f"{logo_dir}/150j_hawk_logo_lockup.png", optimize=True)
    # Dark preview.
    prev = Image.new("RGB", (W, H), NAVY_DARK)
    prev.paste(lock, (0, 0), lock)
    prev.save(f"{logo_dir}/150j_hawk_logo_lockup_preview.jpg", quality=90, optimize=True)


# ------------------------------------------------------------------ sheets

def build_sheets():
    print("sheets...")
    SD = f"{ASSETS}/sheets"
    os.makedirs(SD, exist_ok=True)

    # 1. Character design reference sheet.
    W, H = 2560, 1700
    img = navy_bg(W, H)
    d = ImageDraw.Draw(img)
    text(d, (84, 56), "150J OFFICIAL HAWK", 112, GOLD, shadow=True)
    text(d, (88, 196), "Character Design Reference Sheet  •  Approved redesign (HawkDoku character set)", 38, WHITE, bold=False)
    d.rectangle((84, 256, W - 84, 260), fill=GOLD)
    hero = open_rgba(f"{FULL}/royal_blue_neutral_full.png").resize((960, 960), Image.LANCZOS)
    img.alpha_composite(hero, (60, 300))
    text(d, (540, 1280), "Official Royal Blue hawk  •  full body (neutral)", 34, MUTED, bold=False, anchor="ma")
    # Trait callouts.
    traits = [
        ("Crimson feather crest", "Swept-back flame crest with a royal blue accent streak."),
        ("Royal blue wings", "Layered feathers, darker shadow feathers, light highlights."),
        ("White chest and cheek feathers", "Fixed white face mask and cheek tufts on every color."),
        ("Short hooked golden beak", "Golden yellow and orange mandibles with a dark grey hooked tip."),
        ("Expressive golden eyes", "Large golden iris, dark pupil, bright highlights, bold brow ridge."),
        ("Golden talons", "Full-body mascot: golden legs, three-toed talons, dark claws."),
        ("Crimson tail feathers", "Layered tail fan sweeping back from the left shoulder."),
        ("Royal blue and gold 150J chest shield", "Bold white italic 150J, gold V collar, colorblind mark badge."),
    ]
    x0, y0 = 1110, 310
    for i, (t, sdesc) in enumerate(traits):
        col = i % 2
        row = i // 2
        x = x0 + col * 710
        y = y0 + row * 170
        d.ellipse((x, y + 10, x + 22, y + 32), fill=GOLD)
        text(d, (x + 38, y), t, 33, WHITE)
        draw_wrapped(d, (x + 38, y + 46), sdesc, 26, MUTED, 620, bold=False)
    # Swatch strip.
    sy = 1010
    text(d, (1110, sy), "12 PLUMAGE COLORS  •  EACH WITH A COLORBLIND FEATHER MARK", 26, GOLD)
    for i, c in enumerate(COLORS):
        x = 1110 + i * 113
        d.rounded_rectangle((x, sy + 50, x + 94, sy + 66), radius=6, fill=hexc(c["wing"]))
        d.rounded_rectangle((x, sy + 70, x + 94, sy + 86), radius=6, fill=hexc(c["main"]))
        draw_wrapped(d, (x + 47, sy + 96), c["name"], 18, MUTED, 104, bold=False, line_gap=2, anchor_center=True)
    text(d, (1110, sy + 176), "Mark badges:  circle  triangle  diamond  square  ring  chevron  cross", 24, WHITE, bold=False)
    text(d, (1110, sy + 212), "star  crescent  bars  bars ||  dots  (same 12 marks as the Sort150 trucks)", 24, WHITE, bold=False)
    text(d, (1110, sy + 262), "White = bright white plumage with a dark square badge.  Silver = steel grey plumage with a dark ring badge.", 23, MUTED, bold=False)
    text(d, (1110, sy + 300), "All 48 sprites: 1,024 px hi-res, 512 px HD and 256 px game textures, transparent PNG.", 23, MUTED, bold=False)
    # Expression row across the bottom.
    d.rectangle((84, 1340, W - 84, 1344), fill=(255, 255, 255, 46))
    text(d, (90, 1362), "FOUR EXPRESSIONS  (x 12 colors = 48 sprites)", 28, GOLD)
    for i, e in enumerate(EXPRESSIONS):
        x = 90 + i * 600
        im = master("royal_blue", e).resize((236, 236), Image.LANCZOS)
        img.alpha_composite(im, (x, 1404))
        label, desc = EXPR_LABELS[e]
        text(d, (x + 246, 1436), label, 28, GOLD if e != "angry" else (255, 120, 120))
        draw_wrapped(d, (x + 246, 1480), desc, 23, WHITE, 320, bold=False, line_gap=4)
    text(d, (W - 84, H - 26), "150Jayhawkers Studios  •  Trademark clearance pending  •  Original artwork", 22, MUTED, bold=False, anchor="ra")
    img.convert("RGB").save(f"{SD}/character_reference_sheet.png", optimize=True)

    # 2. All 12 variations.
    W, H = 2400, 1780
    img = navy_bg(W, H)
    d = ImageDraw.Draw(img)
    text(d, (W // 2, 54), "150J OFFICIAL HAWK  —  ALL 12 VARIATIONS", 76, GOLD, anchor="ma", shadow=True)
    text(d, (W // 2, 152), "Same anatomy, proportions and quality. Each color has a unique feather mark for colorblind accessibility.", 32, WHITE, bold=False, anchor="ma")
    cw, ch = 560, 500
    gx, gy = 80, 220
    for i, c in enumerate(COLORS):
        cx = gx + (i % 4) * cw + cw // 2
        cy = gy + (i // 4) * ch
        d.rounded_rectangle((cx - 260, cy, cx + 260, cy + 470), radius=28, fill=(12, 28, 74))
        d.rectangle((cx - 260, cy, cx + 260, cy + 6), fill=hexc(c["wing"]))
        im = master(c["id"], "neutral").resize((370, 370), Image.LANCZOS)
        img.alpha_composite(im, (cx - 185, cy + 14))
        text(d, (cx, cy + 386), "%d. %s" % (i + 1, c["name"]), 36, WHITE, anchor="ma")
        text(d, (cx, cy + 428), "mark: %s  •  #%s" % (c["mark"], c["wing"] if c["id"] != "royal_blue" else c["wing"]), 24, MUTED, bold=False, anchor="ma")
    img.convert("RGB").save(f"{SD}/all_12_variations.png", optimize=True)

    # 3. All 48 expressions.
    cell = 280
    head = 156
    left = 250
    W = left + 4 * cell
    H = head + 12 * cell + 40
    img = navy_bg(W, H, rays=False)
    d = ImageDraw.Draw(img)
    text(d, (24, 10), "150J OFFICIAL HAWK  —  ALL 48 EXPRESSIONS", 46, GOLD)
    text(d, (26, 72), "12 colors x 4 expressions  •  transparent PNG sprites: hi 1024 px, hd 512 px, game 256 px", 22, MUTED, bold=False)
    for j, e in enumerate(EXPRESSIONS):
        text(d, (left + j * cell + cell // 2, 108), EXPR_LABELS[e][0], 25, WHITE, anchor="ma")
    for i, c in enumerate(COLORS):
        y = head + i * cell
        if i % 2 == 0:
            d.rectangle((0, y, W, y + cell), fill=(18, 42, 104))
        d.rectangle((16, y + 16, 30, y + cell - 16), fill=hexc(c["wing"]))
        text(d, (44, y + cell // 2 - 62), "%d. %s" % (i + 1, c["name"]), 27, WHITE)
        text(d, (44, y + cell // 2 - 26), "#%s" % c["wing"], 21, MUTED, bold=False)
        text(d, (44, y + cell // 2 + 2), "mark: %s" % c["mark"], 21, MUTED, bold=False)
        d.rounded_rectangle((44, y + cell // 2 + 38, 74, y + cell // 2 + 66), radius=8, fill=hexc(c["main"]))
        d.rounded_rectangle((80, y + cell // 2 + 38, 110, y + cell // 2 + 66), radius=8, fill=hexc(c["wing"]))
        for j, e in enumerate(EXPRESSIONS):
            im = master(c["id"], e).resize((cell - 6, cell - 6), Image.LANCZOS)
            img.alpha_composite(im, (left + j * cell + 3, y + 3))
    img.convert("RGB").save(f"{SD}/all_48_expressions.png", optimize=True)

    # 4. Expression comparison.
    W, H = 2400, 1280
    img = navy_bg(W, H)
    d = ImageDraw.Draw(img)
    text(d, (W // 2, 44), "OFFICIAL HAWK  —  4 EXPRESSIONS", 82, GOLD, anchor="ma", shadow=True)
    text(d, (W // 2, 150), "Every color ships with all four expressions (48 sprites). Royal Blue shown.", 32, WHITE, bold=False, anchor="ma")
    for i, e in enumerate(EXPRESSIONS):
        cx = 320 + i * 590
        im = master("royal_blue", e).resize((540, 540), Image.LANCZOS)
        img.alpha_composite(im, (cx - 270, 220))
        label, desc = EXPR_LABELS[e]
        text(d, (cx, 790), label, 42, GOLD if e != "angry" else (255, 120, 120), anchor="ma")
        draw_wrapped(d, (cx, 848), desc, 28, WHITE, 500, bold=False, line_gap=6, anchor_center=True)
    notes = [
        "Neutral: relaxed brow, calm eye, folded wings.  Happy: bright eye, raised lower lid, open smile, sparkles.",
        "Angry: brows driven down, narrowed glaring eye, puffed crest with anger marks, open snarl, flared wings + forward lean.",
        "Celebrating: raised wings with spread feathers and raised fist, wide open cheering beak, sparkles, hop posture.",
    ]
    y = 1010
    for n in notes:
        d.ellipse((120, y + 12, 138, y + 30), fill=GOLD)
        text(d, (154, y), n, 27, MUTED, bold=False)
        y += 58
    img.convert("RGB").save(f"{SD}/expression_comparison_sheet.png", optimize=True)

    # 5. Color comparison sheet (with grayscale strip).
    W, H = 2400, 1720
    img = navy_bg(W, H, rays=False)
    d = ImageDraw.Draw(img)
    text(d, (W // 2, 44), "COLOR COMPARISON  —  12 HAWKS, COLORS + MARKS", 72, GOLD, anchor="ma", shadow=True)
    text(d, (W // 2, 144), "Top: full color.  Bottom: grayscale proof that each hawk keeps a unique badge mark when color is not visible.", 30, WHITE, bold=False, anchor="ma")
    cols_n = 6
    cw, ch = 380, 430
    for i, c in enumerate(COLORS):
        col = i % cols_n
        row = i // cols_n
        x = (W - cols_n * cw) // 2 + col * cw
        y = 210 + row * ch
        im = master(c["id"], "neutral").resize((296, 296), Image.LANCZOS)
        img.alpha_composite(im, (x + 42, y))
        text(d, (x + cw // 2, y + 304), c["name"], 30, WHITE, anchor="ma")
        text(d, (x + cw // 2, y + 344), "#%s  •  %s" % (c["wing"], c["mark"]), 23, MUTED, bold=False, anchor="ma")
    gy = 210 + 2 * ch - 10
    d.rectangle((80, gy - 16, W - 80, gy - 12), fill=GOLD)
    text(d, (W // 2, gy + 4), "GRAYSCALE CHECK  •  the badge mark identifies every hawk without color", 30, GOLD, anchor="ma")
    for i, c in enumerate(COLORS):
        col = i % cols_n
        row = i // cols_n
        x = (W - cols_n * cw) // 2 + col * cw
        y = gy + 64 + row * 340
        g = grayscale_rgba(master(c["id"], "neutral")).resize((256, 256), Image.LANCZOS)
        img.alpha_composite(g, (x + 62, y))
        text(d, (x + cw // 2, y + 264), c["name"], 27, MUTED, anchor="ma")
        text(d, (x + cw // 2, y + 300), "badge: %s" % c["mark"], 23, MUTED, bold=False, anchor="ma")
    img.convert("RGB").save(f"{SD}/color_comparison_sheet.png", optimize=True)

    # 6. White vs Silver comparison.
    W, H = 2000, 1060
    img = navy_bg(W, H)
    d = ImageDraw.Draw(img)
    text(d, (W // 2, 36), "WHITE  vs  SILVER", 80, GOLD, anchor="ma", shadow=True)
    text(d, (W // 2, 140), "Two different hawks: plumage value, tone and badge mark all differ.", 31, WHITE, bold=False, anchor="ma")
    for idx, cid in enumerate(["white", "silver"]):
        c = next(x for x in COLORS if x["id"] == cid)
        left = 60 + idx * 960
        col_im = master(cid, "neutral").resize((450, 450), Image.LANCZOS)
        img.alpha_composite(col_im, (left + 60, 190))
        g = grayscale_rgba(master(cid, "neutral")).resize((220, 220), Image.LANCZOS)
        img.alpha_composite(g, (left + 590, 230))
        text(d, (left + 700, 462), "grayscale", 24, MUTED, bold=False, anchor="ma")
        cx = left + 460
        text(d, (cx, 648), c["name"], 46, GOLD, anchor="ma")
        text(d, (cx, 708), "Plumage #%s  •  shadow #%s  •  wings #%s" % (c["main"], c["dark"], c["wing"]), 26, MUTED, bold=False, anchor="ma")
        text(d, (cx, 748), "Badge: dark disc with %s mark" % ("square" if cid == "white" else "ring"), 27, WHITE, bold=False, anchor="ma")
        for k, hx in enumerate([c["main"], c["dark"], c["light"], c["wing"], c["wing_dark"], c["wing_light"]]):
            d.rounded_rectangle((left + 140 + k * 110, 800, left + 236 + k * 110, 866), radius=12, fill=hexc(hx), outline=(255, 255, 255, 90))
            text(d, (left + 188 + k * 110, 872), "#" + hx, 20, MUTED, bold=False, anchor="ma")
        text(d, (cx, 930), "Plumage luminance: %s" % ("94% (bright white)" if cid == "white" else "69% (steel grey)"), 28, WHITE, anchor="ma")
    text(d, (W // 2, 1000), "White reads as paper white with a square badge.  Silver reads as cool metal grey with a ring badge.", 26, MUTED, bold=False, anchor="ma")
    img.convert("RGB").save(f"{SD}/white_vs_silver_comparison.png", optimize=True)

    # 7. Colorblind marks sheet (badge crops from the 1024 sprites).
    W, H = 1800, 720
    img = navy_bg(W, H, rays=False)
    d = ImageDraw.Draw(img)
    text(d, (W // 2, 36), "COLORBLIND FEATHER MARKS  —  SHIELD BADGES", 56, GOLD, anchor="ma")
    text(d, (W // 2, 116), "The same 12 symbols used on Sort150 trucks. Every hawk carries its mark on the 150J shield, independent of color.", 26, WHITE, bold=False, anchor="ma")
    for i, c in enumerate(COLORS):
        cx = 150 + (i % 6) * 300
        cy = 230 + (i // 6) * 250
        hi = load_scaled(f"{MASTER}/{c['id']}_neutral.png", 1024)
        # Badge center in design space: (540, 918), radius ~52 -> crop 120 px.
        crop = hi.crop((480, 858, 600, 978)).resize((150, 150), Image.LANCZOS)
        img.alpha_composite(crop, (cx - 75, cy - 75))
        text(d, (cx, cy + 84), c["name"], 26, WHITE, anchor="ma")
        text(d, (cx, cy + 118), c["mark"], 22, MUTED, bold=False, anchor="ma")
    img.convert("RGB").save(f"{SD}/colorblind_marks_sheet.png", optimize=True)

    # 8. Palette reference.
    W, H = 2000, 1420
    img = navy_bg(W, H, rays=False)
    d = ImageDraw.Draw(img)
    text(d, (W // 2, 36), "150J HAWK COLOR PALETTE REFERENCE", 64, GOLD, anchor="ma")
    text(d, (72, 140), "FIXED BRAND COLORS (same on every hawk)", 28, GOLD)
    fixed = [("Outline", "141826"), ("Halo", "FFFFFF"), ("White feather", "F7F8FA"), ("Feather shadow", "D2DAE5"),
             ("Gold", "F5C518"), ("Gold light", "FFE46B"), ("Gold dark", "C4860A"), ("Beak yellow", "FFD23A"),
             ("Beak orange", "F09A1C"), ("Beak tip", "4A4F5C"), ("Eye iris", "FFB21C"), ("Eye iris dark", "C97800"),
             ("Pupil", "141826"), ("Shield blue", "1E42A6"), ("Shield light", "2F5AD0"), ("Shield dark", "12296C"),
             ("Mouth", "5E101B"), ("Tongue", "E2506A"), ("Anger mark", "E3262E"), ("Card navy", "10245C")]
    for i, (nm, hx) in enumerate(fixed):
        x = 72 + (i % 10) * 188
        y = 190 + (i // 10) * 130
        d.rounded_rectangle((x, y, x + 164, y + 62), radius=10, fill=hexc(hx), outline=(255, 255, 255, 70))
        text(d, (x, y + 72), nm, 21, WHITE)
        text(d, (x, y + 98), "#" + hx, 20, MUTED, bold=False)
    y = 478
    text(d, (72, y), "12 PLUMAGE COLORS  (crest+tail main / dark / light  •  wings  •  badge ink)", 28, GOLD)
    y += 52
    for c in COLORS:
        d.rounded_rectangle((72, y, 520, y + 52), radius=10, fill=(12, 28, 74))
        d.rounded_rectangle((84, y + 8, 200, y + 44), radius=8, fill=hexc(c["wing"]) if c["id"] != "royal_blue" else hexc(c["wing"]))
        d.rounded_rectangle((212, y + 8, 328, y + 44), radius=8, fill=hexc(c["main"]))
        text(d, (346, y + 12), "%s  •  %s" % (c["name"], c["mark"]), 26, WHITE)
        x = 548
        for hx in [c["main"], c["dark"], c["light"], c["wing"], c["wing_dark"], c["wing_light"]]:
            d.rounded_rectangle((x, y + 6, x + 180, y + 46), radius=8, fill=hexc(hx), outline=(255, 255, 255, 50))
            text(d, (x + 90, y + 46 + 4), "#" + hx, 17, MUTED, bold=False, anchor="ma")
        d.rounded_rectangle((x + 1130, y + 8, x + 1210, y + 44), radius=8, fill=hexc(c["ink"]), outline=(255, 255, 255, 80))
        text(d, (x + 1224, y + 14), "ink", 22, MUTED, bold=False)
        y += 72
    img.convert("RGB").save(f"{SD}/color_palette_reference.png", optimize=True)

    # 9. Approved reference vs new artwork comparison.
    W, H = 2400, 1420
    img = navy_bg(W, H, rays=False)
    d = ImageDraw.Draw(img)
    text(d, (W // 2, 36), "APPROVED REFERENCE  vs  PRODUCTION ARTWORK", 64, GOLD, anchor="ma")
    text(d, (60, 130), "APPROVED REFERENCE (supplied by the studio owner)", 30, WHITE)
    ref = Image.open(os.path.join(ASSETS, "reference", "hawkdoku_approved_reference.png")).convert("RGB")
    rw = 1100
    ref_s = ref.resize((rw, int(rw * ref.height / ref.width)), Image.LANCZOS)
    img.paste(ref_s, (60, 180))
    d.rectangle((60, 180, 60 + rw, 180 + ref_s.height), outline=GOLD, width=4)
    text(d, (1240, 130), "150J OFFICIAL HAWK — production sprites", 30, WHITE)
    for i, e in enumerate(EXPRESSIONS):
        im = master("royal_blue", e).resize((420, 420), Image.LANCZOS)
        img.alpha_composite(im, (1240 + (i % 2) * 470, 190 + (i // 2) * 450))
        text(d, (1240 + (i % 2) * 470 + 210, 190 + (i // 2) * 450 + 410), EXPR_LABELS[e][0], 28, MUTED, anchor="ma")
    notes = [
        "Textures and animation previews are built from the same artwork via tools/hawk/render_hawks.tscn.",
        "HawkDoku menu panels use rounded gold frames; the 150J official sprites are transparent PNGs for any background.",
    ]
    for i, n in enumerate(notes):
        text(d, (1240, 1120 + i * 44), n, 26, MUTED, bold=False)
    img.convert("RGB").save(f"{SD}/reference_vs_artwork_comparison.png", optimize=True)

    # 10. Animations contact sheet.
    W, H = 1900, 1420
    img = navy_bg(W, H, rays=False)
    d = ImageDraw.Draw(img)
    text(d, (W // 2, 36), "ANIMATION FRAMES  —  OFFICIAL ROYAL BLUE HAWK", 58, GOLD, anchor="ma")
    text(d, (W // 2, 112), "Rendered with the real HawkActor poses (512 px frames, 44 frames, transform-only = lightweight on low-end devices).", 26, WHITE, bold=False, anchor="ma")
    y = 180
    cell = 150
    for anim, label, n, dur, desc in ANIMS:
        text(d, (60, y + 6), label, 30, WHITE)
        text(d, (60, y + 46), dur, 24, GOLD, bold=False)
        draw_wrapped(d, (60, y + 80), desc, 22, MUTED, 330, bold=False, line_gap=3)
        for i in range(n):
            im = load_scaled(f"{FRAMES}/{anim}_{i:02d}.png", cell)
            img.alpha_composite(im, (430 + i * 180, y))
        y += cell + 22
    img.convert("RGB").save(f"{SD}/animations_contact_sheet.png", optimize=True)


# ------------------------------------------------------------------ animation previews (GIF + MP4)

def _gif_from_frames(frame_paths, durations, out_path, loop=0):
    imgs = [Image.open(p).convert("RGBA") for p in frame_paths]
    bg = []
    for im in imgs:
        base = Image.new("RGB", im.size, NAVY_DARK)
        base.paste(im, (0, 0), im)
        bg.append(base.convert("P", palette=Image.ADAPTIVE, colors=255))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bg[0].save(out_path, save_all=True, append_images=bg[1:], duration=durations, loop=loop, optimize=True, disposal=2)


def build_anim_previews():
    print("animation previews...")
    AD = f"{ASSETS}/animations"
    os.makedirs(AD, exist_ok=True)

    def fr(anim, i, n, px=512):
        return load_scaled(f"{FRAMES}/{anim}_{i:02d}.png", px)

    tmp = "<temp>/hawk_gif"
    os.makedirs(tmp, exist_ok=True)

    def tmpfr(anim, i, n, px=420):
        p = f"{tmp}/{anim}_{i}.png"
        fr(anim, i, n, px).save(p)
        return p

    # Idle breathing: ping-pong loop.
    order = [0, 1, 2, 3, 4, 5, 4, 3, 2, 1]
    _gif_from_frames([tmpfr("idle_breathing", i, 6) for i in order], [260] * len(order), f"{AD}/idle_breathing.gif")
    # Blink: neutral, half, closed, half, neutral, hold.
    seq = [("blink", 0), ("blink", 1), ("blink", 2), ("blink", 1), ("blink", 0)]
    paths, durs = [], []
    for a, i in seq:
        paths.append(tmpfr(a, i, 5))
        durs.append(70)
    base_neutral = tmpfr("idle_breathing", 3, 6)
    paths.append(base_neutral)
    durs.append(1400)
    _gif_from_frames(paths, durs, f"{AD}/blink.gif")
    # Selection.
    paths = [tmpfr("selection", i, 5) for i in range(5)]
    _gif_from_frames(paths, [55] * 5 + [300], f"{AD}/selection.gif")
    # Correct placement: couple of idles, then happy hop, then neutral hold.
    paths = [base_neutral, base_neutral] + [tmpfr("correct_placement", i, 6) for i in range(6)] + [base_neutral]
    _gif_from_frames(paths, [120, 120] + [90] * 6 + [900], f"{AD}/correct_placement.gif")
    # Angry reaction: neutral, then angry shake, then angry hold.
    angry_hold = tmpfr("angry_reaction", 5, 6)
    paths = [base_neutral, base_neutral] + [tmpfr("angry_reaction", i, 6) for i in range(6)] + [angry_hold, angry_hold]
    _gif_from_frames(paths, [130, 130] + [90] * 6 + [800, 400], f"{AD}/angry_reaction.gif")
    # Mistake correction: angry hold, then happy hops, then neutral.
    paths = [angry_hold, angry_hold] + [tmpfr("mistake_correction", i, 8) for i in range(8)] + [base_neutral, base_neutral]
    _gif_from_frames(paths, [150, 150] + [105] * 8 + [800, 300], f"{AD}/mistake_correction.gif")
    # Victory: two bounces of the loop.
    paths = [tmpfr("victory_celebration", i, 8) for i in range(8)] * 2
    _gif_from_frames(paths, [105] * len(paths), f"{AD}/victory_celebration.gif")

    # MP4: 30 fps, 640x640, all animations in sequence with captions.
    vd = "<temp>/hawk_video"
    if os.path.isdir(vd):
        shutil.rmtree(vd)
    os.makedirs(vd)
    W, H = 640, 720
    idx = [0]

    def emit(frame_img, caption, sub, hold_frames=1):
        for _ in range(hold_frames):
            canvas = Image.new("RGB", (W, H), NAVY_DARK)
            d = ImageDraw.Draw(canvas)
            d.rectangle((0, 0, W, 500), fill=NAVY)
            canvas.paste(frame_img, ((W - 500) // 2, 0), frame_img)
            text(d, (W // 2, 540), caption, 38, GOLD, anchor="ma")
            text(d, (W // 2, 594), sub, 23, WHITE, bold=False, anchor="ma")
            d.rectangle((0, 660, W, 668), fill=CRIMSON)
            canvas.save(f"{vd}/f_{idx[0]:04d}.png")
            idx[0] += 1

    def fimg(anim, i, n):
        return fr(anim, i, n, 500)

    emit(fimg("idle_breathing", 3, 6), "1. Idle breathing", "Gentle breathing and periodic blink", 45)
    for _ in range(2):
        for i in range(5):
            emit(fimg("blink", i, 5), "2. Blink", "0.18 s, every 3.5-5 s", 2)
        emit(fimg("idle_breathing", 3, 6), "2. Blink", "0.18 s, every 3.5-5 s", 28)
    for i in range(5):
        emit(fimg("selection", i, 5), "3. Selection", "Quick pop when a hawk is picked", 2)
    emit(fimg("idle_breathing", 3, 6), "3. Selection", "Quick pop when a hawk is picked", 10)
    for i in range(6):
        emit(fimg("correct_placement", i, 6), "4. Correct placement", "Happy face, hop, then neutral", 3)
    emit(fimg("idle_breathing", 3, 6), "4. Correct placement", "Happy face, hop, then neutral", 18)
    for i in range(6):
        emit(fimg("angry_reaction", i, 6), "5. Angry reaction (wrong move)", "Shakes, stays angry until corrected", 3)
    emit(fimg("angry_reaction", 5, 6), "5. Angry reaction (wrong move)", "Angry face stays visible (color kept)", 22)
    for i in range(8):
        emit(fimg("mistake_correction", i, 8), "6. Mistake correction", "Happy face, two hops, then neutral", 3)
    emit(fimg("idle_breathing", 3, 6), "6. Mistake correction", "Happy face, two hops, then neutral", 14)
    for _ in range(3):
        for i in range(8):
            emit(fimg("victory_celebration", i, 8), "7. Victory celebration", "Celebrating face, raised wings, bounce loop", 3)
    out_mp4 = f"{AD}/150j_hawk_animations.mp4"
    cmd = [FFMPEG, "-y", "-framerate", "30", "-i", f"{vd}/f_%04d.png", "-c:v", "libx264", "-preset", "medium",
           "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out_mp4]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        print("FFMPEG FAILED", r.stderr[-800:])
    else:
        print("mp4 ok", os.path.getsize(out_mp4) // 1024, "KB, frames", idx[0])


# ------------------------------------------------------------------ desktop delivery

def build_desktop():
    print("desktop folder...")
    if os.path.isdir(DESKTOP):
        # Refresh only our own generated subfolders/files; keep unrelated files.
        pass
    dirs = ["01_Approved_Reference", "02_Official_Hawk/expressions_1024", "02_Official_Hawk/variations_1024",
            "03_All_48_Expressions_512", "04_Animation_Previews/gifs", "04_Animation_Previews/frames",
            "05_Game_Ready_Assets/game_256", "05_Game_Ready_Assets/hd_512", "05_Game_Ready_Assets/blink",
            "05_Game_Ready_Assets/logo", "05_Game_Ready_Assets/hi_1024", "06_Comparison_Sheets",
            "06_Comparison_Sheets/character_reference", "07_HawkDoku_Gameplay", "08_Documentation"]
    for dd in dirs:
        os.makedirs(os.path.join(DESKTOP, dd), exist_ok=True)
    # 01 reference
    shutil.copyfile(f"{ASSETS}/reference/hawkdoku_approved_reference.png", f"{DESKTOP}/01_Approved_Reference/hawkdoku_approved_reference.png")
    shutil.copyfile(f"{ASSETS}/reference/hawkdoku_approved_reference.webp", f"{DESKTOP}/01_Approved_Reference/hawkdoku_approved_reference.webp")
    shutil.copytree(f"{ASSETS}/reference", f"{DESKTOP}/06_Comparison_Sheets/character_reference", dirs_exist_ok=True)
    # 02 official hawk
    for e in EXPRESSIONS:
        im = load_scaled(f"{MASTER}/royal_blue_{e}.png", 1024)
        save_quantized(im, f"{DESKTOP}/02_Official_Hawk/expressions_1024/royal_blue_{e}.png")
        save_quantized(load_scaled(f"{MASTER}/royal_blue_{e}.png", 1024), f"{DESKTOP}/05_Game_Ready_Assets/hi_1024/royal_blue_{e}.png")
    save_quantized(load_scaled(f"{MASTER}/royal_blue_neutral.png", 1024), f"{DESKTOP}/02_Official_Hawk/official_hawk_neutral_1024.png")
    for e in EXPRESSIONS:
        shutil.copyfile(f"{ASSETS}/logo/official_hawk_full_{e}.png", f"{DESKTOP}/02_Official_Hawk/full_body_{e}_1024.png")
    # 03 all 48 expressions (1024->512) and variations
    for i, c in enumerate(COLORS):
        for j, e in enumerate(EXPRESSIONS):
            save_quantized(load_scaled(f"{MASTER}/{c['id']}_{e}.png", 512), f"{DESKTOP}/03_All_48_Expressions_512/{i + 1:02d}_{c['id']}_{e}.png")
            save_quantized(load_scaled(f"{MASTER}/{c['id']}_{e}.png", 1024), f"{DESKTOP}/05_Game_Ready_Assets/hi_1024/{c['id']}_{e}.png")
        save_quantized(load_scaled(f"{MASTER}/{c['id']}_neutral.png", 1024), f"{DESKTOP}/02_Official_Hawk/variations_1024/{i + 1:02d}_{c['id']}_neutral.png")
    # 04 animation previews
    for f in os.listdir(f"{ASSETS}/animations"):
        if f.endswith(".gif"):
            shutil.copyfile(f"{ASSETS}/animations/{f}", f"{DESKTOP}/04_Animation_Previews/gifs/{f}")
        elif f.endswith(".mp4"):
            shutil.copyfile(f"{ASSETS}/animations/{f}", f"{DESKTOP}/04_Animation_Previews/{f}")
    for anim, label, n, dur, desc in ANIMS:
        dst = f"{DESKTOP}/04_Animation_Previews/frames/{anim}"
        os.makedirs(dst, exist_ok=True)
        for i in range(n):
            shutil.copyfile(f"{ASSETS}/frames/{anim}/{anim}_{i:02d}.png", f"{dst}/{anim}_{i:02d}.png")
    shutil.copyfile(f"{ASSETS}/sheets/animations_contact_sheet.png", f"{DESKTOP}/04_Animation_Previews/animations_contact_sheet.png")
    # 05 game-ready
    for f in os.listdir(f"{ASSETS}/game"):
        if f.endswith(".png"):
            shutil.copyfile(f"{ASSETS}/game/{f}", f"{DESKTOP}/05_Game_Ready_Assets/game_256/{f}")
    for f in os.listdir(f"{ASSETS}/hd"):
        if f.endswith(".png"):
            shutil.copyfile(f"{ASSETS}/hd/{f}", f"{DESKTOP}/05_Game_Ready_Assets/hd_512/{f}")
    for f in ("blink_half.png", "blink_closed.png"):
        shutil.copyfile(f"{ASSETS}/hd/{f}", f"{DESKTOP}/05_Game_Ready_Assets/blink/hd_{f}")
        shutil.copyfile(f"{ASSETS}/game/{f}", f"{DESKTOP}/05_Game_Ready_Assets/blink/game_{f}")
        shutil.copyfile(f"{ASSETS}/hi/{f}", f"{DESKTOP}/05_Game_Ready_Assets/blink/hi_{f}")
    for f in os.listdir(f"{ASSETS}/logo"):
        if f.endswith(".png"):
            shutil.copyfile(f"{ASSETS}/logo/{f}", f"{DESKTOP}/05_Game_Ready_Assets/logo/{f}")
            shutil.copyfile(f"{ASSETS}/logo/{f}", f"{DESKTOP}/02_Official_Hawk/{f}")
    # 06 comparison sheets
    for f in os.listdir(f"{ASSETS}/sheets"):
        if f.endswith(".png"):
            shutil.copyfile(f"{ASSETS}/sheets/{f}", f"{DESKTOP}/06_Comparison_Sheets/{f}")
    shutil.copyfile(f"{ASSETS}/palette.json", f"{DESKTOP}/08_Documentation/palette.json")
    # 08 docs (if present in repo docs/)
    for f in ("HAWK_CHARACTER.md", "HAWK_ASSET_LIBRARY.md", "HAWKDOKU_INTEGRATION.md"):
        src = os.path.join(ROOT, "docs", f)
        if os.path.exists(src):
            shutil.copyfile(src, f"{DESKTOP}/08_Documentation/{f}")


def write_palette_json():
    import json
    data = {
        "brand": "150J Official Hawk",
        "studio": "150Jayhawkers Studios",
        "approved_reference": "hawkdoku_approved_reference.png",
        "fixed": {
            "outline": "141826", "halo": "FFFFFF", "white_feather": "F7F8FA", "white_shadow": "D2DAE5",
            "gold": "F5C518", "gold_light": "FFE46B", "gold_dark": "C4860A", "beak_yellow": "FFD23A",
            "beak_orange": "F09A1C", "beak_tip": "4A4F5C", "beak_tip_dark": "2A2D36", "eye_iris": "FFB21C",
            "eye_iris_dark": "C97800", "eye_iris_light": "FFE066", "eye_pupil": "141826", "mouth_dark": "5E101B",
            "tongue": "E2506A", "shield_blue": "1E42A6", "shield_blue_light": "2F5AD0", "shield_blue_dark": "12296C",
            "anger": "E3262E",
        },
        "colors": [
            {"index": i, "id": c["id"], "name": c["name"], "main": "#" + c["main"], "dark": "#" + c["dark"],
             "light": "#" + c["light"], "wing": "#" + c["wing"], "wing_dark": "#" + c["wing_dark"],
             "wing_light": "#" + c["wing_light"], "mark": c["mark"], "ink": "#" + c["ink"], "note": c["note"]}
            for i, c in enumerate(COLORS)
        ],
        "expressions": EXPRESSIONS,
        "animations": [{"id": a[0], "label": a[1], "frames": a[2], "duration": a[3], "desc": a[4]} for a in ANIMS],
    }
    import json
    os.makedirs(ASSETS, exist_ok=True)
    with open(f"{ASSETS}/palette.json", "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)


def main():
    which = sys.argv[1:] or ["textures", "logos", "sheets", "anim", "palette", "desktop"]
    if "textures" in which:
        build_textures()
    if "logos" in which:
        build_logos()
    if "sheets" in which:
        build_sheets()
    if "anim" in which:
        build_anim_previews()
    if "palette" in which:
        write_palette_json()
    if "desktop" in which:
        build_desktop()
    print("HAWK_LIBRARY_DONE", ",".join(which))


if __name__ == "__main__":
    main()
