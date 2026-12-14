"""Render the four Fort 44 travelling themes. Python 3, numpy and FFmpeg."""
from pathlib import Path
import subprocess
import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parents[2] / "assets/audio/music"
# Tonic, seconds per bar, scale, harmony, flute/chime phrases, harp fingerings.
SCORES = {
    "canopy": (50, 3.6, [0,2,4,7,9], [0,3,4,1,0,2,3,-1],
               ["2354","321.","..12","32..","5675","432.","..31","0..."], [0,3,5,7,6,3]),
    "caldera": (45, 3.2, [0,2,3,5,7,8,10], [0,-2,3,1,0,-2,-4,-1],
                ["..04","21..","3.45","42..","4..7","68.4","3.12","0..."], [0,4,7,2,4,7,9,4]),
    "drift": (48, 4.25, [0,2,3,5,7,9,10], [0,-2,1,3,0,5,3,-3],
              ["4.7.","..69","8..4","..2.","34.7","..9.","8.64","2..."], [0,4,8,9,7,4]),
    "veil": (51, 4., [0,2,3,7,10], [0,-1,1,-2,2,-1,-3,0],
             ["..32","5..6","..7.","5.3.","..21","3..2","0...","...."], [0,3,6,7,5,3]),
}

def render(name, tonic, bar, scale, harmony, phrases, hand):
    rng = np.random.default_rng(44)
    mix = np.zeros((round((bar*16+5.5)*RATE), 2))
    def note(at, degree, octave, length, volume, pan, voice):
        start = max(0, round((at*bar+rng.uniform(-.022,.022))*RATE))
        dest = mix[start:start+int(length*RATE)]
        t = np.arange(len(dest))/RATE
        pitch = tonic+12*(degree//len(scale)+octave)+scale[degree%len(scale)]
        freq = 440*2**((pitch-69+rng.normal(0,.022))/12)
        phase = np.pi*2*t*freq
        if voice == "string":
            wave = sum(np.sin(phase*r+v) for r,v in zip((.998,1.,1.0025),(.4,1.,-.4)))*.36
            wave += np.sin(phase*2.001)*.19+np.sin(phase*3.002)*.058
            env = np.sin(np.pi*t/length)**1.4
        elif voice == "pipe":
            bend = .18*np.sin(t*28)*np.minimum(1,t*2) + .64*np.exp(-t*18)
            wave = np.sin(phase+bend)+.22*np.sin(phase*2+bend*2)+.045*np.sin(phase*3)
            env = np.minimum(1,t/.146)*np.exp(-1.22*t)*(1+.07*np.sin(t*28))
        elif voice == "drum":
            wave = np.sin(t*318-13*np.exp(-t*34))
            env = np.minimum(t*180,1)*np.exp(-t*9)
        else:
            wave = np.sin(phase)+.36*np.sin(phase*2.002)*np.exp(-t*3)
            wave += .14*np.sin(phase*(2.73 if voice=="bell" else 3.008))*np.exp(-t*2)
            env = np.minimum(t*83,1)*np.exp(-t*(1.18 if voice=="bell" else 2.88))
        env *= np.clip((length-t)*5,0,1)
        dest += (wave*env*volume)[:,None]*np.sqrt([1-pan,1+pan])
    for b in range(16):
        row = b%8
        root = harmony[row]
        third, fifth = (1,3) if len(scale)==5 else (2,4)
        for part,octave,pan,amp in [(0,-1,0,.31),(third,0,-.5,.13),(fifth,0,.54,.16)]:
            note(b-.11,root+part,octave,bar*1.46,amp,pan,"string")
        for k, finger in enumerate(hand):
            if (b+k)%7==3:continue
            note(b+k/len(hand),root+finger,0,2.4,.16 if k else .25,rng.uniform(-.55,.55),"harp")
        for k, ch in enumerate(phrases[row]):
            if ch==".":continue
            d = int(ch)
            note(b+k/4,d,1,2.5,.178,.17,"bell" if name in ("drift","veil") else "pipe")
            if b>=8:note(b+k/4+.0625,d-fifth,1,2.2,.085,-.35,"pipe")
        if name=="caldera":
            for f in (0,.375,.75):note(b+f,0,-1,1.,.26 if not f else .12,0,"drum")
    dry = mix.copy()
    for j in range(21):
        dt = int(RATE*(.029+j**1.39*.026))
        mix[dt:] += dry[:-dt,::(-1 if j%2 else 1)]*.107*np.exp(-dt/RATE*1.6)
    mix *= np.minimum(1,np.arange(len(mix))[::-1]/(RATE*4.))[:,None]
    mix = np.tanh(mix*.15/np.std(mix))
    subprocess.run(["ffmpeg","-loglevel","error","-y","-f","f32le","-ar",str(RATE),"-ac","2","-i","-",
                    "-c:a","libvorbis","-q:a","4",str(OUT/(name+".ogg"))],input=mix.astype("<f4").tobytes(),check=True)
    print(name, round(len(mix)/RATE,1), "s", round(20*np.log10(np.std(mix)),1), "dB RMS")

if __name__=="__main__":
    for key, arrangement in SCORES.items():render(key,*arrangement)
