"""Rebuild the offline road book from the game's survey and screenshots.
Supply a directory with the PNGs from --verify=sunshots to refresh photos.
With no arguments this only updates the page and the route data."""
import sys, re, json, math, subprocess
from pathlib import Path

root=Path(__file__).resolve().parents[1]
src=root/"assets/sunroad"
shots=root/"docs/roadshots"
out=root/"docs/日原骑行图册.html"
if len(sys.argv)>1:
    shots.mkdir(exist_ok=True)
    for name in [*(f"stop{i:02d}" for i in range(17)), "post","whale","seaway","drive","beacon","chart"]:
        base=src/"relief.land" if name=="chart" else Path(sys.argv[1])/(name+".png")
        subprocess.run(["ffmpeg","-v","error","-i",str(base),"-frames:v","1","-q:v","4" if name=="chart" else "3","-y",str(shots/(name+".jpg"))],check=True)
gd=(root/"scripts/sun_stops.gd").read_text(encoding="utf-8")
stops=[]
keys={}
for name,x,y,z,note in re.findall(r'\["([^"]+)",Vector3\((\d+),(\d+),(-?\d+)\),"([^"]+)"\]',gd):
    x,y,z=map(int,(x,y,z))
    keys[x,z]=len(stops)
    stops.append([name,x-14336,z+4096,y,note])
edges=[]
for road in json.loads((src/"roads.trail").read_text(encoding="utf8"))["roads"]:
    if road["id"]=="7":continue
    path=[]
    start=-1
    for x,y,z in road["points"]:
        path.append((x,y,z))
        if (x,z) not in keys:continue
        current=keys[x,z]
        if start!=-1:
            distance=sum(math.dist(a,b) for a,b in zip(path,path[1:]))
            points=[[round(a-14336),round(c+4096)] for a,b,c in path[:-1:4]]+[stops[current][1:3]]
            edges.append([start,current,round(distance),points])
        start=current
        path=path[-1:]
assert len(stops)==17 and len(edges)==27
data=json.dumps(dict(stops=stops,edges=edges),ensure_ascii=False,separators=(",",":"))
page=Path(__file__).with_suffix(".html").read_text(encoding="utf8")
out.write_text(page.replace("/*SURVEY*/null",data),encoding="utf8")
print("Saved",out)
