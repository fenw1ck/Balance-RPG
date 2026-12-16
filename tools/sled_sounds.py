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


def bark_light(f=330, d=0.16, angry=False):
    """the light, toot-like bark inside the screaming (owner: cute; keep it)"""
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
                x = bark_light(f * 0.5 * (0.9 + 0.2 * rng.random()), 0.15)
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


# ---- round two (owner, 16 Dec 2026): the runners, the panting, the bark and the yelp remade ----

def reson(x, f, q):
    """a resonance (a mouth or chest formant): a 2-pole peak at f Hz with quality q"""
    from scipy.signal import lfilter
    r = np.exp(-np.pi * f / q / SR)
    th = 2 * np.pi * f / SR
    return lfilter([1 - r], [1, -2 * r * np.cos(th), r * r], x)


def breath(n, vowel, voiced=0.0, f0=170.0):
    """air through a mouth shaped for a vowel: smooth noise (not grainy) through the vowel's
    resonances, with a little voice in it when voiced > 0"""
    nz = low(rng.standard_normal(n), 3500)
    out = sum(g * reson(nz, f, q) for f, q, g in vowel)
    if voiced:
        t = np.arange(n) / SR
        ph = 2 * np.pi * np.cumsum(f0 * (1 - 0.25 * t / max(t[-1], 1e-3)) * (1 + 0.02 * low(rng.standard_normal(n), 20))) / SR
        v = sum(np.sin(h * ph) / h ** 1.5 for h in range(1, 12))
        out = out + voiced * sum(g * reson(v, f, q) for f, q, g in vowel) * 0.6
    return out


HUH = [(650, 5, 1.0), (1150, 6, 0.55), (2500, 8, 0.2), (220, 3, 0.35)]   # "huh": an open, chesty vowel
AUH = [(560, 4, 1.0), (900, 5, 0.6), (2300, 8, 0.12)]                    # "auh": rounder, darker


def pant_cycle(rate=2.6, gain=1.0):
    """one breath: a "huh" out, loud at once and falling away as the air leaves; then a rounder
    "auh" in, soft to medium to soft"""
    period = 1.0 / rate
    n_out, n_in = int(period * 0.5 * SR), int(period * 0.42 * SR)
    ex = breath(n_out, HUH, voiced=0.35, f0=190)
    t = np.arange(n_out) / n_out
    ex *= np.minimum(1, t / 0.04) * np.exp(-3.2 * t)
    inh = breath(n_in, AUH)
    u = np.arange(n_in) / n_in
    inh *= 0.42 * np.sin(np.pi * u) ** 2
    gap = np.zeros(int(period * SR) - n_out - n_in)
    return gain * np.concatenate([ex, inh, gap])


def panting():
    # three dogs a little apart in rate and pitch, so it reads as a team, not one machine
    d = 4.0
    n = int(d * SR)
    out = np.zeros(n + SR)
    for rate, off, g in [(2.6, 0.0, 1.0), (2.35, 0.13, 0.6), (2.9, 0.27, 0.45)]:
        at = off
        while at < d:
            place(out, pant_cycle(rate * (1 + 0.04 * rng.standard_normal()), g), at)
            at += 1.0 / rate
    out[:SR] += out[n:n + SR]
    return loopable(room(low(out[:n], 3000), 0.08), 0.12)


def runner_hiss():
    # the runners: a softer static (less bright) swelling with the dogs' stride, the team's panting under it
    d = 4.0
    n = int(d * SR)
    t = np.arange(n) / SR
    hiss = band(rng.standard_normal(n), 1200, 5500, 2) * (0.7 + 0.3 * np.sin(2 * np.pi * 2.5 * t) ** 2)
    hiss *= 0.85 + 0.15 * low(rng.standard_normal(n), 4) * 5
    rumble = low(rng.standard_normal(n), 160, 3) * 1.6
    pant = np.resize(panting(), n)
    mix = norm(hiss, 0.6) + norm(rumble, 0.25) + norm(pant, 0.3)
    return loopable(mix, 0.15)


def shout_bark(f=230, d=0.22):
    """an angry bark: a shout, not a horn. Loudest at once and gone fast; a low, rough voice with a
    crack in it (period doubling), much breath, and the yard's echo after"""
    n = int(d * SR)
    t = np.arange(n) / SR
    f0 = f * (1.25 - 0.45 * t / d)
    ph = 2 * np.pi * np.cumsum(f0 * (1 + 0.06 * low(rng.standard_normal(n), 60) * 3)) / SR
    v = sum(np.sin(h * ph) / h ** 1.1 for h in range(1, 18))
    v += 0.5 * np.sin(0.5 * ph)                       # the crack: a subharmonic, harsh
    shaped = reson(v, 700, 3) + 0.7 * reson(v, 1250, 4) + 0.3 * reson(v, 2600, 6)
    air = breath(n, [(750, 3, 1.0), (1300, 4, 0.6)])
    x = shaped + 1.2 * air
    x *= np.minimum(1, t / 0.006) * np.exp(-t / 0.055) * np.minimum(1, (d - t) / 0.012)    # a shout: all at the front
    return x


def growl_bark():
    # a rattling growl, then two shouted barks, then the growl again
    def growl(d):
        t = t_of(d)
        f0 = 95 + 15 * np.sin(2 * np.pi * 0.8 * t)
        x = voice(f0, [(420, 200, 1), (1000, 300, 0.5)], rough=0.12, breath=0.6)
        x *= 0.6 + 0.4 * (0.5 + 0.5 * np.tanh(3 * np.sin(2 * np.pi * 23 * t)))    # the rattle
        return x * env(len(t), 0.08, 0.2)
    out = np.zeros(int(2.2 * SR))
    place(out, growl(0.6), 0.0, 0.7)
    place(out, shout_bark(240), 0.62, 1.4)
    place(out, shout_bark(220), 0.9, 1.3)
    place(out, growl(0.75), 1.2, 0.7)
    return room(out, 0.35, 0.7)


def yelp():
    # a hurt dog's "ki-yi": two or three sharp cries, each starting on a crack and falling, rough and
    # throaty (not a squeaky toy), dropping in pitch and loudness
    out = np.zeros(int(0.8 * SR))
    for at, f, d, g in [(0.0, 1050, 0.17, 1.0), (0.2, 900, 0.15, 0.75), (0.38, 780, 0.14, 0.5)]:
        n = int(d * SR)
        t = np.arange(n) / SR
        f0 = f * (1.0 + 0.35 * np.exp(-t / 0.015) - 0.3 * t / d)
        x = voice(f0, [(1100, 300, 1.0), (2300, 450, 0.5), (500, 200, 0.4)], rough=0.06, breath=0.5)
        x *= np.minimum(1, t / 0.004) * np.exp(-t / (d * 0.45)) * np.minimum(1, (d - t) / 0.012)
        place(out, x, at, g)
    return room(out, 0.2, 0.35)


if __name__ == "__main__":
    import sys
    only = set(sys.argv[1:])           # e.g. panting yelp: remake only these (the rest stay as they are)
    os.makedirs(OUT, exist_ok=True)
    _write = write
    write = lambda name, x, loop=False: _write(name, x, loop) if not only or name in only else None
    write("runner_hiss", runner_hiss(), loop=True)
    write("howl", room(howl(), 0.3, 0.6))
    # owner (16 Dec 2026): not dogs, but kept for other uses. The made panting sounds like carpentry (a
    # building sound); the first screaming, a swarm of small enemies spawning; the made whimper, an enemy
    # collapsing (fainting or dying). The made growl-bark and yelp are dropped (the recordings replace them).
    os.makedirs(os.path.join(OUT, "..", "building"), exist_ok=True)
    os.makedirs(os.path.join(OUT, "..", "enemies"), exist_ok=True)
    write(os.path.join("..", "building", "carpentry"), panting(), loop=True)
    write(os.path.join("..", "enemies", "swarm_spawn"), screaming(), loop=True)
    write(os.path.join("..", "enemies", "collapse"), room(whimper(), 0.12))
    print(sorted(os.listdir(OUT)))
