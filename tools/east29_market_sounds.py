"""Local, deterministic street sounds. No recordings or external samples."""
from pathlib import Path
import numpy as np
from scipy.signal import butter,sosfilt
import wave
root=Path(__file__).resolve().parents[1]/"assets"/"east29"/"street"
root.mkdir(exist_ok=True,parents=True)
rate=32000
rng=np.random.default_rng(74558)
def export(name,y):
    f=root/(name+".wav")
    y=y-np.mean(y)
    with wave.open(str(f),"wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(rate)
        out.writeframes((y/max(abs(y)) * 30201).astype('<i2').tobytes())
def resonator():
    t=np.arange(int(rate*1.84))/rate
    out=0*t
    for j,(strike,level) in enumerate(((.005,1),(.159,.76))):
        q=np.maximum(t-strike,0.)
        for hz,gain,tail in [(1197,.87,.33),(1199.4,.69,.39),(2185,.57,.296),(2628,.42,.33),(3081,.51,.177),(4232,.49,.149),(6902,.21,.105),(10203,.09,.08)]:
            out+=level*gain*np.sin(np.pi*2*hz*q)*(1.-np.exp(-q*4000.))*np.exp(-q/tail)
        out+=rng.normal(size=t.shape)*np.exp(-q*426.)*(q>0)*level*.26
    export("bicycle",out)
def embers():
    n=rate*9
    t=np.arange(n)/rate
    hum=sosfilt(butter(2,[242,650],fs=rate,output="sos",btype="bandpass"),rng.normal(size=n))
    out=sosfilt(butter(2,[1820,11670],fs=rate,output="sos",btype="bandpass"),rng.normal(size=n))*.035+hum*.13
    for i in range(1934):
        q=np.arange(int(rate*rng.uniform(.015,.12)))/rate
        idx=(rng.integers(n)+np.arange(q.size))%n
        pop=rng.uniform(800,7600)
        rise=1.-np.exp(-q*18600.)
        snap=np.sin(np.pi*2*pop*q*(1.-np.minimum(q*6.4,.43)))*.76+rng.normal(size=q.shape)*.36
        out[idx]+=rise*snap*np.exp(-q*rng.uniform(112,1260))*rng.random()**2*.68
    export("sizzle",out*(.89+np.sin(t*np.pi*2./3.)*.09))
if __name__=="__main__":
    resonator()
    embers()
