"""Sky-dwelling baleen whales, swept elliptical sections in metres.
Positive X is the snout. The separate ridges and fins all share the
same bind coordinates, so fin and tail waves need no bone weights."""
from bake_sun_sights import save, mats, rgb
import numpy as np
from scipy.interpolate import PchipInterpolator as pchip
from math import sin, cos, pi, tau

def sweep(sections,along,around,fn,flip=False):
    # Each ring goes around the tangent. Construct angle-weighted smooth
    # normals before converting the winding to Godot's mesh convention.
    spline=pchip(np.linspace(0,1,len(sections)),sections)
    points=[]
    colors=[]
    for u in np.linspace(0,1,along):
        row=spline(u)
        for v in np.arange(around)*(tau/around):
            pos,color=fn(*row,v)
            points.append(pos)
            colors.append((*np.clip(color,0,1),1))
    xyz=np.asarray(points).reshape((along,around,3))
    n=np.cross(np.roll(xyz,-1,axis=1)-np.roll(xyz,1,axis=1),np.gradient(xyz,axis=0))
    n/=np.maximum(.000001,np.linalg.norm(n,axis=2,keepdims=True))
    verts,ns,cs,idx=mats[('sky','whale')]
    offset=len(verts)//3
    verts.extend(xyz.ravel())
    ns.extend((n*(-1 if flip else 1)).ravel())
    cs.extend(np.asarray(colors).ravel())
    for k in range(along-1):
        for i in range(around):
            a=offset+k*around+i
            b=offset+k*around+(i+1)%around
            c,d=a+around,b+around
            idx.extend((a,b,c,b,d,c) if flip else (a,c,b,b,c,d))
teal=np.array([.082,.302,.361])
milk=np.array([.78,.826,.757])
blue=np.array([.06,.162,.263])
def body(x,y,r,w,a):
    v=cos(a)
    s=sin(a)
    jaw=-.34+.23*np.clip((x-11)/6,0,1)
    belly=np.clip((jaw-v)*11.,0,1)
    throat=belly*np.clip((x+1.)/11.,0,1)
    fold=.5+.5*cos(a*54.)
    col=teal*(1-abs(v))+blue*abs(v)
    col=col*(1-belly)+milk*belly
    col*=1.-.19*throat*fold
    if x>9.6 and abs(v-jaw)<.042:col*=.23
    ripple=1.-.028*throat*fold
    return (x,y+r*v*ripple,w*s*ripple),col

def main():
    sweep([[-24,.74,.06,.11],[-21,.6,.57,1.21],[-17,.37,1.06,.87],
           [-13,.31,1.83,1.65],[-7,.23,2.94,2.53],[0,0,4.1,3.64],
           [6,.03,4.6,4.39],[10,0,4.22,4.22],[14,-.13,3.53,3.68],
           [18,-.65,2.23,2.87],[20,-.88,1.2,2.1],[21,-.75,.56,1.28],
           [21.21,-.72,.016,.035]],136,144,body)
    for s in [-1,1]:
        def airfoil(x,y,z,w,h,a):
            return (x+w*sin(a),y+h*cos(a),s*z),milk if cos(a)<-.18 else teal*(1.23-.53*cos(a))
        sweep([[-21,.73,.01,2.1,.68],[-22,.75,1.7,2.92,.64],[-21.7,.62,4,2.49,.45],
               [-22.4,.83,7,1.79,.32],[-23.9,1.13,9.4,1.02,.19],
               [-25.61,1.81,11.34,.021,.03]],32,18,airfoil,s==1)
        sweep([[6,-1.05,3.05,1.78,.61],[5,-1.4,4.73,2.11,.57],
               [3,-2.19,6.82,2.37,.63],[-.83,-3.53,9.86,1.93,.46],[-3.7,-4.31,11.37,1.33,.31],
               [-6.75,-4.53,12.67,.57,.14],[-8.37,-4.44,13.2,.04,.031]],40,24,airfoil,s==1)
        def ellipsoid(x,y,z,rx,ry,rz,color):
            def section(t,a):
                return (x+rx*sin(t),y+ry*cos(a)*cos(t),s*(z+rz*sin(a)*cos(t))),np.array(color)
            sweep([[-1.567],[1.567]],12,24,section,s<0)
        ellipsoid(11.03,-.83,4.004,.703,.57,.249,[.027,.056,.084])
        ellipsoid(11.06,-.815,4.17,.359,.32,.164,[.89,.72,.36])
        ellipsoid(11.12,-.818,4.294,.239,.24,.09,[.03,.031,.042])
        ellipsoid(11.24,-.691,4.366,.074,.074,.056,[.94,.97,1.])
        for j in range(5):
            ellipsoid(10.33+j*1.07,.88+.19*j,3.98-.195*j,.14,.11,.14,[.61,.88,.87])
    def dorsal(x,y,w,h,a):
        return (x+w*sin(a),y,h*cos(a)),blue
    sweep([[-8.1,2.5,2.62,.67],[-8.7,3.13,1.77,.5],[-9.4,4.2,.88,.31],[-11.3,5.27,.033,.018]],18,18,dorsal)
    save('leviathan')
if __name__=='__main__':main()
