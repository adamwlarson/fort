"""Fort 57 blows and swings: ten short clips, made from noise and a few struck tones.
Python 3, numpy and FFmpeg. Run it from anywhere; it writes assets/audio/sfx/*.ogg."""
from pathlib import Path
import subprocess
import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx"
rng = np.random.default_rng(57)

def clock(length): return np.arange(int(length * RATE)) / RATE

def band(length, centre, wide):
    """Noise through a band whose centre (Hz) and width (octaves) may move with time."""
    t = clock(length); n = 1024; hop = 256
    raw = rng.standard_normal(len(t) + n * 2); out = np.zeros(len(raw)); window = np.hanning(n)
    f = np.fft.rfftfreq(n, 1 / RATE) + 1.
    for i in range(0, len(raw) - n, hop):
        u = min(length, i / RATE)
        c = centre(u) if callable(centre) else centre
        out[i:i+n] += np.fft.irfft(np.fft.rfft(raw[i:i+n] * window) * np.exp(-(np.log2(f / c) / wide) ** 2)) * window
    out = out[n//2:n//2+len(t)]
    return out / (np.abs(out).max() + 1e-9)

def bump(t, peak, before, after): return np.where(t < peak, np.exp(-((peak - t) / before) ** 2), np.exp(-(t - peak) / after))
def tone(t, freq, decay, phase=0.): return np.sin(2 * np.pi * freq * t + phase) * np.exp(-t * decay)
def drop(t, high, low, fall, decay):
    """A pitch falling from high to low: the body of a drum or a fist."""
    return np.sin(2 * np.pi * (low * t + (high - low) * (1 - np.exp(-t * fall)) / fall)) * np.exp(-t * decay)

def save(name, wave, level=.8):
    wave = np.tanh(wave / np.abs(wave).max() * 1.35)
    n = int(.012 * RATE); wave[-n:] *= np.linspace(1, 0, n); wave[:44] *= np.linspace(0, 1, 44)
    wave = wave / np.abs(wave).max() * level
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.ogg")], input=wave.astype("<f4").tobytes(), check=True)
    print(name, round(len(wave) / RATE, 2), "s")

# Air: light blades hiss, heavy heads push, a spin comes round twice.
for i, (c, w) in enumerate([(1050, .75), (1250, .7)]):
    t = clock(.30)
    save(f"whoosh_light_{i+1}", band(.30, lambda u: c * (.55 + 1.1 * np.exp(-((u - .11) / .06) ** 2)), w) * bump(t, .11, .055, .055), .62)
t = clock(.48)
save("whoosh_heavy_1", band(.48, lambda u: 190 + 430 * np.exp(-((u - .20) / .09) ** 2), .85) * bump(t, .20, .09, .085)
     + .35 * np.sin(2 * np.pi * 62 * t) * bump(t, .20, .08, .07), .78)
t = clock(.62)
save("whoosh_spin_1", band(.62, lambda u: 330 + 620 * np.sin(np.pi * min(1, u / .5)) ** 2, .8)
     * (bump(t, .16, .07, .08) * .7 + bump(t, .36, .07, .10)), .74)

# A blade going in: a bite of noise, the split behind it, a knock of the haft.
for i in range(2):
    t = clock(.26)
    save(f"cut_{i+1}", band(.26, lambda u: 3600 * np.exp(-u * 13) + 620, .9) * np.exp(-t * 26) * 1.1
         + drop(t, 330 - 30 * i, 120, 40, 24) * .8 + tone(t, 1870 + 160 * i, 42) * .16, .76)
# A blunt head: fist, crunch, and a little cracked clay.
for i in range(2):
    t = clock(.42)
    clay = sum(tone(np.maximum(0, t - d), f, 55) * (t >= d) for d, f in [(.012, 1450 + 90 * i), (.034, 2010), (.061, 1240), (.088, 1700 - 100 * i)])
    save(f"thud_{i+1}", drop(t, 210, 58 + 4 * i, 30, 11) * 1.25 + band(.42, lambda u: 900 * np.exp(-u * 9) + 180, 1.) * np.exp(-t * 19) * .8 + clay * .13, .86)
# The ground answering: lower and longer, with stones settling.
t = clock(1.05); stones = np.zeros(len(t))
for k in range(16):
    d = .10 + rng.random() ** 1.6 * .7; stones += tone(np.maximum(0, t - d), rng.uniform(420, 1500), 60) * (t >= d) * (1 - d) * .12
save("quake_1", drop(t, 130, 38, 16, 4.6) * 1.3 + band(1.05, lambda u: 420 * np.exp(-u * 4) + 90, 1.) * np.exp(-t * 6) * .8 + stones, .88)

# Holding a blow: a rising breath of coals. Ready: hot iron struck once.
t = clock(1.25)
crackle = np.zeros(len(t))
for k in range(26):
    at = int((.1 + rng.random() ** .7 * 1.05) * RATE); n = min(400, len(t) - at); crackle[at:at+n] += rng.standard_normal(n) * np.exp(-np.arange(n) / 45) * .35
save("charge_rise_1", band(1.25, lambda u: 210 + 620 * (u / 1.25) ** 1.6, .7) * (.15 + .85 * (t / 1.25) ** 1.5) + crackle * (.3 + t * .6)
     + np.sin(2 * np.pi * (70 * t + 38 * t ** 2)) * .28 * (t / 1.25), .55)
t = clock(.75)
save("charge_ready_1", tone(t, 1174.7, 7) * .7 + tone(t, 1767, 9, .4) * .45 + tone(t, 2801, 15) * .28 + tone(t, 587.3, 6) * .4
     + band(.75, lambda u: 1500 * np.exp(-u * 5) + 300, .9) * np.exp(-t * 17) * .5, .6)
# Rolling over in heavy clothes: cloth, a shoulder, a hand on the ground.
t = clock(.50)
save("roll_1", band(.50, lambda u: 520 + 330 * np.sin(u * 14), .8) * (bump(t, .07, .04, .07) + .6 * bump(t, .27, .05, .06))
     + drop(np.maximum(0, t - .17), 150, 62, 30, 22) * (t >= .17) * .8 + drop(np.maximum(0, t - .34), 130, 70, 30, 30) * (t >= .34) * .4, .66)
# Slipping past a blow: air drawn in, then glass.
t = clock(.95)
glass = sum(tone(np.maximum(0, t - d), f, k) * (t >= d) * v for d, f, k, v in [(.05, 1318.5, 5.5, .6), (.10, 1975.5, 6, .5), (.15, 2637, 7, .4), (.05, 659.3, 6, .3)])
save("perfect_1", glass + band(.95, lambda u: 2600 * np.exp(-u * 6) + 500, .7) * bump(t, .05, .03, .07) * .6, .6)
# The Engineer's hammer lighting up.
t = clock(.70)
save("rocket_1", band(.70, lambda u: 380 + 900 * min(1, u / .4), 1.1) * np.minimum(1, t / .03) * np.where(t < .5, 1, np.exp(-(t - .5) * 16)) * (.8 + .2 * np.sin(t * 190))
     + np.sin(2 * np.pi * (58 * t + 30 * t ** 2)) * .4 * np.where(t < .5, 1, np.exp(-(t - .5) * 16)), .74)
# A great shield struck flat.
t = clock(1.1)
save("shield_ring_1", sum(tone(t, f, k, p) * v for f, k, v, p in [(233, 4, .7, 0), (371, 5, .5, .5), (589, 6, .42, 1), (866, 8, .3, .2), (1290, 11, .2, 0)])
     + drop(t, 190, 66, 30, 12) * .9 + band(1.1, 1800, 1.) * np.exp(-t * 40) * .5, .74)
