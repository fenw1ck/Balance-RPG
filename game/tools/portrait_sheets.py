"""Lay the proposed character pictures (tools/portraits.gd) out four to a sheet, each with its name, town, skills
and the look it was made from, large enough to read:

    python3 tools/portrait_sheets.py /tmp/portraits /tmp/sheets 1      # sheet 1 = people 1-4 in sheet order
    python3 tools/portrait_sheets.py /tmp/portraits /tmp/sheets 2 "A|B|C|D"   # or these four
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"


def card(src, name, p, w=900, h=760):
    """Front, side profile and face, with the look underneath the face."""
    c = Image.new("RGB", (w, h), "white")
    d = ImageDraw.Draw(c)
    d.text((24, 16), name, fill=(20, 20, 20), font=ImageFont.truetype(BOLD, 40))
    d.text((24, 66), "%s  ·  %s" % (p["town"], p["skills"]), fill=(70, 70, 70), font=ImageFont.truetype(FONT, 24))
    fn = name.replace("/", "_").replace(":", "_")
    full = Image.open(os.path.join(src, fn + "_full.png")).convert("RGB")
    face = Image.open(os.path.join(src, fn + "_face.png")).convert("RGB")
    side = Image.open(os.path.join(src, fn + "_profile.png")).convert("RGB")
    full = full.crop((115, 20, 485, 900)).resize((260, 618))
    side = side.crop((115, 20, 485, 900)).resize((260, 618))
    face = face.crop((40, 120, 560, 640)).resize((330, 330))
    c.paste(full, (20, 112))
    c.paste(side, (288, 112))
    c.paste(face, (556, 112))
    f = ImageFont.truetype(FONT, 20)
    y = 456
    for part in p["summary"].split("; "):
        d.text((556, y), part, fill=(40, 40, 40), font=f)
        y += 28
    return c


def main():
    src, dst, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
    people = json.load(open(os.path.join(os.path.dirname(__file__), "..", "data", "character_looks.json")))["people"]
    names = sys.argv[4].split("|") if len(sys.argv) > 4 else list(people)[(n - 1) * 4: n * 4]
    sheet = Image.new("RGB", (1820, 1540), (225, 225, 225))
    for i, nm in enumerate(names):
        sheet.paste(card(src, nm, people[nm]), (10 + (i % 2) * 910, 10 + (i // 2) * 770))
    os.makedirs(dst, exist_ok=True)
    out = os.path.join(dst, "characters_%02d.png" % n)
    sheet.save(out)
    print(out, names)


if __name__ == "__main__":
    main()
