"""Field checks and erosion pass for the winter and summer roads.

Survey positions are metres. Values in the old coast.trail binary are
quarter-metres of absolute distance. signed.land holds the sub-lane offset
for the wheel hollows on the new roads. Its zero code means no centre line.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates
from scipy.spatial import cKDTree
OUT=Path(__file__).resolve().parents[1]/'assets'/'highroad'
MID=1024
N=2049

def fade(a,b,x):
    t=np.clip((x-a)/(b-a),0.,1.)
    return t*t*(3-2*t)

def point(h,p):
    return map_coordinates(h,[p[:,1]/4+MID,p[:,0]/4+MID],order=1,mode='nearest')

def readlines():
    for name in ['postroad','silkroad']:
        raw=np.fromfile(OUT/(name+'.trail'),'<f4').reshape(-1,3)
        breaks=np.where(np.linalg.norm(np.diff(raw[:,:2],axis=0),axis=1)>3.)[0]+1
        for part in np.split(raw,breaks):yield part

def corridors(h,sites):
    # Junction and approach slopes share the exact dwelling pad height.
    lines=[]
    tangents=[]
    for part in readlines():
        x,z=part[:,:2].T
        for j,(a,b,r) in enumerate(sites):
            if j==0:continue
            d=np.hypot(x-a,z-b)
            if d.min()>r+215:continue
            platform=h[MID+b//4,MID+a//4]
            radius=r+8. if j>=35 else min(72.,r+3.)
            mix=fade(radius+max(101.,r*1.88),radius,d)
            part[:,2]+=mix*(platform-part[:,2])
        gate=np.hypot(x-2494,(z+1309)*.61)
        part[:,2]+=(142.-part[:,2])*fade(52,13,gate)
        # Do not create a steep lip where a shore trail dips into a port.
        grade=gaussian_filter1d(part[:,2],7.,mode='nearest')
        for side in [grade,grade[::-1]]:
            for i in range(1,len(side)):
                side[i]=min(side[i],side[i-1]+.274)
        part[:,2]=grade
        direction=np.gradient(part[:,:2],axis=0)
        direction/=np.maximum(.001,np.linalg.norm(direction,axis=1)[:,None])
        tangents.append(direction)
        lines.append(part)
    return np.vstack(lines),np.vstack(tangents)

def fit(h,roads,sites):
    p,tangent=corridors(h,sites)
    kdt=cKDTree(p[:,:2])
    signed=np.zeros_like(roads)
    influence=np.zeros_like(h)
    target=np.zeros_like(h)
    # Work only where a nearby road can influence the rock cut.
    for row in range(0,N,96):
        z,x=np.mgrid[row:min(row+96,N),:N].astype('f')
        x=(x-MID)*4
        z=(z-MID)*4
        near=np.maximum(np.abs(x),np.abs(z))>=1820.
        d,k=kdt.query(np.c_[x[near],z[near]],workers=2,distance_upper_bound=149.)
        valid=np.isfinite(d)
        cc,rr=np.where(near)
        u=(row+cc[valid],rr[valid])
        xx=x[near][valid]
        zz=z[near][valid]
        d=d[valid]
        k=k[valid]
        target[u]=p[k,2]
        radius=np.minimum(147.,48.+np.abs(target[u]-h[u])*.48)
        blend=fade(radius,8.,d)
        for j,(a,b,r) in enumerate(sites):
            if not j or abs(b-((row+48-MID)*4))>450:continue
            # Preserve existing airport aprons, lift terminals and homes.
            protected=217. if j in [31,32,33,34] else r+1.
            blend*=fade(protected,protected+17,np.hypot(xx-a,zz-b))
        influence[u]=blend
        roads[u]=np.minimum(roads[u],np.clip(4*d,0,255).astype('u1'))
        cross=(xx-p[k,0])*tangent[k,1]-(zz-p[k,1])*tangent[k,0]
        cross*=np.minimum(1.,d/np.maximum(.01,np.abs(cross)))
        # Reserve a collar wider than the road to permit bilinear sampling.
        signed[u]=np.where(d<15.8,np.round(128+8*cross).clip(1,255),0).astype('u1')
    support=(influence>.002).astype('f')
    line=gaussian_filter(target*support,.96)/np.maximum(.003,gaussian_filter(support,.96))
    h+=influence*(line-h)
    signed.tofile(OUT/'signed.land')
    return p,influence

def talus(h,roads,accent,sites):
    # Downhill bound with diagonals. A changing angle of repose lets
    # rock lobes protrude without creating a ring around every switchback.
    from scipy.ndimage import gaussian_filter as blur
    z,x=np.indices(h.shape,dtype='f')
    z=(z-MID)*4
    x=(x-MID)*4
    oblique=map_coordinates(accent,[1210+z*.305+x*.081,1210+x*.231-z*.087],order=1,mode='reflect')
    detail=map_coordinates(accent,[1247-z*.45+x*.317,1430+x*.719+z*.369],order=1,mode='reflect')
    steepness=fade(1.,37.,roads*.25)
    grad=fade(71.,281.,h)
    bound=4.*(.353+.575*grad+.39*steepness)
    bound+=1.36*np.tanh(oblique*.17)+.29*np.tanh(detail*.327)
    np.clip(bound,1.248,7.21,out=bound)
    mask=fade(2012,2202,np.maximum(-z,x))
    mask=np.maximum(mask,fade(2810,3060,-x))
    mask=np.maximum(mask,fade(3024,3118,z))
    mask*=fade(0,67,h)
    for j,(a,b,r) in enumerate(sites):
        if j<23:continue
        safe=r+1.
        if j in [31,32,33,34]:safe=214.
        mask*=fade(safe,safe+21,np.hypot(x-a,z-b))
    mask*=fade(241,326,np.hypot(x-632,(z+2832)*1.84))
    mask*=fade(34,136,np.abs(z+1309))
    def cascade(a,c):
        for i in range(1,len(a)):
            prev=a[i-1]
            cost=c[i]
            np.minimum(a[i],prev+cost,out=a[i])
            diag=np.minimum(prev[2:],prev[:-2])+cost[1:-1]*1.4142
            np.minimum(a[i,1:-1],diag,out=a[i,1:-1])
    a=h.copy()
    for _ in range(2):
        for field,cost in [(a,bound),(a.T,bound.T)]:
            cascade(field,cost)
            cascade(field[::-1],cost[::-1])
    cut=fade(0,38,h-a)
    b=blur(oblique,2.64)-oblique
    a+=cut*(.249*b+.165*detail)
    a+=.78*(blur(a,.91)-a)
    h+=(a-h)*mask*fade(5.,17.,roads*.25)

def check(h):
    worst=[]
    for i,p in enumerate(readlines()):
        surface=point(h,p)
        step=np.abs(np.diff(surface))/np.maximum(.1,np.linalg.norm(np.diff(p[:,:2],axis=0),axis=1))
        j=np.argmax(step)
        worst.append(float(step[j]))
        if step[j]>.38:
            print('steep',i,np.round(step[j],3),'position',p[j].round().astype(int),'ground',round(float(surface[j]),1))
    print('Grade by journey',np.round(worst,3))
    return max(worst)

if __name__=='__main__':
    check(np.fromfile(OUT/'cordillera.land','<f4',N*N).reshape(N,N))
