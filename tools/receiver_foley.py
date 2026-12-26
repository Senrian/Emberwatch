"""Periodic carrier noise and hydro-generator harmonics for the flood station."""
from pathlib import Path
import numpy as np
import subprocess

BASE=Path(__file__).resolve().parents[1]/'assets/canyon'
sr=32000
n=sr*12
t=np.arange(n)/sr
tau=2*np.pi
rng=np.random.default_rng(94982)

def sin(hz):return np.sin(t*tau*hz)

def export(tag,x):
    x=x*.62/np.max(np.abs(x))
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','f32le','-ar',str(sr),'-ac','1','-i','pipe:', '-codec:a','libvorbis','-q:a','4',str(BASE/(tag+'.ogg'))],input=x.astype('<f4').tobytes(),check=True)

def band(lower,upper):
    f=np.fft.rfftfreq(n,1./sr)
    gain=1./(1.+(f/upper)**6)*np.minimum(1.,f/lower)**2
    return np.fft.irfft(np.fft.rfft(rng.normal(size=n))*gain,n=n)

def main():
    tone=band(271,3224)*(.24+.047*sin(4.)+.033*sin(9.75))+.044*band(960,5770)
    tone+=.029*np.sin(t*tau*1750.+sin(.5)*840.)*(.5+.5*sin(.25))+.006*sin(3180.)
    export("carrier",tone)
    pressure=np.sin(tau*t*16.5+.08*sin(.25))
    turbine=(.092*sin(100)+.071*sin(150)+.026*sin(250)+.089*sin(50))*(1.+.21*pressure+.042*sin(3.5))
    turbine+=band(97,1811)*(.257+.1*pressure+.02*sin(.75))+.128*band(39,307)
    turbine+=np.sin(315*t*tau+pressure*4.21)*.029+.022*np.sin(695*t*tau+pressure*1.41)
    export("dynamo",turbine)

if __name__=='__main__':main()
