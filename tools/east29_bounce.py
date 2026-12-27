"""Dry indoor and outdoor transients for the east basketball courts."""
from pathlib import Path
import wave
import numpy as np
from scipy.signal import butter, sosfilt
ROOT=Path(__file__).resolve().parents[1]/'assets'/'east29'
RATE=32000
t=np.arange(round(RATE*.73))/RATE
r=np.random.default_rng(3729)
def rough(low,high):
    n=r.normal(size=len(t))
    return sosfilt(butter(2,[low,high],fs=RATE,btype='bandpass',output='sos'),n)
def modes(freq,decay,gain):
    y=np.zeros_like(t)
    for n,part in enumerate(freq):
        y+=np.sin(2*np.pi*part[0]*t+part[1]*(1-np.exp(-t*185.)))*np.exp(-t*(decay+n*2.4))*gain[n]
    return y
def save(name,data):
    y=data*(1-np.exp(-t*2700.))*np.clip((t[-1]-t)*28.,0.,1.)
    y[917:]+=y[:-917]*.092
    out=np.int16(y/max(abs(y))*28100)
    with wave.open(str(ROOT/(name+'.wav')),'wb') as f:
        f.setparams((1,2,RATE,len(t),'NONE',''))
        f.writeframes(out.astype('<i2').tobytes())
ball=modes([(156.,1.4),(88.,1.3),(181.,1.2),(445.,2.1),(287.,1.2)],28.,[.94,.481,.23,.083,.08])
ball+=.42*rough(140,912)*np.exp(-t*47.)+.63*rough(1434,4300)*np.exp(-t*225.)
save('bounce',ball)
save('backboard',ball*.35+modes([(102.,2.1),(218.,.7),(379.,.2),(712.,.13),(934.,.41)],18.,[.66,.4,.32,.15,.12])+rough(72,2100)*np.exp(-t*37.))
save('ring',ball*.61+modes([(502.,.04),(805.,.0),(1146.,.17),(1231.,.1),(2355.,.0)],12.,[.4,.34,.2,.14,.11])+rough(340,7451)*np.exp(-t*121.))
hiss=(rough(2160,6970)+rough(863,2246)*1.7)*np.exp(-((t-.081)/.068)**2)
for d in r.uniform(.015,.188,19):
    hiss+=rough(260,5707)*1.45*np.exp(-((t-d)/.0032)**2)
save('swish',hiss)
