"""White Hart flood-gauge cave, a signed field sampled in world metres.
An indexed surface net produces the playable floor, inside and outside walls
and intact roof as one surface. A smaller buried heightfield lives beneath it.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter

ROOT=Path(__file__).resolve().parents[1]/'assets/canyon'
STEP=.255
LO=np.array([-1106.,30.,314.],np.float32)
HI=np.array([-1064.,66.,370.],np.float32)
rng=np.random.default_rng(19600723)
with (ROOT/'whitehart.land').open('rb') as source:
    origin=np.fromfile(source,'<i4',4)
    height=np.fromfile(source,'<f4').reshape(origin[3],origin[2],4)[:,:,0].copy()

# x,z,wall radius, crown height. Widen under the skylight and at the bench.
LINE=np.array([[-1088,369,3.04,3.77],[-1087.52,362.,2.89,3.81],
    [-1086.97,358.,2.32,3.33],[-1085.6,354.67,1.69,3.32],
    [-1082.,352.,1.79,3.04],[-1079.,349.,2.46,3.73],
    [-1078.23,345.,4.26,5.72],[-1079.55,342.34,3.19,4.69],
    [-1083.,340.87,2.18,3.58],[-1085.45,339.,1.78,3.02],
    [-1087.41,336.57,2.36,3.78],[-1089.,333.,5.08,5.31],
    [-1089.75,330.7,4.54,4.64]],np.float32)

def ease(v):
    u=np.clip(v,0.,1.)
    return u*u*(3.-2.*u)

def floor(x,z):
    return 37.046+(363.-z)*.061+.039*np.sin(.95*x+.144*z)+.021*np.sin(z*2.56-.19*x)+.127*np.sin(.416*z+.14*x)

def ortho(x,z):
    wall=np.full(x.shape,-100.,np.float32)
    high=np.zeros_like(wall)
    roof=np.zeros_like(wall)
    extent=np.full_like(wall,-100.)
    for a,b in zip(LINE[:-1],LINE[1:]):
        dx,dz,dr,dh=b-a
        t=np.clip(((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz),0.,1.)
        off=np.hypot(x-a[0]-t*dx,z-a[1]-t*dz)
        radius=a[2]+dr*t
        peak=a[3]+dh*t
        high=np.maximum(high,peak-.13*off**2)
        wall=np.maximum(wall,radius-off)
        extent=np.maximum(extent,radius+6.32+np.sin(.28*z+.064*x)*1.36-off)
        roof=np.maximum(roof,3.+peak-.099*off**2)
    top=map_coordinates(height,[z-origin[1],x-origin[0]],order=1)
    return top,floor(x,z),wall,high,extent,roof

def intersect(a,b,k):
    return np.minimum(a,b)-np.maximum(k-np.abs(a-b),0.)**2*(.25/k)

def survey():
    x,y,z=[np.arange(a,b,STEP,dtype=np.float32) for a,b in zip(LO,HI)]
    X,Z=np.meshgrid(x,z,indexing='ij')
    original,ground,width,ceiling,limit,crown=ortho(X,Z)
    out=np.empty((len(x),len(y),len(z)),np.float32)
    broad=np.sin(X*.69+Z*.51)*.86+.72*np.sin(Z*.99-X*.23)+.41*np.sin(X*1.84)
    nose=362.16+2.28*np.cos((X+1083.)*.51)+.28*np.sin(X*2.73)-.92*np.exp(-.3*(X+1088.)**2)
    top=np.maximum(original+2.56+broad,ground+crown+1.21+.54*broad)
    base=np.minimum(original,ground)-2.54
    # Narrow slot through the first room, large enough for one shaft of light.
    aperture=1.-np.hypot((X+1077.12)*.75,(Z-345.31)*.63)
    vein=np.sin((X*.547+Z*.171))*.58+np.sin(Z*1.47-X*.44)*.12
    for j,h in enumerate(y):
        t=h-ground
        wave=h+.24*X+.083*Z
        strata=np.sin(wave*3.71+.261*np.sin(wave*1.77))*.138+np.sin(wave*8.04)*.058
        fold=(np.sin(X*.896+h*.49+Z*.251)*np.cos(Z*1.1-h*.673)
               +np.sin(Z*.53-X*.982+1.05*h))*.212
        grit=np.sin(X*4.55-Z*3.12+h*.82)*np.sin(h*6.1+Z*1.57)*.069
        shell=intersect(limit+broad*.68+fold*2.+strata*2.27-.16*np.maximum(t-1.,0.),nose-Z+fold+strata-.11*t,.81)
        shell=intersect(shell,top-h+fold*.74+strata*.23,2.36)
        shell=np.minimum(shell,h-base)
        # Never expose the bottom of the outer shell above the soil.
        shell=intersect(shell,limit+.31*broad+.52*(ground-h)+4.03,1.14)
        shell=intersect(shell,367.-Z,2.25)
        wall=width+strata+fold+grit+.18*vein-.09*(t-1.22)**2
        portal=intersect(wall,ceiling-t+fold*.77+strata+grit,.88)
        portal=np.maximum(portal,np.minimum(aperture+.116*fold+.028*strata,t-2.))
        deck=t-.021*np.sin(6.*X-.7*Z+h)*np.cos(Z*3.17)-.043*fold
        void=intersect(portal,deck,.42)
        out[:,j,:]=intersect(shell,-void,.26)
    return out

def extract(field):
    # Each cell crossing an isosurface receives one vertex. Each intersected
    # lattice edge binds its four incident cells into a consistently wound quad.
    indices=[]
    mesh=np.zeros(field.shape,dtype=np.uint8)
    edges=[]
    for axis in range(3):
        face1=[slice(None)]*3
        face1[axis]=slice(None,-1)
        face2=face1.copy()
        face2[axis]=slice(1,None)
        u=field[tuple(face1)]
        v=field[tuple(face2)]
        pts=np.stack(np.where((u>=0.)!=(v>=0.)),axis=1).astype('i4')
        sampled=tuple(pts.T)
        amt=u[sampled]/(u[sampled]-v[sampled])
        points=pts.astype('f4')
        points[:,axis]+=amt
        turn=np.eye(3,dtype='i4')
        i=turn[(axis+1)%3]
        j=turn[(axis+2)%3]
        cells=pts[:,None,:]-np.array([[0,0,0],i,i+j,j])[None,:,:]
        assert cells.min()>=0 and (cells+1<field.shape).all(),(axis,pts.min(0),pts.max(0),field.shape)
        cells=np.ravel_multi_index(tuple(cells.transpose(2,0,1)),field.shape)
        mesh.ravel()[cells]=1
        edges.append((cells,points,u[sampled]>0))
    flat=mesh.ravel().cumsum(dtype=np.int32)-1
    count=int(flat[-1])+1
    vertex=np.zeros((count,3),np.float32)
    weight=np.zeros(count,np.float32)
    for cells,points,positive in edges:
        corners=flat[cells]
        for side in range(4):
            np.add.at(vertex,corners[:,side],points)
            np.add.at(weight,corners[:,side],1.)
        # Godot front faces are clockwise.
        corners[positive]=corners[positive][:,::-1]
        indices.append(corners[:,[0,1,2,0,2,3]].reshape(-1,3))
    vertex/=weight[:,None]
    tri=np.concatenate(indices,axis=0)
    x,y,z=vertex.T
    X,Y,Z=(vertex*STEP+LO).T
    ny=[]
    for axis in range(3):
        grad=np.gradient(field,axis=axis)
        ny.append(-map_coordinates(grad,vertex.T,order=1))
    normal=np.stack(ny,1)
    normal/=np.maximum(.0001,np.linalg.norm(normal,axis=1,keepdims=True))
    wet=np.clip((Y-floor(X,Z))/.42,0,1)
    sky=map_coordinates(height,[Z-origin[1],X-origin[0]],order=1)
    exposed=ease((Y-sky+.61)*.93)
    light=np.maximum(ease((Z-350.)*.102),exposed)
    light=np.maximum(light,.91*np.exp(-.149*((X+1077.14)**2+(Z-345.33)**2)))
    # Visibility samples along the upper hemisphere keep narrow seams dark.
    occlusion=np.zeros_like(light)
    for i in range(25):
        a=2.39996323*i
        up=(i+.5)/25
        side=np.sqrt(1-up*up)
        direction=np.array([side*np.cos(a),up,side*np.sin(a)],'f4')
        hit=np.zeros_like(light)
        for distance,power in [(.381,1.),(1.08,.84),(2.71,.66),(6.,.51)]:
            ray=(vertex+normal*.53+direction*(distance/STEP)).T
            ao=map_coordinates(field,ray,cval=-15.,order=1)
            hit=np.maximum(hit,power*(ao>=0.))
        occlusion+=hit*(.04)
    colours=np.uint8(np.clip(np.stack([light,occlusion,wet,exposed],1),0.,1.)*255.)
    triangle=vertex[tri]
    across=np.linalg.norm(np.cross(triangle[:,1]-triangle[:,0],triangle[:,2]-triangle[:,0]),axis=1)
    tri=tri[across>.00001]
    return (vertex*STEP+LO).astype('<f4'),normal.astype('<f4'),colours,tri.astype('<i4')

def save():
    density=survey()
    print('Sampled',density.shape,density.max())
    points,normals,bake,index=extract(density)
    X,Z=np.meshgrid(np.arange(-1106,-1064),np.arange(315,370))
    original,ground,width,ceiling,limit,crown=ortho(X,Z)
    # Retain the original land grid where the outer face meets the soil.
    # Inside, let the new collision mesh take over below the tunnel.
    lower=np.minimum(original,ground-1.38)
    keep=(limit>3.92)&(Z<358)&(width> -1.68)
    lower=np.where(keep,lower,original)
    lower=np.where((Z>=358)&(Z<=364)&(width>-.85),np.minimum(original,ground-.017),lower)
    target=ROOT/'hollow.land'
    with target.open('wb') as stream:
        np.array([-1106,315,42,55,len(points),index.size],'<i4').tofile(stream)
        lower.astype('<f4').tofile(stream)
        for data in [points,normals,bake,index]:data.tofile(stream)
    print('Geometry',len(points),len(index),'file',target.stat().st_size)

if __name__=='__main__':
    save()
