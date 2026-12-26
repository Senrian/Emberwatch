"""Bake closed volcanic rock geometry for the valley.

The three cliff scans show the front of a rock. Place a closed core behind
each open face so that the same formations can be seen from both banks,
under the overhang and from aircraft. Additional masses form the opposing
shoulders. ArrayMesh uses clockwise winding in Godot.
"""
from pathlib import Path
import numpy as np
from scipy.spatial import ConvexHull

ROOT = Path(__file__).resolve().parents[1] / 'assets' / 'canyon'
rg=np.random.default_rng(846164)


def unit(v):
    return v / np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1.e-10)


def sphere(n):
    v=np.arange(n)
    h=1-2*(v+.5)/n
    angle=v*2.39996323
    u=np.sqrt(1-h*h)
    return np.c_[u*np.cos(angle),h,u*np.sin(angle)]


def stone(index,count):
    direction=sphere(count)
    faces=ConvexHull(direction).simplices.copy()
    a,b,c=direction[faces].transpose(1,0,2)
    flip=np.sum(np.cross(b-a,c-a)*a,axis=1)<0
    faces[flip]=faces[flip,::-1]
    side=sphere(17+index)
    side=unit(side+rg.normal(0,.22,side.shape))
    plane=side/rg.uniform(.72,1.24,(len(side),1))
    exponent=rg.uniform(3.1,5.7)
    size=(np.abs(direction)**exponent).sum(axis=1)**(1./exponent)
    length=1/np.maximum((direction@plane.T).max(axis=1),size)
    form=direction*length[:,None]
    # A single rock has one dominant seam direction, a slightly tilted top
    # and grain at three independent scales. Fissures never reach its centre.
    x,y,z=form.T
    course=y+rg.uniform(-.37,.37)*x+rg.uniform(-.28,.22)*z
    raised=np.zeros(len(x))
    phase=rg.random(12)*np.pi*2
    for f,size in [(3.3,.066),(7.3,.034),(17.,.021),(35.,.009),(67.,.006)]:
        raised+=size*(np.cos(f*x+phase[1])*np.cos(f*z+phase[2])*np.sin(f*course+phase[3]))
    bands=course+.028*np.sin(5.2*x+2.74*z)
    fissure=np.exp(-np.square(np.cos(bands*rg.uniform(3.,7.)+phase[5])*6.))
    radius=1+raised-.043*fissure
    p=form*radius[:,None]
    p[:,0]+=rg.uniform(-.17,.14)*y
    p[:,1]+=.059*np.sin(2.6*x+phase[6])-.018*np.sin(18.*bands+phase[7])
    p[:,2]+=rg.uniform(-.18,.12)*y
    p=(p-p.min(axis=0))/np.ptp(p,axis=0)-.5
    a,b,c=p[faces].transpose(1,0,2)
    face_normals=unit(np.cross(b-a,c-a))
    n=np.zeros_like(direction)
    for j in range(3):np.add.at(n,faces[:,j],face_normals)
    n=unit(n)
    # Preserve ridges but smooth low-angle triangulation.
    normal=n[faces]
    weight=np.clip(8.*(np.sum(normal*face_normals[:,None],axis=2)-.806),0.,1.)[...,None]
    normals=unit(weight*normal+(1.-weight)*face_normals[:,None,:])
    points=p[faces[:,::-1]].reshape((-1,3))
    normals=normals[:,::-1].reshape((-1,3))
    joined=np.round(np.c_[points,normals],5)
    unique,order=np.unique(joined,axis=0,return_inverse=True)
    return unique[:,:3],unique[:,3:],order.flatten()


def main():
    with open(ROOT/'crags.land','wb') as f:
        for i in range(7):
            v,n,index=stone(i,2150 if i<4 else 3650)
            print(i,len(v),len(index)//3)
            np.asarray([len(v),len(index)],'<i4').tofile(f)
            v.astype('<f4').tofile(f)
            n.astype('<f4').tofile(f)
            index.astype('<i4').tofile(f)


if __name__=='__main__':
    main()
