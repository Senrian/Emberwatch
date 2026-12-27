"""Build the Sunroad survey. Python 3, numpy, scipy, Pillow.
All stations share their exact elevation, 4 m physics and road splines.
Land coordinates in metres. Run from tools with no network access."""
from pathlib import Path
import numpy as np, json, struct, zlib, math
from scipy.ndimage import zoom, gaussian_filter
from PIL import Image,ImageDraw
OUT=Path(__file__).resolve().parents[1]/"assets"/"sunroad"
OUT.mkdir(exist_ok=True)
X=14336
Z=-4096
W=1537
H=2817
STATIONS=[
 ("春汀驿",15144,3200,31,"从南窑飞越海峡。木廊尽头就是环岛土路的第一块路碑。"),
 ("竹影关",15444,1484,97,"走进朱漆城门的侧廊。风穿过檐角，绕出城垛就是南边的古道。"),
 ("石渠原",15488,-368,151,"一列高拱把水道送过山谷。沿着石渠往山上走，能看到层层陶瓦。"),
 ("丹崖古窟",15404,-2136,237,"夕阳给砂岩染上铜色，沿廊柱走到尽头是石窟神殿。"),
 ("风车骑士坡",16520,-3216,163,"老骑士曾向转动的风车发起挑战。今天风车还在，田埂已经变成了公路。"),
 ("日轮沙海",18380,-3120,76,"沙丘间的台阶金字塔以太阳为钟。朝向东面的石阶上能看见边海。"),
 ("沉星之门",19488,-1824,173,"三道黄铜环正在荒原上空转动，内环的刻线记录着不属于这里的星座。"),
 ("云鲸灯塔",19336,-176,128,"沿石阶进入灯室。暖流从海湾倒灌，岸边的白塔为夜行的人送去一束光。"),
 ("白帆商埠",19504,1680,44,"红瓦、连拱和钟楼围着商人的小广场。旧航线的尽头停着最后一班邮船。"),
 ("林海树庭",19480,3688,92,"走进巨杉旁的木亭，抬头找一找藏在树冠间的萤灯。"),
 ("回声剧场",19148,5576,74,"一圈石座把歌声送回中央。站在舞台上，能看见夕阳穿过南侧拱门。"),
 ("永昼港",17440,6180,24,"港湾的玻璃穹顶收下落日余晖。往北骑，可以抄近路穿过天文台。"),
 ("风铃寺",15612,5392,91,"越过朱门是五重塔。风从海峡那边来，每一层屋檐都挂着灯。"),
 ("云帆观象台",17052,3840,212,"看一看屋顶那架黄铜浑仪。沙海与南港在山脊的两端。"),
 ("月牙泉廊",17456,2004,108,"穹顶与花窗把光投进院子。向东是环线，向南可以登上观象台。"),
 ("桃源渡",17464,160,69,"旧游记里那片避世的田庄还在。穿过曲廊，听听远处的风声。"),
 ("山巅遗城",17380,-1624,272,"山顶的石柱和断墙安静地看着下方的古道。这里是大陆中轴的最高站。")]
LINES=[[0,1,2,3,4,5,6,7,8,9,10,11,12,0],[11,13,14,15,16,4],[0,13,9],[1,14,8],[2,15,7],[3,16,6],[16,5]]
def smooth(t):
    t=np.clip(t,0.,1.)
    return t*t*(3-2*t)
def routes():
    pts=np.array([r[1:4] for r in STATIONS],float)
    for j,ids in enumerate(LINES):
        closed=ids[0]==ids[-1]
        line=[]
        for k,(a,b) in enumerate(zip(ids,ids[1:])):
            p,q=pts[a],pts[b]
            prev=pts[ids[k-1] if k else (ids[-2] if closed else a)]
            nxt=pts[ids[k+2] if k+2<len(ids) else (ids[1] if closed else b)]
            delta=q-p
            length=np.linalg.norm(delta[:2])
            perp=np.array([-delta[1],delta[0],0])/length
            steps=round(length/11.)
            for t in np.arange(steps)/steps:
                point=p+delta*t
                # Broad C2 turns instead of short zigzags on a 75 m/s bike.
                if j<2:
                    point=p+(q-p)*smooth(t)+.5*(q-prev)*t*(1-t)**2-.5*(nxt-p)*t*t*(1-t)
                point+=perp*(np.sin(t*np.pi)**2*(107*np.sin(t*np.pi*2+1.21*a)+21*np.sin(t*13.+a)))
                point[2]=p[2]+(q[2]-p[2])*smooth((t-.044)/.912)
                line.append(point)
        line.append(pts[ids[-1]])
        yield np.asarray(line)
    yield np.array([[14336,3200,31],[15144,3200,31]],float)
def bake():
    rng=np.random.default_rng(1790)
    u=np.arange(W,dtype='f')*4
    v=(np.arange(H,dtype='f')*4+Z)[:,None]
    x=u+X
    def noise(d):
        r=rng.normal(size=(int(H*4/d)+3,int(W*4/d)+3)).astype('f')
        return zoom(r,(H/r.shape[0],W/r.shape[1]),order=3)
    def lobe(px,pz,sx,sz):
        return np.exp(-((x-px)/sx)**2-((v-pz)/sz)**2)
    dunes=smooth((-v-1024)/1630)*smooth((x-15000)/1380)
    relief=noise(610)*.38+noise(303)*.3+noise(114)*.15+noise(54)*.054+noise(23)*.021
    edge=np.minimum(np.minimum(u,6144-u),np.minimum(v-Z,7168-v))+noise(480)*62+noise(63)*12
    hills=53+102*lobe(16000,-1160,1270,2600)+218*lobe(17100,3430,1390,1280)+182*lobe(18200,-1580,2060,1860)+42*noise(1230)
    field=hills*(.98+relief*.57)+15*np.sin(.0017*x-.0013*v)
    field+=dunes*(17*np.sin(.036*x+.009*v+noise(322)) +58*np.floor(np.clip(relief+.8,0,2)*3.)/3)
    field-=179*lobe(18170,4850,467,690)+155*lobe(16530,1030,427,503)+305*lobe(18210,-790,410,418)
    field=np.maximum(-41.,field)
    y=-41.+smooth((edge-131)/597)*(field+41.)
    y+=noise(22)*.68+noise(71)*1.52
    distance=np.full((H,W),333.,dtype='f')
    grade=np.zeros_like(y)
    sections=[]
    km=0
    for j,line in enumerate(routes()):
        km+=float(np.linalg.norm(np.diff(line[:,:2],axis=0),axis=1).sum())*.001
        sections.append(dict(id=str(j),kind=1,points=np.round(line[:,[0,2,1]],3).tolist()))
        for (a,b,c),(p,q,r) in zip(line,line[1:]):
            z0=max(0,int((min(b,q)-Z-96)/4))
            z1=min(H,int((max(b,q)-Z+96)/4))
            x0=max(0,int((min(a,p)-X-96)/4))
            x1=min(W,int((max(a,p)-X+96)/4))
            dx,dz=p-a,q-b
            xx=x[x0:x1]-a
            zz=v[z0:z1]-b
            t=np.clip((xx*dx+zz*dz)/(dx*dx+dz*dz),0,1)
            d=np.hypot(xx-t*dx,zz-t*dz)
            s=np.s_[z0:z1,x0:x1]
            mask=d<distance[s]
            grade[s][mask]=(c+t*(r-c))[mask]
            distance[s][mask]=d[mask]
    weight=smooth((distance-9)/82)
    # Cold joint with the old coastline is below sea level beneath the bridge.
    raised=grade+(y-grade)*weight
    raised=y+(raised-y)*smooth((u-385)/161)
    for _,px,pz,ph,_ in STATIONS:
        radial=np.hypot(x-px,v-pz)
        raised=ph+smooth((radial-80)/93)*(raised-ph)
    raised[:,0]=np.r_[np.fromfile(OUT.parent/'east30_marches/alps.land',dtype='f',count=2561*769).reshape(769,-1)[:-1,-1],
        4*np.memmap(OUT.parent/'east29/delta.land',mode='r',dtype='f',offset=56*32*8,shape=(2049,3585))[:,-1]]
    y=raised.astype('f')
    road=(np.minimum(255,np.round(distance*4))).astype('u1')
    road[:,:122]=255
    stats=[]
    for j in range(0,H-1,64):
        for i in range(0,W-1,64):
            elev=y[j:j+65,i:i+65]
            stats.extend([elev.min(),elev.max(),0])
    with (OUT/'sun.land').open('wb') as f:
        y.tofile(f);road.tofile(f)
    ink=np.stack([road,np.uint8(dunes*255),np.uint8(np.clip(115+noise(223)*47,0,255)),np.uint8(np.clip(122+noise(60)*41,0,255))],axis=2)
    with (OUT/'paint.land').open('wb') as f:
        np.array(stats,dtype='f').tofile(f)
        for data in [ink,np.full_like(y,-8.),np.zeros_like(road)]:
            blob=zlib.compress(data.tobytes(),4)
            f.write(struct.pack('<I',len(blob)));f.write(blob)
    (OUT/'roads.trail').write_text(json.dumps(dict(roads=sections,pads=[],bridges=[],vertical=[]),separators=(',',':')),encoding='utf8')
    # Printed chart has one pixel per four metres, as on the other sheets.
    dy,dx=np.gradient(gaussian_filter(y,1.4),4)
    light=np.clip((.84+.69*dx+.37*dy)/np.sqrt(1+dx*dx+dy*dy),.31,1.16)
    rgb=np.array([116,151,111])+(np.array([217,168,108])-np.array([116,151,111]))*dunes[...,None]
    rgb+=np.clip(y-58,0,340)[...,None]*[.21,.089,.112]
    rgb*=light[...,None]
    rgb[y<-8]=np.array([30,77,91])+np.maximum(0,y[y<-8,None]+41)*[.84,1.58,1.51]
    rgb[(y>=-8)&(y<1)]=[181,178,127]
    chart=Image.fromarray(np.uint8(np.clip(rgb[:-1,:-1],0,255)))
    pen=ImageDraw.Draw(chart)
    for s in sections:pen.line([((a-X)/4,(c-Z)/4) for a,b,c in s['points']],(242,203,129),4 if s['id']=='0' else 2)
    chart.save(OUT/'relief.land',format="PNG")
    gd='extends RefCounted\n# Generated by tools/bake_sunroad.py\nconst FIRST=301\nconst LIST=[\n'
    for name,a,b,c,lore in STATIONS:gd+=f'\t["{name}",Vector3({a},{c},{b}),"{lore}"],\n'
    gd+=']\nstatic func valid(id):return id>=FIRST and id<FIRST+LIST.size()\nstatic func point(i):return Vector2(LIST[i][1].x,LIST[i][1].z)\n'
    (OUT.parents[1]/'scripts'/'sun_stops.gd').write_text(gd,encoding='utf8')
    print('Sunroad',round(km,2),'km',len(STATIONS),'stops','max height',y.max(),'land km2',round((y>=-8).sum()*.000016,2))
if __name__=='__main__':bake()
