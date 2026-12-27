"""Shore and hillside workscenes. Fish, kelp and woven tea trays."""
from east29_structures_street_base import *

def catch(a,p,length_,tail,side,variant,dry):
    """A spindle-shaped fish with a slightly curved backbone. 'tail' is
    the direction of its body axis and 'side' points towards its back.
    """
    along=unit(tail)
    face=unit(cross(along,side))
    lateral=unit(cross(face,along))
    length_=float(length_)
    def point(t,u=0.,v=0.):
        bend=.031*sin(pi*t*1.413+variant)
        return add(p,mul(add(add(mul(along,t),mul(lateral,u+bend)),mul(face,v)),length_))
    light=['ded6ba','c5cbb7','c0bca7','d7be91'][variant%4]
    midtone=['b9a274','9b8867','ab8056','a39471'][variant%4] if dry else ['889d96','7b8b93','8c9faa','a4afb3'][variant%4]
    spine='775d37' if dry else '3f555b'
    body=[(.0,.016),(.058,.061),(.148,.104),(.304,.132),(.518,.117),(.629,.082),(.738,.047),(.797,.031),(.849,.034)]
    ring=8
    factor=.356 if dry else .568
    def vertex(t,key):
        u,r=body[t]
        l=body[max(0,t-1)];b=body[min(t+1,len(body)-1)]
        slope=(b[1]-l[1])/(b[0]-l[0])
        angle=2*pi*key/ring
        co=cos(angle);si=sin(angle)
        n=unit(add(add(mul(along,-slope),mul(lateral,co)),mul(face,si/factor)))
        return point(u,r*co,factor*r*si),n
    for i in range(1,len(body)):
        for j in range(ring):
            pts,ns=zip(vertex(i-1,j),vertex(i-1,j+1),vertex(i,j+1),vertex(i,j))
            c=[spine,midtone,light,light,light,light,midtone,spine][j]
            a.face(pts,ns,'paper' if dry else 'porcelain',c,axes=(along,lateral))
    a.face([vertex(0,j)[0] for j in range(ring)],mul(along,-1),'paper',spine,axes=(face,lateral))
    # Forked tail and translucent-looking fins are narrow two-sided faces.
    for s in (-1,1):
        pts=[point(.798,.029*s),point(1.,.131*s),point(.937,.041*s),point(.901,.0)]
        a.face(pts,face,'leaf',spine,axes=(along,lateral))
        pts=[point(.298,.123*s),point(.469,.19*s),point(.416,.128*s)]
        a.face(pts,face,'leaf',midtone,axes=(along,lateral))
        side_=mul(face,s)
        center=point(.101,.014,.882*.093*factor*s)
        for radius,inset,c in ((.024,.001,light),(.016,.003,'312b24')):
            vertices=[add(add(center,mul(side_,inset)),mul(add(mul(along,cos(j*pi*.25)),mul(lateral,sin(j*pi*.25))),radius*length_)) for j in range(8)]
            a.face(vertices,side_,'paper',c,axes=(along,lateral))
        # Gills and a short pectoral fin.
        a.face([point(.154,.061,.048*s),point(.246,.061,.061*s),point(.318,-.016,.069*s)],
               side_,'leaf',spine,axes=(along,lateral))
    if dry:
        for j in range(5):
            t=.261+j*.066
            a.face([point(t,.087,-.042),point(t+.032,-.043,-.049),point(t+.024,-.044,-.049)],mul(face,-1),'paper',spine,axes=(along,lateral))

class Shore(Fixture):
    def fish(self):
        self.solid((0,1.066,.042),(3.463,2.092,.68))
        self.lod=FAR
        for s in (-1,1):
            xx=s*1.589
            self.pipe((xx,.029,.0),(xx,2.331,.0),.062,'wood',PINE,9,.051)
            self.pipe((xx,.037,-.663),(xx,.037,.675),.057,'wood',PINE,8)
            for d in (-1,1):
                self.rod((xx,.059,d*.593),(xx,.634,.0),.041,OAK,'wood',8)
            self.rod((s*1.609,1.756,.0),(s*1.134,2.166,.0),.036,OAK,'wood',7)
        self.pipe((-1.792,2.211,0.),(1.801,2.202,0.),.061,'wood',OAK,10,.054)
        self.rod((-1.692,1.178,-.052),(1.674,1.178,-.052),.034,PINE,'wood')
        self.lod=MID
        cord=self.wire((-1.571,2.141,.045),(1.563,2.133,.044),.173,.019,'896c4a',14,.022)
        for k in range(6):
            u=.037+.092*k
            anchor=cord(u)
            l=.616+.133*sin(k*2.312)
            x,y,z=anchor
            body=unit((.037*sin(k),1.,.043))
            snout=(x,y-l-.043,z)
            back=(1.,0.,.19*cos(k))
            crossing=add(snout,mul(body,.812*l))
            self.rod(anchor,crossing,.008,OAK,'wood',5)
            self.rod((x-.028,y-.031,z),(x+.027,y+.054,z),.018,PINE,'wood',5)
            catch(self,snout,l,body,back,k,True)
            self.lod=NEAR
            offset=(.031*l*sin(pi*.812*1.413+k),.0,.0)
            root=add(crossing,offset)
            self.pipe(sub(root,mul(body,.014)),add(root,mul(body,.014)),.038*l,'rattan','957245',8)
            self.lod=MID
        # Crimped kelp belts and individually tied knots.
        for k in range(9):
            t=.568+k*.046
            anchor=cord(t)
            def kelp(t,u):
                s=2.*t-1.
                w=.047+.013*sin(k+u*9.48)
                return add(anchor,(s*w+.026*sin(14*u+2.2*k),-.103-(.686+.133*sin(k*1.339))*u+.021*u*sin(4.*t),
                           .053*sin(u*11+k+s*.327)+.023*s))
            self.rod(anchor,kelp(.5,.019),.009,OAK,'wood',5)
            self.rod(kelp(.155,.0),kelp(.816,.071),.011,PINE,'wood',5)
            for l,r in pair(14):
                shade=tint('586331',.813+.274*sin(l+k*1.821))
                self.drape(kelp,.0,.51,l,r,shade)
                self.drape(kelp,.51,1.,l,r,shade)
        self.lod=NEAR
        # Diamond mesh draped over a low line. Each crossing is shared.
        def at(u,v):
            return (-1.473+2.967*u,1.134-.283*sin(pi*u)-.671*v,
                    .021+.163*v+.066*sin(9.413*u-2.3*v))
        for end,sgn in ((.0,-1.),(1.,1.)):
            self.rod(at(end,.0),(sgn*1.589,1.178,-.026),.017,GREY,'steel',6)
            for knot in range(3):
                h=1.134+.034*knot
                self.pipe((sgn*1.589,h,.0),(sgn*1.589,h+.023,.0),.073,'rattan',OAK,8,cap=False)
            for k in range(6):
                self.rod(at(end,k/6.),at(end,(k+1)/6.),.008,'7c9581','steel',5)
        for j in range(21):
            for k in range(6):
                if j+.5*(k%2)>20:continue
                for s in (-1,1):
                    start=at((j+.5*(k%2))*.05,k/6.)
                    v=j+.5*(k%2)+.5*s
                    if v<0 or v>20:continue
                    end=at(v*.05,(k+1)/6.)
                    t=mul(unit(cross(FWD,sub(start,end))),.004)
                    points=[add(start,t),sub(start,t),sub(end,t),add(end,t)]
                    for side in (-1,1):self.face(points,mul(FWD,side),'steel','749186')
        for j in range(11):
            p=at(j*.1,0.)
            if j:self.rod(at((j-1)*.1,1.),at(j*.1,1.),.008,'7c9581','steel',5)
            self.pipe(add(p,(0,-.064,0)),add(p,(0,.057,0)),.047,'steel',ORANGE if j%2 else WHITE,7)
            if j:self.rod(at((j-1)*.1,0.),p,.008,GREY,'steel',5)
        for s in (-1,1):
            for j in range(5):
                y=2.11+.031*j
                self.pipe((s*1.584,y,.0),(s*1.584,y+.023,0),.082,'rattan',OAK,9,cap=False)

    def sorting(self):
        self.solid((0,.537,.0),(2.493,1.054,1.191))
        self.lod=FAR
        self.softbox((0,.893,0.),(2.507,.114,1.204),.034,ALU)
        self.box((0,.956,-.527),(2.456,.136,.094),HUB,'steel')
        for s in (-1,1):
            for t in (-1,1):
                self.pipe((s*1.134,.009,t*.491),(s*1.134,.868,t*.491),.048,'steel',TRIM,8)
            self.box((0,.262,s*.472),(2.377,.076,.059),GREY,'steel')
        self.lod=MID
        self.crate((-.591,.948,.034),1.117,.934,.158,'dcd9c5','plaster')
        self.crate((.364,.956,.046),.654,.87,.171,'5e9895')
        self.crate((-.631,.023,.0),.833,.807,.618,'52878d')
        self.crate((.457,.027,.0),.933,.755,.663,'9c6d39')
        # A small electronic produce scale beside the iced catch.
        self.softbox((.936,1.029,.102),(.433,.167,.579),.041,HUB)
        self.box((.933,1.134,.102),(.428,.057,.519),WHITE,'steel')
        self.pipe((1.039,1.,-.264),(1.039,1.557,-.264),.023,'steel',TRIM,7)
        self.softbox((1.041,1.553,-.253),(.406,.153,.108),.034,SLATE)
        self.blister(1.039,1.554,-.181,.361,.107,.049,'1f3331')
        self.lod=NEAR
        for j in range(4):self.plane(1.031+(j-1.5)*.07,1.564,-.173,.036,.041,'b3da85','lamp')
        for j in range(4):
            p=(-.994+j*.263,1.045+.008*j,-.314)
            catch(self,p,.694+.042*sin(j),(.112,0.,1.),RIGHT,j,False)
        for j in range(3):
            p=(.169+j*.173,1.088,.374)
            catch(self,p,.521,(-.083,0.,-1.),RIGHT,j+1,False)
        for j in range(17):
            x=-1.037+(j%6)*.181
            z=-.269+(j//6)*.286
            self.softbox((x,1.031+.012*sin(j),z),(.134,.096,.099),.021,'c1d4c7','porcelain')
        self.pipe((-1.162,.964,-.506),(-1.162,1.409,-.506),.021,'steel',HUB,9)
        self.hose([(-1.162,1.403,-.506),(-1.143,1.47,-.483),(-1.099,1.493,-.431),
                    (-1.016,1.489,-.368),(-.987,1.449,-.33),(-.983,1.379,-.324)],.021,HUB,'steel',3)


    def drying(self):
        self.solid((0,.619,.023),(2.387,1.253,1.573))
        self.lod=FAR
        for s in (-1,1):
            for t in (-1,1):
                self.rod((.991*s,.023,.693*t),(.991*s,1.166,-.644*t),.041,PINE,'wood',8)
                if s>0:self.rod((1.219*s,1.127,-.728*t),(-1.219*s,1.127,-.728*t),.033,OAK,'wood',7)
            self.box((s*.999,1.122,.0),(.081,.079,1.511),PINE,'wood')
            if s>0:self.rod((s*1.174,1.096,.0),(-s*1.184,1.096,.0),.044,OAK,'wood',7)
        for k in range(6):
            x=(k%3-1)*.796;z=(k//3-.5)*.763
            p=(x,1.153,z)
            tea=['617639','688949','617d3b','777d40','717b3c','5f7337'][k]
            self.lod=FAR
            self.pipe(p,(x,1.213,z),.358,'rattan',WICKER,15,.372)
            self.pipe((x,1.208,z),(x,1.232,z),.349,'rattan',tea,14)
            self.lod=MID
            self.pipe((x,1.213,z),(x,1.249,z),.373,'rattan',OAK,17,cap=False)
            self.pipe((x,1.238,z),(x,1.253,z),.377,'wood','986532',17,cap=False)
            for i in range(13):
                angle=2*pi*i/13
                px=x+.371*cos(angle);pz=z+.371*sin(angle)
                self.pipe((px,1.17,pz),(px,1.254,pz),.011,'rattan',BROWN,4,cap=False)
            self.lod=NEAR
            # Visible fresh leaves on a dense tea bed, in six natural tones.
            for j in range(73):
                angle=2.4*j+.073*k
                r=.296*sqrt(j/73.)
                anchor=(x+r*sin(angle),1.235+.022*sin(j*1.345),z+r*cos(angle))
                u=(.042*sin(angle*3.17),.016,.042*cos(angle*3.17))
                side=(u[2]*.513,.0,-u[0]*.513)
                top=add(anchor,(0.,.018,0))
                shade=tint(tea,.987+.421*sin(.859*j+1.24*k))
                self.face([sub(anchor,u),add(top,side),add(anchor,u),sub(top,side)],UP,'leaf',shade,axes=(RIGHT,FWD))

    def lifering(self,x,y,z,r):
        def row(a,b):
            q=r*(.767+.227*cos(b))
            ca=cos(a);sa=sin(a)
            normal=(ca*cos(b),sa*cos(b),sin(b))
            return ((x+q*ca,y+q*sa,z+r*.227*sin(b)),normal)
        for i,(u,v) in enumerate(pair(28)):
            c=CREAM if i%7 in (1,2) else 'ce4d27'
            for j,k in pair(7):
                pts,normals=zip(row(2*pi*u,2*pi*j),row(2*pi*u,2*pi*k),row(2*pi*v,2*pi*k),row(2*pi*v,2*pi*j))
                self.face(pts,normals,'steel',c,uv=[(u,j),(u,k),(v,k),(v,j)])

    def beach(self):
        self.solid((-.493,.992,.033),(1.103,1.997,1.396))
        self.solid((-.493,.487,.898),(.863,.932,.338))
        self.solid((.503,.722,-.253),(.229,1.521,.214))
        self.lod=FAR
        self.parasol(.503,-.253,3.592,1.297,PAINT,.53)
        self.lod=FAR
        red='c5492f'
        pale='e8decb'
        x=-.493
        self.box((x,1.744,.029),(1.016,.105,1.176),pale,'steel')
        self.softbox((x,2.163,-.123),(.718,.132,.687),.042,red,'steel')
        self.box((x,1.949,-.153),(.341,.421,.391),pale,'steel')
        self.beam((x,2.154,-.441),(x,2.794,-.586),.115,.683,'steel',red,RIGHT)
        for s in (-1,1):
            for t in (-1,1):
                self.rod((x+s*.532,.021,.725*t),(x+s*.388,1.761,.414*t),.049,pale,'steel',8)
            self.rod((x+s*.401,.041,1.093),(x+s*.401,1.79,.533),.04,red,'steel',8)
            self.rod((x+s*.401,1.753,.533),(x+s*.401,2.308,.533),.037,red,'steel',8)
            self.rod((x+s*.401,2.307,.533),(x+s*.401,2.307,-.492),.037,red,'steel',8)
            self.rod((x+s*.401,2.307,-.492),(x+s*.401,1.721,-.489),.037,red,'steel',8)
        self.lod=MID
        for j in range(6):
            y=.251+j*.268
            self.box((x,y,1.094-.306*y),(.816,.062,.165),pale,'steel')
        for s in (-1,1):
            self.rod((x+s*.479,.21,-.643),(x+s*.436,1.572,.464),.021,TRIM)
            self.rod((x+s*.476,.216,.63),(x+s*.432,1.592,-.462),.021,TRIM)
            self.box((x+s*.397,2.356,-.083),(.108,.081,.483),pale,'steel')
        self.pipe((.501,.013,-.251),(.501,.139,-.251),.323,'steel',ALU,12,.267)
        self.lifering(.108,1.168,.64,.33)
        self.lod=NEAR
        self.wire((-.313,1.674,.566),(.194,1.473,.636),.128,.011,pale,12,.044)
        # Stainless whistle, strapped radio and folded rescue towel.
        self.softbox((x-.16,2.268,.043),(.296,.103,.264),.047,'b38042','woven')
        self.box((x-.162,2.288,.155),(.284,.031,.073),WHITE,'woven')
        self.softbox((x+.209,2.346,-.121),(.119,.243,.082),.024,TRIM)
        self.rod((x+.226,2.452,-.129),(x+.232,2.621,-.193),.009,TRIM)
        self.blister(x+.209,2.407,-.076,.092,.044,.024,'87ada6','lamp')
        for i in range(4):self.plane(x+.209,2.288+.022*i,-.071,.073,.009,INK)
        pole=(-1.227,.025,-.893);tip=(-.916,2.413,-.472)
        self.rod(pole,tip,.027,ORANGE,'steel',8)
        self.pipe(tip,(-.889,2.618,-.435),.059,'steel',RED,9,.067)
        self.pipe(mid(pole,tip,.931),mid(pole,tip,.966),.078,'rattan',PINE,9)
        self.pipe(mid(pole,tip,.68),mid(pole,tip,.718),.063,'rattan',PINE,9)
        self.rod((-.995,1.742,-.553),(-1.013,1.714,-.604),.029,PINE,'rattan',6)
