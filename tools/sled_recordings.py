"""Cut the owner's downloaded recordings into the game's sounds (16 Dec 2026).

    python3 tools/sled_recordings.py path/to/369576__be-steele__sled-dog-team-ready-for-take-off.wav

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


if __name__ == "__main__":
    main(sys.argv[1])
