"""Lay the proposed character pictures (tools/portraits.gd) out four to a sheet: for each person every check view
(owner, 26 Dec 2026: front, side profile, face, back, three-quarter and feet), with their name, town, skills,
the look they were made from and what they wear, large enough to read:

    python3 tools/portrait_sheets.py /tmp/portraits /tmp/sheets 1               # sheet 1 = people 1-4 in sheet order
    python3 tools/portrait_sheets.py /tmp/portraits /tmp/sheets 2 "A|B|C|D"     # or these four
"""
import json
import os
import sys
import textwrap

from PIL import Image, ImageDraw, ImageFont

BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
W, H = 1180, 960


def view(src, fn, kind, box, size):
    path = os.path.join(src, "%s_%s.png" % (fn, kind))
    if not os.path.exists(path):
        return Image.new("RGB", size, (233, 228, 218))
    return Image.open(path).convert("RGB").crop(box).resize(size)


def card(src, name, p):
    c = Image.new("RGB", (W, H), "white")
    d = ImageDraw.Draw(c)
    d.text((22, 14), name, fill=(20, 20, 20), font=ImageFont.truetype(BOLD, 40))
    d.text((22, 64), "%s  ·  %s" % (p["town"], p["skills"]), fill=(70, 70, 70), font=ImageFont.truetype(FONT, 24))
    fn = name.replace("/", "_").replace(":", "_")
    tall = (115, 20, 485, 900)                       # full-length views
    for i, k in enumerate(["full", "profile", "back"]):
        c.paste(view(src, fn, k, tall, (230, 547)), (20 + i * 240, 104))
    sq = (40, 120, 560, 640)
    c.paste(view(src, fn, "face", sq, (230, 230)), (20, 664))
    c.paste(view(src, fn, "side", (60, 100, 540, 580), (230, 230)), (260, 664))
    c.paste(view(src, fn, "feet", (20, 180, 580, 740), (230, 230)), (500, 664))
    for i, lab in enumerate(["front", "profile", "back"]):
        d.text((26 + i * 240, 108), lab, fill=(90, 90, 90), font=ImageFont.truetype(FONT, 18))
    for i, lab in enumerate(["face", "three-quarter", "feet"]):
        d.text((26 + i * 240, 668), lab, fill=(90, 90, 90), font=ImageFont.truetype(FONT, 18))
    x, y = 750, 108
    f = ImageFont.truetype(FONT, 21)
    fb = ImageFont.truetype(BOLD, 21)
    focus = {}
    states = {}
    fp = os.path.join(os.path.dirname(__file__), "..", "data", "character_focus.json")
    if os.path.exists(fp):
        focus = json.load(open(fp))["people"]
        states = json.load(open(fp)).get("states", {}).get(name, {})
    if focus.get(name):
        d.text((x, y), "New this round:", fill=(150, 40, 20), font=fb)
        y += 30
        for ln in textwrap.wrap(focus[name], 30):
            d.text((x, y), ln, fill=(150, 40, 20), font=f)
            y += 27
        y += 14
    for part in p["summary"].split("; "):
        if part.startswith("hair style:") and states.get("hair_style"):     # (a hairstyle for this round)
            part = "hair style: %s (sheet: %s)" % (states["hair_style"], part.split(": ", 1)[1])
        d.text((x, y), part, fill=(40, 40, 40), font=f)
        y += 28
    info = {}
    ip = os.path.join(src, fn + "_info.json")
    if os.path.exists(ip):
        info = json.load(open(ip))
    if info.get("wear"):
        y += 14
        d.text((x, y), "Wearing:", fill=(20, 20, 20), font=fb)
        y += 30
        for item in info["wear"].split("; "):
            for ln in textwrap.wrap(item, 30):
                d.text((x, y), ln, fill=(40, 40, 40), font=f)
                y += 27
    worn = info.get("worn_colours")
    cols = info.get("colours", {})
    if worn:
        y += 14
        d.text((x, y), "Colours shown:", fill=(20, 20, 20), font=fb)
        y += 32
        # (in two columns, smaller, when one won't fit the card: 30 Dec 2026, Wren's and Ember's ran off it)
        rows = max(1, (H - 12 - y) // 30)
        if len(worn) <= rows:
            for k, v in worn:
                d.rectangle((x, y, x + 26, y + 22), fill="#" + v, outline=(60, 60, 60))
                d.text((x + 36, y), "%s #%s" % (k, v), fill=(40, 40, 40), font=f)
                y += 30
        else:
            fs = ImageFont.truetype(FONT, 17)
            ncol = 2
            half = (len(worn) + ncol - 1) // ncol
            cw = (W - x - 10) // ncol
            for n, (k, v) in enumerate(worn):
                xx = x + (n // half) * cw
                yy = y + (n % half) * 24
                d.rectangle((xx, yy, xx + 18, yy + 17), fill="#" + v, outline=(60, 60, 60))
                d.text((xx + 24, yy - 1), "%s #%s" % (k, v), fill=(40, 40, 40), font=fs)
            y += half * 24
    elif cols:
        y += 14
        d.text((x, y), "Colours shown:", fill=(20, 20, 20), font=fb)
        y += 32
        for k in ("top", "trousers", "boots"):
            if k in cols:
                d.rectangle((x, y, x + 26, y + 22), fill="#" + cols[k], outline=(60, 60, 60))
                d.text((x + 36, y), "%s #%s" % (k, cols[k]), fill=(40, 40, 40), font=f)
                y += 30
    return c


def main():
    src, dst, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
    people = json.load(open(os.path.join(os.path.dirname(__file__), "..", "data", "character_looks.json")))["people"]
    names = sys.argv[4].split("|") if len(sys.argv) > 4 else list(people)[(n - 1) * 4: n * 4]
    sheet = Image.new("RGB", (W * 2 + 30, H * 2 + 30), (225, 225, 225))
    for i, nm in enumerate(names):
        sheet.paste(card(src, nm, people[nm]), (10 + (i % 2) * (W + 10), 10 + (i // 2) * (H + 10)))
    os.makedirs(dst, exist_ok=True)
    out = os.path.join(dst, "characters_%02d.png" % n)
    sheet.save(out)
    print(out, names)


if __name__ == "__main__":
    main()
