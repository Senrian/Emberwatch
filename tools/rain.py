"""Rebuild the original stereo rain loop, no recorded samples required."""
from pathlib import Path
import subprocess
import numpy as np
from scipy import signal
from scipy.io.wavfile import write
from tempfile import TemporaryDirectory

rate = 44100
length = 18 * rate
rng = np.random.default_rng(5841)

def noise(lo, hi):
    x = signal.sosfilt(signal.butter(3,[lo,hi],btype="band",fs=rate,output="sos"),rng.standard_normal(length))
    return x / np.std(x)

t = np.arange(length)/rate
gusts = .78+.09*np.cos(4*np.pi*t/18)+.065*np.sin(14*np.pi*t/18)
floor = .034*noise(145,930) + .012*noise(70,263)
bed = np.stack([(floor+.031*noise(560,3700)+.011*noise(3300,9200))*gusts for side in range(2)],axis=1)
for _ in range(6400):
    pos = rng.integers(length)
    pan = rng.uniform(.06,1.51)
    width = rng.uniform(.0018,.009)
    pitch = rng.uniform(890,4640)
    q = t[:int(6*width*rate)]
    strength = .34*rng.random()**2
    clicks = np.exp(-q/width)*np.minimum(q*2400,1)
    hit = clicks*(.47*rng.normal(size=len(q))+.65*np.sin(2*np.pi*pitch*q*(.74+q*19.)))
    bed[(pos+np.arange(len(q)))%length]+=np.outer(hit*strength,[np.sin(pan),np.cos(pan)])
bed *= .81/np.max(np.abs(bed))
output = Path(__file__).resolve().parents[1]/"assets/north/rain.ogg"
with TemporaryDirectory() as path:
    wav = Path(path)/"weather.wav"
    write(wav,rate,(bed*32767).astype(np.int16))
    subprocess.run(["ffmpeg","-loglevel","error","-y","-i",str(wav),"-codec:a","libvorbis","-q:a","5",str(output)],check=True)
