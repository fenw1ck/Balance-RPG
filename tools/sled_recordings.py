"""Cut the owner's downloaded recordings into the game's sounds (16 Dec 2026).

    python3 tools/sled_recordings.py path/to/369576__be-steele__sled-dog-team-ready-for-take-off.wav
    python3 tools/sled_recordings.py --panting path/to/mixkit-big-tired-dog-panting-52.wav
    python3 tools/sled_recordings.py --runners path/to/mixkit-cupboard-sliding-door-1902.wav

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


if __name__ == "__main__":
    if sys.argv[1] == "--panting":
        team_panting(sys.argv[2])
    elif sys.argv[1] == "--runners":
        runners(sys.argv[2])
    else:
        main(sys.argv[1])
