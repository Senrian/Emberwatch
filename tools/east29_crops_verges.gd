extends "res://tools/east29_crops_joinery.gd"
# Offline trail borders. The level survey, clear walking line and the
# retained walls all share one coordinate space with the timberwork.
enum { FOX, DAISY, TARO, LILY, VINE, BEACH, FERN, TEA, DISTANT_TEA, PLUME, RUSH, AZALEA, HIBISCUS, MOSS, LOG, ROCK }
const SIZE=[.48,.337,1.,.612,.56,.36,.89,.651,.657,.687,.474,.743,.772,3.67,1.61,.882]
var track:PackedByteArray
var beds={}
var walk_a:Vector2
var walk_b:Vector2
var forward:Vector2
var across:Vector2
var length:float
var spot_id:int
var plants=0

func stack(id:int,pos:Vector3,size:Vector3,rotation:float,tone:Color):
	var key=Vector3i(floori((pos.x+16.)/32.),id,floori((pos.z+16.)/32.))
	if not beds.has(key):
		var mid=Vector3(32.*key.x,.0,32.*key.z)
		mid.y=ground(axes.inverse()*mid)
		beds[key]=[mid,[],[]]
	var group=beds[key]
	var basis=Basis(Y,rotation)
	var h=pos.y
	var dx=(ground(axes.inverse()*(pos+X*.43))-ground(axes.inverse()*(pos-X*.43)))/.86
	var dz=(ground(axes.inverse()*(pos+Z*.43))-ground(axes.inverse()*(pos-Z*.43)))/.86
	if dx*dx+dz*dz>1.09:return
	var u=basis.x
	var w=basis.z
	u.y=u.x*dx+u.z*dz
	w.y=w.x*dx+w.z*dz
	var y=h-.024
	if id==LOG or id==MOSS or id==ROCK:y-=size.y*.104
	var place=Transform3D(Basis(u*size.x,Y*size.y,w*size.z),Vector3(pos.x,y,pos.z)-group[0])
	group[1].append(place)
	group[2].append(tone)

func save_border()->Array:
	var units=[]
	for tag in beds:
		var group=beds[tag]
		if group[1].is_empty():continue
		var data=PackedFloat32Array()
		data.resize(group[1].size()*16)
		for j in group[1].size():
			var p:Transform3D=group[1][j]
			var k=j<<4
			for axis in 3:
				for i in 3:data[k+axis*4+i]=p.basis[i][axis]
				data[k+axis*4+3]=p.origin[axis]
			var tone=group[2][j]
			for i in 4:data[k+12+i]=tone[i]
		units.append([tag.y,group[0],data])
		plants+=group[1].size()
	return units

func road_gap(world:Vector3)->float:
	var u=world.x*.25
	var v=(world.z+1024.)*.25
	var k=int(u)+W*int(v)
	u-=int(u)
	v-=int(v)
	return .25*lerpf(lerpf(track[k],track[k+1],u),lerpf(track[k+W],track[k+W+1],u),v)

func sow(id:int,q:Vector2,gain:float,angle:float=INF,rise:float=1.,warm:float=.38):
	var p=Vector3(q.x,.0,q.y)
	var local=axes.inverse()*p
	var span=SIZE[id]*gain
	if walk_a.distance_to(walk_b)>.37:
		var s=Geometry2D.get_closest_point_to_segment(q,walk_a,walk_b)
		if s.distance_to(q)<1.236+span:return
		if q.distance_to(walk_a+across*1.79)<1.12+span:return
	var raw=root_p+p
	if spot_id==212 and raw.z> -401. and absf(raw.x-6000.)<3.37+span:return
	if spot_id==209 and (raw.z>1179.71-span or raw.z<1159.+span):return
	if spot_id==216 and absf(local.x)<21.26+span and local.z< -3.19+span:return
	if spot_id==220 and raw.z<5528.:return
	var width=8.56 if spot_id==212 else (5.97 if spot_id==216 else 5.01)
	var depth=4.92 if spot_id==212 or spot_id==216 else 4.22
	if absf(local.x)<width+span*.72 and absf(local.z)<depth+span*.72:return
	if road_gap(raw)<6.37+span:return
	p.y=ground(local)
	var level=root_p.y+p.y
	if level< -8.13 or (level< -7.76 and id not in [BEACH,RUSH,ROCK]):return
	if angle==INF:angle=r(-PI,PI)
	var seed=r(.029,.978)
	var damp=.596 if level< -6.84 else .181
	var color=Color(seed,clampf(warm+r(-.17,.27),.0,1.),damp,1.)
	var size=Vector3(gain,gain*rise,gain)
	if id==TEA:
		color=Color(.416+.562*seed,r(.1,.821),r(.0,.952),1.)
		size.x*=1.13
		stack(DISTANT_TEA,p,size,angle,color)
	if id==PLUME and spot_id==216:color.b=.889
	stack(id,p,size,angle,color)

func margins():
	if path.size()<2:return
	for j in 2:
		var sign_dir=j*2.-1.
		var s=.0
		var plume_bias=.46
		while s<length:
			var d=(1.84+absf(.332*cos(s*.411)+.47*sin(s*.217)))*sign_dir
			var spot=walk_a+forward*s+across*d
			var patch=.67*sin(s*.138+j*2.69)+.56*cos(s*.662)+r(-.23,.241)
			var size=r(.618,1.164)
			var kind=FOX
			match spot_id:
				207:
					if patch>.481:kind=AZALEA
					elif patch>-.3:kind=FERN
					else:kind=DAISY
				209:
					if patch>.011:kind=PLUME
					else:kind=DAISY
				212:
					if patch>.621:kind=FERN
					elif patch>-.131:kind=FOX
					elif patch>-.616:kind=PLUME
					else:kind=BEACH
				220:
					if patch>.448:kind=TARO
					elif patch>-.046:kind=LILY
					elif patch>-.569:kind=HIBISCUS
					else:kind=VINE
				223:
					if patch>.328:kind=PLUME
					elif patch>.071:kind=DAISY
					elif patch>-.41:kind=LILY
					else:kind=TARO
			sow(kind,spot,size,INF,r(.81,1.214),.17+.38*plume_bias)
			if kind in [FERN,HIBISCUS,PLUME,TARO,AZALEA] and r(.0,1.)>.416:
				sow(kind,spot+across*sign_dir*r(.836,1.381)+forward*r(-1.1,.69),r(.833,1.621),INF,r(.791,1.144))
			if j==1 and kind in [FERN,FOX] and patch<.18:
				sow(BEACH,spot-forward*r(.23,.921),r(.38,.811))
			s+=r(.19,.612) if kind==FOX or kind==DAISY else r(.483,1.219)

func tea_slopes():
	for j in 13:
		var depth=8.41+j*2.361
		var run=8.37+.246*depth+2.7*sin(.377*j)
		var step=.826
		var trim=1.63 if j in [3,4,9] else .07
		for k in range(-floori(run/step),floori(run/step)):
			var x=k*step+r(-.078,.083)
			if absf(x+3.41*sin(.117*depth))<trim or (x<-4. and j>8):continue
			var z=depth+1.09*sin(.213*x+.0821*depth)-.031*x
			var place=axes*Vector3(x,.0,z)
			sow(TEA,Vector2(place.x,place.z),r(.931,1.087),float(site.yaw)+PI*.5+r(-.27,.27),r(.798,1.151))
	for k in 46:
		var x=-19.+r(-6.,5.) if k%2 else r(14.,22.)
		var z=r(9.,49.)
		var p=axes*Vector3(x,.0,z)
		sow(AZALEA,Vector2(p.x,p.z),r(.89,1.569),INF,r(.847,1.197))

func bird_plains():
	for j in 36:
		var u=r(-31.,83.)
		var v=r(3.914,5.719) if j%2 else r(-11.6,-5.712)
		var group=Vector2(u,v)
		var count=rng.randi_range(5,18)
		for k in count:
			var p=group+Vector2(cos(k*SPIN)*sqrt(k)*.82,sin(k*SPIN)*sqrt(k)*.43)
			var kind=PLUME if j%4 else DAISY
			sow(kind,p,r(.81,1.349),INF,r(.747,1.19),.179+.488*j/36.)
	for k in 63:
		var x=r(-18.,93.)
		var z=r(5.21,6.12)
		sow(FOX,Vector2(x,z),r(.951,1.42),INF,r(.671,1.123))

func reservoir_bank():
	for j in 42:
		var s=r(11.,length-8.)
		var p=walk_a+forward*s+across*(1. if j%2 else -1.)*r(3.81,6.61)
		var kind=LOG if j%6==2 else (MOSS if j%3==1 else ROCK)
		if j%2:sow(kind,p,r(.499,.883),r(-.626,.783),r(.69,1.18))
		for i in 5:
			sow(FERN,p+Vector2.from_angle(i*SPIN)*r(.563,1.631),r(.631,1.31),INF,r(.916,1.556))
	for j in 69:
		var x=r(10.,29.)*(1. if j%2 else -1.)
		var point=Vector2(x,.0)
		var best=INF
		for i in 91:
			var z=13.-i*.515
			var level=ground(axes.inverse()*Vector3(x,.0,z))+root_p.y
			if absf(level+7.46)<best:
				best=absf(level+7.46)
				point.y=z
		if best>.76:continue
		var kind=RUSH if sin(.397*x)>.07 else ROCK
		var count=4 if kind==RUSH else 2
		for i in count:
			sow(kind,point+Vector2(r(-.69,.97),r(-.511,.938)),r(.573,1.337),INF,r(.949,1.379))

func wind_meadow():
	for k in 149:
		var center=Vector2(r(-29.,29.),r(3.66,49.11))
		var patch=sin(center.x*.316+center.y*.19)+cos(center.y*.319)
		if patch<-.67:continue
		var count=rng.randi_range(8,22)
		for i in count:
			var size=r(.636,1.527)
			var a=r(.0,TAU)
			var p=center+Vector2(cos(a)*r(.11,5.01),sin(a)*r(.11,2.83))
			var q=axes*Vector3(p.x,.0,p.y)
			var kind=PLUME if patch>.23 else FOX
			if center.y<15. and i%6==3:kind=DAISY
			sow(kind,Vector2(q.x,q.z),size,INF,r(.71,1.163),.489+.277*patch)
	for j in 39:
		var s=-22.+r(-.874,.874) if j%2 else 22.+r(-.81,.683)
		var q=axes*Vector3(s,.0,r(-13.,11.))
		sow(PLUME,Vector2(q.x,q.z),r(.791,1.184),INF,r(.881,1.39))

func tropical():
	for j in (72 if spot_id==220 else 46):
		var s=r(3.,length-2.)
		var p=walk_a+forward*s+across*(1. if j%2 else -1.)*r(3.47,7.61)
		var kind=[TARO,HIBISCUS,LILY,TARO,PLUME,VINE][j%6]
		var count=rng.randi_range(3,7)
		for k in count:
			var delta=Vector2.from_angle(SPIN*k)*sqrt(k)*.751
			sow(kind,p+delta,r(.581,1.519),INF,r(.81,1.451))
	for k in 87:
		var angle=r(.0,TAU)
		var q=Vector2(cos(angle),sin(angle))*r(5.89,13.39)
		var kind=[PLUME,FOX,LILY,TARO,HIBISCUS][k%5]
		if spot_id==223 and q.y<1.:kind=PLUME if k%3 else VINE
		sow(kind,q,r(.631,1.286),INF,r(.761,1.213))

func plant_trail():
	if track.is_empty():
		var a=FileAccess.open("res://assets/east29/delta.land",FileAccess.READ)
		a.seek((W-1)*4+W*H*4)
		track=a.get_buffer(W*H)
		a.close()
	spot_id=int(site.id)
	rng.seed=36018+spot_id
	beds.clear()
	var a=path[0]-root_p
	var b=path[-1]-root_p
	walk_a=Vector2(a.x,a.z)
	walk_b=Vector2(b.x,b.z)
	forward=walk_a.direction_to(walk_b)
	across=Vector2(-forward.y,forward.x)
	length=walk_a.distance_to(walk_b)
	margins()
	match spot_id:
		207:tea_slopes()
		209:bird_plains()
		212:reservoir_bank()
		216:wind_meadow()
		220,223:tropical()
	var result=save_border()
	var count=0
	for row in result:count+=row[2].size()/16
	print("  ",site.name," ",count," individual plants in ",result.size()," drifts")
	stations[spot_id]["borders"]=result
