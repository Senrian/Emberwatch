"""Build the supplementary airfield strips and a map of the extended survey.

Run land.py (base), southern.py and west.py before this generator.
"""
from pathlib import Path
import struct
import numpy as np
from PIL import Image, ImageDraw

ROOT=Path(__file__).resolve().parents[1]/"assets"
h=np.fromfile(ROOT/"north/coast.land",'<f4').reshape(1537,1537)
r=np.fromfile(ROOT/"north/coast.trail",np.uint8).reshape(h.shape)

def apply(name,x,z,w,d):
    chunk=(ROOT/name).read_bytes()
    assert len(chunk)==w*d*5
    h[z:z+d,x:x+w]=np.frombuffer(chunk,'<f4',w*d).reshape(d,w)
    r[z:z+d,x:x+w]=np.frombuffer(chunk,'u1',w*d,w*d*4).reshape(d,w)
apply('south/south.land',278,960,1003,577)
if (ROOT/'west/west.land').is_file():
    apply('west/west.land',0,0,273,1537)
else:
    print("Preview before the western survey")
def fall(t):
    f = np.clip(t,0,1)
    return 1.-f*f*(3.-2.*f)
fields=[(-1112,2504,75,0),(-2312,-1368,328,1),(-792,-1080,132,0),(1824,212,39,1)]
with (ROOT/'south/airfields.land').open('wb') as out:
    for cx,cz,level,vertical in fields:
        l,d=(136,600) if vertical else (600,136)
        col,row=(cx-l+3072)//4,(cz-d+3072)//4
        patch=h[row:row+d//2+1,col:col+l//2+1]
        x,z=np.meshgrid(np.arange(-l,l+4,4,dtype='f'),np.arange(-d,d+4,4,dtype='f'))
        a,b=(abs(z),abs(x)) if vertical else (abs(x),abs(z))
        # Grading tapers from the shoulder to the surrounding hillside.
        reach=fall((a-276)/132)*fall((b-62)/74)
        patch[:]+=(level-patch)*reach
        # Leave a clear climb surface through both ends.
        cap=level+np.maximum(0,a-258)*.115
        patch[:]-=np.maximum(0,patch-cap)*fall((b-41)/74)*fall((a-560)/40)
        # Keep the inner navigation lights and wheel collision on the same plane.
        assert abs(patch[(a<=258)&(b<=56)]-level).max()<.0001
        out.write(struct.pack('<4i',col,row,patch.shape[1],patch.shape[0]))
        patch.astype('<f4').tofile(out)
        print("Strip",cx,cz,level,patch.shape)

# 5120 m extend from (-3072,-2048) to (2048,3072). Pixels represent 4 m.
h=h[256:1536,0:1280]
r=r[256:1536,0:1280]
dz,dx=np.gradient(h,4)
illum=(.63+.55*dx+.42*dz)/np.sqrt(1+dx*dx+dz*dz)
pal=np.array([[11,42,64],[23,86,112],[53,135,142],[211,185,124],[104,138,100],[53,109,79],[67,103,83],[117,110,80],[98,111,122],[173,188,191],[221,231,231],[240,245,247]])
yvals=np.array([-53,-18,-8.08,-8,1,20,45,78,132,155,225,510])
cols=np.stack([np.interp(h,yvals,v).astype('f') for v in pal.T],axis=2)
cols+=((np.array([175,202,219])-cols)*(.46*fall((np.arange(1280)[:,None]-135)/138)*(h>=0))[:,:,None]).astype('f')
cols*=np.where(h<-8,1.,(.70+.55*illum))[:,:,None]
cols[((h+1)%24<1.4)&(h>8)]*=.84
cols[(h>=-8)&(h<-5)]=[118,183,177]
cols[r<15]=[210,185,146]
chart=Image.fromarray(np.clip(cols,0,255).astype('uint8'))
draw=ImageDraw.Draw(chart)
def point(x,z):return round((x+3072)/4),round((z+2048)/4)
def block(x,z,dx,dz,c):
    draw.rectangle([point(x-dx,z-dz),point(x+dx,z+dz)],fill=c)
block(0,0,192,192,'#4c5757')
for i in range(-160,161,40):
    block(i,0,3,192,'#79847b')
    block(0,i,192,3,'#79847b')
draw.rectangle([point(-80,-80),point(80,80)],outline='#bfafa8')
block(0,-1420,548,10,'#2e3c42')
for x,z,_,vert in fields+[(330,0,0,1)]:
    block(x,z,18 if vert else 237,237 if vert else 18,'#2b3641')
    for j in range(-208,209,32):
        block(x if vert else x+j,z+j if vert else z,2 if vert else 7,7 if vert else 2,'#e2e2d3')
if (ROOT/'west/lake.trail').exists():
    pts=np.fromfile(ROOT/'west/lake.trail','<f4').reshape(-1,2)
    draw.polygon([point(*p) for p in pts],fill='#4293a5')
chart.save(ROOT/'south/fullchart.png')
