"""Render original boss cues. Run with Python 3, NumPy and ffmpeg on PATH."""
import subprocess
from pathlib import Path
import numpy as np
rate=44100
def note(start,pitch,weight,fall,slide=0,attack=.01):
    q=np.maximum(0,t-start)
    # Integrate an exponentially settling pitch rather than restarting phase.
    phase=pitch*q+slide*(1-np.exp(-q*6))/6
    return np.sin(phase*2*np.pi)*weight*np.exp(-q*fall)*np.minimum(1,q/attack)

def render(name,signal):
    path=Path(__file__).resolve().parents[2]/"assets"/"audio"/"sfx"/("oath_"+name+".ogg")
    wet=np.array(signal)
    for sec,vol in ((.061,.23),(.146,.15),(.233,.13),(.405,.07)):
        n=int(rate*sec)
        wet[n:]+=signal[:-n]*vol
    wet*=np.minimum(1,(t[-1]-t)*5.)
    data=(wet/np.max(np.abs(wet))*.82).astype('<f4')
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac','1','-i','pipe:0','-c:a','libvorbis','-q:a','6',str(path)],input=data.tobytes(),check=True)

t=np.arange(rate*3)/rate
bell=sum(note(0,98*k,w,f,4*k) for k,w,f in [(1,.7,1.7),(2,.85,1.54),(2.404,.55,2.19),(3.02,.34,2.68),(4.176,.283,1.97),(6.49,.181,4.19),(8.92,.11,5.34)])
render('bell',bell+note(.011,63,1.07,9.,133))
vines=sum(note(j*.082,196*k,.71,5.7,-31,.044)+note(j*.082,392*k,.226,5.,24,.05) for j,k in enumerate([1,1.5,1.2,1.8,2.4,2]))
render('thorn',vines+note(0,98,.49,2.73,17,.091))
stars=sum(note(.051*j,73*k,.55 if j<4 else .21,2.13,31*k,.11) for j,k in enumerate([1,1.5,2,3,6,8,9,12]))
render('star',stars+note(.1,55,.73,2.2,173,.1))
chord=sum(note(i*.13,146.83*k,.73,2.8,0,.025)+note(i*.13,293.66*k,.25,2.8,3) for i,k in enumerate([1,1.5,2,2.5,3,4]))
render('united',chord+note(.52,73.415,.75,1.8,0,.01))
