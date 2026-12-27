"""Check access from the plot boundary to visitor and staff positions."""
from collections import deque
from math import floor,ceil
from east30_landmarks import GROUPS

def walk(site,additional=(),radius=.36):
    # Conservatively sweep a 72 cm square with 1.84 m headroom on the
    # flat floor and deck. Include the approach outside the plot.
    step=.1
    hw=ceil((site.w*.5+1.7)/step)
    hd=ceil((site.d*.5+1.7)/step)
    w=hw*2+1
    d=hd*2+1
    blocked=bytearray(w*d)
    def index(x,z):return hw+round(x/step)+w*(hd+round(z/step))
    for x,y,z,sx,sy,sz in site.solids:
        if y+sy*.5<=.131 or y-.5*sy>1.967:continue
        left=max(0,hw+ceil((x-sx*.5-radius)/step))
        right=min(w,hw+floor((x+sx*.5+radius)/step)+1)
        lo=max(0,hd+ceil((z-sz*.5-radius)/step))
        hi=min(d,hd+floor((z+sz*.5+radius)/step)+1)
        for j in range(lo,hi):
            blocked[w*j+left:w*j+right]=bytes([1])*(right-left)
    blocked[:w]=blocked[-w:]=bytes([1])*w
    for j in range(d):blocked[w*j]=blocked[w*j+w-1]=1
    x,_,z=site.spec.entry
    start=index(x,z)
    assert not blocked[start],(site.kind,'door')
    pending=deque([start])
    blocked[start]=2
    while pending:
        p=pending.popleft()
        for q in [p-1,p+1,p-w,p+w]:
            if not blocked[q]:
                blocked[q]=2
                pending.append(q)
    targets=[(v[0],v[2])for v in (site.spec.visitor,site.spec.npc)if any(v)]
    targets+=list(additional)
    for x,z in targets:
        state=blocked[index(x,z)]
        assert state==2,(site.kind,(x,z),'blocked' if state else 'disconnected')
    return len(targets)

def test():
    extra={
        'onsen':[(10.18,-5.49),(10.947,-.113),(8.286,10.261),(-10.321,.189),(-10.318,-7.889),(-2.13,-10.01),(-2.096,6.796)],
        'porcelain':[(-11.2,-6.5),(8.49,8.73),(0.,-10.26)]+
                    [(s*(7.142+i*5.297),-2.097+i*2.514)for i in range(3)for s in [-1,1]],
        'observatory':[(5.12,7.13),(9.701,5.355),(7.238,.86),(-4.,2.82),(-10.203,-2.288)],
        'kiln':[(4.184,13.869),(3.812,8.56),(-6.416,13.32),(7.624,12.618),(7.614,5.93),(-4.171,-8.4)],
    }
    passed=0
    for factory in GROUPS.values():
        for site in factory():
            count=walk(site,extra.get(site.kind,[]))
            print(site.kind,count)
            passed+=count
    print("HILLS_ACCESS",passed,'routes clear')
if __name__=='__main__':test()
