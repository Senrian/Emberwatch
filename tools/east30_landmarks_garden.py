"""Stonework and planting for the eastern hill towns."""
from east30_landmarks_base import *

class Garden(Place):
    def outcrop(self,p,extent,c='69675e',n=8,rotation=.0,moss=.0,solid=False):
        # Stagger the fracture planes around a buried shoulder. Every block
        # shares vertices exactly but has its own tilt, strata and crown.
        rx,ry,rz=extent
        if max(rx,rz)>.761:n=max(n,13)
        phase=self.rng.uniform(.0,TAU)
        slope=self.rng.uniform(-.22,.17)
        shift=self.rng.uniform(-.3,.27)
        rings=[]
        for i,(y,s) in enumerate([(-.727,.72),(-.199,1.021),(.336,.938),(.767,.713),(.98,.431)]):
            points=[]
            for j in range(n):
                a=TAU*(j+.076*sin(phase+j+i*.79))/n
                r=s*(.917+.092*sin(phase+3*a+i*.267)+.074*cos(5*a+i*.568))
                x=r*sin(a)+shift*y;z=r*cos(a)
                yy=y+.053*sin(i*1.743+j*2.14)+slope*x
                q=add(add(p,mul(radial(rotation+pi*.5),x*rx)),mul(radial(rotation),z*rz))
                points.append(add(q,(0.,yy*ry,.0)))
            rings.append(points)
        # Accumulate area-weighted vertex normals over the weathered
        # stones. A small planar component preserves broken strata.
        normals=[[O for j in range(n)] for row in rings]
        tones=[]
        surfaces=[]
        for i in range(4):
            for j in range(n):
                ids=[(i,(j-1)%n),(i+1,(j-1)%n),(i+1,j),(i,j)]
                q=[rings[v][u] for v,u in ids]
                a=cross(sub(q[3],q[0]),sub(q[1],q[0]))
                b=cross(sub(q[1],q[2]),sub(q[3],q[2]))
                area=add(a,b)
                for v,u in ids:normals[v][u]=add(normals[v][u],area)
                surfaces.append((q,ids,unit(area)))
        for i,row in enumerate(rings):
            colours=[]
            for j,pt in enumerate(row):
                u=i/4.
                t=.319*sin(4.619*pt[0]+2.588*pt[2])+moss*.71
                weight=min(1.,max(.0,u-.46+t))
                a=tint(c,(.831+.213*u)*(.918+.069*cos(j*2.364+i*1.888)))
                b=tint('717840',.885+.117*sin(j*1.917))
                colours.append(mid(a,b,weight))
                if i==4:normals[i][j]=add(normals[i][j],(0.,rx*rz*.24,0.))
                normals[i][j]=unit(normals[i][j])
            tones.append(colours)
        def stone(q,ids,flat):
            ns=[unit(mid(normals[i][j],flat,.151))for i,j in ids]
            # Flat flagstones have near-horizontal shoulders. Suppress
            # interpolation across the buried undercut if it turns inside out.
            if min(dot(v,flat)for v in ns)<.213:ns=[flat]*len(ids)
            for k in range(1,len(q)-1):
                ref=cross(sub(q[k],q[0]),sub(q[k+1],q[0]))
                if dot(ref,ns[0])*dot(ref,add(ns[0],add(ns[k],ns[k+1])))<0:
                    ns=[flat]*len(ids)
                    break
            self.face(q,ns,'stone',c,uv=[((v[0]+v[2]*.611)*.719,(v[2]-.39*v[0]-v[1])*.813)for v in q])
            buf=self.geometry[self.lod]['skin'].tint
            for idx,(i,j) in enumerate(ids):
                a,b,d=tones[i][j]
                k=len(buf)-4*(len(ids)-idx)
                buf[k]=a;buf[k+1]=b;buf[k+2]=d
        for q,ids,flat in surfaces:stone(q,ids,flat)
        stone(rings[-1],[(4,j) for j in range(n)],UP)
        if solid:self.solid(p,(1.418*rx,1.621*ry,1.416*rz))

    def fronds(self,p,stem,span,c,n=13):
        # Swept grass or a clump of daylilies.
        for i in range(n):
            angle=i*2.397+.153*self.rng.random()
            d=radial(angle);width=radial(angle+pi*.5)
            scale=stem*(.591+.54*self.rng.random())
            curve=span*self.rng.uniform(.316,1.034)
            q=add(p,mul(d,span*.176))
            centre=add(add(q,mul(d,.351*curve)),(0.,.789*scale,0.))
            tip=add(add(q,mul(d,curve)),(0.,scale-.46*curve,0.))
            tone=tint(c,self.rng.uniform(.634,1.21))
            for s in [-1,1]:
                edge=add(centre,mul(width,s*.077*scale))
                self.face([q,centre,edge],unit(add(mul(d,-1),(.0,.419,.0))),'leaf',tone,axes=(width,UP))
                self.face([centre,tip,edge],UP,'leaf',tone,axes=(width,d))

    def maple(self,p,h,spread,lean,species=0):
        # A naturally leaning, pruned garden maple. Branches and thin
        # whorls of irregular leaves are integrated into one surface.
        trunk='534034' if species==0 else '574538'
        shades=[['bd4e31','a33623','e58c40','ce6332','9b4024'],
                ['829747','527642','486334','719342','83984f']][species]
        self.lod=MID
        def stem(u):
            top=add(add(p,mul(radial(lean),h*(.234*u+.048*sin(u*pi)))),(0.,h*u,0.))
            return add(top,mul(radial(lean+pi*.5),h*.049*sin(u*8.37)))
        self.solid(stem(.119),(.529,h*.471,.526))
        self.lod=FAR
        for i in range(8):
            a=i*.112;b=(i+1)*.112
            self.pipe(stem(a),stem(b),h*(.047-.039*a),'wood',trunk,8,h*(.048-.042*b))
        self.lod=MID
        for i in range(5):
            a=i*TAU/5
            self.pipe(stem(.106),radial_point(p,h*self.rng.uniform(.107,.163),a,-.043),h*.033,'wood',trunk,7,h*.012)
        for j in range(10):
            a=2.398*j
            u=.234+j*.062
            b=stem(u)
            reach=spread*(.911-.48*u)
            c=radial_point(b,reach*.536,a,h*.124)
            d=radial_point(c,reach*.447,a+.283,h*.081)
            self.pipe(b,c,h*(.019-.007*u),'wood',trunk,7,h*.013)
            self.pipe(c,d,h*.013,'wood',trunk,6,h*.007)
            for k in [-1,0,1]:
                origin=d if k==0 else c
                direction=a+k*.783+.18
                tip=radial_point(origin,reach*(.381 if k else .217),direction,h*self.rng.uniform(.082,.177))
                self.pipe(origin,tip,h*.009,'wood',trunk,6,h*.003)
                tone=shades[(k+j)%len(shades)]
                for m in range(3):
                    t=direction+(m-1)*1.271
                    q=radial_point(tip,.184*spread,t,h*self.rng.uniform(-.03,.039))
                    self.rod(tip,q,.012,trunk,'wood',5)
                    for index in range(13):
                        angle=index*2.399+t
                        col=tint(tone,.746+self.rng.random()*.467)
                        centre=radial_point(q,self.rng.uniform(.01,.152)*spread,angle,h*self.rng.uniform(-.019,.032))
                        tilt=self.rng.uniform(-.543,.79)
                        span=spread*self.rng.uniform(.031,.063)
                        length=span*self.rng.uniform(1.21,1.97)
                        north=unit(add(radial(angle),(0.,tilt,0.)))
                        side=radial(angle+pi*.5)
                        normal=unit(cross(north,side))
                        def blade(u,v):
                            return add(add(add(centre,mul(side,u*span)),mul(north,v*length)),(0,-.156*abs(u)*length,0))
                        # The silhouette has a pointed terminal segment and
                        # lateral leaflets rather than a flat opaque canopy.
                        pts=[blade(-.1,-.38),blade(-.887,.024),blade(-.362,.097),blade(-.567,.511),blade(-.174,.317),
                             blade(.0,.849),blade(.174,.316),blade(.569,.51),blade(.318,.058),blade(.91,.031)]
                        self.face(pts,normal,'leaf',col,axes=(north,side))
        self.lod=NEAR

    def bamboo(self,p,h,n=5):
        self.lod=MID
        for i in range(n):
            a=i*2.398
            length=h*self.rng.uniform(.748,1.21)
            base=radial_point(p,.42,a)
            q=radial_point(base,.569,a,length)
            leaf=tint('6b8337',self.rng.uniform(.73,1.041))
            self.pipe(base,q,.051,'wood','7f884c',7,.029)
            self.lod=NEAR
            for j in range(9):
                u=.147+.09*j
                k=mid(base,q,u)
                self.pipe(k,add(k,(0,.035,0)),.059-u*.018,'wood','4b5e2c',7)
                if j<3:continue
                t=a+j*2.472
                tip=radial_point(k,length*.153,t,length*.072)
                self.rod(k,tip,.012,'5f6831','wood',5)
                for m in range(8):
                    start=mid(k,tip,.35+.091*m)
                    dx=t+(-1 if m%2 else 1)*self.rng.uniform(.42,1.08)
                    middle=radial_point(start,.194,dx,.033)
                    width=mul(radial(dx+pi*.5),.039)
                    end=radial_point(middle,.194,dx,-.173)
                    self.face([start,add(middle,width),end,sub(middle,width)],UP,'leaf',leaf)
            self.lod=MID
