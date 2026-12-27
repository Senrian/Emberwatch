extends RefCounted
# The seven posts face different reaches of the White Hart. The water
# is moving, so use rooted reeds instead of the flowers from the lakes.
const Herb=preload("res://scripts/understory_meshes.gd")
const Plant=preload("res://scripts/garden29_fields.gd")
const POSTS=[51,52,53,54,55,56,57]
const WILLOW=preload("res://assets/understory/willow1.res")
const WILLOWS={52:[-9.3],53:[-16.,-8.3,7.4],55:[-16.4]}
const WET=[52,53,54,55,56]
const CHANNEL=Rect2(-1103.,321.,36.,44.)
const LANDING=Rect2(-1095.,354.,21.,53.)
const FORDS=[Vector2(-1236.,378.),Vector2(-1235.87,424.76)]
var path=PackedVector2Array()
var near=[]
var reach=0
var freshet=false
var rapids=false

func _init():
	path=FileAccess.get_file_as_bytes("res://assets/canyon/whitehart.path.trail").to_vector2_array()

func scatter(g):
	if g.id not in POSTS:return
	reach=g.id
	freshet=reach in [51,52]
	rapids=reach in [56,57]
	var center=g.bearing.origin
	var foot=Vector2(center.x,center.z)
	near.clear()
	for i in range(1,path.size()):
		if path[i].distance_squared_to(foot)<4970.:near.append([path[i-1],path[i]])
	g.center=center
	g.center.y=g._surface(center).y
	var stream_length=23 if reach!=57 else 16
	for x in WILLOWS.get(reach,[]):
		var shore=crossing(g,x,true)
		if shore!=Vector3.INF:gallery(g,shore)
	for remote in [false,true]:
		for j in range(-8,9):
			var x=(j+.31*g._r(-1.,1.))*stream_length*.125
			var p=crossing(g,x,remote)
			if p==Vector3.INF:continue
			var flank=-g.bearing.basis.z if remote else g.bearing.basis.z
			var axis=g.bearing.basis.x
			if reach==55 and absf(p.x+1236.)<3.72:continue
			if safe(g,p+flank*.66,.34):
				bar(g,p,axis,flank,j,remote)
			var bank=p+flank*g._r(1.37,2.93)
			if safe(g,bank,.76) and (j==3 or j==-4 or remote and j in [-6,-2,6]):
				var turn=atan2(-axis.z,axis.x)+g._r(-.28,.31)
				if j%2:turn+=PI
				var pine=freshet or reach==57
				var color=Color(.417 if pine else .91,.691 if reach==51 else .0,.821,1.)
				g.woodfall.place(g,bank,turn,g._r(.68,1.08),pine,color,true)
			if j%3==0 or remote and reach in [51,54]:
				var knoll=p+flank*g._r(3.81,6.87)
				if safe(g,knoll,.697):rim(g,knoll,axis,flank)
	g._finish("Waterside%02d"%reach)

func crossing(g,x:float,remote:bool)->Vector3:
	var start=g.bearing*Vector3(x,.0,6.)
	var march=-g.bearing.basis.z
	var water=false
	var prior=1.
	# Find both sides even where the bend angles away from the route.
	for j in 32:
		var p=start+march*float(j*2)
		var s=g.w.land.stream_sample(p.x,p.z)
		if water!=(s.x<.0):
			if water==remote:
				return p-march*clampf(2.*s.x/(s.x-prior),.0,2.)
			water=true
		prior=s.x
	return Vector3.INF

func safe(g,p:Vector3,pad:float)->bool:
	var flat=Vector2(p.x,p.z)
	if CHANNEL.has_point(flat) or LANDING.has_point(flat):return false
	if reach==55:
		for ford in FORDS:
			if flat.distance_squared_to(ford)<pow(5.63+pad,2.):return false
	if g.w.land.trail(p.x,p.z)<5.04+pad:return false
	if g.clearance.blocked(flat,pad):return false
	var water=g.w.land.stream_sample(p.x,p.z)
	if water.x<-.37 or water.z<3.71+pad:return false
	for route in near:
		var q=Geometry2D.get_closest_point_to_segment(flat,route[0],route[1])
		if flat.distance_squared_to(q)<pow(3.17+pad,2.):return false
	for plot in g.reservations:
		if flat.distance_squared_to(plot[0])<pow(sqrt(plot[1])+pad,2.):return false
	return true

func gallery(g,bank:Vector3):
	for i in 7:
		var p=bank-g.bearing.basis.z*g._r(4.42,5.63)+g.bearing.basis.x*g._r(-1.44,1.44)
		if not g._open(p,1.32) or not safe(g,p,1.37) or not g._spacing(p,4.6):continue
		var ground=g._surface(p)
		if ground.x*ground.x+ground.z*ground.z>.242:continue
		p.y=ground.y
		var spread=g._r(1.01,1.43)
		var yaw=g.bearing.basis.get_euler().y+PI+g._r(-.477,.56)
		# The riparian meshes already carry the basin survey and the
		# player-contact material. Share both, including gusts at the tips.
		g._put(WILLOW,p,yaw,spread*1.32,spread,275.,true)
		g._collider(p,1.11*spread,false)
		return

func bar(g,bank:Vector3,axis:Vector3,out:Vector3,j:int,remote:bool):
	var reeds=(reach in WET and j%2==0 and (remote or abs(j)>1))
	var pool=reach==53
	var silt=g._r(.12,.38) if not freshet else g._r(.34,.58)
	var frost=g._r(.42,.87) if reach==51 else .0
	var weather=g.rng.randf()
	for i in (22 if reeds else 13):
		var p=bank+axis*g._r(-1.82,1.91)+out*g._r(-.24,1.86)
		if not safe(g,p,.23):continue
		var stream=g.w.land.stream_sample(p.x,p.z)
		var t=g._surface(p)
		var height=t.y-stream.y
		if height<-.27 or height>1.68 or t.x*t.x+t.z*t.z>.671:continue
		p.y=t.y-.024
		var yaw=g._r(-PI,PI)
		var size=g._r(.79,1.12)
		var tone=Color(g._r(.27,.91),weather,g.rng.randf(),1.)
		if i<4 or i%6==1:
			var radius=g._r(.147,.391)
			if (freshet or rapids) and i==0:radius*=1.47
			g._put(g.hollows.stone,p-Vector3.UP*.071*radius,yaw,radius,radius*g._r(.49,.806),112.,true,t,Color(silt,frost,g.rng.randf(),1.))
		elif reeds and height<.58 and i%3:
			var width=g._r(.34,.679)
			g._put(g.fen.patches[4],p,yaw,width,size*(1.12 if pool else .857),111.,true,t,tone)
		elif reach in [54,57] and i%3 and height>.03:
			g._put(g.fields.clumps[Plant.PLUME],p,yaw,.69,size*.67,119.,false,t,tone)
		elif height>.091 and i%2 and reach in [53,55,56]:
			g._put(g.floor_layer.kit.meshes[Herb.FERN],p,yaw,.46,size*.83,97.,false,t,tone)
		elif height>-.07:
			tone.g=frost
			g._put(g.floor_layer.kit.meshes[Herb.SEDGE],p,yaw,size*1.96,size*2.1,89.,false,t,tone)

func rim(g,anchor:Vector3,axis:Vector3,out:Vector3):
	var winter=g._r(.68,.91) if reach==51 else .0
	var warmth=g._r(.16,.43)
	for j in 13:
		var p=anchor+axis*g._r(-1.92,1.74)+out*g._r(-.72,1.86)
		if not safe(g,p,.38):continue
		var t=g._surface(p)
		if t.x*t.x+t.z*t.z>.78:continue
		p.y=t.y-.043
		var yaw=g._r(-PI,PI)
		var tint=Color(g._r(.29,.77),winter,g.rng.randf(),1.)
		if j<3 or (rapids and j%4==0):
			var size=g._r(.337,.68)
			if j==0 and (freshet or rapids):
				var larger=g._r(1.16,2.33)
				if safe(g,p,1.58) and g._open(p,larger+.52) and g._spacing(p,1.84+larger):
					size=larger
					g._collider(p,size*.86,true)
			g._put(g.hollows.stone,p-Vector3.UP*.15*size,yaw,size,size*.728,144.,true,t,Color(warmth,winter,.774,1.))
		elif j%2 and reach==55:
			tint.g=.38
			g._put(g.fields.clumps[Plant.THRIFT],p,yaw,.73,.831,74.,false,t,tint)
		elif j%2 and reach==52:
			g._put(g.fields.clumps[Plant.PLUME],p,yaw,.71,.76,97.,false,t,tint)
		else:
			var species=Herb.PINE if freshet else Herb.FERN
			g._put(g.floor_layer.kit.meshes[species],p,yaw,g._r(.21,.64),g._r(.57,.92),86.,false,t,tint)