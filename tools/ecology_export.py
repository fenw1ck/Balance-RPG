"""Export the Ecology tab of the Balance sheet to game/data/ecology.json.

Usage: python3 tools/ecology_export.py <values.json>
where values.json is the sheet's Ecology!A1:AF read as {"values": [[...], ...]} (the Sheets API's shape).
The game reads only what the ecosystem needs: zones, the web, baselines, rates, where and when it lives.
"""
import json, sys, re

src = json.load(open(sys.argv[1]))["values"]
rows = [[str(x).strip() for x in r] + [""] * (32 - len(r)) for r in src[1:]]
out = []
for r in rows:
    if not r[0]:
        continue
    base = r[30]
    out.append({
        "name": r[0],
        "zones": [re.sub(r"\s+", " ", z).strip() for z in r[1].split(";") if z.strip()],
        "class": r[2],
        "eaten_by": [x.strip() for x in r[3].split(",") if x.strip() and x.strip() != "-"],
        "eats": [x.strip() for x in r[4].split(",") if x.strip() and x.strip() != "-"],
        "role": r[5],
        "lifespan": r[9],
        "group": r[17],
        "game_role": r[18],
        "drops": r[19],
        "seasons": r[20],
        "hours": r[21],
        "rarity": r[22],
        "habitat": r[23],
        "size": float(r[26] or 1),
        "art": r[29],
        "base": int(float(base)) if re.fullmatch(r"[0-9.]+", base) else 0,
        "level": float(r[31] or 1),
    })
json.dump({"note": "From the Ecology tab of the Balance sheet (17j5an0GFx2M19wtz3LC0B7AKXegSyGkSVfk6aL9VoNg) by tools/ecology_export.py. base 0: player-kept (farmed or tame).",
           "species": out}, open("game/data/ecology.json", "w"), indent=0, ensure_ascii=False)
print(len(out), "species")
