"""Sample clusters from the finished relief. Leave all verges and the
seventeen forecourts clear, including local shortcuts and the bridge."""
from bake_sunroad import OUT,H,W,Z,X,STATIONS,routes
import numpy as np
from scipy.ndimage import map_coordinates
def main():
    g=np.random.default_rng(5325)
    a=np.memmap(OUT/'sun.land',mode='r',shape=(H,W),dtype='f')
    b=np.memmap(OUT/'sun.land',mode='r',shape=(H,W),dtype='u1',offset=a.size*4)
    def height(x,z):
        return map_coordinates(a,[(z-Z)*.25,(x-X)*.25],order=1,mode='nearest')
    u,v=g.uniform(X,20480,12600),g.uniform(Z,7168,12600)
    x=u.repeat(7)+g.normal(0,16,len(u)*7)
    z=v.repeat(7)+g.normal(0,17,len(v)*7)
    for line in routes():
        c=line[::2]
        if len(c)<2:continue
        n=np.gradient(c[:,:2],axis=0)
        n/=np.linalg.norm(n,axis=1)[:,None]
        for sign in [-1,1]:
            for t in range(3):
                d=g.uniform(12,41,len(n))*sign
                x=np.r_[x,c[:,0]+n[:,1]*d+g.uniform(-8,8,len(n))]
                z=np.r_[z,c[:,1]-n[:,0]*d+g.uniform(-8,8,len(n))]
    y=height(x,z)
    slope=np.hypot(height(x+2,z)-y,height(x,z+2)-y)
    d=map_coordinates(b,[(z-Z)*.25,(x-X)*.25],order=1,mode='nearest')
    dry=(z<-1600)&(x>15560)
    rock=(g.random(len(x))<np.where(dry,.34,.052))|(slope>1.18)
    ok=(d>43)&(y>-5)&(slope<1.75)&(~dry|rock|(g.random(len(x))<.08))
    for _,px,pz,*_ in STATIONS:ok&=((x-px)**2+(z-pz)**2>95**2)
    ok&=(abs(z-3200)>13)|(x>15158)
    id=np.where(rock,4,np.where(g.random(len(x))<.39,2,np.where(y>192,0,1)))
    scale=np.where(rock,g.uniform(.66,3.3,len(x)),g.uniform(.58,1.43,len(x)))
    nodes=np.stack([x,y,z,scale,id],axis=1)[ok].astype('f')
    nodes.tofile(OUT/'flora.land')
    print(len(nodes),'plants and rocks')
    for j,line in enumerate(list(routes())[:-1]):
        x,z,_=line.T
        a1=np.diff(height(x,z))
        s=np.hypot(np.diff(x),np.diff(z))
        print('path',j,'steepest',round(float(np.max(abs(a1/s))),3),'min',height(x,z).min())
if __name__=='__main__':main()
