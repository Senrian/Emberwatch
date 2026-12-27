extends RefCounted
# The original siege courtyard occupies x ±550. Wings are continuous to the
# edge of the playable survey. Z bends around the pass, the airstrip and the
# settlement. Wall footings are sampled on *both* faces of every section.
const GATES=[-1386.,1034.,2494.]
const TITLES=["鹿脊西关","东林关","云栈关"]
const STEP=8.
var w
var g
var b
var k
var gates=[]
var tops=[[],[]]
var blocks=0
var towers=0
var covered=1100.

static func line(x):
	if x< -550.:
		var a=-x
		return -1420.-48.*smoothstep(630.,1100.,a)-393.*smoothstep(1450.,2100.,a)+39.*smoothstep(2480.,2930.,a)
	if x>550.:
		return -1420.+61.*smoothstep(625.,965.,x)+108.*smoothstep(1200.,1640.,x)-58.*smoothstep(1700.,1980.,x)
	return -1420.

static func zone(x,z,margin=0.):
	return absf(z-line(x))<10.7+margin

func _init(world):
	w=world
	g=w.g
	b=w.bastion
	k=b.k
	for s in [-1,1]:_span(s)
	_overpass()
	print("RIDGE ",blocks," curtain spans, ",towers," towers, ",snappedf(covered,.1)," m")

func _span(side):
	var index=int(side>0)
	var count=441
	var heights=tops[index]
	var floors=[]
	var knots=[]
	for n in count+1:
		var x=side*(550.+STEP*n)
		var z=line(x)
		var high=-500.
		var low=1000.
		for j in [-5.,-2.5,0.,2.5,5.]:
			for d in [-8.,-4.,0.,4.,8.]:
				var y=w.height(x+j,z+d)
				high=maxf(high,y)
				low=minf(low,y)
		# Cedar viaduct runs obliquely beneath the patrol path at x 3418.
		# Lift the crest instead of intersecting the deck with a solid wall.
		if absf(x-3418.)<=21.:high=maxf(high,176.)
		floors.append(low-5.)
		heights.append(104. if n==0 else high+17.4)
		knots.append(Vector3(x,b.HOME.y,z)-b.HOME)
	# Limit uphill gradients on the continuous patrol path without cutting a
	# peak below grade. The first section is flush with the old battlements.
	for n in range(count-1,-1,-1):heights[n]=maxf(heights[n],heights[n+1]-4.2)
	heights[0]=104.
	for n in range(1,count+1):heights[n]=maxf(heights[n],heights[n-1]-4.2)
	for n in count:
		var a=knots[n]
		var c=knots[n+1]
		var q=(a+c)*.5
		var yaw=atan2(-(c.z-a.z)*side,STEP)
		var span=a.distance_to(c)
		var top=(heights[n]+heights[n+1])*.5-b.HOME.y
		var slope=atan2((heights[n+1]-heights[n])*side,span)
		var floor_y=minf(floors[n],floors[n+1])-b.HOME.y
		var gate=absf(q.x-GATES[index])<=4. or absf(q.x-GATES[2])<=4.
		var viaduct=absf(q.x-3418.)<=8.01
		if viaduct:
			gate=true
			floor_y=184.8-b.HOME.y
		elif gate:floor_y=maxf(w.height(q.x,q.z+b.HOME.z)-b.HOME.y+6.8,top-10.)
		k.at(q,yaw)
		# Extend the vertical flanks into adjacent piers. The crest itself is
		# a separate inclined slab rather than a staircase of high ledges.
		var ext=span+.88
		var y=top-.5*absf(heights[n+1]-heights[n])-.64
		k.b(Vector3(0,(y+floor_y)*.5,0),Vector3(ext,y-floor_y,9.94),"958e88","rock")
		k.solid(Vector3(0,(y+floor_y)*.5,0),Vector3(ext,y-floor_y,9.91))
		var wide=span/cos(slope)
		var tilt=Vector3(0,0,slope)
		var deck=Vector3(0,top,0)
		k.b(deck-Vector3.UP*3.25,Vector3(wide+.83,6.33,10.02),"897e78","rock","box",tilt)
		k.b(deck-Vector3.UP*.475,Vector3(wide+.73,.51,10.87),"585761","mortar","box",tilt)
		k.b(deck-Vector3.UP*.126,Vector3(wide+.54,.241,10.64),"bdc5cd","pave","box",tilt)
		k.solid(deck-Vector3.UP*(3.2/cos(slope)),Vector3(wide+.43,6.4,10.22),null,tilt)
		for z in [-1.,1.]:
			var lip=deck+Vector3(0,.327,z*4.857)
			k.b(lip,Vector3(wide+.46,.75,.74),"a29c96","rock","box",tilt)
			k.solid(lip,Vector3(wide+.54,.91,.76),null,tilt)
			k.b(lip+Vector3.UP*.407,Vector3(wide+.48,.11,.87),"c6d2da","snow","box",tilt)
			for j in [-1.,1.]:
				var p=lip+Vector3(j*span*.242,.728+j*span*.242*tan(slope),0)
				k.b(p,Vector3(1.81,.85,.72),"9d9895","mortar")
				k.b(p+Vector3.UP*.449,Vector3(1.98,.114,.84),"f5f5fe","snow")
			if viaduct:
				k.b(Vector3(0,floor_y+.38,z*5.13),Vector3(8.19,.72,.94),"605850","mortar")
				k.b(Vector3(0,floor_y+.11,z*5.62),Vector3(4.46,.138,.13),"ffd398","glow")
			if not gate:
				k.b(Vector3(0,(top+floor_y)*.5-1.64,5.063*z),Vector3(1.503,top-floor_y-3.,1.47),"746e69","mortar")
				k.b(Vector3(0,top-3.886,5.061*z),Vector3(1.94,.71,1.821),"635c5c","rock")
				k.b(Vector3(0,top-3.48,5.061*z),Vector3(1.97,.131,1.83),"dde9ec","snow")
				if n%3==0:
					k.b(Vector3(0,top-5.213,5.81*z),Vector3(.37,1.31,.07),"16222c")
					k.b(Vector3(0,top-5.193,5.854*z),Vector3(.139,.979,.072),"ffb972","glow")
		if n%17==6 and absf(q.x-GATES[index])>31. and absf(q.x-GATES[2])>31.:
			_turret(top,minf(floors[n],floors[n+1])-b.HOME.y)
		blocks+=1
		covered+=span
		if n%24==23:b._flush(2350)
	b._flush(2350)
	_gate(index,heights)
	if side>0:_gate(2,heights)

func _turret(top,foot):
	towers+=1
	# Hollow upper storey. Rampart patrols can walk through beneath its roof.
	var h=top-foot
	k.b(Vector3(0,foot+h*.5-.18,0),Vector3(14.8,h-.16,14.8),"827975","rock","oct")
	for s in [-1,1]:
		for t in [-1,1]:
			var post=Vector3(s*4.114,top+2.21,t*4.19)
			k.b(post,Vector3(.698,4.73,.74),"523d31","plank")
			k.b(post-Vector3.UP*1.692,Vector3(1.12,1.43,1.148),"777476","mortar")
			k.b(post+Vector3.UP*1.421,Vector3(1.327,.309,1.39),"a38368","plank")
			k.solid(post,Vector3(.704,4.7,.763))
		k.b(Vector3(0,top+4.31,s*4.23),Vector3(11.36,.62,.665),"392c26","plank")
		k.b(Vector3(0,top+3.92,s*4.24),Vector3(4.4,.118,.323),"ffbe76","glow")
	k.b(Vector3(0,top+4.87,0),Vector3(15.74,.611,15.74),"615445","plank","oct")
	k.b(Vector3(0,top+7.56,0),Vector3(16.86,5.01,16.86),"555b62","slate","steeple")
	k.b(Vector3(0,top+7.91,0),Vector3(16.88,5.19,16.88),"c4d3e4","snow","steeple")
	k.b(Vector3(0,top+10.91,0),Vector3(.27,1.57,.27),"b69867","steel","pipe")
	k.b(Vector3(0,top+11.74,0),Vector3(.51,.6,.51),"ff9151","glow","ball")

func _gate(i,heights):
	var x=GATES[i]
	var q=Vector3(x,w.height(x,line(x)),line(x))
	var y0=q.y
	var y1=q.y
	for j in range(-8,9,2):
		for t in [-5.,0.,5.]:
			var y=w.height(x+j,q.z+t)
			y0=minf(y,y0)
			y1=maxf(y,y1)
	var deck=heights[roundi((absf(x)-550.)/8.)]
	var span=deck-y0+4.
	k.at(q-b.HOME)
	for s in [-1,1]:
		var p=Vector3(s*7.31,deck-q.y-span*.5,0)
		k.b(p,Vector3(3.52,span,14.5),"6c6460","mortar")
		k.solid(p,Vector3(3.51,span,14.5))
		for t in [-1,1]:
			k.b(Vector3(s*6.703,y1-q.y+4.,t*7.44),Vector3(.54,1.53,.51),"ffbc73","glow")
			k.b(Vector3(s*6.703,y1-q.y+4.86,t*7.44),Vector3(.81,.21,.77),"423733","plank")
	var lintel=deck-y1-6.61
	k.b(Vector3(0,deck-q.y-lintel*.5,0),Vector3(12.,lintel,12.7),"766d66","rock")
	k.solid(Vector3(0,deck-q.y-lintel*.5,0),Vector3(12.,lintel,12.69))
	for t in [-1,1]:
		var p=Vector3(0,y1-q.y+8.21,6.461*t)
		k.b(p,Vector3(10.6,2.46,.26),"26343a","steel")
		k.label3(TITLES[i],p+Vector3(0,.0,.17*t),1.081,"ffdb97",PI if t<0 else 0.)
		k.b(p+Vector3.UP*1.37,Vector3(11.07,.23,.63),"dce9ef","snow")
	b._flush(2350)
	var barrier=AnimatableBody3D.new()
	barrier.sync_to_physics=false
	w.root.add_child(barrier)
	var depth=y1-y0+9.
	var origin=Vector3(x,y1+6.82-depth*.5,q.z)
	barrier.position=origin
	k.at()
	k.solid(Vector3.ZERO,Vector3(11.25,depth,.59),barrier)
	for j in 15:
		k.part(barrier,Vector3(-5.25+.75*j,0,0),Vector3(.735,depth,.42),k.mats.plank)
	for j in 4:
		k.part(barrier,Vector3(0,-depth*.441+depth*.285*j,0),Vector3(11.32,.33,.579),k.mats.rust)
	gates.append({"node":barrier,"base":origin,"rise":depth+.08,"ground":q,"top":deck,"open":false})

# Paired pocket doors slide into the wall. A single rising gate would
# protrude through the patrol deck above this very deep road cutting.
const PASS=Vector3(3418.,177.8,-1309.)
var shutters=[]
var gap=.0
var unlocked=false
func _overpass():
	var base=140.
	for s in [-1,1]:
		var leaf=AnimatableBody3D.new()
		leaf.name="CedarGateWest" if s<0 else "CedarGateEast"
		leaf.sync_to_physics=false
		w.root.add_child(leaf)
		var h=184.85-base
		var p=Vector3(0,.5*h,0)
		k.solid(p,Vector3(12.03,h,.42),leaf)
		k.part(leaf,p,Vector3(12.,h,.39),k.mats.steel)
		for j in 12:
			k.part(leaf,p+Vector3(j-5.5,0,0),Vector3(.121,h,.47),k.mats.rust)
		for n in 9:k.part(leaf,Vector3(0,h-.57-n*2.,0),Vector3(12.,.21,.51),k.mats.plank)
		for side in [-1,1]:
			for kx in 7:
				k.part(leaf,Vector3(kx*1.62-4.86,39.6,side*.274),Vector3(.91,.13,.04),k.mats.glow)
		leaf.position=Vector3(PASS.x+s*6.,base,PASS.z)
		shutters.append(leaf)
	for sign_z in [-1,1]:
		k.at(PASS-b.HOME)
		var plaque=Vector3(0,8.89,sign_z*5.37)
		k.b(plaque,Vector3(11.42,1.84,.32),"243539","steel")
		k.label3("杉 岭 车 关",plaque+Vector3(0,0,.19*sign_z),.93,"ffdd9b",PI if sign_z<0 else 0.)
	b._flush(2350)
	k.at()

func _move_shutters(t):
	gap=t
	for j in shutters.size():
		var node=shutters[j]
		node.position.x=PASS.x+(-1 if j==0 else 1)*(6.+smoothstep(.0,1.,t)*12.12)
		node.force_update_transform()

func _pass(dt,p):
	var q=p-PASS
	var riding=w.bike and w.bike.active
	var approach=absf(q.x)<(43. if riding else 13.) and absf(q.z)<(78. if riding else 20.)
	var clear=absf(q.x)<14. and absf(q.z)<9.
	var wanted=approach and q.y<7. and not w.flight.active and not b.active
	if clear and q.y<7. and not w.flight.active:wanted=true
	if wanted!=unlocked:
		unlocked=wanted
		g.sound("metal",-8.,.63,PASS)
	var aim=1. if wanted else .0
	if aim!=gap:_move_shutters(move_toward(gap,aim,dt*1.63))

func stop():
	unlocked=false
	_move_shutters(.0)
	for door in gates:
		door.node.position=door.base
		door.open=false

func step(dt):
	var p=g.player.position
	_pass(dt,p)
	for door in gates:
		var q=p-door.ground
		var near=absf(q.x)<6.44 and absf(q.z)<20. and p.y<door.top-6.3
		var clear=absf(q.x)<7.31 and absf(q.z)<8.2
		var allowed=near and not w.flight.active and not b.active
		if door.open and clear:allowed=true
		if allowed!=door.open:
			door.open=allowed
			g.sound("metal",-9,.52,door.ground)
			if allowed:g.notice("关门已解锁    ·    通过后自动落闸",2.)
		var target=door.base.y+(door.rise if door.open else 0.)
		if door.node.position.y!=target:
			door.node.position.y=move_toward(door.node.position.y,target,dt*door.rise*1.2)

func crest(x):
	if absf(x)<=550.:return 104.
	var section=tops[int(x>0)]
	var t=clampf((absf(x)-550.)/STEP,0.,section.size()-1.001)
	return lerpf(section[int(t)],section[int(t)+1],t-floorf(t))
