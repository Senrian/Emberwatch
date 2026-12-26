"""A spatially delayed thunder report. Synthesize pressure contributions from
individual sections of a channel and several diffuse valley bounces."""
from pathlib import Path
import numpy as np
import wave
from scipy.signal import butter, sosfilt, fftconvolve
D=Path('assets/atmosphere')
RATE=22050
def times(seconds):
    return np.arange(0,seconds,1/RATE,dtype=np.float32)
def filtered(x,lo,hi):
    return sosfilt(butter(3,[lo,hi],btype='bandpass',fs=RATE,output='sos'),x).astype(np.float32)
def wind(rng,t,lo,hi):
    x=filtered(rng.normal(0.,1.,size=len(t)).astype(np.float32),lo,hi)
    return x/(np.std(x)+1e-6)
def onset(t,pos,width,decay):
    return np.clip((t-pos)/width,0.,1.)*np.exp(-np.maximum(0.,t-pos-width)/decay)
def add(x,start,w):
    a=int(start*RATE)
    n=min(len(x)-a,len(w))
    if n>0:x[a:a+n]+=w[:n]
def synth(path,seed,far):
    rng=np.random.default_rng(seed)
    t=times(9.642 if far else 8.192)
    scene=np.zeros_like(t)
    # A channel broken into irregular pressure fronts. Later, weaker fronts
    # carry more low frequencies as air absorbs the top end.
    count=76 if far else 54
    a=.014
    for i in range(count):
        frac=i/count
        u=times(1.44)
        size=rng.uniform(.364,1.29)*np.exp(-frac*1.57)
        f=rng.uniform(46.,91.)
        b=np.sin(np.pi*2*(u*f+8.*np.sin(u*2.3)))*.267
        b+=wind(rng,u,38.,159.)*.324
        b+=wind(rng,u,142.,292.)*.233
        w=onset(u,.0,.009+frac*.008,rng.uniform(.078,.224))*b
        treble=rng.uniform(642.,1387.)*(.737 if far else 1.)
        w+=wind(rng,u,192.,treble)*onset(u,.0,.003,.057)*.113*np.exp(-frac*2.2)
        w+=wind(rng,u,24.,82.)*onset(u,.0,.035,.196)*.362
        add(scene,a,w*size)
        a+=rng.uniform(.002,.044)*(.771+frac*1.855)
    # Broader undulations from the successive faces of the valley.
    room=np.zeros_like(t)
    for j in range(17):
        delay=rng.uniform(.064,4.39)
        gain=rng.uniform(.048,.293)*np.exp(-.41*delay)
        f1=rng.uniform(93.,341.)
        add(room,delay,filtered(scene,28.,f1)*gain)
    v=times(4.8)
    tail=wind(rng,v,23.,611.)*onset(v,.021,.16,1.042)
    echo=fftconvolve(scene,tail,mode="full")[:len(t)]
    echo=echo*std_ratio(scene,echo)*.44
    room+=echo
    scene+=room
    scene+=wind(rng,t,29.,111.)*onset(t,.014,.219,2.182)*.221
    if not far:
        scene+=wind(rng,t,407.,1689.)*onset(t,.032,.003,.162)*.221
    scene=filtered(scene,25.,1658. if far else 2244.)
    scene=np.tanh(scene/(np.std(scene)*4.15))
    scene*=np.clip((t[-1]-t)*1.426,.0,1.)
    scene*=.836/max(np.max(abs(scene)),.001)
    data=np.int16(32767*scene)
    with wave.open(str(D/(path+".wav")),"wb") as f:
        f.setnchannels(1)
        f.setframerate(RATE)
        f.setsampwidth(2)
        f.writeframes(data.astype("<i2").tobytes())
    print(path,len(scene)/RATE, 20*np.log10(np.std(scene)), np.min(scene),np.max(scene))
def std_ratio(a,b):return np.std(a)/(np.std(b)+1e-6)
synth("cloudroll",5620,False)
synth("valleyroll",13547,True)
