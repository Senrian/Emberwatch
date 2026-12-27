"""Six original ink landscapes shared by homes and the riverside gallery.
Coordinates are relative to a frame, layered behind any visitor photographs.
"""
from east29_structures import *

def print_scene(a,p,w,h,style,thickness=.021):
    x,y,z=p
    def at(u,v,l):return (x+(u-.5)*w,y+(v-.5)*h,z+l*thickness)
    def poly(vertices,layer,c):
        a.face([at(u,v,layer) for u,v in vertices],FWD,'paper',c)
    def rectangle(u,v,s,t,layer,c):
        a.plane(*at(u,v,layer),s*w,t*h,c,'paper')
    def ink(u,v,r,s,l,c,n=11):
        poly([(u+r*cos(2*pi*i/n),v+s*sin(2*pi*i/n)) for i in range(n)],l,c)
    def brush(u,v,q,b,g,t,l,c):
        p=unit((v-b,q-u,0))
        poly([(u+g*p[0],v+g*p[1]),(q+t*p[0],b+t*p[1]),(q-t*p[0],b-t*p[1]),(u-g*p[0],v-g*p[1])],l,c)
    def birds(u,v):
        for j in range(4):
            px=u+j*.049;py=v+.074*sin(j*.941)
            brush(px-.022,py+.021,px,py,.001,.007,.854,'4a4942')
            brush(px,py,px+.017,py+.019,.007,.001,.854,'4a4942')
    def skiff(u,v,red):
        poly([(u-.084,v+.022),(u+.083,v+.017),(u+.071,v),(u-.063,v)],.773,'433c31')
        brush(u+.022,v+.023,u+.013,v+.284,.004,.002,.79,'504335')
        poly([(u+.01,v+.267),(u+.01,v+.058),(u-.069,v+.053),(u-.059,v+.138)],.804,red)
        poly([(u+.027,v+.196),(u+.078,v+.056),(u+.029,v+.061)],.824,'f7ebc8')
    palette=[
        ('e7dcb6','b4b8a3','829989','526f6a','779098'),
        ('b8caca','a2abad','76949e','34555e','648f90'),
        ('e0b48b','b09777','948265','675f4e','9d9570'),
        ('e9d7b3','acb496','7a9985','36564e','789398'),
        ('efdfc0','d0c4ae','c9b89f','8b8c72','93a398'),
        ('c29b80','996e58','76645c','424e50','667577')][style]
    dark='303f3e'
    rectangle(.5,.5,1.,1.,0.,palette[0])
    pos=(.238,.682,.287,.733,.804,.372)[style]
    rx=.116*min(w,h)/w
    ink(pos,.756,rx,rx*w/h,.119,('d66e42','f7e4c0','e57b48','eee3b3','d86542','e5aa63')[style],23)
    for j,c in enumerate(palette[1:4]):
        def ridge(t):
            d=.139*sin(t*7.913+.833*j+style)+.079*sin(t*18.7+style*4.262+j*.718)+.032*sin(t*31.619+j+style)
            return max(.043,(.627-.16*j+d)*(.482 if style==4 else 1.))
        for t,u in pair(24):poly([(t,.001),(t,ridge(t)),(u,ridge(u)),(u,.001)],.19+j*.093,c)
    rectangle(.5,.133,.998,.265,.425,palette[-1])
    for j in range(11):
        rectangle(.5+.379*cos(j*7.419+style),.027+.021*j,.084+.111*abs(cos(j*1.821)),.005,.457,'ddcfad')
    if style==0:
        for i in range(3):
            px=.174+.212*i
            for u,v in pair(10):
                def arch(t):
                    xx=px+.107*cos(t*pi)
                    return [(xx,.248+.198*sin(t*pi)),(xx,.507-.964*(xx-.392)**2)]
                pa,pb=arch(u);pc,pd=arch(v)
                poly([pa,pb,pd,pc],.52,'485455')
            for k in range(5):
                xx=px+(k-2)*.043
                rectangle(xx,.531-.964*(xx-.392)**2,.009,.053,.558,'313d3a')
            brush(px-.107,.557-.964*(px-.499)**2,px+.107,.557-.964*(px-.285)**2,.006,.006,.591,dark)
        birds(.599,.789)
        skiff(.788,.103,'b46a4f')
    if style==1:
        skiff(.296,.146,'c97043')
        skiff(.531,.111,'944d34')
        birds(.244,.751)
    if style==2:
        for j in range(5):
            r=.126-.013*j;yy=.267+.102*j
            rectangle(.68,yy,r*1.21,.109,.548,'cda578')
            for i in (-1,0,1):rectangle(.68+i*r*.398,yy,.016,.078,.577,'734b37')
            poly([(.68-r,yy+.042),(.68,yy+.126),(.68+r,yy+.042)],.616,dark)
            for s in (-1,1):
                brush(.68+s*r*.864,yy+.058,.68+s*r*1.142,yy+.094,.016,.001,.637,dark)
        rectangle(.68,.839,.013,.154,.719,dark)
        birds(.297,.665)
    if style==3:
        for j in range(4):
            px=.18+j*.181
            py=.264+.057*(j%2)
            rectangle(px,py+.062,.182,.199,.517,'e5debe')
            poly([(px-.114,py+.139),(px-.081,py+.224),(px+.089,py+.224),(px+.116,py+.139)],.609,dark)
            rectangle(px,py+.033,.062,.122,.67,'664e39')
            for k in (-1,1):
                rectangle(px+k*.061,py+.074,.024,.051,.67,'526465')
            ink(px+.042,py+.113,.009,.021,.741,'b74325',7)
        skiff(.814,.079,'d5bc91')
    if style==4:
        branch=[(.069,.043),(.171,.271),(.213,.439),(.462,.627),(.547,.731),(.739,.834)]
        for j,(u,v) in enumerate(branch[1:]):
            brush(*branch[j],u,v,.026-.004*j,.018-.004*j,.62,dark)
            for s in (-1,1):
                q=u+.077*s;b=v+.13
                brush(u,v,q,b,.008,.002,.68,dark)
                for i in range(5):
                    aa=2*pi*i/5.
                    ink(q+.019*cos(aa),b+.016*sin(aa),.015,.012,.718,'a84539' if s<0 else 'bb6052',5)
                ink(q,b,.008,.007,.789,'e5c379',5)
    if style==5:
        for j in range(6):
            u=.577+.069*j
            height=.223+.151*(1.+cos(j*5.363))
            brush(u,.216,u,.237+height,.008,.002,.561,dark)
            for k in range(4):
                v=.246+height*(.116+.221*k)
                poly([(u-.068+k*.009,v),(u+.068-k*.009,v),(u,v+height*.442)],.632,dark)
        birds(.116,.662)
    rectangle(.08,.092,.028,.083,.92,'95351e')
    for j in range(2):rectangle(.08,.079+.024*j,.016,.007,.99,'e9c397')
