extends RefCounted
# A small player-relative field for bent stems. Cell centres snap to the
# same world grid while the player moves. Stamps fade in simulation time
# and the original wind and standing pose come back beneath the wake.
const SIDE=144
const DENSITY=6.
const LIMIT=108
const INTERVAL=.108
const REACH=12.
var pixels=PackedByteArray()
var sheet=Image.new()
var texture:ImageTexture
var mats
var active=false
var origin=Vector2.INF
var marks=[]
var newest={}
var sample_at=-1.
var last=.0
var previous=Vector3.INF

func _init(kit):
	mats=kit.soft
	pixels.resize(SIDE*SIDE)
	pixels.fill(0)
	sheet.set_data(SIDE,SIDE,false,Image.FORMAT_R8,pixels)
	texture=ImageTexture.create_from_image(sheet)
	for mat in mats:mat.set_shader_parameter("passage_field",texture)

func _clear():
	marks.clear()
	newest.clear()
	previous=Vector3.INF
	origin=Vector2.INF
	if active:
		active=false
		for mat in mats:mat.set_shader_parameter("passage_grid",Vector3.ZERO)

func _stamp(key:int,p:Vector3,radius:float,weight:float,life:float,time:float):
	var point=Vector2(p.x,p.z)
	var last_mark=newest.get(key)
	if last_mark and last_mark.point.distance_squared_to(point)<.041:
		last_mark.time=time
		return
	var mark={"point":point,"radius":radius,"weight":weight,"time":time,"life":life,"key":key}
	marks.append(mark)
	newest[key]=mark

func _animal(z,p:Vector3,t:float,small:bool=false):
	if not z or z.dead or z.raid or z.lift>.16 or z.pos.distance_squared_to(p)>REACH*REACH:return
	if small and z.depth>.06:return
	var r=clampf(z.radius+.327,.37,.91)
	_stamp(z.node.get_instance_id(),z.pos,r,.78 if small else .62,2.81 if small else 3.71,t)

func sample(p:Vector3,land,fast:bool):
	if fast:
		if active:_clear()
		return
	var clock=land.g.get("clock_s")
	var t=float(clock) if clock!=null else Time.get_ticks_msec()*.001
	var jump=previous.distance_squared_to(p)>64. or t<last
	if not jump and t<sample_at:return
	if jump:_clear()
	sample_at=t+INTERVAL
	last=t
	var animals=land.world.get("wildlife")
	if animals:
		if animals.get("targets"):
			for z in animals.targets:_animal(z,p,t)
		if animals.get("rider_ctrl"):
			var companion=animals.rider_ctrl.mount
			if companion:_animal(companion,p,t)
		var folk=animals.get("riverfolk")
		if folk:
			for z in folk.actors:_animal(z,p,t,true)
			if folk.food_patch and folk.food_at.distance_squared_to(p)<REACH*REACH:
				_stamp(-2,folk.food_at,.63,.98,3.2,t)
	if absf(p.y-land.height(p.x,p.z))<.31:
		if previous.is_finite():
			var dist=previous.distance_to(p)
			if dist>.56 and dist<3.7:
				var n=ceili(dist/.47)
				for i in range(1,n):
					_stamp(-1,previous.lerp(p,float(i)/n),.419,.52,3.81,t)
		_stamp(-1,p,.451,.59,3.81,t)
	if not jump and p.distance_squared_to(previous)<.001 and marks.size()<=1 and active and newest.has(-1):
		previous=p
		return
	previous=p
	while marks.size()>LIMIT:
		var old=marks.pop_front()
		if newest.get(old.key)==old:newest.erase(old.key)
	var corner=(Vector2(p.x,p.z)*DENSITY).floor()-Vector2.ONE*(SIDE*.5)
	pixels.fill(0)
	for i in range(marks.size()-1,-1,-1):
		var mark=marks[i]
		var delta=t-mark.time
		var cell=mark.point*DENSITY-corner
		if delta>mark.life or cell.x< -6. or cell.y< -6. or cell.x>SIDE+6. or cell.y>SIDE+6.:
			if newest.get(mark.key)==mark:newest.erase(mark.key)
			marks.remove_at(i)
			continue
		var strength=mark.weight*(1.-smoothstep(.09,mark.life,delta))*255.
		var r=mark.radius*DENSITY
		var inv=1./(r*r)
		for z in range(maxi(0,floori(cell.y-r)),mini(SIDE,ceili(cell.y+r))):
			var y=z+.5-cell.y
			var j=z*SIDE
			for x in range(maxi(0,floori(cell.x-r)),mini(SIDE,ceili(cell.x+r))):
				var u=x+.5-cell.x
				var a=1.-minf(1.,(u*u+y*y)*inv)
				if a>0.:pixels[j+x]=maxi(pixels[j+x],roundi(strength*a*a*(3.-2.*a)))
	if marks.is_empty():
		if active:_clear()
		return
	sheet.set_data(SIDE,SIDE,false,Image.FORMAT_R8,pixels)
	texture.update(sheet)
	if corner!=origin or not active:
		var grid=Vector3(corner.x/DENSITY,corner.y/DENSITY,DENSITY/SIDE)
		for mat in mats:mat.set_shader_parameter("passage_grid",grid)
	origin=corner
	active=true
