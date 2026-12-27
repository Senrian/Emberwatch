"""A weathered limestone cave and offshore arch, centred on the drift line.

Sample a continuous carved volume in metres. Dual surface vertices average
the incident edge crossings; neighbouring quads share the entire boundary.
The dry trail and salvage area are explicit holes in the volume, verified
again after meshing. No external scenery model or texture is embedded.
"""
import numpy as np
import zlib, struct
from scipy.ndimage import map_coordinates,gaussian_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from east30_ibera import DEST,DOME,W,N,NX,NZ,sample,fade

TERRAIN=np.memmap(DEST/'ibera.land','<f4','r',shape=(NZ,NX))
RNG=np.random.default_rng(8124251)
NOISE=RNG.standard_normal((59,61,67)).astype('f')
ANCHOR=np.array([-3648.,0.,6080.],dtype='f')

def blend(a,b,k):
    f=np.clip(.5+.5*(b-a)/k,.0,1.)
    return b+(a-b)*f-k*f*(1.-f)

def carve(s,opening,r):
    return -blend(-s,opening,r)

def pebble(x,y,z,rx,ry,rz,power=2.4):
    u=abs(x/rx)**power
    v=abs(y/ry)**power
    w=abs(z/rz)**power
    return ((u+v+w)**(1./power)-1.)*min(rx,ry,rz)

def noise(x,y,z,w):
    return map_coordinates(NOISE,[x/w+24.,y/w+21.,z/w+13.],mode='grid-wrap',order=1)

def bluff(x,y,z):
    x,y,z=np.broadcast_arrays(x,y,z)
    # A coarse shelf and finer notches share a single inclined bedding
    # plane. The front face is more deeply undercut by breaking swell.
    big=noise(x,y,z,8.31)
    tilt=y+.047*x-.083*z+.643*big+.714*np.sin(.213*x+.193*z)
    bed=noise(x,tilt*2.14,z,3.147)
    small=noise(x,tilt*1.36,z,1.09)
    notch=.339*np.sin(1.716*tilt)+.126*np.sin(4.711*tilt+.61*bed)
    joint=np.abs(np.sin(x*.193+z*.11+1.271+.021*y))
    seam=1.-fade(.0,.27,joint)
    erosion=.976*big+.437*bed+.191*small+notch+.373*seam
    u=x+.943*np.sin(.19*z+.18*tilt)+.761*big
    t=tilt+.391*bed
    w=z+1.131*np.sin(.117*x-.167*y)+.613*big
    # Sloping stub ties into the rising bank to the east. Two buttresses
    # of different widths leave a widening slot on the west approach.
    body=pebble(u-33.,t+1.7-.067*u,w+4.,34.,21.,22.6,2.96)
    body=blend(body,pebble(u-12.,t+4.2,w+13.,24.,19.,18.,2.44),4.)
    body=blend(body,pebble(u-16.,t+2.6,w-12.1,18.,16.4,9.9,2.49),3.)
    body=blend(body,pebble(u+12.,t+3.1,w+17.,15.,13.,12.6,2.18),2.)
    body=blend(body,pebble(u-45.,t-3.,w+16.,26.,19.,14.,3.1),3.6)
    body+=erosion
    # A low tunnel, a larger domed interior and a narrow sea-facing
    # side arch. A vertical daylight well falls over the washed gear.
    dome=pebble(u-13.,t+2.34,w+2.,21.3,13.6,12.41,2.53)
    entrance=pebble(u+15.,t+4.77,w+1.,31.2,10.71,9.4,2.39)
    alcove=pebble(u-25.,t+3.19,w+8.,10.5,7.71,8.73,2.51)
    window=pebble(u+9.,t+3.94,w+17.,5.17,4.92,17.64,2.27)
    chamber=blend(blend(dome,entrance,3.),alcove,2.1)
    chamber=blend(chamber,window,1.4)
    chamber+=.71*erosion
    body=carve(body,chamber,1.)
    shaft=np.hypot((x-17.+.419*bed)*.873,z+2.+.283*big)-5.117-.061*y
    body=carve(body,np.maximum(shaft,-y-1.),1.37)
    # Keep the southwestern beach opening, all designated walking space
    # and the sun shaft clear, even at the most deeply eroded overhangs.
    axis=np.clip((x+3.)/23.,.0,1.)
    clear=pebble(x-9.,y+2.26,z+2.*axis,17.,4.,6.4,3.36)
    apron=pebble(x+7.,y+2.9,z-8.1,6.63,4.8,15.1,2.7)
    body=carve(body,blend(clear,apron,1.64),.79)
    return body

def arch(x,y,z):
    x,y,z=np.broadcast_arrays(x,y,z)
    # Detached low stack with a navigable opening. Local X runs through
    # the opening; the ends weather down independently on either side.
    big=noise(x+171.,y,z+41.,6.77)
    t=y+.047*x-.083*z+.546*big+.654*np.sin(.178*x+.139*z)
    seam=noise(x,t*2.17,z,2.81)
    grit=noise(x,t,z,1.12)
    wake=.94*big+.556*seam+.247*grit+.453*np.cos(2.83*t)
    u=x-.21*z-.107*y+1.19*np.sin(.274*t+.091*z)
    body=pebble(u,t+10.,z+12.,9.73,22.,10.7,2.77)
    body=blend(body,pebble(u-1.,t+9.,z-13.,7.26,17.59,8.41,2.47),2.43)
    body=blend(body,pebble(u,t-4.,z,7.97,5.42,15.,2.21),2.13)
    body=blend(body,pebble(u-3.,t+16.,z-24.,6.21,13.6,6.94,2.33),2.37)
    cut=pebble(u,t+7.9,z+.317*big,24.,10.83,7.7,2.54)
    return carve(body+wake,cut+.314*wake,.89)

def field(shape,bounds,step):
    axes=[np.arange(a,b,step,dtype='f') for a,b in bounds]
    origin=np.asarray([a[0] for a in axes])
    samples=np.empty(tuple(len(t) for t in axes),dtype='f')
    for j in range(0,len(axes[0]),8):
        samples[j:j+8]=shape(axes[0][j:j+8,None,None],axes[1][None,:,None],axes[2][None,None,:])
    return samples,origin

def surface(samples,origin,step,offset):
    dims=samples.shape
    inside=samples<0.
    # Collect unique active cells and the four corners of each dual face.
    shape=np.asarray(samples.shape)-1
    indexes=[]
    hits=[]
    for axis in range(3):
        sign=(inside!=np.roll(inside,-1,axis=axis))
        sign[-1,:,:]=False
        sign[:,-1,:]=False
        sign[:,:,-1]=False
        sign[0,:,:]=False
        sign[:,0,:]=False
        sign[:,:,0]=False
        cells=np.transpose(np.nonzero(sign)).astype('i4')
        offset0=np.eye(3,dtype='i4')[axis]
        across=np.roll(offset0,1)
        up=np.roll(offset0,2)
        ids=np.stack([np.ravel_multi_index((cells-q).T,shape)
                    for q in [0,across,up,across+up]],axis=1)
        indexes.append(ids)
        a=samples[tuple(cells.T)]
        b=samples[tuple((cells+offset0).T)]
        hit=cells.astype('f')
        hit[:,axis]+=a/(a-b)
        hits.append(hit)
    quads=np.concatenate(indexes)
    keys,occ=np.unique(quads.ravel(),return_inverse=True)
    occ=occ.ravel()
    points=np.repeat(np.concatenate(hits),4,axis=0)
    count=np.bincount(occ)
    coords=np.stack([np.bincount(occ,r)/count for r in points.T],axis=1).astype('f')
    normals=np.stack([map_coordinates(q,coords.T,order=1,mode='nearest')
                      for q in np.gradient(gaussian_filter(samples,.617))],axis=1)
    normals/=np.maximum(.0001,np.linalg.norm(normals,axis=1))[:,None]
    vertices=coords*step+origin
    q=occ.reshape(-1,4)
    # The shorter diagonal follows joints more accurately on cliff edges.
    aa=vertices[q[:,0]]-vertices[q[:,3]]
    bb=vertices[q[:,1]]-vertices[q[:,2]]
    swap=np.sum(aa*aa,axis=1)<np.sum(bb*bb,axis=1)
    q[swap]=q[swap][:,[1,0,3,2]]
    faces=np.vstack([q[:,[0,1,2]],q[:,[2,1,3]]]).astype('i4')
    a,b,c=(vertices[faces[:,j]] for j in range(3))
    normal=np.cross(b-a,c-a)
    reverse=np.sum(normal*normals[faces].mean(axis=1),axis=1)>.0
    faces[reverse]=faces[reverse][:,[2,1,0]]
    # Trim submerged bases only beneath the height field. Keep vertical
    # edges down to collision depth so even a shallow boat touches rock.
    def land(p):return sample(TERRAIN,p[:,0]+offset[0],p[:,2]+offset[2])
    bed=land(vertices)
    keep=np.any((vertices[:,1]+max(2.1,step*2.7)>bed)[faces],axis=1)
    keep&=np.linalg.norm(normal,axis=1)>.000002
    faces=faces[keep]
    # A weathering notch can cut right through a thin overhang at one
    # resolution. Keep only components supported by the ground below.
    edges=coo_matrix((np.ones(faces.size,dtype='u1'),
                     (faces.ravel(),np.roll(faces,-1,axis=1).ravel())),
                     shape=(len(vertices),len(vertices))).tocsr()
    count,group=connected_components(edges,directed=False)
    rooted=np.zeros(count,dtype=bool)
    rooted[group[vertices[:,1]<=bed]]=True
    faces=faces[rooted[group[faces[:,0]]]]
    assert np.unique(group[faces]).size==1
    used,faces=np.unique(faces.ravel(),return_inverse=True)
    coords=coords[used]
    normals=normals[used]
    vertices=vertices[used]
    # Broad ambient occlusion catches the lip of each erosion notch.
    sky=np.zeros(len(vertices),dtype='f')
    for distance,w in [(1.,.23),(2.7,.417),(6.3,.35)]:
        pos=coords+normals*(distance/step)
        d=map_coordinates(samples,pos.T,order=1,mode='nearest')
        sky+=np.clip(d/distance,.0,1.)*w
    height=np.maximum(.0,vertices[:,1]-bed[used])
    contact=fade(.0,1.1,height)
    sky=.47+.413*sky+.117*contact
    ao=np.column_stack([sky,contact])
    return vertices.astype('<f4'),normals.astype('<f4'),ao.astype('<f4'),faces.astype('<i4').ravel()

def verify():
    import json
    path=np.array(json.loads((DEST/'trails.land').read_text())['cave'])
    q=path[path[:,0]<-3584.]
    t=np.linspace(.0,1.,83)
    x,z=np.meshgrid(np.arange(13.,21.1,.25),np.arange(-6.,2.1,.25))
    x=np.r_[x.ravel(),t*17.,q[:,0]-DOME[0]]
    z=np.r_[z.ravel(),-2.*t,q[:,2]-DOME[1]]
    floor=sample(TERRAIN,x+DOME[0],z+DOME[1])
    d=bluff(x[:,None],floor[:,None]+np.linspace(.0,2.6,12),z[:,None])
    j,i=np.unravel_index(d.argmin(),d.shape)
    print('Minimum margin on path',d.min(),'at',x[j],z[j])
    if d.min()<.37:raise ValueError('Cave path blocked')
    light=bluff(np.asarray([17.]),np.linspace(-3.7,26.,44),np.asarray([-2.]))
    print('Light well',light.min())
    assert light.min()>2.7

def main():
    verify()
    cases=[
        (bluff,[(-34.,78.),(-16.,33.),(-42.,32.)],ANCHOR,.547),
        (arch,[(-23.,24.),(-31.,23.),(-33.,39.)],np.asarray([-3704.,0.,6073.],dtype='f'),.593)
    ]
    with (DEST/'caverns.staging').open('wb') as f:
        f.write(struct.pack('<4sII',b'CAVE',1,len(cases)))
        for fn,box,offset,gap in cases:
            f.write(struct.pack('<3f',*offset))
            for level in [1.,2.,4.]:
                step=gap*level
                values,origin=field(fn,box,step)
                vertices,normals,uv,indices=surface(values,origin,step,offset)
                assert np.isfinite(vertices).all()
                raw=vertices.tobytes()+normals.tobytes()+uv.tobytes()+indices.tobytes()
                packed=zlib.compress(raw,6)
                print(fn.__name__,len(vertices),'vertices',len(indices)//3,'triangles',len(packed)//1024,'KiB')
                f.write(struct.pack('<III',len(vertices),len(indices),len(packed)))
                f.write(packed)
    (DEST/'caverns.staging').replace(DEST/'caverns.land')

if __name__=='__main__':main()
