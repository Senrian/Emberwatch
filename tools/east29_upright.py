"""Bake a small playable upright instrument. No samples or MIDI files.
A short felt impulse starts two slightly mistuned, inharmonic strings.
The lower board modes and the damper rail feed the common cabinet."""
from pathlib import Path
import wave
import numpy as np
from scipy.signal import butter, sosfilt
DEST=Path(__file__).resolve().parents[1]/'assets'/'east29'/'upright'
RATE=32000
DEST.mkdir(exist_ok=True)
def note(midi):
    rng=np.random.default_rng(7770+midi)
    n=np.arange(round(RATE*3.14))
    t=n/RATE
    f=440*2**((midi-69)/12.)
    body=np.zeros_like(t)
    scale=f/275.
    for j,bend in enumerate((-.0007,.00039,.00119)):
        for h in range(1,26):
            hz=h*f*(1.+bend)*np.sqrt(1.+.000103*scale*h*h)
            if hz>13700:break
            mag=np.sin(np.pi*.114*h)*h**-1.18*np.exp(-h*.123)
            slow=np.exp(-t*(.98+.0021*f+.2*h))
            fast=np.exp(-t*(2.81+.017*f+.62*h))
            body+=np.sin(2*np.pi*hz*t+.074*rng.normal())*mag*(.62*slow+.76*fast)*(1.-j*.201)
    noise=rng.normal(size=len(t))
    body+=.036*sosfilt(butter(2,2900,fs=RATE,output='sos'),noise)*np.exp(-t*71.)
    body+=.09*sosfilt(butter(2,349,fs=RATE,output='sos'),noise)*np.exp(-t*23.)
    body*=1.-np.exp(-t*1260.)
    cabinet=body.copy()
    for delay,gain in ((.009,.131),(.017,-.08),(.039,.057),(.061,.046),(.089,-.024),(.109,.031),(.173,-.012)):
        d=round(RATE*delay)
        cabinet[d:]+=body[:-d]*gain
    cabinet*=np.clip((t[-1]-t)*4.,0.,1.)
    out=np.int16(np.clip(cabinet/max(abs(cabinet)),-1.,1.)*24800)
    with wave.open(str(DEST/(str(midi)+'.wav')),'wb') as s:
        s.setparams((1,2,RATE,len(t),'NONE',''))
        s.writeframes(out.astype('<i2').tobytes())
if __name__=='__main__':
    for midi in range(60,73):note(midi)
