"""Render original cob footfalls with a short resonant knock and a soft grit transient."""
from array import array
from math import exp, sin, pi, tanh
from pathlib import Path
from random import Random
from subprocess import run


def hoof(variant):
    samples = array('f')
    rate = 44100
    rng = Random(2237+variant)
    low = mid = 0.
    ratio = (1.,.89)[variant]
    for frame in range(int(rate*.165)):
        t = frame/rate
        noise = rng.uniform(-1.,1.)
        low += .068*(noise-low)
        mid += .326*(noise-mid)
        x = t * ratio
        knock = sum(a * sin(2*pi*f*x-.45*exp(-x*276)) * exp(-x*decay)
                    for a,f,decay in [(.58,108,36),(.49,223,71),(.66,394,124),(.33,611,131),(.17,1261,244)])
        grit = (.68*(mid-low) + .28*noise)*exp(-t*108)+low*1.32*exp(-t*27)
        # Millisecond attack and a soft heel following the hoof wall.
        heel = max(0., t-.013)
        sample = (knock + grit + (.27*sin(heel*2*pi*176)*exp(-heel*70))) * (1.-exp(-t*2200))
        samples.append(.76*tanh(sample)*min(1.,(.165-t)/.018))
    path = Path(__file__).resolve().parents[2]/'assets'/'audio'/'sfx'/f'hoof_{variant+1}.ogg'
    run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(rate),'-ac','1','-i','-','-c:a','libvorbis','-q:a','7',str(path)],input=samples.tobytes(),check=True)


if __name__=='__main__':
    for n in range(2):
        hoof(n)
