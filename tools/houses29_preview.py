"""Optional CPU contact sheet for checking mesh seams before a Godot build.

Uses the modeler's own triangles, a direct shadow map, old game albedos
and a simple Lambert light. This does not emulate the game's renderer.
The sheet is for geometry QA, never a replacement for in-game screenshots.
"""
import argparse
from pathlib import Path
from tempfile import gettempdir
import numpy as np
from numba import njit
from PIL import Image
from houses29 import House,PLAN,ROOT,cross,dot,add,mul,unit
from houses29_inns import Inn,INNS

MAPS={
    'boards':'north/weathered_brown_planks','paint':'north/weathered_brown_planks',
    'oak':'bastion/medieval_wood','snow':'north/snow_02','stone':'north/old_stone_wall_02',
    'iron':'rusty_metal_02','plaster':'plastered_wall_03','brick':'bastion/castle_brick_01',
    'roof':'bastion/roof_slates_03'}

@njit(cache=False)
def draw(screen,shadow,texture,idx,maps,uv,colour,normal,depth,img,light,lights,sm,mode,tone):
    h,w=depth.shape
    for t in range(len(idx)):
        a,b,c=idx[t]
        x1,y1,z1=screen[a]
        x2,y2,z2=screen[b]
        x3,y3,z3=screen[c]
        S=(x2-x1)*(y3-y1)-(x3-x1)*(y2-y1)
        if S<=1e-6:continue
        l=max(0,int(min(x1,x2,x3)))
        r=min(w,int(max(x1,x2,x3))+1)
        t0=max(0,int(min(y1,y2,y3)))
        t1=min(h,int(max(y1,y2,y3))+1)
        for y in range(t0,t1):
            for x in range(l,r):
                B=((x+.5-x1)*(y3-y1)-(y+.5-y1)*(x3-x1))/S
                C=((y+.5-y1)*(x2-x1)-(x+.5-x1)*(y2-y1))/S
                A=1-B-C
                if A<0 or B<0 or C<0:continue
                z=A*z1+B*z2+C*z3
                if z<=depth[y,x]:continue
                if mode==0:
                    depth[y,x]=z
                    continue
                f=maps[t]
                if f==-6:continue
                depth[y,x]=z
                u=(A*uv[a,0]+B*uv[b,0]+C*uv[c,0])%1.
                v=(A*uv[a,1]+B*uv[b,1]+C*uv[c,1])%1.
                x4=int(A*shadow[a,0]+B*shadow[b,0]+C*shadow[c,0])
                y4=int(A*shadow[a,1]+B*shadow[b,1]+C*shadow[c,1])
                z4=A*shadow[a,2]+B*shadow[b,2]+C*shadow[c,2]
                sun=1.
                if y4>=1 and y4<sm.shape[0]-1 and x4>=1 and x4<sm.shape[1]-1:
                    sun=0.
                    for m in (-1,0,1):
                        for n in (-1,0,1):
                            if z4+.018>=sm[y4+m,x4+n]:sun+=1./9.
                ndl=0.
                for k in range(3):ndl+=light[k]*(normal[a,k]*A+normal[b,k]*B+normal[c,k]*C)
                ndl=max(.0,ndl)*sun
                for k in range(3):
                    factor=.35+.13*k*.5+ndl*(.91-k*.05)
                    if f==-5:factor=3.1
                    if f==-4:factor=.84
                    if f==-3:factor=.35
                    if f==-2:factor=.42
                    if lights>0:
                        if f>-2:factor*=.41
                        elif f>-5:factor*=2.06
                    tex=1.
                    if f>=0:
                        tex=texture[f,int(v*texture.shape[1]),int(u*texture.shape[2]),k]/255.
                    channel=colour[a,k]*A+colour[b,k]*B+colour[c,k]*C
                    if f==1:channel*=tone[k]
                    img[y,x,k]=min(255,round(255.*tex*channel*factor**.5*1.11))

def camera(pos,centre,forward,size,extent):
    y=unit(forward)
    x=unit(cross((0,1,0),y))
    z=mul(cross(y,x),-1)
    axes=np.array([mul(x,size/extent),mul(z,size/extent),y],dtype='f')
    result=(pos-np.array(centre,dtype='f'))@axes.T
    result[:,:2]+=size*.5
    return result

def project(textures,style,seed,size,angle,lights,near):
    m=Inn(style,seed) if style in INNS else House(style,seed)
    pts=[];uv=[];idx=[];colour=[];normal=[];mats=[]
    count=0
    for sources in ([m.base,m.near] if near else [m.base]):
        for key,buf in sources.items():
            pts.append(np.asarray(buf.v,dtype='f').reshape(-1,3))
            uv.append(np.asarray(buf.uv,dtype='f').reshape(-1,2))
            idx.append(np.asarray(buf.ids,dtype='i').reshape(-1,3)+count)
            colour.append(np.asarray(buf.tint,dtype='f').reshape(-1,4))
            normal.append(np.asarray(buf.norm,dtype='f').reshape(-1,3))
            count+=len(pts[-1])
            if key in MAPS:f=list(MAPS).index(key)
            elif key=='glass':f=-6
            elif key=='bulb':f=-5
            elif key=='shoji':f=-4
            elif key=='soft':f=-3
            elif key=='room':f=-2
            else:f=-1
            mats.extend([f]*len(idx[-1]))
    pts=np.vstack(pts)
    light=unit((.49,.75,.38))
    centre=(0,(m.h+m.rise)*.5,0)
    extent=max(8.56,m.h+m.rise+2.4,2.97*m.hw)
    forward=(np.sin(angle),.244,np.cos(angle))
    scr=camera(pts,centre,forward,size,extent)
    vtx=camera(pts,centre,light,768,12)
    zbuffer=np.full((size,size),-999,dtype='f')
    img=np.zeros((size,size,3),dtype='u1')
    img[:]=[91,111,128] if lights==0 else [42,50,64]
    shadow=np.full((768,768),-999,dtype='f')
    common=[vtx,textures,np.vstack(idx),np.asarray(mats,dtype='i'),np.vstack(uv),np.vstack(colour),np.vstack(normal)]
    shade=[img,np.asarray(light,dtype='f'),lights,shadow]
    tone=np.array([.45,.66,.71],dtype='f') if style in ['cape','air'] else np.array([.91,.72,.56],dtype='f')
    draw(vtx,*common,shadow,*shade,0,tone)
    draw(scr,*common,zbuffer,*shade,1,tone)
    return img

def main(args):
    # Existing game assets sampled as material inputs, as in the renderer.
    paths=[ROOT/'assets'/(key+'_Diffuse.jpg') for key in MAPS.values()]
    tex=np.full((len(paths),256,256,3),255,dtype='u1')
    for i,path in enumerate(paths):
        with Image.open(path) as material:
            pixels=np.asarray(material)
            tex[i]=pixels[::pixels.shape[0]//256,::pixels.shape[1]//256,:3][:256,:256]
    styles=args.names or list(INNS if args.inns else PLAN)
    n=min(len(styles),args.columns)
    size=args.size
    final=np.zeros((size*((len(styles)+n-1)//n),size*n,3),dtype='u1')
    for i,style in enumerate(styles):
        r,c=i//n,i%n
        seed=79381+list(INNS).index(style)*727 if style in INNS else 39851+list(PLAN).index(style)*200
        final[r*size:r*size+size,c*size:c*size+size]=project(tex,style,seed,
            size,np.deg2rad(args.angle),args.night,not args.far)
    target=Path(gettempdir())/'EmberwatchHouses29Review'
    target.mkdir(exist_ok=True)
    path=target/('houses'+str(args.id)+'.png')
    Image.fromarray(final).save(path)
    print(path)

if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--angle',type=float,default=29.)
    cli.add_argument('--size',type=int,default=348)
    cli.add_argument('--columns',type=int,default=4)
    cli.add_argument('--id',type=int,default=0)
    cli.add_argument('--night',type=int,default=0)
    cli.add_argument('--far',action='store_true')
    cli.add_argument('--inns',action='store_true',help='Show guest skins without the existing base lodges.')
    cli.add_argument('names',nargs='*')
    main(cli.parse_args())
