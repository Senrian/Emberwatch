"""Validate walkable approaches for a 0.72 m wide, 1.84 m tall visitor."""
from collections import deque
from math import ceil,floor
from east29_buildings import GROUPS
from east29_structures_landmarks import GROUPS as CIVIC
from east29_structures_specs import HOME

STEP=.1
RADIUS=.36

def routes(site,deck=False):
    raised=177.58 if deck else 0.
    # Fill an obstacle map in local coordinates. Steps below 13 cm allow
    # crossing door sills and kerbs and do not close an otherwise open path.
    w=int(site.w/STEP)+1;d=int(site.d/STEP)+1
    cells=bytearray(w*d)
    def index(x,z):
        return round(x/STEP)+w//2+(round(z/STEP)+d//2)*w
    boxes=site.solids[:]
    if site.kind=='home':
        for side in (-1,1):boxes.append((side*1.249,1.444,1.146,.073,2.644,1.246))
    for x,y,z,sx,sy,sz in boxes:
        if y+.5*sy<=raised+.13 or y-.5*sy>raised+1.97:continue
        left=max(0,w//2+ceil((x-sx*.5-RADIUS)/STEP))
        right=min(w,w//2+floor((x+sx*.5+RADIUS)/STEP)+1)
        back=max(0,d//2+ceil((z-sz*.5-RADIUS)/STEP))
        front=min(d,d//2+floor((z+sz*.5+RADIUS)/STEP)+1)
        span=b'\1'*(right-left)
        for j in range(back,front):cells[w*j+left:w*j+right]=span
    for j in range(d):
        cells[w*j]=1
        cells[w*j+w-1]=1
    cells[:w]=b'\1'*w
    cells[-w:]=b'\1'*w
    x,_,z=(-19.019,177.68,-4.35) if deck else site.spec.entry
    src=index(x,z)
    assert not cells[src],(site.kind,'entrance obstructed')
    cells[src]=2
    q=deque([src])
    while q:
        pt=q.popleft()
        for v in (pt+1,pt-1,pt-w,pt+w):
            if cells[v]==0:
                cells[v]=2
                q.append(v)
    def goal(name,x,z):
        return (name,(x,0,z))
    points=[]
    if site.spec.visitor[1] and site.kind!="market":
        points+=[('visitor',site.spec.visitor),('clerk',site.spec.npc)]
    if site.kind=='home':
        points.extend((k,HOME[k]) for k in ('door','bed_spot','stove_spot','table_spot'))
        points+= [goal('switch',1.783,.906),goal('TV',0,-7.68)]
    elif site.kind=='twins':
        if deck:
            points+=[goal('return',-19.019,-4.35),goal('telescope',-12.289,1.74)]
            points.extend(goal('guardrail',x,z) for x in (-10.2,-27.82) for z in (3.516,-10.6))
            assert cells[index(-19.019,6.5)]==0,'unguarded sky terrace'
        else:points+= [goal('lift',0,-5.26),goal('desk',-8.234,5.71)]
    elif site.kind=='culture':
        points.extend(goal('photo'+str(i+1),-9.+3.6*i,-11.7) for i in range(6))
        points+=[goal('piano',13.84,-2.46),goal('books',-19.37,-5.816),goal('desk',-8.677,9.918)]
    elif site.kind=='arena':
        points.extend(goal('basket',s*12.425,0) for s in (-1,1))
        points+=[goal('balls',8.65,8.23),goal('half-court',0,0),goal('scoreboard',0,-13.17)]
    elif site.kind=='court':
        points.extend(goal('basket',s*12.425,0) for s in (-1,1))
        points+=[goal('half-court',0,0),goal('back gate',0,-13.)]
    elif site.kind=='market':
        for s in (-1,1):
            for z in (7.112,2.418,-2.418,-7.112):
                points+=[goal('clerk',5.961*s,z),goal('visitor',3.541*s,z)]
        points.append(goal('back gate',0,-12.))
    elif site.kind=='warehouse':
        points.extend(goal('loading aisle',s*13.,-8.) for s in (-1,1))
    elif site.kind=='containers':
        points.extend(goal('lateral alley',s*x,z) for s in (-1,1) for x,z in ((17.5,2.43),(17.5,-5.41)))
        points.append(goal('rear access',0,-12.3))
    for name,(x,_,z) in points:
        assert cells[index(x,z)]==2,(site.kind,site.variant,name,x,z,'blocked' if cells[index(x,z)]==1 else 'unreachable')
    return len(points)

def test():
    n=0
    for factory in [*GROUPS.values(),*CIVIC.values()]:
        for part in factory():
            if not part.spec.accessible and part.kind!='containers':continue
            passed=routes(part)
            if part.kind=="twins":passed+=routes(part,True)
            print(part.kind,part.variant,passed)
            n+=passed
    print('EAST_ACCESS',n,'walkable destinations')

if __name__=='__main__':test()
