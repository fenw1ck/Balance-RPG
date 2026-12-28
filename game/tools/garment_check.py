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
A garment passes when dark is under 1.5% of its pixels there and bleed is 0. With a third render of the garment's own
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


def check(path, id_path, shade_path=None):
    sh = np.asarray(Image.open(path).convert("RGB")).astype(np.float32) / 255
    g, under = masks(id_path)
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
    lab, n_ = label(bleed)
    for k in range(1, n_ + 1):
        comp = lab == k
        if comp.sum() < 4 or (binary_dilation(comp) & open_under).any():
            bleed[comp] = False
    return int(garm.sum()), int(dark.sum()), int(bleed.sum()), dark, bleed


if __name__ == "__main__":
    d, did, names = sys.argv[1], sys.argv[2], sys.argv[3].split("|")
    bad = 0
    for nm in names:
        sp = "%s/%s_full.png" % (sys.argv[5], nm) if len(sys.argv) > 5 else None
        n, dk, bl, dark, bleed = check("%s/%s_full.png" % (d, nm), "%s/%s_full.png" % (did, nm), sp)
        ok = n > 0 and dk / max(n, 1) < 0.015 and bl == 0
        bad += 0 if ok else 1
        print("%s %s: garment %d px, dark %d (%.1f%%), bleed %d" % ("ok  " if ok else "FAIL", nm, n, dk, 100.0 * dk / max(n, 1), bl))
        if len(sys.argv) > 4:                                  # an overlay: dark blue, bleed magenta
            im = np.asarray(Image.open("%s/%s_full.png" % (d, nm)).convert("RGB")).copy()
            im[dark] = [0, 0, 255]
            im[bleed] = [255, 0, 255]
            Image.fromarray(im).save("%s/%s_check.png" % (sys.argv[4], nm))
    sys.exit(1 if bad else 0)
