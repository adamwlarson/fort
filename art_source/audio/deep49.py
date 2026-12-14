"""The Underkingdom. Render the wheel joints, seal notes and raid calls."""
from pathlib import Path
import subprocess
import numpy as np

rate = 32000
dest = Path(__file__).resolve().parents[2] / 'assets/audio/sfx'
noise = np.random.default_rng(49)


def time(length):
    return np.arange(int(rate * length)) / rate


def save(name, y):
    y = np.tanh(y * .91 / np.max(np.abs(y)))
    y[-700:] *= np.linspace(1., 0., 700)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar',
                    str(rate), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6',
                    str(dest / ('deep_' + name + '.ogg'))], input=y.astype('<f4').tobytes(), check=True)


def bell(t, f, sustain=3.1):
    sound = np.zeros_like(t)
    for ratio, amp in [(1, 1), (2.004, .44), (2.71, .19), (4.12, .12), (.5, .42)]:
        sound += amp * np.sin(2*np.pi*f*ratio*t) * np.exp(-t*(sustain+ratio))
    return sound * (1-np.exp(-370*t))


for i, f in enumerate([293.66, 369.99, 440., 554.37]):
    t = time(1.4)
    y = bell(t, f) + .24 * bell(np.maximum(0, t-.176), f * 1.5)
    save('seal' + str(i), y)

for i in range(2):
    t = time(.54)
    y = np.zeros_like(t)
    for at, amp in [(0, .7), (.113+.01*i, 1.), (.168, .28)]:
        u = np.maximum(t-at, 0.)
        r = noise.normal(size=len(t))
        y += amp * (bell(u, 104+i*9, 25) + .22*bell(u, 580, 19) +
                    .43*r*np.exp(-105*u)*(u>0) + .33*np.sin(2*np.pi*55*u)*np.exp(-14*u))
    save('wheel'+str(i), y)

t = time(2.64)
y = np.zeros_like(t)
for i, f in enumerate([98, 146.83, 220., 293.66, 349.23, 440., 587.33]):
    u = np.maximum(0, t-i*.119)
    y += bell(u, f, .57)+.31*bell(np.maximum(0, u-.086), f*1.003, .4)
save('choir', y)

t = time(2.46)
y = np.zeros_like(t)
for f in [47., 70.5, 94., 141., 210.7]:
    y += np.sin(2*np.pi*f*(t+.12*(1-np.exp(-2.*t)))+.32*np.sin(37*t))
y *= (1.-np.exp(-10*t))*np.exp(-1.83*t)
for i in range(38):
    u = np.maximum(0, t-noise.random()**2*1.12)
    y += .29*bell(u, noise.uniform(73.,590.), 13)
save('kiln', y)
