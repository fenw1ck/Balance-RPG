"""Cut the owner's downloaded recordings into the game's sounds (16 Dec 2026).

    python3 tools/sled_recordings.py path/to/369576__be-steele__sled-dog-team-ready-for-take-off.wav
    python3 tools/sled_recordings.py --panting path/to/mixkit-big-tired-dog-panting-52.wav
    python3 tools/sled_recordings.py --runners path/to/mixkit-cupboard-sliding-door-1902.wav
    python3 tools/sled_recordings.py --howl path/to/mixkit-lone-wolf-howling-1729.wav
    python3 tools/sled_recordings.py --stop path/to/mixkit-big-tired-dog-panting-52.wav
    python3 tools/sled_recordings.py --screaming mixkit-annoyed-big-dog-barking-51.wav mixkit-lone-wolf-howling-1729.wav \
        mixkit-big-tired-dog-panting-52.wav 210440__soundscape_leuphana__...wav
    python3 tools/sled_recordings.py --whimper-yelp path/to/210440__soundscape_leuphana__...wav path/to/163280__tobiaskosmos__dogyelp.wav

The source files are not kept in the repository (one is 120 MB); the cut points are, so the cuts can be
made again. Credits: game/assets/sounds/sled/rec/CREDITS.md.
"""
import os
import sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

sys.path.insert(0, os.path.dirname(__file__))
from sled_sounds import write, loopable, OUT, SR  # noqa: E402

REC = os.path.join(OUT, "rec")

# be-steele, "Sled Dog Team Ready for Take Off" (Freesound 369576, CC BY-NC 4.0): seconds into the file
CUTS = {
    "rec_screaming": (392.0, 400.0, True),    # the team hitched up and screaming to go: a loop
    "rec_howl": (209.6, 212.8, False),        # a long voiced moan, close to a howl
    "rec_howl_2": (217.3, 220.3, False),
    "rec_bark": (12.95, 13.6, False),
    "rec_bark_2": (90.4, 91.0, False),
    "rec_yip": (241.55, 242.3, False),
}


def main(src):
    sr, x = wavfile.read(src)
    x = x.astype(np.float64)
    x = x.mean(1) if x.ndim > 1 else x
    x /= np.abs(x).max()
    if sr != SR:
        g = np.gcd(sr, SR)
        x = resample_poly(x, SR // g, sr // g)
    os.makedirs(REC, exist_ok=True)
    for name, (a, b, loop) in CUTS.items():
        clip = x[int(a * SR): int(b * SR)].copy()
        if loop:
            clip = loopable(clip, 0.25)
        else:
            n = int(0.015 * SR)
            clip[:n] *= np.linspace(0, 1, n)
            clip[-n * 4:] *= np.linspace(1, 0, n * 4)
        write(os.path.join("rec", name), clip, loop=loop)
    print(sorted(os.listdir(REC)))


def team_panting(src):
    """Mixkit's "Big tired dog panting" (one dog, a walking pace) made into a team working hard (owner,
    16 Dec 2026: more forceful and rapid under strain; a team overlaps, each dog at its own rate). Each puff
    is cut from the recording; for the run it is shortened (its tail cut, not sped up, so the voice stays
    low), its attack pushed, and laid down at the dog's own rate and pitch; six dogs overlap. A slower,
    softer version is the team catching its breath after a stop."""
    from scipy.signal import butter, sosfiltfilt, find_peaks
    sr, x = wavfile.read(src)
    x = x.astype(np.float64)
    x = x.mean(1) if x.ndim > 1 else x
    x /= np.abs(x).max()
    g = np.gcd(sr, SR)
    x = resample_poly(x, SR // g, sr // g)
    env = sosfiltfilt(butter(2, 12, "low", fs=SR, output="sos"), np.abs(x))
    pk, _ = find_peaks(env, height=env.max() * 0.25, distance=int(0.12 * SR))
    edges = [max(0, pk[0] - int(0.1 * SR))]
    for a, b in zip(pk[:-1], pk[1:]):
        edges.append(a + int(np.argmin(env[a:b])))
    edges.append(min(len(x), pk[-1] + int(0.2 * SR)))
    puffs = [x[edges[k]:edges[k + 1]] for k in range(len(edges) - 1)]
    rng = np.random.default_rng(5)

    def lay(dogs, seconds, rates, force):
        n = int(seconds * SR)
        out = np.zeros(n + SR)
        for d, (rate, pitch, gain) in enumerate(dogs):
            at = rng.random() / rate
            while at < seconds:
                p = puffs[rng.integers(len(puffs))]
                if pitch != 1.0:                       # each dog its own voice
                    p = resample_poly(p, 100, int(round(100 * pitch)))
                period = 1.0 / (rate * (1 + 0.06 * rng.standard_normal()))
                keep = min(len(p), int(period * SR * 1.15))
                q = p[:keep].copy()
                t = np.arange(keep) / SR
                q *= 1.0 + (force - 1.0) * np.exp(-t / 0.05)      # a harder push at the start of the breath
                q = np.tanh(q * force) / np.tanh(force)
                f = min(keep, int(0.03 * SR))
                q[-f:] *= np.linspace(1, 0, f)
                i = int(at * SR)
                out[i:i + keep] += gain * q
                at += period
        out[:SR] += out[n:n + SR]
        return loopable(out[:n], 0.12)

    run = [(4.6, 1.0, 1.0), (4.1, 0.93, 0.8), (5.1, 1.06, 0.7), (4.4, 0.97, 0.6), (4.9, 1.1, 0.5), (3.9, 0.9, 0.45)]
    rest = [(3.0, 1.0, 1.0), (2.6, 0.94, 0.7), (3.3, 1.07, 0.55), (2.8, 0.97, 0.45)]
    os.makedirs(os.path.join(OUT, "mixkit"), exist_ok=True)
    write(os.path.join("mixkit", "team_panting_run"), lay(run, 6.0, None, 1.6), loop=True)
    write(os.path.join("mixkit", "team_panting_rest"), lay(rest, 6.0, None, 1.1), loop=True)
    print(len(puffs), "puffs; written team_panting_run, team_panting_rest")


def runners(src):
    """The runners (owner, 16 Dec 2026): Mixkit's "Cupboard sliding door" is the runner noise. Its steady
    slide (0.5-1.95 s; the stopping thud at 2.45 s left out) is cut into grains laid down overlapping at
    random places and slightly varied speeds, so a 6 s loop never repeats audibly; the game raises its
    pitch and loudness with speed."""
    sr, x = wavfile.read(src)
    x = x.astype(np.float64)
    x = x.mean(1) if x.ndim > 1 else x
    x /= np.abs(x).max()
    g = np.gcd(sr, SR)
    x = resample_poly(x, SR // g, sr // g)
    steady = x[int(0.5 * SR): int(1.95 * SR)]
    rng = np.random.default_rng(9)
    n = int(6.0 * SR)
    out = np.zeros(n + SR)
    grain = int(0.5 * SR)
    hop = grain // 2
    win = np.hanning(grain)
    for i in range(0, n, hop):
        a = rng.integers(0, len(steady) - grain)
        gr = steady[a:a + grain]
        sp = 1.0 + 0.05 * rng.standard_normal()
        gr = resample_poly(gr, 100, int(round(100 * sp)))[:grain]
        gr = np.pad(gr, (0, grain - len(gr)))
        out[i:i + grain] += gr * win
    out[:SR] += out[n:n + SR]
    write(os.path.join("mixkit", "runners"), loopable(out[:n], 0.2), loop=True)
    print("written runners")


def team_howl(src):
    """Mixkit's "Lone wolf howling" made into the team's howl (owner, 16 Dec 2026): dogs sing in different
    keys to sound like a bigger pack, the voices come in at their own times and do not line up, and some
    trail off longer. Each voice is the howl shifted to its own pitch (deliberately not a chord), entering
    at a staggered time; for some the tail after the held note is slowed, so it falls and lasts longer."""
    sr, x = wavfile.read(src)
    x = x.astype(np.float64)
    x = x.mean(1) if x.ndim > 1 else x
    x /= np.abs(x).max()
    g = np.gcd(sr, SR)
    x = resample_poly(x, SR // g, sr // g)
    x = x[: int(4.2 * SR)]                      # the voice and its echo; the silence after left off
    split = int(1.8 * SR)
    voices = [  # pitch, start (s), gain, tail slowed by
        (1.00, 0.00, 1.00, 1.0),
        (1.21, 0.55, 0.70, 1.0),
        (0.83, 1.25, 0.80, 1.6),
        (1.43, 1.90, 0.50, 1.0),
        (1.08, 2.70, 0.60, 1.8),
        (0.93, 3.40, 0.55, 1.35),
    ]
    out = np.zeros(int(11.0 * SR))
    for pitch, start, gain, slow in voices:
        v = x
        if slow != 1.0:                         # a longer trail-off: the tail slowed (and so falling)
            head, tail = x[:split], x[split:]
            tail = resample_poly(tail, int(round(100 * slow)), 100)
            f = int(0.08 * SR)
            v = np.concatenate([head[:-f], head[-f:] * np.linspace(1, 0, f) + tail[:f] * np.linspace(0, 1, f), tail[f:]])
        v = resample_poly(v, 100, int(round(100 * pitch)))
        i = int(start * SR)
        j = min(len(out), i + len(v))
        out[i:j] += gain * v[: j - i]
    e = np.abs(out) > 0.004
    out = out[: len(out) - int(np.argmax(e[::-1])) + int(0.2 * SR)]
    n = int(0.3 * SR)
    out[-n:] *= np.linspace(1, 0, n)
    write(os.path.join("mixkit", "team_howl"), out)
    print("written team_howl, %.1f s" % (len(out) / SR))


def _load(src):
    sr, x = wavfile.read(src)
    x = x.astype(np.float64)
    x = x.mean(1) if x.ndim > 1 else x
    x /= np.abs(x).max()
    if sr != SR:
        g = np.gcd(sr, SR)
        x = resample_poly(x, SR // g, sr // g)
    return x


def _clip(x, a, b):
    c = x[int(a * SR): int(b * SR)].copy()
    n = int(0.02 * SR)
    c[:n] *= np.linspace(0, 1, n)
    c[-n * 4:] *= np.linspace(1, 0, n * 4)
    return c


def whimper_yelp(whimper_src, yelp_src):
    """The owner's whimper and yelp (16 Dec 2026), both from Freesound: Soundscape_Leuphana's dog whimper
    (210440, CC0; recorded by Claudio Vater), three of its clearest phrases, played one or another; and
    TobiasKosmos's DogYelp (163280, CC BY 4.0)."""
    os.makedirs(os.path.join(OUT, "freesound"), exist_ok=True)
    w = _load(whimper_src)
    for k, (a, b) in enumerate([(1.6, 2.95), (3.85, 5.1), (10.0, 11.2)]):
        write(os.path.join("freesound", "whimper_%d" % (k + 1)), _clip(w, a, b))
    y = _load(yelp_src)
    write(os.path.join("freesound", "yelp"), _clip(y, 0.05, 0.62))
    print("written whimper_1-3, yelp")


def _puffs(x):
    from scipy.signal import butter, sosfiltfilt, find_peaks
    env = sosfiltfilt(butter(2, 12, "low", fs=SR, output="sos"), np.abs(x))
    pk, _ = find_peaks(env, height=env.max() * 0.25, distance=int(0.12 * SR))
    edges = [max(0, pk[0] - int(0.1 * SR))]
    for a, b in zip(pk[:-1], pk[1:]):
        edges.append(a + int(np.argmin(env[a:b])))
    edges.append(min(len(x), pk[-1] + int(0.2 * SR)))
    return [x[edges[k]:edges[k + 1]] for k in range(len(edges) - 1)]


def team_stop(pant_src):
    """The team coming to a stop (owner, 16 Dec 2026): not steady; the panting rises (the dogs still
    worked up) and then falls away to nothing, each dog slowing and going quiet on its own."""
    puffs = _puffs(_load(pant_src))
    rng = np.random.default_rng(21)
    d = 9.0
    out = np.zeros(int((d + 1) * SR))
    dogs = [(4.6, 1.0, 1.0, 6.5), (4.2, 0.93, 0.8, 8.0), (5.0, 1.06, 0.7, 5.5), (4.4, 0.97, 0.6, 7.2),
            (4.8, 1.1, 0.5, 4.8), (4.0, 0.9, 0.45, 8.6)]        # rate at the start, pitch, gain, quiet by (s)
    for rate0, pitch, gain, quiet in dogs:
        at = rng.random() * 0.2
        while at < quiet:
            u = at / quiet
            rate = rate0 * (1.0 - 0.55 * u)                    # slowing as it settles
            level = gain * min(1.0, 0.6 + 0.4 * at / 2.2) * (1.0 - u) ** 1.4   # up for ~2 s, then away
            p = resample_poly(puffs[rng.integers(len(puffs))], 100, int(round(100 * pitch)))
            period = 1.0 / rate
            keep = min(len(p), int(period * SR * 1.15))
            q = np.tanh(p[:keep] * 1.4) / np.tanh(1.4)
            f = min(keep, int(0.03 * SR))
            q[-f:] *= np.linspace(1, 0, f)
            i = int(at * SR)
            out[i:i + keep] += level * q
            at += period * (1 + 0.05 * rng.standard_normal())
    e = np.abs(out) > 0.002
    out = out[: len(out) - int(np.argmax(e[::-1]))]
    write(os.path.join("mixkit", "team_stop"), out)
    print("written team_stop, %.1f s" % (len(out) / SR))


def team_screaming(bark_src, howl_src, pant_src, whimper_src):
    """The team screaming to go, assembled (owner, 16 Dec 2026: the ready-to-leave din is an overlap of
    barking, howling and whining, and we have those). Eight dogs, each with its own pitch, each throwing
    out barks (Mixkit "Annoyed big dog barking", cut into single barks), short rising "aroo"s (the start of
    Mixkit's "Lone wolf howling", pitched up: smaller, excited) and high whines (Soundscape_Leuphana's
    whimper, CC0, pitched up), over the team's hard panting (Mixkit). A seamless 8 s loop. Every part is
    free for commercial use, so this can replace the NonCommercial recording."""
    from scipy.signal import butter, sosfiltfilt, find_peaks
    rng = np.random.default_rng(33)
    bark = _load(bark_src)
    env = sosfiltfilt(butter(2, 20, "low", fs=SR, output="sos"), np.abs(bark))
    pk, _ = find_peaks(env, height=env.max() * 0.3, distance=int(0.15 * SR))
    barks = []
    for p in pk:
        a = max(0, p - int(0.03 * SR))
        b = min(len(bark), p + int(0.28 * SR))
        c = bark[a:b].copy()
        c[-int(0.05 * SR):] *= np.linspace(1, 0, int(0.05 * SR))
        barks.append(c)
    howl = _load(howl_src)
    aroos = []
    for length in (0.55, 0.75, 0.95):
        c = howl[int(0.05 * SR): int((0.05 + length) * SR)].copy()
        c[:int(0.03 * SR)] *= np.linspace(0, 1, int(0.03 * SR))
        c[-int(0.15 * SR):] *= np.linspace(1, 0, int(0.15 * SR))
        aroos.append(c)
    wh = _load(whimper_src)
    whines = [_clip(wh, a, b) for a, b in [(1.6, 2.6), (3.85, 4.8), (10.0, 10.9)]]
    d = 8.0
    n = int(d * SR)
    out = np.zeros(n + 2 * SR)
    for dog in range(8):
        pitch = 0.92 + 0.07 * dog + 0.03 * rng.standard_normal()
        at = rng.random() * 0.5
        while at < d:
            r = rng.random()
            if r < 0.5:
                c, g, gap = barks[rng.integers(len(barks))], 0.9, (0.18, 0.5)
                c = resample_poly(c, 100, int(round(100 * pitch)))
            elif r < 0.75:
                c, g, gap = aroos[rng.integers(len(aroos))], 0.55, (0.4, 0.9)
                c = resample_poly(c, 100, int(round(100 * pitch * rng.uniform(1.35, 1.75))))
            else:
                c, g, gap = whines[rng.integers(len(whines))], 0.5, (0.3, 0.7)
                c = resample_poly(c, 100, int(round(100 * pitch * rng.uniform(1.05, 1.3))))
            i = int(at * SR)
            out[i:i + len(c)] += g * (0.6 + 0.4 * rng.random()) * c
            at += len(c) / SR * 0.6 + rng.uniform(*gap)
    out[: 2 * SR] += out[n: n + 2 * SR]
    loop = out[:n]
    pant = np.zeros(n)                                     # the panting under it all
    puffs = _puffs(_load(pant_src))
    for rate, pitch, g in [(4.6, 1.0, 0.25), (4.1, 0.93, 0.2), (5.0, 1.08, 0.18)]:
        at = rng.random() / rate
        while at < d - 0.3:
            p = resample_poly(puffs[rng.integers(len(puffs))], 100, int(round(100 * pitch)))
            keep = min(len(p), int(SR / rate * 1.1))
            i = int(at * SR)
            j = min(n, i + keep)
            pant[i:j] += g * p[: j - i]
            at += 1.0 / rate
    from sled_sounds import room
    write(os.path.join("mixkit", "team_screaming"), loopable(room(loop + pant, 0.18, 0.35), 0.12), loop=True)
    print("written team_screaming (%d barks cut)" % len(barks))


if __name__ == "__main__":
    if sys.argv[1] == "--stop":
        team_stop(sys.argv[2])
    elif sys.argv[1] == "--screaming":
        team_screaming(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5])
    elif sys.argv[1] == "--whimper-yelp":
        whimper_yelp(sys.argv[2], sys.argv[3])
    elif sys.argv[1] == "--howl":
        team_howl(sys.argv[2])
    elif sys.argv[1] == "--panting":
        team_panting(sys.argv[2])
    elif sys.argv[1] == "--runners":
        runners(sys.argv[2])
    else:
        main(sys.argv[1])
