"""Intertidal deposits below the windward cave and outside its opening.

The debris follows the base of the signed limestone volume, with a pair
of lower tide lines on the open beach. Generate after the western walk.
"""
import json
import struct
import zlib
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, map_coordinates
from east30_ibera_cavern import TERRAIN, bluff, sample, DEST, fade

X, Z, SIDE = -3696., 6016., 256
LAMP = np.array([-3657.33, 6080.])
TENDER = np.array([-3788., 6059.9])
RNG = np.random.default_rng(417240)


def ground(x, z):
    return sample(TERRAIN, x, z)


def wash(x, z, h):
    shelf = bluff(x+3648., h+.219, z-6080.)
    surf = np.sin(.87*x+.37*z)*.093 + .056*np.cos(2.13*z-.31*x)
    wet = h+7.831+surf
    retreat = np.exp(-np.square((wet-.836)*2.87))
    older = np.exp(-np.square((wet-1.61)*2.49))
    tide = .693*retreat+.514*older
    dark = .71*np.exp(-np.maximum(.0, shelf)*.49)
    dark += .219*np.exp(-np.square((shelf-1.87)*.91))
    return shelf, tide, dark


def main():
    walk = np.asarray(json.loads((DEST/'trails.land').read_text())['cave'])[:,[0,2]]
    z, x = np.indices((SIDE, SIDE), dtype='f')
    x = X + x*.5 + .25
    z = Z + z*.5 + .25
    h = ground(x,z)
    shelf, tide, damp = wash(x,z,h)
    foam = gaussian_filter(RNG.standard_normal(h.shape),1.14)
    ripples = np.sin(z*1.761+.411*np.sin(x*1.118+z*.491)+.37*x)
    ink = np.maximum(tide, damp)
    ink += (.064*ripples+.391*foam) * fade(.037, .87, ink)
    ink *= fade(-9.7, -8.3, h)*fade(2.71, -.1, h)
    ink *= fade(.0, 13., np.minimum(64.-abs(x-X-64.),64.-abs(z-Z-64.)))
    mask = np.rint(255.*np.clip(ink, .0, 1.)).astype('u1')
    x = RNG.uniform(-3676., -3610., 14470)
    z = RNG.uniform(6049., 6107., len(x))
    h = ground(x,z)
    ledge, tide, damp = wash(x,z,h)
    points = np.column_stack((x,z))
    route = cKDTree(walk).query(points)[0]
    direction = TENDER-LAMP
    t = np.clip((points-LAMP)@direction/np.dot(direction,direction), .0, 1.)
    aim = np.linalg.norm(points-LAMP-t[:,None]*direction,axis=1)
    corridor = np.hypot(np.maximum(.0,np.abs(x+3643.)-16.),np.maximum(.0,np.abs(z-6078.8)-3.61))
    free = np.minimum.reduce([route-1.83, aim-2.64, corridor-.81])
    sx = (ground(x+.51,z)-ground(x-.51,z))/1.02
    sz = (ground(x,z+.51)-ground(x,z-.51))/1.02
    safe = (h>-8.23)&(h<.21)&(ledge>-.057)&(np.hypot(sx,sz)<.643)&(free>.41)
    odds = RNG.random(len(x))
    coast = tide*RNG.uniform(.81,1.21,len(x)) > .133
    wall = (ledge<3.71)&(odds<.87*np.exp(-np.maximum(.0,ledge)*.716))
    safe &= (wall|coast|((ledge<6.31)&(odds<.024)))
    shape = RNG.random(len(x))
    kind = np.where(coast,12,11)
    kind = np.where(shape<.354,7,kind)
    kind = np.where(shape<.17,8+RNG.integers(0,2,len(x)),kind)
    kind = np.where((shape>.88)&(h< -6.)&(ledge<2.6),14,kind)
    kind = np.where((shape>.926)&(h>-6.7)&(free>1.56),13,kind)
    kind = np.where((ledge<.81)&(h>-6.84)&(shape<.66),11,kind)
    wide = RNG.uniform(.317,.967,len(x))
    wide *= np.where(kind==11,1.-.534*fade(.46,2.73,ledge),1.)
    wide *= np.where((kind==8)|(kind==9),1.374,1.)
    scale = np.minimum(wide-.0, free)
    angle = RNG.uniform(-np.pi,np.pi,len(x))
    # Wrack is deposited roughly parallel to each old swash line.
    angle = np.where((kind==12)|(kind==13),np.arctan2(sx,sz)+RNG.uniform(-.531,.461,len(x)),angle)
    keep = []
    clear = {7:.141,8:.082,9:.097,11:.441,12:.479,13:1.006,14:.232}
    chain = {}
    for i in np.nonzero(safe)[0]:
        r = clear[kind[i]]*scale[i]
        a,b = int(x[i]//2.),int(z[i]//2.)
        nearby = [q for c in range(a-1,a+2) for d in range(b-1,b+2) for q in chain.get((c,d),[])]
        if any((x[i]-u)**2+(z[i]-v)**2<(.81*r+.761*s)**2 for u,v,s in nearby):
            continue
        chain.setdefault((a,b),[]).append((x[i],z[i],r))
        keep.append(i)
    seed = RNG.random(len(x))
    tint = np.maximum(.371*damp,fade(-5.7,-8.,h))
    packed = np.column_stack([kind,x,h,z,sx,sz,angle,scale,seed,tint])[keep].astype('<f4')
    assert np.all(aim[keep]>2.96) and np.all(free[keep]>.4)
    print('Rim colonies',len(keep),'classes',np.bincount(kind[keep]),'lamp clearance',np.min(aim[keep]))
    entries = zlib.compress(packed.tobytes(),6)
    raster = zlib.compress(mask.tobytes(),6)
    tmp = DEST/'wrack.staging'
    tmp.write_bytes(struct.pack('<4sIII',b'TIDE',len(keep),len(raster),len(entries)) + raster + entries)
    tmp.replace(DEST/'wrack.land')


if __name__=='__main__':
    main()
