extends RefCounted
# All new coordinates are in the shared four-metre survey. The runway
# occupies the dry strip between a flood embankment and the WESTERN edge
# of the rice beds. The water lane is wholly within the deep part of the
# lake and avoids both islands as well as the residential piers.
const EAST=preload("res://scripts/east29_sites.gd")
const LAND=4
const WATER=5
const ISLAND=6
const ISLE=Vector3(-1112,2.65,6608)
const COURT=Vector3(-994,2.684,6556)
const ISLE_BAY=Vector3(-994,2.65,6608)
const BASE=Vector3(5630,2.55,1812)
const PIER=Vector3(9728,181.708,-1848)
const MOORING=Vector3(9728,181.29,-1844)
const RUN=Vector2(10.8,233.)
const HOUSE=Vector3(5592,2.634,1982)
const HUT=Vector3(9720,181.708,-1919)
const WATER_LEVEL=181.
const FLOAT_Y=181.29
const PONT=181.708
const EAST_IDS=[141,142,143]
const LANE=Rect2(9208.,-1856.,1192.,100.)
const SAFE=Rect2(9260.,-1852.,1070.,88.)
const LIMIT=1280.
const RAIL=Vector3(5630,2.55,1982)

static func wet(x,z):
	return x>=LANE.position.x and x<=LANE.end.x and z>=LANE.position.y and z<=LANE.end.y

static func strip(x,z):
	return absf(x-BASE.x)<=RUN.x and absf(z-BASE.z)<=RUN.y

static func south(x,z):
	return absf(x-ISLE.x)<213. and absf(z-ISLE.z)<16.

static func bed(world,x,z):
	if south(x,z):return ISLE.y
	if absf(x-COURT.x)<40. and absf(z-COURT.z)<24.:return COURT.y
	if strip(x,z):return BASE.y
	if absf(z-1982.)<=20. and x>5580. and x<5620.:
		return lerpf(HOUSE.y,BASE.y,smoothstep(5612.,5620.,x))
	if wet(x,z):return FLOAT_Y
	var y=float(world.height(x,z))
	# Do not fly through the surface of a glacial lake. The surveyed wet
	# lane above is the only place equipped to handle a seaplane landing.
	if x>4096. and z< -1024. and world.land.get("marches"):
		y=maxf(y,world.land.marches.water_at(x,z))
	return y

static func runway(p):
	if south(p.x,p.z) and absf(p.y-ISLE.y)<2.1:return ISLAND
	if strip(p.x,p.z) and absf(p.y-BASE.y)<2.1:return LAND
	if wet(p.x,p.z) and absf(p.y-FLOAT_Y)<2.1:return WATER
	return -1

static func reserved(x,z,margin=.0):
	if absf(x-ISLE.x)<433.+margin and absf(z-ISLE.z)<36.+margin:return true
	if absf(x-COURT.x)<45.+margin and absf(z-COURT.z)<27.+margin:return true
	if absf(x-BASE.x)<19.+margin and absf(z-BASE.z)<398.+margin:return true
	if absf(x-5599.)<33.+margin and absf(z-1982.)<36.+margin:return true
	if absf(x-9728.)<15.+margin and absf(z+1903.)<57.+margin:return true
	return false

static func valid_pin(world,id):
	return (id>=0 and id<world.land.SITES.size()) or EAST.valid(id) or id in EAST_IDS

static func pin(world):
	var selected=int(world.selected)
	if world.get("airways") and world.airways.choice in [LAND,WATER,ISLAND]:
		return EAST_IDS[world.airways.choice-4]
	if world.get("east") and world.east.get("atlas") and EAST.valid(world.east.atlas.destination):
		return world.east.atlas.destination
	return selected

static func location(world,id):
	if id==143:return Vector2(ISLE.x,ISLE.z)
	if id==141:return Vector2(BASE.x,BASE.z)
	if id==142:return Vector2(MOORING.x,MOORING.z)
	if EAST.valid(id):return EAST.pos(id)
	return world.land.SITES[id]

static func port(world,pos):
	var target=pin(world)
	if target in EAST_IDS:return 4+EAST_IDS.find(target)
	if target>=31 and target<=34:return target-31
	if pos.x<4096. and pos.z<4096.:return -1
	if pos.x<1720. and pos.z>4096.:return ISLAND
	if EAST.valid(target) and EAST.zone(target)==5:return ISLAND
	if EAST.valid(target):return WATER if EAST.zone(target)==4 else LAND
	return WATER if pos.distance_squared_to(MOORING)<pos.distance_squared_to(RAIL) else LAND

static func skyline(x,z,y):
	# Main urban towers and the container cranes require more clearance
	# than the heightfield provides. Floor is softened at the edge of town.
	var city=maxf(absf(x-7008.)-712.,absf(z-1440.)-618.)
	if city<176.:y=maxf(y,239.-maxf(.0,city)*.72)
	if absf(x-9136.)<231. and absf(z-2368.)<248.:y=maxf(y,99.)
	if absf(x-9360.)<351. and absf(z-3008.)<381.:y=maxf(y,164.)
	return y

static func ceiling(p):
	# Only the high alpine skyline needs a higher oxygen ceiling. Never
	# clamp an aircraft already above the falling ceiling down in one step.
	var across=smoothstep(3328.,4200.,p.x)
	var north=1.-smoothstep(-1536.,-336.,p.z)
	return lerpf(690.,LIMIT,across*north)
