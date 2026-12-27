extends RefCounted
# A single local wear field follows the nearest community. At 25 cm pitch,
# even a one-person trail has a centre and two fading verges. No ground
# decals, depth offsets or full-map per-footprint raster are needed.
const Routes=preload("res://scripts/village_routes.gd")
const CELLS=448
const STEP=.25
const METRES=CELLS*STEP
var h
var ground
var current=-1
var centre=Vector2.INF
var image=Image.create(CELLS,CELLS,true,Image.FORMAT_R8)
var map
var homes={}

func _init(host):
	h=host
	ground=h.w.land.ground
	for house in h.art.houses.homes+h.art.lodges.homes:
		if not homes.has(house.id):homes[house.id]=[]
		homes[house.id].append(house)
	image.fill(Color.BLACK)
	map=ImageTexture.create_from_image(image)
	ground.set_shader_parameter("footpaths",map)
	stop()

func stop():
	current=-1
	centre=Vector2.INF
	ground.set_shader_parameter("town",Vector3(0.,0.,.0))

func paint(a,b,wide=.51,curve=.0):
	var length=a.distance_to(b)
	if length<.5 or length>59.:return
	var aside=(b-a).orthogonal().normalized()
	var steps=ceili(length*3.7)
	var bounds=Rect2i(1,1,CELLS-2,CELLS-2)
	for j in steps+1:
		var f=float(j)/steps
		var arc=sin(f*PI)*(curve+.151*sin(f*8.6+current*.97))
		var world=a.lerp(b,f)+aside*arc
		var q=Vector2i((world-centre)/STEP+Vector2.ONE*(CELLS/2))
		var r=clampi(roundi(wide*(1.+.193*sin(f*10.3+a.x*.17+.21*a.y))/STEP),1,6)
		var rect=Rect2i(q-Vector2i.ONE*r,Vector2i.ONE*(2*r+1))
		rect=rect.intersection(bounds)
		if rect.has_area():image.fill_rect(rect,Color.WHITE)

func select(id):
	if id==current:return
	if id<0 or not Routes.ROUTES.has(id):
		stop()
		return
	current=id
	var site=h.sites[id]
	var xy=Callable(h.w,"xy")
	var shop=xy.call(site.ramp)
	centre=shop
	var hearth=shop
	if id>=35 and id<=50:
		centre=xy.call(site.center)
		hearth=h.w.land.SITES[id]+Vector2(0.,.45)
		var arrival=h.art.lanes.arrival(id)
		paint_external(shop,hearth,xy.call(arrival.pos),id)
	else:
		image.fill(Color.BLACK)
		var entrance=xy.call(site.frame*Vector3(0,0,6.4))
		paint(shop,entrance,.67,.0)
		hearth=entrance
	for road in Routes.ROUTES[id]:
		var p=Vector2(road.x,road.y)
		var q=Vector2(road.z,road.w)
		paint(p,q,.273)
		if minf(p.distance_to(hearth),q.distance_to(hearth))<6.57:
			paint(p if p.distance_to(hearth)<q.distance_to(hearth) else q,hearth,.406,.38)
	for house in homes.get(id,[]):
		var a=xy.call(house.door)
		var b=xy.call(house.door+house.tr.basis.z*2.11)
		var best=b.distance_to(hearth)
		var target=hearth
		for route in Routes.ROUTES[id]:
			var stroke=Geometry2D.get_closest_point_to_segment(b,Vector2(route.x,route.y),Vector2(route.z,route.w))
			var weight=b.distance_to(stroke)*1.28
			if weight<best and weight<13.:
				best=weight
				target=stroke
		if best>34.:continue
		paint(a,b,.45)
		paint(b,target,.45,clampf(best/13.,.12,1.33)*sin(a.x+a.y))
	image.generate_mipmaps()
	map.update(image)
	ground.set_shader_parameter("town",Vector3(centre.x,centre.y,1./METRES))

func paint_external(shop,heart,entry,id):
	image.fill(Color.BLACK)
	paint(shop,heart,.86,.56*sin(id))
	paint(heart,entry,.62,.35)
	paint(shop,entry,.513,-.56)

func worn(x,z):
	if current<0:return false
	var diff=Vector2(x,z)-centre
	if maxf(absf(diff.x),absf(diff.y))>METRES*.479:return false
	var p=Vector2i(diff/STEP+Vector2.ONE*(CELLS/2))
	return image.get_pixelv(p).r>.28
