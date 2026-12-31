"""A measured check of a garment's front in the portrait renders (owner, 28 Dec 2026: judged by eye from zooms, a
dark "thorn" on the collar and the shirt showing through a seam were called gone when they weren't).

    python3 tools/garment_check.py /tmp/portraits_dir /tmp/portraits_id_dir "Name|Name"

The identification render (tools/portraits.gd with PORTRAITS_ID=1) says exactly which pixels are the garment
(green), the layers on the body (blue) and the body (red). Over the garment's pixels above its waist in the front
view it reports:
  dark   - garment pixels darker than 62% of the garment's usual brightness in the shaded render (a thorn, or a
           wrong shadow); its own darkened cuffs and the dark lining seen across the opening are left out
           (those more than 1 px inside the coat's outline facing the opening are counted, the lining isn't);
  bleed  - pixels of a layer beneath or the body in a sliver no more than 3 px wide with garment on both sides of
           it, enclosed by the garment (something showing through a seam or gap; the background between an arm and
           the side, and the tip of the opening's own corner, don't count).
  holes  - in every view, background seen through a sliver no more than 3 px across by the garment (within 3 px),
           with the figure on both sides of it: body the garment hides that nothing covers (a sleeve stopping
           short of the skin it hides; 28 Dec 2026, a pale tick by Mark King's cuff).
A garment passes when dark is under 1.5% of its pixels there and bleed and holes are 0. With a third render of the garment's own
baked shade (PORTRAITS_ID=2), shadows baked in on purpose (under the lapels, in folds) aren't counted as dark.
"""
import sys

import numpy as np
from PIL import Image


def masks(id_path):
    a = np.asarray(Image.open(id_path).convert("RGB")).astype(np.int16)
    g = (a[..., 1] > 180) & (a[..., 0] < 80) & (a[..., 2] < 80)
    under = ((a[..., 2] > 180) | (a[..., 0] > 180)) & (a[..., 1] < 80)     # a layer on the body, or the body
    return g, under


def check(path, id_path, shade_path=None, lay_path=None):
    sh = np.asarray(Image.open(path).convert("RGB")).astype(np.float32) / 255
    g, under = masks(id_path)
    lay = None
    if lay_path:
        import os
        if os.path.exists(lay_path):
            lay = np.asarray(Image.open(lay_path).convert("RGB")).astype(np.int16)
    ys, xs = np.nonzero(g)
    if not len(ys):
        return 0, 0, 0
    top = ys.min()
    # above its waist: the top 40% of the garment's height (the chest, collar and lapels)
    cut = top + int(0.4 * (ys.max() - top))
    region = np.zeros_like(g)
    region[top:cut] = True
    garm = g & region
    v = sh.max(-1)
    med = float(np.median(v[garm]))
    # (its outline's own pixels left out: blended with what's behind them)
    inner = g.copy()
    inner[1:] &= g[:-1]; inner[:-1] &= g[1:]; inner[:, 1:] &= g[:, :-1]; inner[:, :-1] &= g[:, 1:]
    dark = garm & inner & (v < 0.62 * med)
    if lay is not None:
        # (each garment against its own usual brightness, its outside only: owner, 30 Dec 2026, dark denim beside a
        # pale shirt was called dark, and a hood's lining seen across its opening too)
        import json, os
        kf = lay_path.rsplit("_", 1)[0] + "_layers.json"
        key = json.load(open(kf)) if os.path.exists(kf) else {}
        dark = np.zeros_like(g)
        for hx in key:
            c = np.array([int(hx[i:i + 2], 16) for i in (0, 2, 4)])
            gm = np.all(np.abs(lay - c) <= 3, -1) & garm & inner
            if gm.sum() < 30:
                continue
            mg = float(np.median(v[gm]))
            dark |= gm & (v < 0.62 * mg)
    if shade_path:
        # (where the garment's own baked shadow is meant to be dark, under a lapel or in a fold, it isn't a mistake:
        # only dark pixels where the baked shade is light count)
        bs = np.asarray(Image.open(shade_path).convert("RGB")).astype(np.float32) / 255
        dark &= bs[..., 0] * bs[..., 1] > 0.8
    h, w = g.shape
    other = under & region                                       # (the space between an arm and the side isn't)
    bleed = np.zeros_like(g)
    for d in (1, 2, 3):
        l_ = np.zeros_like(g); r_ = np.zeros_like(g)
        l_[:, d:] = g[:, :w - d]; r_[:, :w - d] = g[:, d:]
        u_ = np.zeros_like(g); b_ = np.zeros_like(g)
        u_[d:, :] = g[:h - d, :]; b_[:h - d, :] = g[d:, :]
        bleed |= other & ((l_ & r_) | (u_ & b_))
    # (a single stair-step pixel along a slanting edge is the render's own, not a gap: only pieces of 4 px or more)
    from scipy.ndimage import label
    # (and a gap is enclosed by the garment: the tip of the opening's own corner, joined to the open shirt beyond it,
    # isn't one)
    from scipy.ndimage import binary_dilation
    open_under = other & ~bleed
    # (nor a sliver of a hand or arm lying against the cloth, joined to the rest of it beyond: a large stretch of
    # skin is a limb, not the body seen through a pinhole; 31 Dec 2026, Arya Peckish's wrist by her sweater's hem)
    lab_u, nu_ = label(under & ~bleed)
    big = np.zeros_like(g)
    for k in range(1, nu_ + 1):
        cu = lab_u == k
        if cu.sum() >= 150:
            big |= cu
    open_under = open_under | big
    lab, n_ = label(bleed)
    for k in range(1, n_ + 1):
        comp = lab == k
        if comp.sum() < 4 or (binary_dilation(comp) & open_under).any() or (binary_dilation(comp, structure=np.ones((3, 3)), iterations=2) & big).any():
            bleed[comp] = False
    # (and a hole of any width: skin shut in by the garment all round; 30 Dec 2026, holes in Joy Walking's bathing
    # suit at the side of the bust, wider than the 3 px slivers above)
    a_ = np.asarray(Image.open(id_path).convert("RGB")).astype(np.int16)
    skin = (a_[..., 0] > 180) & (a_[..., 1] < 80) & (a_[..., 2] < 80)
    cover = g | ((a_[..., 2] > 180) & (a_[..., 1] < 80) & (a_[..., 0] < 80))
    # (or the garment's own inside seen through a hole in its front: in the identification image its back faces
    # are its green at half; 30 Dec 2026)
    inside = (a_[..., 1] > 90) & (a_[..., 1] < 160) & (a_[..., 0] < 60) & (a_[..., 2] < 60)
    skin = skin | inside
    lab2, n2 = label(skin, structure=np.ones((3, 3)))
    sizes = np.bincount(lab2.ravel())
    bigskin = np.isin(lab2, [k for k in range(1, n2 + 1) if sizes[k] > 800])
    for k in range(1, n2 + 1):
        comp = lab2 == k
        sz = int(comp.sum())
        if sz < 4 or sz > 800:                            # (a hand against the cloth is bigger: not a hole)
            continue
        # (nor a few pixels of a hand's edge parted from the rest of it by a line of cloth in front: 31 Dec 2026)
        if (binary_dilation(comp, structure=np.ones((3, 3)), iterations=2) & bigskin).any():
            continue
        ring = binary_dilation(comp, iterations=2) & ~comp
        if ring.any() and cover[ring].mean() > 0.95:
            # (skin between two different pieces, as between an apron's strap and the shirt's neckline, is the skin
            # showing where it does, not a hole in either: 30 Dec 2026)
            if lay is not None:
                rc = lay[ring]
                vals, cnt = np.unique(rc.reshape(-1, 3), axis=0, return_counts=True)
                big = [(tuple(v_), c_) for v_, c_ in zip(vals, cnt) if c_ > 0.2 * len(rc) and tuple(v_) != (255, 0, 0)]
                if len(big) >= 2:
                    continue
            bleed |= comp
    return int(garm.sum()), int(dark.sum()), int(bleed.sum()), dark, bleed


def holes(path, id_path):
    from scipy.ndimage import binary_dilation, label
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.int16)
    g, under = masks(id_path)
    ida = np.asarray(Image.open(id_path).convert("RGB")).astype(np.int16)
    skin = (ida[..., 0] > 180) & (ida[..., 1] < 80) & (ida[..., 2] < 80)
    bg = a[2, 2]                                                  # the background's colour, at a corner
    empty = np.abs(a - bg).sum(-1) < 12
    # (the shaded check renders on magenta, a colour no cloth or skin is, so a garment's light inside isn't taken for
    # a gap; 30 Dec 2026)
    fig = ~empty
    # (in the shaded render alone, as the identification render's idle can be a pixel off from it: background in a
    # sliver at most 3 px across with the figure on both sides of it, by the garment)
    sl = np.zeros_like(empty)
    for ax in (0, 1):
        lo = np.zeros_like(empty)
        hi = np.zeros_like(empty)
        for k in range(1, 4):
            lo |= np.roll(fig, k, axis=ax)
            hi |= np.roll(fig, -k, axis=ax)
        sl |= lo & hi
    # (between the garment and the body: a gap beside hair or a hand that isn't the body is that thing's own)
    # (and where the identification render has the body at that pixel: a gap the body is behind, not
    # the background between an arm and the hip)
    h = empty & sl & binary_dilation(g, iterations=3) & under
    # (the narrow tip of a wider stretch of background, as between the arm and the side, isn't a hole)
    # (corner to corner too: a notch where a cuff meets the hand, open to the background at a diagonal, is the
    # outline's own corner; 30 Dec 2026, Beau Stern and Woody Quarry)
    near_open = binary_dilation(empty & ~sl, structure=np.ones((3, 3)), iterations=1)
    lab, n_ = label(empty & sl, structure=np.ones((3, 3)))
    for k in range(1, n_ + 1):
        comp = lab == k
        if (comp & near_open).any() or (comp & h).sum() < 2:     # (nor a lone pixel of antialiasing)
            h[comp] = False
        # (nor a gap shut in by the body alone, with no garment at its rim: between the fingers of a hand held by
        # the hip, 30 Dec 2026, Carla DeWilde and Wren Fair; the body's own, not a garment's)
        elif not (binary_dilation(comp, iterations=1) & g).any():
            h[comp] = False
        # (nor a pocket of a few pixels where a cuff, the hand and the side meet, skin at its rim as well as cloth:
        # a gap between the arm and the body, not one in a garment; 30 Dec 2026, Woody Quarry and Beau Stern)
        elif comp.sum() <= 10 and (binary_dilation(comp, iterations=1) & skin).any():
            h[comp] = False
    return int(h.sum()), h


def hair_bleed(id_path):
    """A hairstyle as a layer (cyan in the identification render): the body seen through it, in a sliver at most
    3 px across with hair on both sides (the scalp showing through the hair)."""
    from scipy.ndimage import label
    a = np.asarray(Image.open(id_path).convert("RGB")).astype(np.int16)
    hair = (a[..., 1] > 180) & (a[..., 2] > 180) & (a[..., 0] < 80)
    body = (a[..., 0] > 180) & (a[..., 1] < 80) & (a[..., 2] < 80)
    if not hair.any():
        return 0
    sl = np.zeros_like(hair)
    for ax in (0, 1):
        lo = np.zeros_like(hair)
        hi = np.zeros_like(hair)
        for k in range(1, 4):
            lo |= np.roll(hair, k, axis=ax)
            hi |= np.roll(hair, -k, axis=ax)
        sl |= lo & hi
    h = body & sl
    lab, n_ = label(body, structure=np.ones((3, 3)))
    # (not the edge of a wider stretch of skin: the ear, the face; nor a speck under 5 px, as the layer check: the
    # skin at a fringe's tip by the temple, which is the temple's, not the scalp through the hair; 30 Dec 2026)
    for k in range(1, n_ + 1):
        comp = lab == k
        if (comp & ~sl).sum() > 0 or comp.sum() < 5:
            h[comp] = False
    return int(h.sum())


def through_hair(id_path):
    """A garment seen through a hairstyle (owner, 29 Dec 2026: Hank O'Hare's turtleneck showed through his curls
    at the back): a patch of garment, 4 px or more, shut in by hair all round, apart from the rest of it."""
    from scipy.ndimage import label, binary_dilation
    a = np.asarray(Image.open(id_path).convert("RGB")).astype(np.int16)
    hair = (a[..., 1] > 180) & (a[..., 2] > 180) & (a[..., 0] < 80)
    g = (a[..., 1] > 180) & (a[..., 0] < 80) & (a[..., 2] < 80)
    if not hair.any():
        return 0
    lab, n_ = label(g, structure=np.ones((3, 3)))
    bad = 0
    for k in range(1, n_ + 1):
        comp = lab == k
        if comp.sum() < 4:
            continue
        # (not if it runs to the frame's edge: cut off there, it isn't shut in; 31 Dec 2026, Tina's face view, her
        # sweater between her long front locks down to the frame's foot)
        if comp[0, :].any() or comp[-1, :].any() or comp[:, 0].any() or comp[:, -1].any():
            continue
        ring = binary_dilation(comp, iterations=2) & ~comp
        if ring.any() and (hair[ring].mean() > 0.9):
            bad += int(comp.sum())
    return bad


VIEWS = ("full", "profile", "back", "side")


if __name__ == "__main__":
    d, did, names = sys.argv[1], sys.argv[2], sys.argv[3].split("|")
    bad = 0
    for nm in names:
        sp = "%s/%s_full.png" % (sys.argv[5], nm) if len(sys.argv) > 5 else None
        lp = "%s/%s_full.png" % (sys.argv[6], nm) if len(sys.argv) > 6 else None
        n, dk, bl, dark, bleed = check("%s/%s_full.png" % (d, nm), "%s/%s_full.png" % (did, nm), sp, lp)
        ho = {}
        for v in VIEWS:
            try:
                ho[v], hm = holes("%s/%s_%s.png" % (d, nm, v), "%s/%s_%s.png" % (did, nm, v))
            except FileNotFoundError:
                continue
            if ho[v] and len(sys.argv) > 4:
                im = np.asarray(Image.open("%s/%s_%s.png" % (d, nm, v)).convert("RGB")).copy()
                im[hm] = [255, 0, 0]
                Image.fromarray(im).save("%s/%s_%s_holes.png" % (sys.argv[4], nm, v))
        nh = sum(ho.values())
        th = sum(through_hair("%s/%s_%s.png" % (did, nm, v)) for v in VIEWS + ("face",) if __import__("os").path.exists("%s/%s_%s.png" % (did, nm, v)))
        if th:
            ho["through hair"] = th
            nh += th
        hb = sum(hair_bleed("%s/%s_%s.png" % (did, nm, v)) for v in VIEWS + ("face",) if __import__("os").path.exists("%s/%s_%s.png" % (did, nm, v)))
        nh += hb
        ok = n > 0 and dk / max(n, 1) < 0.015 and bl == 0 and nh == 0
        bad += 0 if ok else 1
        print("%s %s: garment %d px, dark %d (%.1f%%), bleed %d, holes %d %s" % ("ok  " if ok else "FAIL", nm, n, dk, 100.0 * dk / max(n, 1), bl, nh, dict({k: v for k, v in ho.items() if v}, **({"hair": hb} if hb else {}))))
        if len(sys.argv) > 4:                                  # an overlay: dark blue, bleed magenta
            im = np.asarray(Image.open("%s/%s_full.png" % (d, nm)).convert("RGB")).copy()
            im[dark] = [0, 0, 255]
            im[bleed] = [255, 0, 255]
            Image.fromarray(im).save("%s/%s_check.png" % (sys.argv[4], nm))
    _bad_main = bad


_OPENS = {}


def opens(g):
    """Whether a garment was made with an opening (its kit file says so)."""
    import glob, json, os
    if g not in _OPENS:
        fs = glob.glob(os.path.join(os.path.dirname(__file__), "..", "assets", "people", "kit", "garment_%s_*.json" % g))
        fs = [f for f in fs if os.path.basename(f)[len("garment_%s_" % g):].split(".")[0] in
              ("f_large", "f_medium", "f_thin", "m_large", "m_medium", "m_thin")]
        _OPENS[g] = bool(fs) and bool(json.load(open(fs[0])).get("opening"))
    return _OPENS[g]


def layer_bleed(lay_dir, names):
    """Any garment showing through the one fitted over it (owner, 30 Dec 2026: a waistcoat's specks through a coat
    got past a check that left out rolled edges): in the third identification image each garment has its own
    colour; a patch of a garment beneath (5 px or more) closed in by the garment over it (nine tenths of its
    ring) is bleed. Returns {name: (pixels, [(view, garment over, garment beneath, px)])}."""
    import json, os
    import numpy as np
    from PIL import Image
    from scipy.ndimage import label, binary_dilation
    out = {}
    for nm in names:
        fn = os.path.join(lay_dir, "%s_layers.json" % nm)
        if not os.path.exists(fn):
            continue
        key = json.load(open(fn))
        cols = {k.lower(): v for k, v in key.items()}
        name_col = {v["name"]: k for k, v in cols.items()}
        total, where = 0, []
        for v in VIEWS + ("face",):
            p = os.path.join(lay_dir, "%s_%s.png" % (nm, v))
            if not os.path.exists(p):
                continue
            a = np.asarray(Image.open(p).convert("RGB")).astype(np.int16)
            def mask(hx):
                c = np.array([int(hx[i:i + 2], 16) for i in (0, 2, 4)])
                return np.all(np.abs(a - c) <= 3, -1)
            # (closed in by every piece not beneath it, together, not one alone: 30 Dec 2026, the trousers and
            # shirt showed in a thin line at the seam where the frock coat's skirt meets its hem, between two
            # pieces both over them)
            under_of = {info["name"]: set(info.get("under", [])) for info in cols.values()}
            def below(g, seen=None):
                seen = set() if seen is None else seen
                for u in under_of.get(g, ()):
                    if u not in seen:
                        seen.add(u)
                        below(u, seen)
                return seen
            overs = {}
            for un in name_col:
                if any(un in below(g) for g in name_col):          # (only a piece something is fitted over)
                    overs[un] = {g for g in name_col if g != un and g not in below(un)}
            for un, s_ in overs.items():
                if un not in name_col:
                    continue
                over = np.zeros(a.shape[:2], bool)
                for g in s_:
                    if g in name_col:
                        over |= mask(name_col[g])
                if not over.any():
                    continue
                inner = mask(name_col[un])
                lab, n_ = label(inner, structure=np.ones((3, 3)))
                for k in range(1, n_ + 1):
                    comp = lab == k
                    sz = int(comp.sum())
                    if sz < 5 or sz > 2500:           # (under 5 px: the render's own edge noise)
                        continue
                    ring = binary_dilation(comp, iterations=2) & ~comp
                    # (shut in by several pieces together, only a sliver counts: a skirt showing between its two
                    # ruffles is its own, as made; a single piece over it, any patch up to 2500 px)
                    direct = {info["name"] for info in cols.values() if un in info.get("under", [])}
                    ring_ps = {g for g in s_ if g in name_col and (mask(name_col[g]) & ring).sum() > 0.1 * ring.sum()}
                    if len(ring_ps) > 1 and sz > 400 and not (ring_ps <= direct and len(direct) == 1):
                        continue
                    # (a piece made with an opening, a slit or a bow's loops and ends, shows what's beneath through
                    # it, as made: a broad patch there is that opening; a sliver is still a fault; 30 Dec 2026)
                    if any(opens(g) for g in ring_ps):
                        from scipy.ndimage import distance_transform_edt
                        if distance_transform_edt(comp).max() >= 3.0:
                            continue
                    if ring.any() and over[ring].mean() > 0.9:
                        # (the same cloth in the same colour beneath, as the frock coat under its own skirt where
                        # they're sewn together, shows nothing: only a piece of another colour is a fault)
                        wc_in = cols[name_col[un]].get("worn", "")
                        ring_cols = {cols[name_col[g]].get("worn", "") for g in s_ if g in name_col
                                     and (mask(name_col[g]) & ring).sum() > 0.2 * ring.sum()}
                        if wc_in and ring_cols == {wc_in}:
                            continue
                        total += sz
                        where.append((v, "+".join(sorted(s_)), un, sz))
        out[nm] = (total, where)
    return out


if __name__ == "__main__":
    if len(sys.argv) > 6:
        res = layer_bleed(sys.argv[6], sys.argv[3].split("|"))
        for nm, (t, w) in res.items():
            print(("ok  " if t == 0 else "FAIL") + " %s: layers showing through the piece over them %d px %s" % (nm, t, w[:4]))
            _bad_main = _bad_main or t > 0
    sys.exit(1 if _bad_main else 0)
