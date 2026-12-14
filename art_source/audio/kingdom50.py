"""Fort 50. Render original bronze chimes and reed chords for the guilds."""
from pathlib import Path
import subprocess
import numpy as np

rate = 32000
dest = Path(__file__).resolve().parents[2] / 'assets/audio/sfx'


def cue(name, notes, length, reed=False):
    t = np.arange(int(rate * length)) / rate
    mix = np.zeros_like(t)
    for start, note, strength in notes:
        d = np.maximum(t - start, 0)
        pitch = 440 * 2 ** ((note - 69) / 12)
        phase = (d * pitch + .003 * np.sin(2*np.pi*5.3*d)) * 2*np.pi
        hit = np.sin(phase) + .57*np.sin(2.01*phase) + .18*np.sin(3.91*phase)
        hit *= np.exp(-d*3.63)*(1-np.exp(-d*221))
        body = np.sin(.5*phase)+.44*np.sin(phase)+.13*np.sin(1.507*phase)
        body *= (1-np.exp(-d*18))*np.exp(-d*1.95)
        mix += strength*(hit + body * (1.37 if reed else .5))
    mix *= np.minimum((length - t) * 7, 1)
    mix = np.tanh(mix / np.max(np.abs(mix)))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le',
                    '-ar', str(rate), '-ac', '1', '-i', '-', '-c:a', 'libvorbis',
                    '-q:a', '6', str(dest / ('reign_' + name + '.ogg'))],
                   input=mix.astype('<f4').tobytes(), check=True)


cue('welcome', [(0, 69, .8), (.084, 73, .78), (.21, 76, 1), (.21, 64, .45)], 1.42)
cue('crown', [(0, 50, .82), (0, 62, .88), (.165, 69, .89), (.31, 73, .77),
              (.536, 66, .71), (.536, 74, 1.), (.566, 81, .65), (.73, 86, .41)], 2.46, True)
cue('whistle', [(0, 76, .62), (0, 81, .9), (.358, 74, .51), (.37, 78, 1.)], 1.81, True)
cue('enamel', [(0, 54, .85), (.056, 78, 1.), (.214, 85, .66), (.284, 81, .69)], 1.63)
