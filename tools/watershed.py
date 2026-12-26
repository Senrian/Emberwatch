"""Bake the White Hart watershed from the existing 4 m survey grid.

Run after tools/land.py. The main height grid and the original travel network
remain untouched. Save only the affected region so it can be sampled in
physics, ground shading, map drawing and the vegetation pass.
"""
from pathlib import Path

import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d, gaussian_filter, map_coordinates

ASSETS = Path(__file__).resolve().parents[1] / 'assets'
OUT = ASSETS / 'canyon'
# The longitudinal profile uses metres. Each row holds x, z, water level and
# bankfull half width. Rapids are shallow and pools are deepened downstream.
COURSE = np.array([
    (-1714,-136,184.00,3.4),
    (-1698,-113,181.60,8.5),
    (-1684,-107,180.74,8.2),
    (-1664,-99,179.73,6.7),
    (-1641,-79,177.91,7.3),
    (-1634,-64,177.35,7.1),
    (-1629,-47,173.16,6.0),
    (-1617,-34,167.45,5.7),
    (-1601,-28,165.90,8.4),
    (-1588,-19,162.40,7.2),
    (-1580,-3,158.62,7.0),
    (-1568,5,157.93,7.0),
    (-1558,9,157.12,6.2),
    (-1546,17,154.22,6.3),
    (-1542,28,146.78,7.1),
    (-1534,40,143.38,8.7),
    (-1513,49,142.15,9.7),
    (-1494,69,140.86,7.3),
    (-1482,86,139.37,7.8),
    (-1483,102,138.45,7.3),
    (-1480,117,137.41,7.0),
    (-1473,130,136.86,6.9),
    (-1465,142,136.22,6.4),
    (-1461,148,135.80,6.1),
    (-1456,156,116.30,6.3),
    (-1450,165,115.92,10.7),
    (-1440,181,115.64,13.6),
    (-1435,200,115.32,11.9),
    (-1431,213,113.56,9.4),
    (-1422,229,111.63,7.1),
    (-1407,238,107.14,6.6),
    (-1393,245,102.92,6.4),
    (-1383,259,101.12,7.8),
    (-1386,283,98.82,9.1),
    (-1381,299,97.63,10.5),
    (-1369,312,95.09,10.0),
    (-1352,317,94.74,12.6),
    (-1334,328,94.30,15.1),
    (-1321,348,94.09,12.4),
    (-1316,366,92.60,7.8),
    (-1308,383,87.90,7.4),
    (-1293,397,81.75,7.7),
    (-1278,408,74.90,7.1),
    (-1261,412,68.31,7.6),
    (-1245,408,67.74,8.3),
    (-1227,401,67.46,8.9),
    (-1209,394,67.23,9.5),
    (-1194,387,66.86,9.4),
    (-1179,388,66.49,8.1),
    (-1164,395,65.03,8.0),
    (-1154,399,64.67,8.0),
    (-1142,397,64.25,7.6),
    (-1131,393,63.90,6.9),
    (-1123,390,63.34,6.85),
    (-1115,387,37.24,7.1),
    (-1105,383,36.94,12.8),
    (-1087,380,36.52,15.3),
    (-1069,385,35.73,10.9),
    (-1056,396,34.07,9.1),
    (-1047,408,31.10,8.6),
    (-1038,420,24.97,7.4),
    (-1021,428,19.52,7.6),
    (-1009,430,13.42,8.2),
    (-994,425,5.13,6.6),
    (-980,416,-2.26,7.5),
    (-968,413,-7.94,10.1),
    (-951,418,-8.32,14.4),
    (-930,417,-9.20,12.4),
],float)

def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3-2*t)

def blend(a,b,t):
    return a+(b-a)*t

def waypoints(course):
    stations=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(course[:,:2],axis=0),axis=1))]
    along=np.linspace(0,stations[-1],int(stations[-1]*2)+1)
    curve=CubicSpline(stations,course[:,:2],bc_type='natural')
    xy=curve(along)
    tang=curve(along,1)
    tang/=np.linalg.norm(tang,axis=1)[:,None]
    level=PchipInterpolator(stations,course[:,2])(along)
    width=PchipInterpolator(stations,course[:,3])(along)
    width+=np.sin(along*.36)*.24+np.sin(along*.11)*.46
    return stations,along,xy,tang,level,width

def distance_field(xy,points,flat):
    dist,idx=cKDTree(points).query(xy.reshape((-1,2)),workers=4)
    return dist.reshape(flat.shape),idx.reshape(flat.shape)

def channel():
    # Three by four complete terrain tiles. The perimeter is sampled exactly
    # from the old elevation, keeping the low-resolution world watertight.
    x0,z0=-1792,-256
    x1,z1=-768,512
    grid_x=np.arange(x0,x1+1)
    grid_z=np.arange(z0,z1+1)
    x,z=np.meshgrid(grid_x,grid_z)
    grid=np.stack([x,z],axis=-1)
    index=(768+z*.25,768+x*.25)
    raw=np.fromfile(ASSETS/'north/coast.land','<f4').reshape(1537,1537)
    height=map_coordinates(raw,index,order=1)
    tracks=np.fromfile(ASSETS/'north/coast.trail','u1').reshape(1537,1537)
    road=map_coordinates(tracks,index,order=1)*.25
    stations,s,xy,tang,level,width=waypoints(COURSE)
    normal=np.column_stack((-tang[:,1],tang[:,0]))
    dist,nearest=distance_field(grid,xy,x)
    signed=(normal[nearest]*(grid-xy[nearest])).sum(axis=-1)
    fall=np.clip(-np.gradient(level,s),0.,1.)
    # Preserve a nearly flat reach at each crest and space for a free jet.
    cut_level=level.copy()
    for row in [23,53]:
        a=stations[row]
        b=stations[row+1]
        lip=COURSE[row,2]
        plunge=COURSE[row+1,2]
        mask=(s>a-5)&(s<b)
        cut_level[mask]=blend(lip,plunge,smooth(a-5.,a+1.2,s[mask]))
        face=(s>=a)&(s<=b)
        level[face]=blend(lip,plunge,((s[face]-a)/(b-a))**2)
    assert np.all(np.diff(level)<=.0001), 'Water must never flow uphill'
    bed_line=cut_level[nearest]
    bed_width=width[nearest]
    progress=s[nearest]
    curl=np.sin(.17*z+.049*x)*.61+.55*np.sin(x*.218-z*.14)+.5*np.sin(.077*z+.138*x)
    grains=np.sin(.836*x+.39*z)*np.sin(z*.67-x*.316)
    bed_line=gaussian_filter(bed_line,.84)
    bank_swell=.68*curl+.41*grains+.17*np.sin(x*1.22-z*.76)
    ripples=(.39*grains+.69*curl)
    bank=dist-bed_width+bank_swell
    depth=.86+.28*np.sin(progress*.121)+.19*grains
    depth+=np.clip((bed_width-8)*.19,0.,1.32)
    depth*=1.-.46*fall[nearest]
    bed=bed_line-depth+smooth(.26,1.08,(dist+.62*bank_swell)/bed_width)*(depth+.22)+.057*grains
    inclination=bed_line+.13+.27*np.maximum(0.,bank)+.54*ripples
    bench=smooth(-1.6,3.,bank)
    bed=blend(bed,inclination,bench)
    # Bank width varies with the severity of the natural valley. Keep a path
    # above the flood line even where the old terrain is below the stream.
    footprint=np.clip(24.+np.abs(height-bed)*1.28,28.,65.)
    mix=smooth(footprint,3.,bank)
    mix*=1.-smooth(stations[-3]+4,stations[-1],progress)
    mix*=smooth(0.,10.,progress)
    bridge=xy[abs(s-stations[45]).argmin()]
    crossing=np.linalg.norm(grid-bridge,axis=2)
    mix*=1.-(1.-smooth(4.,22.,road))*smooth(21.,35.,crossing)
    profile=blend(height,bed,mix)
    # Carve a footpath into the southern bank with broad traverses around
    # the two cliffs. Its longitudinal grades are independent from the river.
    outward=np.zeros_like(s)
    for mid,scale in [(13,3.),(23,16.),(53,19.),(60,8.)]:
        outward+=scale*np.exp(-((s-stations[mid])/34.)**2)
    outward+=9.6*np.exp(-((s-stations[45])/18.)**2)
    offset=gaussian_filter1d(width+6.5+outward,9.)
    trail=gaussian_filter1d(xy+normal*offset[:,None],11.2,axis=0,mode='nearest')
    walkheight=gaussian_filter1d(level,30.,mode='nearest')+2.6+.24*np.sin(.058*s)
    # Distribute elevation loss along actual walking distance, including
    # the inside of the tight switchbacks past both waterfall pools.
    walking=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(trail,axis=0),axis=1))]
    scaled=walking*.49
    low=np.minimum.accumulate(walkheight-scaled)+scaled
    target=np.maximum.accumulate(low+scaled)-scaled
    walkheight=.5*(low+target)
    path,pi=distance_field(grid,trail,x)
    path_pick=smooth(10.,3.4,path)*smooth(1.1,4.55,bank)*smooth(4.,18.,road)
    path_pick*=smooth(8.,26.,progress)*smooth(stations[-3],stations[-6],progress)
    profile=blend(profile,gaussian_filter(walkheight[pi],1.32)+.087*ripples,path_pick)
    # The old road becomes a level abutment on either side of the span.
    across=(grid-COURSE[45,:2])@np.array([.932,-.362])
    length=(grid-COURSE[45,:2])@np.array([.362,.932])
    ends=smooth(10.,18.,abs(length))*smooth(47.,19.,abs(length))*smooth(10.4,4.2,abs(across))
    grade=73.72-.298*(length-19.)*smooth(19.,28.,length) + .28*(-length-22.)*smooth(22.,32.,-length)
    profile=blend(profile,grade,ends)
    profile=blend(profile,gaussian_filter(profile,.55),mix)
    # Keep the original level on the outermost 4 m of the patch.
    assert np.max(abs((height-profile)[[0,-1]]))<.001
    assert np.max(abs((height-profile)[:,[0,-1]]))<.001
    # Channels are the height, signed shore distance, waterline, and footpath.
    dep=gaussian_filter(level[nearest],.59)
    bank=np.where((mix<.21)|(progress<4.)|(progress>stations[-2]),128.,bank)
    path=np.where(path_pick>.08,path,128.)
    field=np.stack([profile,bank,dep,path],axis=-1).astype('<f4')
    intensity=np.maximum(np.clip(fall*2.15,0,1),.5*smooth(8.,5.5,width))
    for row in [23,53]:
        intensity=np.maximum(intensity,smooth(stations[row]-4,stations[row]+1,s)*smooth(stations[row+1]+18,stations[row+1]+2,s))
    spine=np.column_stack([xy,level,width,tang,s,intensity]).astype('<f4')
    OUT.mkdir(exist_ok=True)
    with open(OUT/'whitehart.land','wb') as f:
        np.array([x0,z0,len(grid_x),len(grid_z)],'<i4').tofile(f)
        field.tofile(f)
    spine.tofile(OUT/'whitehart.trail')
    trail[::4].astype('<f4').tofile(OUT/'whitehart.path.trail')
    for row in [0,13,23,24,26,34,37,41,45,49,53,54,56,62,-1]:
        j=abs(s-stations[row]).argmin()
        print('%4d  river %s  %d m   trail %s'%(
            row,xy[j].round(1),s[j],np.r_[trail[j],walkheight[j]].round(2)))
    print('Profile length %.2fm, %d grid samples changed; %d centreline samples.'%(s[-1],(abs(height-profile)>.01).sum(),len(s)))
    return field,spine,trail,walkheight,xy

if __name__=='__main__':
    channel()
