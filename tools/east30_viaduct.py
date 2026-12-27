"""Generate both approaches from the original three survey grids.

The output is self-contained. No DEM is rewritten. The short cut under
Snow Gallery is applied to the shared *in-memory* east survey before the
terrain, height service and physics tiles read it. Units are metres.
"""
import os
os.environ.setdefault("OPENBLAS_NUM_THREADS","1")
os.environ.setdefault("OMP_NUM_THREADS","1")
from pathlib import Path
import json
import numpy as np
from scipy.interpolate import CubicSpline
from scipy.ndimage import map_coordinates

BASE=Path(__file__).resolve().parents[1] / "assets"
NORTH=np.memmap(BASE / "highroad/cordillera.land","<f4","r",shape=(2049,2049))
EAST=np.memmap(BASE / "east29/delta.land","<f4","r",offset=14336,shape=(2049,3585))
MARCH=np.memmap(BASE / "east30_marches/alps.land","<f4","r",shape=(769,2561))
OUT=BASE / "east30_viaduct"
# Axis of each approach. First knot is on the previous road centre line,
# last knot is the *same* surveyed node as the adjoining alpine pass.
SOUTH=[[11642,-262.62],[11642,-297],[11642,-337],[11669,-416],[11721,-512],[11768,-607],[11788,-686],[11785,-776],[11798,-858],[11838,-925],[11860,-963],[11870,-1004],[11872,-1040],[11872,-1088]]
WEST=[[3328,-910.90],[3334,-979],[3338,-1102],[3405,-1280],[3488,-1512],[3510,-1672],[3488,-1810],[3520,-2022],[3640,-2192],[3860,-2302],[3992,-2320],[4160,-2320]]

def terrain(x,z,revised=EAST):
    x,z=np.broadcast_arrays(x,z)
    def grid(h,a,b):
        return map_coordinates(h,[b,a],order=1,mode="nearest").astype("float64")
    n=grid(NORTH,(x+4096)/4,(z+4096)/4)
    e=grid(revised,x/4,(z+1024)/4)*4
    a=grid(MARCH,(x-4096)/4,(z+4096)/4)
    return np.where(x<=4096,n,np.where(z<-1024,a,e))

def smooth(t):
    t=np.clip(t,0.,1.)
    return t*t*(3.-2.*t)

def ramp(s,d):
    """Intersection of tangents joined by a 2d-long parabolic curve."""
    return np.where(s<=-d,0.,np.where(s>=d,s,(s+d)**2/(4.*d)))

class Alignment:
    def __init__(self,name,points,start,end):
        self.name=name
        self.west=name=="cedar"
        knots=np.array(points,dtype=float)
        u=np.r_[0.,np.linalg.norm(np.diff(knots,axis=0),axis=1).cumsum()]
        spline=CubicSpline(u,knots,bc_type=((1,start),(1,end)))
        t=np.linspace(0.,u[-1],round(u[-1]/.25)+1)
        chain=np.r_[0.,np.linalg.norm(np.diff(spline(t),axis=0),axis=1).cumsum()]
        self.length=float(chain[-1])
        self.s=np.linspace(0.,self.length,round(self.length/2.)+1)
        param=np.interp(self.s,chain,t)
        self.q=spline(param)
        tangents=spline(param,1)
        tangents/=np.linalg.norm(tangents,axis=1,keepdims=True)
        self.side=np.c_[-tangents[:,1],tangents[:,0]]
        dots=np.einsum('ij,ij->i',np.diff(tangents,axis=0),self.side[1:])
        self.radius=float(np.min(np.diff(self.s)/np.maximum(np.abs(dots),1.e-8)))
        self.y,self.camber=self.grade(self.s)
        # Two bus bays are set at the source of the route. A level
        # sidewalk and wider shoulders are carried through each stop.
        self.width=(5.94+3.69*(1.-smooth((self.s-54.)/32.))
                    -1.42*smooth((self.s-self.length+23.)/23.))

    def grade(self,s):
        L=self.length
        if self.west:
            h0=154.165
            g=(274.044-h0-.021*72.)/(L-72.)
            y=h0+.021*s+(g-.021)*ramp(s-72.,32.)
            camber=.0843*(1.-smooth((s-7.)/29.))
        else:
            h0=186.061
            g=.0772
            end=232.043
            summit=237.34
            k=.067
            y=(h0+g*ramp(s-54.,12.)
               -g*ramp(s-54.-(summit-h0)/g,18.)
               -k*ramp(s-L+11.+(summit-end)/k,16.)
               +k*ramp(s-L+11.,8.))
            camber=np.zeros_like(s)
        return y,camber

    def cut(self):
        if self.west:return []
        # Retain the natural rock profile outside a narrow 18 m slot.
        # A stone gallery is fitted over the short pass in the assembly.
        xs,zs=np.meshgrid(np.arange(11778,11921,4),np.arange(-982,-889,4))
        # Keep sample positions on the DEM lattice.
        xs-=xs%4
        zs-=zs%4
        near=(self.s>638.)&(self.s<811.)
        ref=self.q[near]
        offset=np.c_[xs.ravel(),zs.ravel()][:,None,:]-ref
        best=np.argmin(np.sum(offset*offset,axis=2),axis=1)
        i=np.arange(len(best))
        dist=np.abs(np.sum(offset[i,best]*self.side[near][best],axis=1))
        station=self.s[near][best]
        ceiling=self.y[near][best]-3.81
        current=terrain(xs,zs).ravel()
        blend=(1.-smooth((dist-10.1)/10.3))*smooth((station-686.)/11.)*smooth((777.-station)/13.)
        diff=np.maximum(current-ceiling,0.)*blend
        return [[int(x),int(z),round(float(y-d),4)] for x,z,y,d in
                zip(xs.ravel(),zs.ravel(),current,diff) if d>.001]

    def check(self,revised):
        # Probe *under* the running surface, not only the centre. Sampling
        # the linearly interpolated deck also catches inside bend clipping.
        n=int(np.ceil(self.length*3.))
        chain=np.linspace(0.,self.length,n)
        air=np.full(n,np.inf)
        grade=0.
        for k in np.linspace(-1.,1.,43):
            d=k*self.width
            path=self.q+self.side*d[:,None]
            x=np.interp(chain,self.s,path[:,0])
            z=np.interp(chain,self.s,path[:,1])
            top=np.interp(chain,self.s,self.y+self.camber*d)
            free=top-terrain(x,z,revised)
            air=np.minimum(air,free)
            if abs(k)<.82:
                grade=max(grade,np.max(np.abs(np.diff(top))/np.hypot(np.diff(x),np.diff(z))))
        i=air.argmin()
        center=np.interp(chain,self.s,self.y)
        grades=np.diff(center)/np.diff(chain)
        print(self.name,"%.2f m  Rmin %.1f m  slope %.2f%% (outer %.2f%%)  min gap %.3f m @ %.2f  highest %.1f m"%
              (self.length,self.radius,100*np.max(abs(grades)),100*grade,air[i],chain[i],max(air)))
        assert self.radius>90. and grade<.083
        for i in np.where(air<0.01)[0][::15]:print("surface conflict at %.1f height %.3f"%(chain[i],air[i]))
        assert min(air)>.009,"approach clips relief"
        self.clearance=np.interp(self.s,chain,air)
        return len(chain)*43

    def pack(self,revised):
        xy=np.c_[self.q[:,0], self.y, self.q[:,1]]
        dimensions=np.c_[self.s,self.side,self.camber,self.width,self.clearance]
        # Individual pier footings follow the cross-slope at each bent.
        samples=[]
        for d in [-8.,-5.,0.,5.,8.]:
            base=self.q+self.side*d
            samples.append(terrain(base[:,0],base[:,1],revised))
        dimensions=np.c_[dimensions,*samples]
        return {"id":self.name,"kind":0,"points":np.round(xy,5).tolist(),
                "section":np.round(dimensions,6).tolist()}

def build():
    roads=[Alignment("fog",SOUTH,[0.,-1.],[0.,-1.]),
           Alignment("cedar",WEST,[.08,-.9968],[1.,0.])]
    revised=np.memmap(BASE / "east29/delta.land","<f4","c",offset=14336,shape=EAST.shape)
    cut=roads[0].cut()
    for x,z,h in cut:revised[(z+1024)//4,x//4]=h*.25
    checks=sum(a.check(revised) for a in roads)
    out={"version":1,"roads":[a.pack(revised) for a in roads],"cut":cut}
    print("Relief probes",checks,"in-memory cut samples",len(cut))
    OUT.mkdir(exist_ok=True)
    (OUT/"roads.trail").write_text(json.dumps(out,separators=(",",":")),encoding="utf-8")

if __name__=="__main__":build()
