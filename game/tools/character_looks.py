"""Turn the Characters sheet's look columns into data/character_looks.json: each person's look for the game's
figures (scripts/appearance.gd) and the town they dress for. Run with the sheet's values exported as JSON
(the Google Sheets "values" of Characters!A1:Z300):

    python3 tools/character_looks.py /tmp/chars_sheet.json

Colour names in the sheet map to colours here; hair colours and eye names to Appearance's lists. The sheet's
"(proposed)" marks are kept in the "proposed" field so the game can show which looks still need the owner's yes.
"""
import json, re, sys, os

HAIR = {"black": 0, "dark brown": 1, "brown": 2, "auburn": 3, "copper": 4, "red": 4, "blonde": 5, "grey": 6, "white": 7}
EYES = ["brown", "dark", "hazel", "amber", "green", "blue", "grey"]
STYLE = {"braided": "braid", "short curls": "curly_short", "curly": "curly", "ponytail": "ponytail", "bun": "bun",
         "straight": "straight", "straight with framing": "straight_framed", "pixie": "pixie", "spiked": "spiked", "bald": "bald"}
CLOTHES = {
    "gold": "c8a040", "black": "2a2a2e", "leaf green": "5f8f3a", "cream": "ece2cc", "bark brown": "6a4a32",
    "sea grey": "7f8c94", "heath purple": "7a5a8a", "crimson": "a8243a", "norwegian red": "b8322e", "denim": "4a6a8f",
    "ribbon red": "c8343a", "terracotta": "c0643e", "soot grey": "4a4a4e", "lava orange": "e0602a", "coral": "e87a6a",
    "barn red": "8e2a24", "white": "f2f0ea", "glacier blue": "8ab8d8", "sea-glass green": "7fc0a8", "red": "b8322e",
    "sand": "d8c49a", "high-vis orange": "f07a1a", "moss green": "5a7a3a", "olive": "6b6b3a", "tan": "b89a70",
    "yellow": "e8c040", "wine": "6a2438", "brown": "6a4a32", "navy": "2a3a5a", "green": "3f7a4a",
    "oilskin yellow": "e8b020", "blue": "3f6aa0", "ochre": "c89a3a", "grey": "8a8a8a", "glow blue": "5ac8f0",
    "turquoise": "2aa8a8", "slate grey": "64646e", "indigo": "2e2a6a", "magenta": "a8247a", "scarlet": "e8381b",
    "plum": "5a2a5a", "forest green": "2f5a34", "teal": "2a7a7a", "rust": "a84a20", "charcoal": "3a3a40",
    "steel blue": "4a7aa8", "mustard": "c8a020", "mint": "a8e0c0", "lavender": "b8a8e0", "maroon": "6a1a24",
    "sky blue": "7ab8e8", "rose": "e07a98", "cobalt": "2a4ab8", "bright orange": "f34700", "pine green": "23503a",
    "periwinkle": "8a8ae0", "lime": "9ac83a", "berry": "8a2450",
}


def clean(s):
    return re.sub(r"\s*\(proposed\)", "", s or "").strip()


def main():
    rows = json.load(open(sys.argv[1]))["values"]
    head = rows[0]
    col = {h: i for i, h in enumerate(head)}

    def g(r, name):
        i = next(i for h, i in col.items() if h.startswith(name))
        return r[i] if i < len(r) else ""
    out = {}
    for r in rows[1:]:
        name = g(r, "Character Name").strip()
        if not name:
            continue
        body = clean(g(r, "Look: body")).lower()
        sex = "m" if body.startswith("male") else "f"
        size = "large" if "large" in body else ("thin" if "thin" in body else "medium")
        beard = "full" if "full beard" in body else ("short" if "short beard" in body else "none")
        cl = clean(g(r, "Look: clothes")).lower()
        look = {
            "body": "%s_%s" % (sex, size),
            "hair_style": STYLE.get(clean(g(r, "Look: hair style")).lower(), "straight"),
            "beard": beard if sex == "m" else "none",
            "skin": max(0, min(9, int(clean(g(r, "Look: skin")) or 4) - 1)),
            "hair": HAIR.get(clean(g(r, "Look: hair colour")).lower(), 2),
            "eyes": EYES.index(clean(g(r, "Look: eyes")).lower()) if clean(g(r, "Look: eyes")).lower() in EYES else 0,
            "clothes_hex": CLOTHES.get(cl, "6b7d3a"),
        }
        look_cols = [h for h in head if h.startswith("Look:") or h.startswith("Age")]
        out[name] = {
            "look": look,
            "town": clean(g(r, "Starting City")),
            "age": clean(g(r, "Age")),
            "skills": clean(g(r, "Primary Skill")),
            "clothes": cl,
            "summary": "; ".join("%s: %s" % (h.split(":")[-1].split("(")[0].strip(), clean(g(r, h))) for h in look_cols),
            "proposed": any("(proposed)" in g(r, h) for h in look_cols),
        }
    p = os.path.join(os.path.dirname(__file__), "..", "data", "character_looks.json")
    json.dump({"note": "Looks from the Characters sheet (17j5an0GFx2M19wtz3LC0B7AKXegSyGkSVfk6aL9VoNg), made by "
               "tools/character_looks.py; 'proposed' until the owner approves each person's picture.",
               "people": out}, open(p, "w"), indent=1, ensure_ascii=False)
    print(len(out), "people")


if __name__ == "__main__":
    main()
