"""Sled sounds for Crystal, made from scratch (no recordings): a voice is a pulse train through
mouth-like resonances, a breath or a runner is filtered noise. Owner's list, 16 Dec 2026: runner
hiss, panting, the team screaming at hook-up, the howl, yelping, whimpering, angry growling barks.

    python3 tools/sled_sounds.py        -> game/assets/sounds/sled/*.wav

Loops carry a WAV "smpl" chunk, so Godot imports them looping (its default reads the loop from the file).
"""
import os
import struct
import numpy as np
from scipy.signal import butter, sosfilt

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "sounds", "sled")
rng = np.random.default_rng(7)


def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def band(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], "bandpass", fs=SR, output="sos"), x)


def low(x, hz, order=2):
    return sosfilt(butter(order, hz, "lowpass", fs=SR, output="sos"), x)


def high(x, hz, order=2):
    return sosfilt(butter(order, hz, "highpass", fs=SR, output="sos"), x)


def env(n, a, r, shape=1.0):
    """attack then release over n samples (a, r in seconds)"""
    e = np.ones(n)
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr) ** shape
    return e


def voice(f0, formants, rough=0.0, breath=0.0):
    """a voiced sound with pitch curve f0 (Hz per sample): harmonics weighted by the formants
    (list of (centre, width, gain)), plus roughness (pitch jitter), shimmer (loudness wobble) and
    breath noise. Harmonics fall off steeply and the formants are broad, so it reads as a throat,
    not a buzzer (owner, 16 Dec 2026: the first screaming sounded metallic)"""
    n = len(f0)
    jit = 1 + (rough + 0.01) * low(rng.standard_normal(n), 30) * 3
    ph = 2 * np.pi * np.cumsum(f0 * jit) / SR
    out = np.zeros(n)
    for h in range(1, 24):
        fh = f0 * h
        g = np.zeros(n)
        for c, w, k in formants:
            g += k * np.exp(-0.5 * ((fh - c) / (w * 1.6)) ** 2)
        g *= (fh < 5000) / h ** 1.3
        out += g * np.sin(h * ph + rng.random() * 6.28)
    out *= 1 + 0.25 * low(rng.standard_normal(n), 18) * 4          # shimmer
    nz = rng.standard_normal(n)
    out += (breath + 0.15) * sum(k * band(nz, max(60, c - w), min(SR * 0.45, c + w)) for c, w, k in formants)
    return low(out, 4000)


def room(x, wet=0.18, t60=0.25):
    """a little of the yard: a short decaying echo, so the voices are not bone dry"""
    n = int(t60 * SR)
    ir = rng.standard_normal(n) * np.exp(-6.9 * np.arange(n) / n)
    ir = low(ir, 3000)
    ir /= np.sqrt((ir ** 2).sum())
    wetx = np.convolve(x, ir)[: len(x)]
    return x + wet * wetx * (np.abs(x).max() / (np.abs(wetx).max() + 1e-9))


DOG = [(700, 260, 1.0), (1500, 400, 0.6), (2600, 500, 0.3)]     # a husky's mouth, roughly
NASAL = [(520, 160, 1.0), (1200, 300, 0.35)]


def bark(f=330, d=0.16, angry=False):
    t = t_of(d)
    f0 = f * (1 + 0.25 * np.exp(-t / 0.03)) * (1 - 0.15 * t / d)
    x = voice(f0, DOG if not angry else [(500, 220, 1), (1100, 350, 0.8), (2300, 500, 0.4)],
              rough=0.06 if angry else 0.02, breath=0.5)
    return x * env(len(t), 0.006, d * 0.7, 2)


def yip(f=900, d=0.14):
    t = t_of(d)
    f0 = f * (0.8 + 0.45 * np.sin(np.pi * t / d))
    return voice(f0, DOG, rough=0.02, breath=0.3) * env(len(t), 0.01, d * 0.6, 2)


def place(buf, x, at, gain=1.0):
    i = int(at * SR)
    j = min(len(buf), i + len(x))
    buf[i:j] += gain * x[: j - i]


def norm(x, peak=0.8):
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def loopable(x, fade=0.15):
    """crossfade the tail into the head so the loop has no click"""
    n = int(fade * SR)
    w = np.linspace(0, 1, n)
    head = x[:n] * w + x[-n:] * (1 - w)
    return np.concatenate([head, x[n:-n]])


def write(name, x, loop=False):
    x = np.clip(norm(x), -1, 1)
    pcm = (x * 32767).astype("<i2").tobytes()
    fmt = struct.pack("<HHIIHH", 1, 1, SR, SR * 2, 2, 16)
    chunks = b"fmt " + struct.pack("<I", 16) + fmt + b"data" + struct.pack("<I", len(pcm)) + pcm
    if loop:
        smpl = struct.pack("<9I", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack("<6I", 0, 0, 0, len(x) - 1, 0, 0)
        chunks += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    with open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


def runner_hiss():
    # two runners on packed snow: bright hiss with a slow grainy swell, a faint low rumble
    d = 3.0
    n = int(d * SR)
    nz = rng.standard_normal(n)
    hiss = band(nz, 2500, 8000, 3) * (0.75 + 0.25 * low(rng.standard_normal(n), 3) * 6)
    grain = band(rng.standard_normal(n), 900, 2200) * (rng.random(n) < 0.004) * 6
    rumble = low(rng.standard_normal(n), 140, 3) * 2.0
    return loopable(hiss + low(grain, 3000) * 0.3 + rumble)


def panting():
    # a working dog's pant, about 4 a second, out louder than in; two more dogs a little off the beat
    d = 3.0
    n = int(d * SR)
    out = np.zeros(n)
    for dog, (rate, off, g) in enumerate([(4.1, 0.0, 1.0), (3.6, 0.11, 0.7), (4.6, 0.05, 0.5)]):
        k = 0
        while True:
            at = off + k / rate
            if at > d:
                break
            for part, (dur, gain, lo, hi) in enumerate([(0.09, 1.0, 500, 2600), (0.07, 0.55, 700, 3200)]):
                m = int(dur * SR)
                b = band(rng.standard_normal(m), lo, hi) * env(m, 0.012, dur * 0.7, 1.5)
                place(out, b, (at + part * 0.5 / rate) % d, gain * g)
            k += 1
    return loopable(out)


def screaming():
    # the hooked-up team screaming to go: barks, yips and rising squeals from 8 dogs, overlapping
    d = 4.0
    out = np.zeros(int(d * SR) + SR)
    for dog in range(8):
        f = 560 + dog * 45
        at = rng.random() * 0.6
        while at < d:
            kind = rng.random()
            if kind < 0.3:
                x = yip(f * (0.9 + 0.25 * rng.random()), 0.12 + 0.08 * rng.random())
            elif kind < 0.7:
                x = bark(f * 0.5 * (0.9 + 0.2 * rng.random()), 0.15)
            else:
                dd = 0.4 + 0.4 * rng.random()
                t = t_of(dd)
                x = voice(f * (0.85 + 0.45 * t / dd) * (1 + 0.04 * np.sin(2 * np.pi * 6 * t)), DOG, 0.03, 0.4)
                x *= env(len(t), 0.05, 0.15)
            place(out, x, at, 0.4 + 0.6 * rng.random())
            at += 0.25 + 0.6 * rng.random()
    out[: SR] += out[int(d * SR): int(d * SR) + SR]   # wrap the overhang onto the start
    return loopable(room(out[: int(d * SR)]), 0.08)


def howl():
    # one long howl: a slow rise, a held wavering note, a falling end; a second dog joins higher
    def one(f, d):
        t = t_of(d)
        u = t / d
        f0 = f * (0.75 + 0.4 * np.minimum(u / 0.3, 1) - 0.25 * np.maximum(0, (u - 0.75) / 0.25) ** 2)
        f0 *= 1 + 0.012 * np.sin(2 * np.pi * 5.5 * t)
        x = voice(f0, [(f * 1.1, 200, 1.0), (1300, 300, 0.25)], rough=0.004, breath=0.08)
        return x * env(len(t), 0.5, 0.9)
    out = np.zeros(int(4.2 * SR))
    place(out, one(520, 3.8), 0.0)
    place(out, one(640, 3.0), 0.9, 0.6)
    return out


def yelp():
    # a sharp hurt cry: a high jump that falls, then a smaller second
    out = np.zeros(int(0.7 * SR))
    for at, f, d, g in [(0.0, 1300, 0.26, 1.0), (0.3, 1100, 0.2, 0.6)]:
        t = t_of(d)
        f0 = f * (1.15 - 0.45 * t / d)
        x = voice(f0, DOG, rough=0.03, breath=0.25) * env(len(t), 0.004, d * 0.8, 1.5)
        place(out, x, at, g)
    return out


def whimper():
    # a soft nasal whine that wavers up and down and fades
    d = 1.3
    t = t_of(d)
    f0 = 760 + 120 * np.sin(2 * np.pi * 1.6 * t) + 60 * np.sin(2 * np.pi * 4.3 * t)
    x = voice(f0, NASAL, rough=0.01, breath=0.15) * env(len(t), 0.12, 0.5)
    x *= 0.6 + 0.4 * np.sin(np.pi * np.minimum(1, t / 0.6)) ** 2
    return low(x, 2500)


def growl_bark():
    # a rattling growl, then two harsh barks, then the growl again
    def growl(d):
        t = t_of(d)
        f0 = 95 + 15 * np.sin(2 * np.pi * 0.8 * t)
        x = voice(f0, [(420, 200, 1), (1000, 300, 0.5)], rough=0.12, breath=0.6)
        x *= 0.6 + 0.4 * (0.5 + 0.5 * np.tanh(3 * np.sin(2 * np.pi * 23 * t)))    # the rattle
        return x * env(len(t), 0.08, 0.2)
    out = np.zeros(int(1.8 * SR))
    place(out, growl(0.6), 0.0, 0.8)
    place(out, bark(300, 0.17, True), 0.62)
    place(out, bark(280, 0.17, True), 0.86, 0.9)
    place(out, growl(0.75), 1.05, 0.8)
    return out


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    write("runner_hiss", runner_hiss(), loop=True)
    write("panting", panting(), loop=True)
    write("screaming", screaming(), loop=True)
    write("howl", room(howl(), 0.3, 0.6))
    write("yelp", room(yelp()))
    write("whimper", room(whimper(), 0.12))
    write("growl_bark", room(growl_bark()))
    print(sorted(os.listdir(OUT)))
