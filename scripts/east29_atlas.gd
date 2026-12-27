extends RefCounted
const Sites=preload("res://scripts/east29_sites.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
var world
var east
var w
var g
var atlas
var active=false
var selected=0
var destination=-1
var chart={}
var section=0
func _init(parent):
	east=parent
	w=parent.w
	g=w.g
	prepare()
	var bytes=FileAccess.get_file_as_bytes("res://assets/east29/estuary.land")
	atlas=ImageTexture.create_from_image(Image.create_from_data(1792,1024,false,Image.FORMAT_RGB8,bytes))
	world=preload("res://scripts/world_map.gd").new(self)

func show(here=false):
	active=true
	w.hamlets.book.active=false
	w.isles.chart=false
	w.mail.chart_open=false
	w.rescue.chart=false
	var p=w.xy(g.player.position)
	var id=Sites.closest(p) if here and Plan.here(p.x,p.y) else Sites.FIRST
	choose(destination-Sites.FIRST if Sites.valid(destination) else id-Sites.FIRST)

func choose(j):
	selected=clampi(j,0,Sites.TOWNS.size()-1)
	section=Sites.zone(selected+Sites.FIRST)

func link(s):
	if world.action(s):return true
	if s=="wild_estuary":
		w.logtab=false
		world.change_tab(1 if active else 2)
		return true
	if s=="wild_service":
		bus_layer=not bus_layer
		return true
	if not active:return false
	if s.begins_with("wild_sea_"):
		choose(int(s.get_slice("_",2)))
	elif s.begins_with("wild_zone_"):
		choose(Sites.SECTIONS[int(s.get_slice("_",2))])
	elif s=="wild_cruise":
		w.travel(selected+Sites.FIRST)
	elif s=="wild_stroll":
		w.travel(selected+Sites.FIRST,true)
	elif s=="wild_stroll_pin":
		world.clear_pin()
		east.walks.goal=-1 if east.walks.goal==selected+Sites.FIRST else selected+Sites.FIRST
		destination=-1
		w.selected=-1
		w.mail.guide=-1
		g.save()
	elif s=="wild_track":
		east.walks.goal=-1
		destination=-1 if selected+Sites.FIRST==destination else selected+Sites.FIRST
		w.selected=-1
		w.mail.guide=-1
		g.save()
	elif s=="wild_north":
		active=false
	else:return false
	return true

func key(code):
	return world.key(code)

func draw(u):
	world.draw(u)

const SERVICES=[Color("81edb0"),Color("ffd778"),Color("8bc9ff"),Color("6eeee8"),Color("eca68b"),Color("bdb5f1"),Color("63c899"),Color("f6a7bb"),Color("c7df6a"),Color("87f7e7"),Color("f2b068"),Color("f4d9a4"),Color("b9cffa")]
var bus_layer=false
var services=[]
var by_site={}
var terminal={}
var depot={}

func prepare():
	var asset=east.county.routes if east.county else load("res://assets/east29_traffic/corridors.res")
	for n in range(101,114):
		if not asset.has_meta("line_%d"%n):continue
		var line=asset.get_meta("line_%d"%n)
		var points=PackedVector2Array()
		var last_point=Vector2(-1.e5,0.)
		for p in line.points:
			if p.distance_squared_to(last_point)<9.*9.:continue
			points.append(p)
			last_point=p
		var names=[]
		var seen={}
		for s in line.stops:
			if s.reverse:continue
			if s.site==-1:
				terminal[s.name]=[n,s.p]
				depot[n]=s.name
			else:
				if not by_site.has(s.site):by_site[s.site]=[]
				if not seen.has(s.site):by_site[s.site].append([n,s.p,line.title])
				seen[s.site]=true
			names.append(s.name)
		services.append({"points":points,"stops":line.stops,"title":line.title,"names":names})
