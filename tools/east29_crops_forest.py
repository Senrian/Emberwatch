"""Bake the delta's natural woodland and shore from the live 4 m survey.

Run after east29_land.py. Each 256 m tile contains a zlib-compressed GPU
instance buffer grouped into sixteen 64 m cells. Near trees and collisions
read the exact visible placements, including scale, yaw and root depth.
"""
from pathlib import Path
from collections import Counter, defaultdict
import json
import struct
import zlib
import argparse
import numpy as np
import east29_crops_relief as geology
from scipy.ndimage import gaussian_filter, map_coordinates

ROOT = Path(__file__).resolve().parents[1]
LAND = ROOT / 'assets' / 'east29'
DEST = ROOT / 'assets' / 'east29_fields'
NZ = 2049
file_bytes = (LAND/'delta.land').stat().st_size
NX = (file_bytes+4)//(NZ*9+4)
EAST = (NX-1)*4
TILES = EAST//256
assert EAST % 256 == 0 and file_bytes == NZ*NX*9 + EAST
SEA = -8.
terrain = np.memmap(LAND/'delta.land', dtype='<f4', offset=EAST, shape=(NZ,NX), mode='r')
trail = np.memmap(LAND/'delta.land', dtype='u1', offset=EAST+NZ*NX*4, shape=(NZ,NX), mode='r')
roads = json.loads((LAND/'roads.trail').read_text())
pads = roads['pads']
bridges = roads['bridges']
permits = json.loads((DEST/'easements.land').read_text())
keepouts = [(x-r,a-r,x+r,b+r) for x,a,b,r in permits['boardwalks']]
keepouts += [(x-r,z-r,x+r,z+r) for x,z,r in permits['windfarm']]
for site in permits['lookouts']:
    keepouts.extend((x-rx,z-rz,x+rx,z+rz) for x,z,rx,rz in site['fields'])
    for x1,z1,x2,z2,r1,r2 in site['paths']:
        n=int(np.ceil(np.hypot(x2-x1,z2-z1)/6.))
        for j in range(n+1):
            t=j/n
            r=r1+(r2-r1)*t
            x=x1+(x2-x1)*t
            z=z1+(z2-z1)*t
            keepouts.append((x-r,z-r,x+r,z+r))
rng = np.random.default_rng(8217585)
# A continuous field shared by adjacent tiles. Distinct periods prevent a
# species change from matching a clearing or a geological transition.
grids = {}
def noise(x,z,period):
    if period not in grids:
        dims = (int(8192/period)+4,int(EAST/period)+4)
        grids[period] = rng.standard_normal(dims,dtype='f')
    return map_coordinates(grids[period], [(z+1024.)/period+1., x/period+1.], order=1)

def ramp(lo,hi,v):
    a=np.clip((v-lo)/(hi-lo),0.,1.)
    return a*a*(3.-2.*a)

def ground(x,z):
    return map_coordinates(terrain,[(z+1024)*.25,x*.25],order=1,mode='nearest')*4.

def road_distance(x,z):
    return map_coordinates(trail,[(z+1024)*.25,x*.25],order=0,mode='nearest')*.25

def valid(x,z,extra=0.):
    ok=((x>4098.)|(z>4098.)) & (x>2.) & (z>-1022.) & (x<EAST-2.) & (z<7166.)
    for a,b,w,d,_y in pads:
        ok &= (abs(x-a)>w+5.7+extra) | (abs(z-b)>d+5.7+extra)
    for a,b,c,d,*rest in bridges:
        rim=rest[3]*.5+6.+extra
        ok &= (x<min(a,c)-rim)|(x>max(a,c)+rim)|(z<min(b,d)-rim)|(z>max(b,d)+rim)
    rim=2.7+extra
    min_z=np.min(z)
    max_z=np.max(z)
    for x0,z0,x1,z1 in keepouts:
        if min_z>z1+rim or max_z<z0-rim:continue
        ok &= (x<x0-rim)|(x>x1+rim)|(z<z0-rim)|(z>z1+rim)
    return ok

def road_groves(retain):
    rows=defaultdict(list)
    for road in roads['roads']:
        name=road['id']
        if name=='chord': continue
        line=np.array(road['points'])
        if np.max(line[:,0])<retain-32:continue
        family=road['kind']
        chain=np.r_[0,np.cumsum(np.linalg.norm(np.diff(line[:,[0,2]],axis=0),axis=1))]
        half=[5.,3.2,5.2,7.][family]
        for side in [-1.,1.]:
            # Gaps for bay views, village approaches and patches of exposed
            # red earth. The ocean side has open views on every island road.
            gap=[8.8,8.1,10.4,9.24][family]
            d=np.arange(15.+rng.random()*7.,chain[-1]-14.,gap)
            d+=rng.uniform(-.84,.84,len(d))
            x,z=[np.interp(d,chain,line[:,i]) for i in (0,2)]
            dx,dz=[np.interp(d+1.,chain,line[:,i])-np.interp(d-1.,chain,line[:,i]) for i in (0,2)]
            shoulder=(half+[5.4,5.77,6.59,6.34][family]+rng.uniform(-.74,1.03,len(d)))*side
            x-=dz*shoulder*.5
            z+=dx*shoulder*.5
            h=ground(x,z)
            dist=road_distance(x,z)
            score=noise(x,z,53)+.31*noise(x,z,19)
            species=np.ones(len(d),dtype='u1')
            if name=='serow':
                # Pine pass, open mountain shoulder, then a valley of
                # bamboo and tall dawn redwoods below the hot spring.
                canopy=noise(x,z,111)
                species=np.where(h>73.,np.where(canopy<.1,0,3),np.where(score>.19,6,4))
                score-=.24
            elif name=='kiln':
                species=np.where(score>.29,1,np.where(noise(x,z,184)>.01,4,6))
            elif name in ['tea','lake']:
                species=np.where(score>.71,6,np.where(noise(x,z,104)>.23,4,1))
            elif name in ['bay','south','reef','palm','light','cove','oyster']:
                species=np.where(score>1.09,7,np.where(rng.random(len(d))>.46,8,9))
                if side>0: score-=.51
            elif name in ['seeds','ferry','grain','combine','east','harbour','river','silk']:
                species=np.where(noise(x,z,149)>.37,1,4)
            elif name in ['wind','embank','station','north']:
                species=np.where(noise(x,z,149)>.13,1,5)
            else:
                species=np.where(noise(x,z,157)>.73,2,1)
            size=rng.uniform(.793,1.081,len(d))
            size=np.where(species==1,size*.728,size)
            size=np.where(species==7,size*.68,size)
            keep=valid(x,z,2.) & (x>=retain) & (score>-.591) & (dist>half+2.41) & (h>-4.37)
            for a,b,y,i,s in zip(x[keep],z[keep],h[keep],species[keep],size[keep]):
                rows[(int(a//256),int(b//256))].append((a,b,y,i,s))
    return rows

def candidate_strip(tz,exposed,first):
    left=max(16 if tz<16 else 0,first)
    x,z=np.meshgrid(np.arange(left*40,TILES*40),np.arange(tz*40,(tz+1)*40))
    jitter=rng.uniform(.096,.904,(2,x.size))
    x=(x.ravel()+jitter[0])*6.4
    z=(z.ravel()+jitter[1])*6.4
    h=ground(x,z)
    dist=road_distance(x,z)
    # Port approaches and wild beaches have very different land cover.
    slots=valid(x,z) & (dist>15.4) & (h>SEA-1.94)
    x,z,h,dist=x[slots],z[slots],h[slots],dist[slots]
    if not len(x):return np.empty((0,5))
    dx=(ground(x+1.49,z)-ground(x-1.49,z))/2.98
    dz=(ground(x,z+1.49)-ground(x,z-1.49))/2.98
    slope=np.hypot(dx,dz)
    mass=noise(x,z,174)
    scatter=noise(x,z,31)
    wet=noise(x,z,97)
    zone=noise(x,z,312)
    family=noise(x,z,55)
    seed=rng.random(len(x))
    tone=rng.random(len(x))
    tropical=z>3344.+ramp(9730.,11090.,x)*(696.+175.*zone)
    wetland=(z<2111.) & (x<8300.) & (x>4980.)
    low=ramp(18.,.0,h)
    hill=ramp(13.,64.,h)
    deep=ramp(112.,236.,h)
    estuary=wetland*low
    beach=ramp(1.,-5.4,h)
    cut=.347+.299*hill+.202*tropical-.157*estuary
    cut+=np.clip(.383*mass+.287*scatter+.144*zone,-.438,.476)
    cut*=1.-.713*ramp(.337,1.39,slope)
    cut*=1.-.63*ramp(301.,409.,h)
    cut*=1.-.71*beach
    cut+=.041*(dist<34.)
    wood=(seed<cut)&(slope<1.316)&(h>-6.44)
    # Local ecotones vary over 50-300 metres. Close neighbours may belong
    # to a different generation or a companion species.
    score=.52*zone+.43*family+.36*wet+(tone-.5)*1.54
    winter=deep+.17*mass
    species=np.where(score>1.03,2,1)
    species=np.where((score<-.54+1.09*winter)&(h>24.),0,species)
    species=np.where((score<-.91+.76*winter)&(h>53.),3,species)
    species=np.where((wet>.371)&(family<-.11)&(h>5.)&(h<185.),6,species)
    species=np.where((wet<-.53)&(h<63.)&(score>-.5),4,species)
    species=np.where((h<1.71)&wetland,np.where(score<.4,5,4),species)
    # Follow sheltered bamboo ravines and sunlit camphor groves to the
    # kiln road. The new bay has fringing willows at its freshwater end.
    curtain=(x>11800.)&(z>390.)&(z<3092.)&(h<141.)&(family>.22)&(wet<.0)&(slope<.43)
    species=np.where(curtain,np.where(tone>.31,6,1),species)
    pool=(x>10240.)&(x<11584.)&(z>1680.)&(z<3320.)&(h<5.)
    species=np.where(pool,np.where(tone>.41,5,4),species)
    species=np.where(tropical,np.where(score<-.13,1,np.where(score>.81,10,7)),species)
    palms=(h<4.79+11.*family) | ((score<-.21)&(h<41.))
    species=np.where(tropical & palms,np.where(rng.random(len(x))>.48,8,9),species)
    species=np.where(tropical & (h>33.) & ((wet<-.16)|(slope>.35)),1,species)
    # Closed mixed broadleaf and wind-pruned trees occupy the steep
    # shoulders. Exposed spines carry little of the tall straight timber.
    stunted=(slope>.79)|(deep>.79)&(seed<.3)
    species=np.where(stunted,1,species)
    size=.513+.689*rng.random(len(x))+.137*np.clip(scatter,-.96,1.)
    size*=1.+.106*hill-.306*ramp(241.,397.,h)
    size*=np.where(species==1,.981,np.where(species==7,.823,1.))
    size*=np.where(species==6,1.17,1.)
    size*=np.where((species==8)|(species==9),1.14,1.)
    # Rock shelves, outcrops, boulders and mossy fallen timber are
    # deliberately independent of the upper canopy's species.
    rock=(~wood) & (rng.random(len(x))<.019+.14*ramp(.19,.68,slope)+.341*beach+.079*ramp(146.,305.,h))
    geology=noise(x,z,81)
    type_rock=np.where(geology>.14,12,11)
    type_rock=np.where((slope<.417)&(h>3.)&(tone>.79),13,type_rock)
    type_rock=np.where(h<.0,np.where(tone<.5,14,15),type_rock)
    species=np.where(rock,type_rock,species)
    size=np.where(rock,.49+1.41*rng.random(len(x))**1.74,size)
    size=np.where((species==13),np.minimum(1.23,size),size)
    cliff=exposed[np.rint((z+1024)*.25).astype(int),np.rint(x*.25).astype(int)]
    keep=(wood|rock)&(cliff==0)
    return np.column_stack([x[keep],z[keep],h[keep],species[keep],size[keep]])

def preserve(path,retain,records,backdrop,census,heights):
    # Keep the old map's granted viewpoints, tree collisions and the
    # visible order within a stand byte-for-byte when extending the map.
    with path.open('rb') as f:
        magic,version,n=struct.unpack('<4sII',f.read(12))
        assert magic==b'WOOD' and version in (2,3)
        cols=struct.unpack('<I',f.read(4))[0] if version>=3 else 2561
        assert (cols-1)*4 >= retain
        length=struct.unpack('<I',f.read(4))[0]
        shade=np.frombuffer(zlib.decompress(f.read(length)),dtype='u1').reshape(NZ,cols,2)
        fmt=struct.Struct('<hhff16HI')
        for _ in range(n):
            raw=f.read(fmt.size)
            tx,tz,low,high,*offsets,length=fmt.unpack(raw)
            packed=f.read(length)
            if tx*256>=retain:continue
            records.append((raw,packed))
            slots=np.frombuffer(zlib.decompress(packed),dtype='<f4').reshape(offsets[-1],16)
            x=tx*256.+128.+slots[:,3]
            z=tz*256.+128.+slots[:,11]
            k=slots[:,12].astype(int)
            if tx*256>=retain-256:
                assert np.all(road_distance(x,z)>5.) and np.all(valid(x,z,-.01))
                assert np.max(abs(slots[:,7]-ground(x,z)))<.06
            census.update(k)
            heights.extend((low,high))
            a=np.rint(x*.25).astype(int)
            b=np.rint((z+1024.)*.25).astype(int)
            np.add.at(backdrop,(b,a),np.where(k<11,1.,.31)*slots[:,0]**2)
    return shade[:,:retain//4-10,0].copy()

def bake(retain):
    assert 0<=retain<EAST and retain%256==0
    first=retain//256
    path=DEST/'woodland.land'
    backdrop=np.zeros((NZ,NX),'f')
    records=[]
    census=Counter()
    heights=[]
    if retain: old_shade=preserve(path,retain,records,backdrop,census,heights)
    exposed=geology.survey(terrain,ground,valid,road_distance,DEST,retain)
    roadside=road_groves(retain)
    for tz in range(-4,28):
        local=candidate_strip(tz,exposed,first)
        for tx in range(max(16 if tz<16 else 0,first),TILES):
            rows=local[(local[:,0]//256)==tx]
            edge=roadside.get((tx,tz))
            if edge:rows=np.concatenate([rows,np.array(edge)],axis=0)
            if not len(rows):continue
            x,z,h,k,s=rows.T
            assert np.all(valid(x,z)) and np.all(road_distance(x,z)>5.)
            census.update(k.astype(int))
            heights.extend((float(h.min()),float(h.max())))
            a=np.rint(x*.25).astype(int)
            b=np.rint((z+1024.)*.25).astype(int)
            cover=np.where(k<11,1.,.31)*s*s
            np.add.at(backdrop,(b,a),cover)
            # Row-major per-cell runs let near detail stream independently
            # from its aerial layer. Translation entries are 3/7/11.
            ix=(x-tx*256.)//64.
            iz=(z-tz*256.)//64.
            cells=(iz*4+ix).astype(int)
            sequence=np.argsort(cells,kind='stable')
            ranges=np.cumsum(np.bincount(cells,minlength=16))
            buf=np.zeros((len(x),16),dtype='<f4')
            size=np.round(s*64.)/64.
            # Preserve the same height, compass bearing and crown size
            # whichever side of the per-tree handover the player sees.
            seed=np.mod(x*.1137+z*.3913,1.)
            lean=np.sin(.032*x+.014*z)+np.cos(.086*x-.026*z)
            slope=np.hypot(ground(x+2.,z)-ground(x-2.,z),ground(x,z+2.)-ground(x,z-2.))*.25
            width=1.+.197*(seed-.5)+.091*lean
            tall=1.-.187*(seed-.5)-.075*lean
            low=1.-.56*ramp(.43,1.16,slope)
            tall=np.where((k==0)|(k==1)|(k==2)|(k==3),tall*low,1.)
            width=np.where((k==0)|(k==1)|(k==2)|(k==3),width*1.093,1.)
            buf[:,0]=buf[:,10]=np.round(size*width*64.)/64.
            buf[:,5]=np.round(size*tall*64.)/64.
            buf[:,3]=np.round((x-tx*256.-128.)*128.)/128.
            buf[:,7]=np.round(h*128.)/128.
            buf[:,11]=np.round((z-tz*256.-128.)*128.)/128.
            buf[:,12]=k
            buf[:,13]=rng.integers(0,256,len(x))/256.
            buf[:,14]=rng.integers(0,256,len(x))/256.
            buf[:,15]=1.
            packed=zlib.compress(buf[sequence].tobytes(),5)
            header=struct.pack('<hhff16HI',tx,tz,h.min(),h.max(),*ranges,len(packed))
            records.append((header,packed))
    shade=gaussian_filter(backdrop,.79)
    shade+=gaussian_filter(backdrop,1.87)*.687
    darkness=np.exp(-3.07*shade)
    packed=np.empty((NZ,NX,2),dtype='u1')
    packed[:,:,0]=np.rint(255.*darkness)
    if retain:packed[:,:old_shade.shape[1],0]=old_shade
    del shade,darkness,backdrop,exposed
    curve=geology.relief(terrain)
    packed[:,:,1]=curve.repeat(2,axis=0).repeat(2,axis=1)[:NZ,:NX]
    mask=zlib.compress(packed.tobytes(),6)
    staging=path.with_suffix('.staging')
    with staging.open('wb') as f:
        f.write(struct.pack('<4sIIII',b'WOOD',3,len(records),NX,len(mask)))
        f.write(mask)
        for header,packed in records:
            f.write(header)
            f.write(packed)
    (DEST/'strata.staging').replace(DEST/'strata.land')
    staging.replace(path)
    print('Tiles',len(records),'stems',sum(census[i] for i in range(11)),'stones',sum(census[i] for i in range(11,16)))
    print('Counts:',dict(sorted(census.items())))
    print('Edges',sum(map(len,roadside.values())),'elev',min(heights),max(heights))
    print('Packed %.3f MiB, mask %.3f MiB'%(path.stat().st_size/1048576,len(mask)/1048576))

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--retain-before',type=int,default=0,
                        help='Preserve previous tile runs west of this 256 m grid line')
    bake(parser.parse_args().retain_before)
