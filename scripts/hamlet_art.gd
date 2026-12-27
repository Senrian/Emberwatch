extends RefCounted
const Sites=preload("res://scripts/village_sites.gd")
const DARK="382c27"
const PINE="976744"
const IRON="495354"
const MILK="e8dcc2"
const COPPER="be854b"
var w
var k
var sites={}
var scenery
var trade
var houses
var lodges
var lanes

func _init(world):
	w=world
	k=w.places.k
	scenery=preload("res://scripts/hamlet_garden.gd").new(w)
	trade=preload("res://scripts/hamlet_shop.gd").new(w)
	houses=preload("res://scripts/hamlet_houses.gd").new(w)
	lanes=preload("res://scripts/village_lanes.gd").new(self)
	for id in Sites.DIRECTORY:build(id)
	k.at()
	lodges=preload("res://scripts/houses29_lodge.gd").new(w,houses)

func site_point(tr,offset):
	var pt=tr*Vector3(offset.x,0,offset.y)
	pt.y=w.height(pt.x,pt.z)
	return pt

func ground(p,yaw,x,z):
	var q=p+Vector3(x,0,z).rotated(Vector3.UP,yaw)
	return w.height(q.x,q.z)

func level(p,yaw,a,b):
	var low=p.y
	var high=p.y
	for x in [-a,0.,a]:
		for z in [-b,0.,b]:
			var y=ground(p,yaw,x,z)
			low=minf(y,low)
			high=maxf(y,high)
	return Vector2(low,high)

func flush(range_m):
	var start=w.root.get_child_count()
	k.flush()
	for i in range(start,w.root.get_child_count()):
		var obj=w.root.get_child(i)
		obj.visibility_range_end=range_m
		obj.visibility_range_end_margin=14.

func build(id):
	var info=Sites.DIRECTORY[id]
	var layout=Sites.layout(id,w.land)
	var t=layout[0]
	var frame=Transform3D(Basis(Vector3.UP,t.z),Vector3(t.x,0,t.y))
	var shop=site_point(frame,layout[1])
	var yaw=t.z+atan2(-layout[1].x,-layout[1].y)
	var cold=info[6] in ["冰湖","冰脊","雪林"] or id in [9,29,38]
	var seaside=info[6] in ["海岬","芦岸"] or id in [25,26,27]
	var trim=info[5]
	k.region=47000+id
	var heights=level(shop,yaw,1.87,1.14)
	shop.y=heights.y+.096
	k.at(shop,yaw)
	var base=k.frame
	var ramp=work_floor(heights.x,id)
	w.places.footprint(shop,2.65)
	var job=trade.fit(id,info,cold)
	var origin=frame.origin
	origin.y=w.height(origin.x,origin.z)
	sites[id]={"id":id,"info":info,"frame":base,"center":origin,"bench":base*Vector3(0,.92,.46),"stand":base*Vector3(0,0,1.32),"ramp":ramp,"props":job,"light":null}
	flush(129.)
	# Respect the snow town's protected gate, the active siege yard, the
	# lift machinery, the shrine and the valley bridge's turning circle.
	var count=1 if id in [1,6,8,11,15,16,17,23,24,25,26,27,28,29,30,52,54,56] else 2
	if id in [19,12]:count=0
	for j in count:
		var spot=layout[2+j]
		var pt=site_point(frame,spot)
		var facing=t.z+atan2(-spot.x,-spot.y)+.132*sin(id*5+j)
		if id in [31,32,33,34]:facing=t.z+PI-.17*signf(spot.x)
		w.places.footprint(pt,3.86)
		houses.cottage(pt,facing,id,j,cold,seaside,trim)
	if id>=35 and id<=50:
		var inn=site_point(frame,Vector2(-signf(layout[1].x)*12.,9.))
		k.region=id
		w.places.lodge(inn,atan2(origin.x-inn.x,origin.z-inn.z),id%3,cold)
		flush(390.)
		k.region=47000+id
		lanes.street(id,cold,seaside,trim)
	flush(376.)
	var scenic=site_point(frame,layout[4])
	scenery.garden(id,scenic,frame,layout[4],info,base)
	flush(255.)

func work_floor(low,id):
	var tr=k.frame
	var height=maxf(.17,tr.origin.y-low+.18)
	k.b(Vector3(0,-height*.5-.065,0),Vector3(3.66,height,2.26),"8d8173","block")
	k.solid(Vector3(0,-height*.5,0),Vector3(3.68,height,2.28))
	for i in 12:
		k.b(Vector3(0,-.036,-1.067+i*.194),Vector3(3.79,.072,.187),PINE if i%3 else "885c42","boards")
	for s in [-1.,1.]:
		k.b(Vector3(s*1.852,-.073,0),Vector3(.11,.147,2.36),DARK,"boards")
		for j in [-1.,1.]:
			k.b(Vector3(s*1.854,.003,j*1.01),Vector3(.039,.013,.039),IRON,"steel","pipe")
	# Join a high side of a river terrace with a walkable inclined landing.
	var end=1.97
	var drop=tr.origin.y-ground(tr.origin,tr.basis.get_euler().y,0.,end)
	while drop>(end-1.136)*.58 and end<4.75:
		end+=.34
		drop=tr.origin.y-ground(tr.origin,tr.basis.get_euler().y,0.,end)
	drop=maxf(.04,drop)
	var start=Vector3(0,0,1.14)
	var finish=Vector3(0,-drop,end)
	var tilt=Vector3(atan2(drop,end-1.14),0,0)
	var mid=(start+finish)*.5-Vector3.UP*.055
	var length=start.distance_to(finish)
	k.solid(mid,Vector3(1.75,.115,length),null,tilt)
	var n=ceili(length/.191)
	for j in n:
		k.b(start.lerp(finish,(j+.5)/n)-Vector3.UP*.056,Vector3(1.75,.112,length/n-.006),PINE,"boards","box",tilt)
	return tr*finish
