"""Low-grade footpaths up the winery ridge and into the sea cave.

Recompute only after the 4 m survey. A metre-wide profile follows the
inside bank. Timber stair flights use sloped collision strips at tread
height, so characters and their feet run smoothly across the risers.
"""
import numpy as np
import math
import json
import zlib
from scipy.spatial import cKDTree
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.ndimage import gaussian_filter1d, maximum_filter1d
from scipy.interpolate import PchipInterpolator
from east30_ibera import DEST,W,N,NX,NZ,PADS,sample,box,fade

h=np.memmap(DEST/'ibera.land',mode='r',dtype='<f4',shape=(NZ,NX))
def ground(x,z):return sample(h,x,z)

def physics(x,z):
    # HeightMapShape3D splits the quad between its top-right and lower-
    # left samples. The rendered near terrain is bilinear. On a diagonal
    # rock step the two can differ by almost a metre under the same boot.
    u=(x-W)*.25
    v=(z-N)*.25
    i=u.astype(int)
    j=v.astype(int)
    u-=i
    v-=j
    a,b,c,d=h[j,i],h[j,i+1],h[j+1,i],h[j+1,i+1]
    return a+(b-a)*u+(c-a)*v+np.maximum(.0,u+v-1.)*(a+d-b-c)

def clearance(path,across,width,y,active):
    # Evaluate the entire tread width. Propagate only the lift needed to
    # bridge a hidden crest and limit the new grade at both approaches.
    t=np.linspace(.0,1.,7)[:,None,None,None]
    rails=path[None,:,:]+across[None,:,:]*np.linspace(-width,width,11)[:,None,None]
    blend=rails[:,:-1]*(1.-t)+rails[:,1:]*t
    x,z=blend[...,0],blend[...,1]
    crest=np.maximum(ground(x,z),physics(x,z)).max(axis=1)
    f=t[:,0,:,0]
    aim=(1.-f)*y[None,:-1]+f*y[None,1:]
    lift=np.maximum(.0,(crest-aim).max(axis=0)+.091)
    lift*=active[:-1]&active[1:]
    cap=y+np.maximum(np.r_[.0,lift],np.r_[lift,.0])
    span=length(path)
    for j in range(1,len(y)):
        if active[j]:cap[j]=max(cap[j],cap[j-1]-.531*(span[j]-span[j-1]))
    for j in range(len(y)-2,-1,-1):
        if active[j]:cap[j]=max(cap[j],cap[j+1]-.531*(span[j+1]-span[j]))
    return cap
def peak_route():
    # Sparse 16-neighbour graph. Avoid extreme cross-slope and climbing
    # straight up a ridge. Costs favour long diagonal traverses.
    x,z=np.meshgrid(np.arange(-2304,-1868,4),np.arange(4440,4824,4))
    start=(-2032,4820)
    end=(-2104,4552)
    y=ground(x,z)
    dz,dx=np.gradient(y,4.)
    slope=np.hypot(dz,dx)
    rows=[]
    cols=[]
    weights=[]
    tile=np.arange(x.size).reshape(x.shape)
    # Keep the arrival bearing in the graph. A traversing path is much
    # more usable than a vertical one hidden behind dozens of 2 m turns.
    offsets=[(1,0),(2,1),(1,1),(1,2),(0,1),(-1,2),(-1,1),(-2,1)]
    offsets.extend([(-u,-v) for u,v in offsets])
    for bearing,(u,v) in enumerate(offsets):
        ax=slice(max(0,-u),min(x.shape[1],x.shape[1]-u))
        az=slice(max(0,-v),min(x.shape[0],x.shape[0]-v))
        a=tile[az,ax].ravel()
        b=a+u+v*x.shape[1]
        edge=math.hypot(u,v)*4.
        grade=np.abs(y.ravel()[b]-y.ravel()[a])/edge
        cross_grade=.5*(slope.ravel()[a]+slope.ravel()[b])
        cost=edge*(1.+.37*grade+.193*cross_grade**2+9.2*np.maximum(.0,grade-.243)**2)
        cost*=1.+223.*np.maximum(.0,grade-.435)**2
        for shift in range(-3,4):
            rows.append(a+((bearing+shift)%16)*x.size)
            cols.append(b+bearing*x.size)
            weights.append(cost+abs(shift)**2*1.89)
    m=x.size*16
    graph=csr_matrix((np.concatenate(weights),(np.concatenate(rows),np.concatenate(cols))),shape=(m,m))
    i=tile[(x==start[0])&(z==start[1])][0]
    k=tile[(x==end[0])&(z==end[1])][0]
    dist,prev=dijkstra(graph,directed=True,indices=i+13*x.size,return_predecessors=True)
    k+=x.size*np.argmin(dist[k::x.size])
    ids=[k%x.size]
    while k%x.size!=i:
        k=prev[k]
        if k<0:raise ValueError('No pass')
        ids.append(k%x.size)
    return np.column_stack([x.ravel()[ids[::-1]],z.ravel()[ids[::-1]]]).astype('f')

def cave_route():
    t=np.linspace(1.,0.,65)
    path=np.column_stack([-3648.+204.*t,6110.+37.*np.sin(t*math.pi)-103.*t])
    return np.vstack([path,[[-3652.,6108.],[-3655.,6105.],[-3656.,6099.],
                            [-3656.,6092.],[-3655.,6088.],[-3653.,6085.],
                            [-3651.,6083.],[-3649.,6081.]]])

def length(a):return np.r_[.0,np.cumsum(np.linalg.norm(np.diff(a,axis=0),axis=1))]

def sample_line(line,step=1.):
    d=length(line)
    u=np.linspace(.0,d[-1],round(d[-1]/step)+1)
    return PchipInterpolator(d,line,axis=0)(u)

def route(line,width):
    raw=sample_line(line,.5)
    path=gaussian_filter1d(raw,5.,axis=0,mode='nearest')
    path[:8]=raw[:8]+(path[:8]-raw[:8])*np.linspace(.0,1.,8)[:,None]
    path[-8:]=raw[-8:]+(path[-8:]-raw[-8:])*np.linspace(1.,.0,8)[:,None]
    path=sample_line(path,1.)
    u=length(path)
    along=np.gradient(path,axis=0)
    along/=np.linalg.norm(along,axis=1)[:,None]
    across=np.column_stack([along[:,1],-along[:,0]])
    sample_points=path[None,:,:]+across[None,:,:]*np.linspace(-width,width,5)[:,None,None]
    elevations=ground(*sample_points.transpose(2,0,1))
    h0=elevations[2]
    target=elevations.max(axis=0)
    slope=np.abs(np.gradient(h0,u))
    steep=np.maximum(target-h0,.76*slope)
    flight=np.where(maximum_filter1d(steep,7)>.266,1.,.0)
    flight=maximum_filter1d(flight,7)
    cutoff=(u>3.)&(u<(u[-1]-4.))
    flight*=cutoff
    deck=target+flight*.138
    # Run the profile in both directions first so blended stair landings
    # can never dip under an exposed slab or exceed the maximum grade.
    for j in range(1,len(deck)):deck[j]=max(deck[j],deck[j-1]-.524*(u[j]-u[j-1]))
    for j in range(len(deck)-2,-1,-1):deck[j]=max(deck[j],deck[j+1]-.524*(u[j+1]-u[j]))
    deck=gaussian_filter1d(deck,1.73)
    deck=np.maximum(deck,h0+.066)
    over=deck-h0
    use=(over>.331)&cutoff
    on=maximum_filter1d(use,5)&cutoff
    on|=flight>.5
    on=maximum_filter1d(on,3)&cutoff
    deck=np.where(on,deck,h0)
    deck=clearance(path,across,width,deck,on)
    coast=sample_line(path,2.1).round(2)
    cross_drop=elevations[0]-elevations[-1]
    print('Trail',round(u[-1],1),'m',len(deck),'rows. Wood',int(on.sum()),'m. max lift',(deck-h0).max())
    print('Slope p50/90/99/max',np.percentile(np.abs(np.diff(deck)/np.diff(u)),[50,90,99,100]))
    print('Route',coast[::20].tolist(),coast[-1].tolist())
    return np.column_stack([path[:,0],deck,path[:,1],on.astype('f'),cross_drop]).round(4).tolist()

def main():
    trails={'peak':route(peak_route(),.886),'cave':route(cave_route(),.81)}
    path=DEST/'trails.staging'
    path.write_text(json.dumps(trails,separators=(',',':')))
    path.replace(DEST/'trails.land')
    ink=np.zeros((1152,640),dtype='u1')
    for name,x0,z0,row,n in [('peak',-2176,4416,0,832),('cave',-3696,5984,832,320)]:
        line=sample_line(np.asarray(trails[name])[:,[0,2]],.114)
        z,x=np.indices((n,640),dtype='f')
        points=np.c_[x0+.25+x.ravel()*.5,z0+.25+z.ravel()*.5]
        distance=cKDTree(line).query(points,distance_upper_bound=3.173)[0]
        ink[row:row+n]=np.rint(255.*np.clip(1.-distance/3.173,.0,1.)).reshape(n,640)
    mask=DEST/'trailmarks.staging'
    mask.write_bytes(zlib.compress(ink.tobytes(),7))
    mask.replace(DEST/'trailmarks.land')

if __name__=='__main__':main()
