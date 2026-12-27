"""Generate the field map from the connected terrain surveys at one texel per 4 m.

Uses local game elevation, public-domain relief and the same approach
patches as the physics engine. Roads and hillshade remain in world
coordinates, while typography, hazards and navigation are live overlays.
No web tiles, external images or proprietary mapping assets.
"""
from pathlib import Path
import struct, zlib
import json
import numpy as np
from scipy.ndimage import gaussian_filter, minimum_filter, maximum_filter
from PIL import Image, ImageDraw
P=Path(__file__).resolve().parents[1]/'assets'
WEST=P/'highroad'
EAST=P/'east29'
SIZE=(2816,4608)
X0=Z0=-4096
EXT=3585
HEAD=14336

def smooth(a,b,x):
    y=np.clip((x-a)/(b-a),0.,1.)
    return y*y*(3.-2.*y)

def load():
    base=WEST/'cordillera.land'
    a=np.fromfile(base,'<f4',2049**2).reshape(2049,2049)
    road=np.fromfile(base,'u1',offset=a.nbytes).reshape(a.shape)
    with (EAST/'approach.land').open('rb') as f:
        for _ in range(2):
            x,z,n,m=struct.unpack('<4i',f.read(16))
            i=(z-Z0)//4
            j=(x-X0)//4
            a[i:i+m,j:j+n]=np.fromfile(f,'<f4',m*n).reshape(m,n)
            road[i:i+m,j:j+n]=np.fromfile(f,'u1',m*n).reshape(m,n)
    b=np.fromfile(EAST/'delta.land','<f4',EXT*2049,offset=HEAD).reshape(2049,EXT)*4.
    tracks=np.fromfile(EAST/'delta.land','u1',b.size,offset=HEAD+b.nbytes).reshape(b.shape)
    h=np.full(SIZE,-37.,dtype='f')
    ink=np.full(SIZE,255,dtype='u1')
    for target,left,right in ((h,a,b),(ink,road,tracks)):
        target[:2048,:2048]=left[:-1,:-1]
        target[768:,2048:]=right[:-1,1024:-1]
        target[2048:,1024:2048]=right[1280:-1,:1024]
    assert np.allclose(a[768:,-1],b[:1281,1024])
    assert np.allclose(a[-1,1024:],b[1280,:1025])
    hills=P/'east30_marches'
    high=np.fromfile(hills/'alps.land','<f4',769*2561).reshape(769,2561)
    paths=np.fromfile(hills/'alps.land','u1',offset=high.nbytes).reshape(high.shape)
    with (hills/'paint.land').open('rb') as f:
        f.seek(40*12*12)
        f.seek(struct.unpack('<I',f.read(4))[0],1)
        size=struct.unpack('<I',f.read(4))[0]
        flood=np.frombuffer(zlib.decompress(f.read(size)),'<f4').reshape(high.shape)
    assert np.allclose(high[:,0],a[:769,-1],atol=.04)
    assert np.allclose(high[-1],b[0,1024:],atol=.04)
    ink[:768,2048:]=paths[:-1,:-1]
    h[:768,2048:]=high[:-1,:-1]
    water=(flood>high)&(flood>-8.)
    interior=np.zeros(SIZE,dtype=bool)
    interior[:768,2048:]=water[:-1,:-1]
    coast=P/'east30_ibera'
    sand=np.fromfile(coast/'ibera.land','<f4',769*1025).reshape(769,1025)
    tracks=np.fromfile(coast/'ibera.land','u1',offset=sand.nbytes).reshape(sand.shape)
    with (coast/'paint.land').open('rb') as f:
        f.seek(16*12*12)
        f.seek(struct.unpack('<I',f.read(4))[0],1)
        size=struct.unpack('<I',f.read(4))[0]
        tide=np.frombuffer(zlib.decompress(f.read(size)),'<f4').reshape(sand.shape)
    assert np.allclose(sand[0,:],a[-1,:1025],atol=.04)
    assert np.allclose(sand[:,-1],b[1280:,0],atol=.04)
    h[2048:,:1024]=sand[:-1,:-1]
    ink[2048:,:1024]=tracks[:-1,:-1]
    interior[2048:,:1024]=((tide>sand)&(tide>-8.))[:-1,:-1]
    for x,z,level in json.loads((P/'east30_viaduct'/'roads.trail').read_text())['cut']:
        j,i=loc(x,z)
        h[i,j]=min(h[i,j],level)
    print('Chart extent %.2f sq km, dry terrain %.2f sq km'%(
          h.size*.000016,((h>=-8)&(~interior)).sum()*.000016))
    return h,ink,interior

def hill(h):
    z,x=np.gradient(h,4.)
    return ((x*.68+z*.57+.48)/np.sqrt(1+x*x+z*z)-.48)

def render(h,trail,start,end):
    u,v=max(start-64,0),min(end+64,len(h))
    h=h[u:v]
    trail=trail[u:v]
    x=np.arange(h.shape[1],dtype='f')[None,:]*4.+X0
    z=np.arange(u,v,dtype='f')[:,None]*4.+Z0
    # Warm-grey limestone ridges and glacial upland. Cool greens in the
    # working landscape and turquoise shore contours on a dark sea.
    palette=np.asarray([[12,37,49],[16,47,62],[20,66,80],[25,82,90],[51,113,117],
      [195,188,147],[122,155,128],[97,138,114],[75,113,97],[76,105,89],
      [103,119,96],[144,142,113],[173,166,139],[202,198,173],[227,218,195]],'f')
    heights=[-58,-36,-22,-14,-8.05,-8,-3,4,21,43,113,194,295,437,738]
    snow=np.asarray([[72,102,96],[103,134,132],[141,158,154],[186,198,200],[213,222,220],[232,237,230]],'f')
    water=h<-8.
    low=gaussian_filter(h,2.4)
    broad=gaussian_filter(h,10.)
    # Larger northing and altitude both favour frost. The actual gullies
    # and windward ridges vary the snow line instead of a latitude stripe.
    undulation=np.sin(.00255*x+.00126*z)*137.+np.sin(.0054*x-.0036*z)*67.
    latitude=-z+undulation+1.18*(broad-120.)+.71*(h-broad)
    cold=smooth(1125.,3370.,latitude)*smooth(-5.,85.,h)
    cold+=.61*(1.-cold)*smooth(248.,770.,h)*smooth(400.,1840.,-z)
    relief=hill(h)*.332+hill(low)*.371+hill(broad)*.209
    # Reduce predictable dark strokes on long south-facing slopes while
    # keeping local scarps and drainage readable at regional scale.
    shade=1+.563*np.tanh(relief*1.27)*np.where(water,.65,1.)+np.clip((h-low)*.005,-.109,.125)
    # Gentle bathymetry, 40 m contouring, and an accent on the high-water line.
    contour=np.abs((h+19.)%40.-20.)
    depth=np.abs((h+1.)%8.-4.)
    grad=np.clip(maximum_filter(h,3)-minimum_filter(h,3),.6,12.)
    shade*=1.-np.where(water,.079*smooth(1.2,.0,depth),.158*smooth(grad*.54,.0,contour))
    shore=(maximum_filter(h,3)>=-8)&(minimum_filter(h,3)<-8)
    roads=smooth(25,7,trail.astype('f'))
    verge=gaussian_filter(roads,1.31)
    urban=(abs(x-7008)<672)&(abs(z-1440)<576)
    rgb=np.empty(h.shape+(3,),dtype='u1')
    grass=np.random.default_rng(25121+start).normal(0.,1.59,h.shape).astype('f')
    for j in range(3):
        c=np.interp(h,heights,palette[:,j]).astype('f')
        frost=np.interp(h,[-8,22,73,135,208,377],snow[:,j])
        c+=(frost-c)*cold
        c=c*shade+grass*np.where(water,.27,1.)
        c[shore]=[158,195,174][j]
        c*=1.-.32*verge
        c+=([224,202,154][j]-c)*roads*.93
        c[urban]=[91,112,107][j]
        dry_isle=(x<0)&(z>=4096)&(~water)
        c[dry_isle]=c[dry_isle]*.77+[186.,154.,99.][j]*.23
        rgb[:,:,j]=np.clip(c,0,255).astype('u1')
    return rgb[start-u:end-u]

def loc(x,z):
    return (round((x-X0)/4),round((z-Z0)/4))

def run(output=WEST/'world.land'):
    h,ink,lakes=load()
    target=Image.new('RGB',SIZE[::-1])
    for z in range(0,SIZE[0],192):
        target.paste(Image.fromarray(render(h,ink,z,min(z+192,len(h)))),(0,z))
    water=np.asarray(target).copy()
    water[lakes]=(34,91,106)
    water[lakes&(~minimum_filter(lakes,5))]=(56,127,138)
    target=Image.fromarray(water)
    pen=ImageDraw.Draw(target)
    for j in range(-6,7):
        col=(234,218,177) if j%3==0 else (182,185,159)
        pen.line([loc(7008+112*j,864),loc(7008+112*j,2016)],col,width=4 if j%3==0 else 2)
        pen.line([loc(6336,1440+96*j),loc(7680,1440+96*j)],col,width=4 if j%3==0 else 2)
    routes=json.loads((EAST/'roads.trail').read_text())
    mountain=json.loads((P/'east30_marches'/'roads.trail').read_text())
    routes['bridges'].extend(mountain['bridges'])
    routes['roads'].extend(mountain['roads'])
    coast=json.loads((P/'east30_ibera'/'roads.trail').read_text())
    routes['bridges'].extend(coast['bridges'])
    routes['roads'].extend(coast['roads'])
    for a,b,c,d,*_ in routes['bridges']:
        pen.line([loc(a,b),loc(c,d)],(24,54,58),width=6)
        pen.line([loc(a,b),loc(c,d)],(236,217,166),width=3)
    for path in routes['roads']:
        pts=[loc(x,z) for x,y,z in path['points']]
        pen.line(pts,(235,214,170),width=[2,1,2,3][path['kind']])
    for path in json.loads((P/'east30_viaduct'/'roads.trail').read_text())['roads']:
        pts=[loc(x,z) for x,y,z in path['points']]
        pen.line(pts,(18,46,49),width=6)
        pen.line(pts,(253,218,149),width=3)
    # Store a compact palette in the project. A single upload to the
    # renderer is shared by the atlas and the small on-road navigator.
    target.quantize(colors=248,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).save(
        output,format='PNG',compress_level=5)
    print('Atlas',output.stat().st_size)
if __name__=='__main__':run()
