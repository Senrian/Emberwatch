extends RefCounted
# Shared language for the uplands. The masonry, footing depths, railings
# and shed roofs follow the measured bank and the lake's local datum.
const S=preload("res://scripts/east29_sites.gd")
const STONE="bba18a"
const MOSS="6d7f52"
const BRASS="b59a65"
const TIMBER="bba587"
const IRON="414840"
var v
var k
var w
var lake=[]
var benches=[]
var planters=[]
var spare=[]
var wheel
var angle=.0
var tide=.0
var bell
var visitors=[]
var grapes=[]
var trellis

func _init(villages):
	v=villages
	k=v.k
	w=v.w

func place(i):
	var vertical=i in [0,5]
	# Cast-iron lights, on opposite sides of the old highway.
	for j in range(-3,4):
		var offset=j*25.+6.
		if absf(offset)>v.table[2]-9.:continue
		var s=1. if j%2==0 else -1.
		var q=Vector3(s*10.88,0,offset) if vertical else Vector3(offset,0.,s*10.88)
		var p=v.base+q
		var pos=Vector2(p.x,p.z)
		if pos.distance_to(S.pos(v.id))<3.1 or w.land.trail(p.x,p.z)<8.1:continue
		if absf(p.y-w.height(p.x,p.z))>.176:continue
		v.e.county.reserve(pos,.61)
		lamp(q,i%2==1)
	match i:
		0:gatehouse()
		1:pier()
		2:pasture()
		3:timber()
		4:firewood()
		5:well()
		6:vines()
		7:lookout()
	k.at(v.base)

func lamp(q,antique=false):
	var tint="624431" if antique else IRON
	k.b(q+Vector3.UP*.213,Vector3(.416,.506,.416),tint,"steel","round")
	k.b(q+Vector3.UP*.66,Vector3(.273,.867,.273),tint,"steel","taper")
	k.b(q+Vector3.UP*1.955,Vector3(.167,3.852,.167),tint,"steel","taper")
	k.solid(q+Vector3.UP*1.64,Vector3(.217,3.49,.217))
	for y in [.56,1.13,3.46,3.61]:k.b(q+Vector3.UP*y,Vector3(.222,.063,.222),BRASS,"steel","round")
	var p=q+Vector3.UP*3.957
	k.b(p+Vector3.UP*.135,Vector3(.394,.647,.394),"f2d089","lamp_east","taper")
	for s in [-1.,1.]:
		for d in [-1.,1.]:
			k.beam(p+Vector3(s*.178,-.188,d*.178),p+Vector3(s*.217,.491,d*.217),.031,tint,"steel")
	k.b(p+Vector3.UP*.492,Vector3(.717,.319,.717),tint,"steel","taper")
	k.b(p+Vector3.DOWN*.182,Vector3(.498,.097,.498),tint,"steel","round")
	k.b(p+Vector3.UP*.697,Vector3(.158,.153,.158),BRASS,"steel","ball")

func terrain(p):
	p.y=w.height(v.base.x+p.x,v.base.z+p.z)-v.base.y
	return p

func fence(a,b,stone=false):
	var length=a.distance_to(b)
	var count=ceili(length/(3.2 if stone else 2.41))
	var last
	for i in range(count+1):
		var p=terrain(a.lerp(b,float(i)/count))
		var h=1.057+.056*sin(i*34.1)
		k.b(p+Vector3.UP*h*.416,Vector3(.189,h*1.25,.184),TIMBER,"board","box",Vector3(.034*sin(i*7.2),i*.086,.0))
		if i>0:
			if stone:
				var size=Vector3(.63,.766,last.distance_to(p)+.08)
				var rot=Vector3(0,atan2(p.x-last.x,p.z-last.z),0)
				k.b((last+p)*.5+Vector3.UP*.342,size,STONE,"wall","box",rot)
				k.b((last+p)*.5+Vector3.UP*.761,size*Vector3(1.16,.14,1.),"aaa69a","stucco","box",rot)
			else:
				for y in [.41,.89]:
					k.beam(last+Vector3.UP*y,p+Vector3.UP*y,.127,TIMBER,"board","box")
		last=p
	var middle=terrain(a.lerp(b,.5))
	if absf(a.y-b.y)<1.15:
		k.solid(middle+Vector3.UP*.42,Vector3(.34,.852,length),null,Vector3(0,atan2(b.x-a.x,b.z-a.z),0))

func plank(a,b,width):
	var length=a.distance_to(b)
	var d=width*.5
	var angle=-atan2(b.y-a.y,b.z-a.z)
	var rot=Vector3(angle,0,0)
	var middle=(a+b)*.5
	k.b(middle-Vector3.UP*.169,Vector3(width-.1,.243,length+.056),"927050","board","box",rot)
	k.solid(middle-Vector3.UP*.112,Vector3(width,.236,length+.023),null,rot)
	var n=ceili(length/.223)
	for j in n:
		var p=a.lerp(b,(j+.5)/n)
		k.b(p-Vector3.UP*.042,Vector3(width,.099,length/n-.013),["d9b989","c8ac86","eadaca","c7b6a7","e1caa9"][(j*13+3)%5],"board","box",rot)
	for s in [-1.,1.]:
		var off=Vector3.RIGHT*s*(d-.086)
		for h in [.14,.59,1.079]:
			k.beam(a+off+Vector3.UP*h,b+off+Vector3.UP*h,.113 if h>.85 else .065,"e1d3b7" if h>.85 else "676f68","board" if h>.85 else "steel","box")
		k.solid(middle+off+Vector3.UP*.522,Vector3(.125,1.07,length),null,rot)
		var count=ceili(length/2.84)
		for i in count:
			var p=a.lerp(b,float(i)/count)+off
			var toe=terrain(p)
			var h=p.y+1.28-toe.y
			k.b(toe+Vector3.UP*(h*.5-.045),Vector3(.218,h+.095,.218),TIMBER,"board","pipe")
			k.b(p+Vector3.UP*1.271,Vector3(.235,.149,.235),IRON,"steel","pipe")
			k.b(p+Vector3.UP*.943,Vector3(.231,.145,.231),BRASS,"steel","pipe")
			if i%4==3:k.b(p+Vector3.UP*1.435,Vector3(.129,.17,.129),"ffdc96","lamp_east","round")

func pier():
	var lead=Vector3(0,.047,143.28)
	var end=Vector3(0,-2.998,156.)
	var point=Vector3(0,-2.998,203.36)
	plank(lead,end,3.784)
	plank(end,point,3.784)
	var h=point.y
	k.b(Vector3(0,h-.193,207.),Vector3(11.369,.313,7.414),TIMBER,"board")
	k.solid(Vector3(0,h-.13,207.),Vector3(11.369,.26,7.414))
	for n in 33:k.b(Vector3(0,h-.038,203.42+n*.222),Vector3(11.5,.087,.212),"e8d7bc" if n%3 else "c3ad91","board")
	for s in [-1.,1.]:
		for z in [204.17,207.28,210.044]:
			var x=5.176*s
			var toe=terrain(Vector3(x,0,z))
			var l=h+.817-toe.y
			k.b(toe+Vector3.UP*(l*.5),Vector3(.405,l,.405),TIMBER,"board","round")
			k.b(Vector3(x,h+.882,z),Vector3(.472,.165,.472),IRON,"steel","round")
			k.b(Vector3(x,h+.572,z),Vector3(.413,.164,.413),BRASS,"steel","round")
			k.solid(Vector3(x,h+.318,z),Vector3(.372,1.093,.373))
		bench(Vector3(3.542*s,h,204.066),.0)
		lamp(Vector3(2.248*s,h,203.997),true)
	landing(Vector3(-4.41,h,210.2))
	landing(Vector3(4.41,h,210.2))
	v.reach.append(v.base+Vector3(0,h,208.9))
	var q=v.base+Vector3(-3.651,.0,136.)
	k.at(q)
	k.b(Vector3(0,1.377,.0),Vector3(2.727,.92,.18),"73513b","board")
	k.row_label("白 帆 湖   ·   码 头",Vector3(0,1.401,-.102),.224,"f4dfb9",PI,56.)
	for s in [-1.,1.]:k.b(Vector3(.892*s,.518,0),Vector3(.143,1.084,.147),TIMBER,"board")
	k.solid(Vector3(0,.889,0),Vector3(2.7,1.779,.18))
	k.at(v.base)

func landing(p):
	for s in [-1.,1.]:
		var q=p+Vector3.RIGHT*(s*.364)
		k.beam(q-Vector3.UP*2.08,q+Vector3.UP*.67,.048,IRON,"steel")
	for n in 7:
		k.b(p+Vector3.DOWN*(n*.324),Vector3(.75,.043,.11),IRON,"steel")

func bench(p,yaw):
	var keep=k.frame
	k.frame=keep*Transform3D(Basis(Vector3.UP,yaw),p)
	v.e.city.benches.append([k.frame,v.id])
	for s in [-1.,1.]:
		k.b(Vector3(.77*s,.24,0),Vector3(.149,.481,.48),IRON,"steel")
		k.b(Vector3(.77*s,.685,-.237),Vector3(.07,.683,.066),IRON,"steel")
	for n in 5:k.b(Vector3(0,.491,-.253+n*.126),Vector3(1.961,.084,.112),"dbc4a7","board")
	for n in 3:k.b(Vector3(0,.683+n*.143,-.264),Vector3(1.955,.129,.098),"c9b38b","board")
	k.solid(Vector3(0,.261,0),Vector3(1.933,.519,.57))
	k.frame=keep

func pasture():
	fence(Vector3(-21,0,-65),Vector3(92,0,-68))
	fence(Vector3(-21,0,-65),Vector3(-19,0,-104))
	fence(Vector3(25,0,33),Vector3(27,0,96))
	fence(Vector3(-118,0,91),Vector3(-118,0,56))
	for q in [Vector3(86,0,59),Vector3(14,0,63),Vector3(-62,0,-50)]:
		for j in 5:
			var pos=q+Vector3(((j%3)-1)*1.876+(.936 if j>2 else .0),.918+(1.606 if j>2 else 0.),.0)
			k.b(pos,Vector3(1.812,2.249,1.812),"dfbe65","board","round",Vector3(.5*PI,0,0))
			for s in [-1.,1.]:k.b(pos+Vector3.BACK*s*.69,Vector3(1.837,.068,1.837),TIMBER,"base","round",Vector3(.5*PI,0,0))
		k.solid(q+Vector3.UP*1.173,Vector3(5.22,2.351,2.2))

func gatehouse():
	for s in [-1.,1.]:
		var p=Vector3(s*8.2,0,73.5)
		k.b(p+Vector3.UP*2.284,Vector3(1.54,4.817,2.14),STONE,"wall")
		k.b(p+Vector3.UP*5.37,Vector3(.97,2.193,1.09),TIMBER,"board")
		k.solid(p+Vector3.UP*3.,Vector3(1.561,6.,2.231))
		k.beam(p+Vector3.UP*4.486,p+Vector3(-s*2.124,6.923,0),.355,TIMBER,"board","box")
		k.b(p+Vector3(0,5.114,1.),Vector3(.479,.812,.476),"ffe49a","lamp_east","taper")
		fence(p+Vector3.RIGHT*s*.713,p+Vector3.RIGHT*s*40.,true)
	k.b(Vector3(0,7.164,73.5),Vector3(18.48,1.409,1.18),"603d2b","board")
	k.solid(Vector3(0,7.164,73.5),Vector3(18.48,1.409,1.18))
	for s in [-1.,1.]:
		k.b(Vector3(0,8.163,73.5+.67*s),Vector3(19.315,.2,1.616),"855044","board","box",Vector3(.382*s,0,0))
		k.row_label("松 林 门 关      FICHTENPASS",Vector3(0,7.199,73.5+.61*s),.612,"ebd597",.0 if s>0 else PI,146.)

func timber():
	var a=Vector3(-37,0,51)
	var b=Vector3(22,0,51)
	var c=Vector3(-37,0,56)
	var d=Vector3(22,0,56)
	for pair in [[a,b],[c,d]]:
		var dx=pair[1]-pair[0]
		for y in [.19,.659,1.04]:k.beam(pair[0]+Vector3.UP*y,pair[1]+Vector3.UP*y,.143,TIMBER,"board","box")
		for j in 25:k.b(pair[0]+dx*(j/24.)+Vector3.UP*.576,Vector3(.162,1.235,.161),TIMBER,"board")
		k.solid(pair[0]+dx*.5+Vector3.UP*.481,Vector3(dx.x,1.11,.137))
	for i in 184:k.b(Vector3(-37.+i*.322,.034,53.47),Vector3(.318,.122,5.214),TIMBER if i%3 else "e4bb87","board")
	k.solid(Vector3(-7.45,.039,53.47),Vector3(59.25,.132,5.214))
	for x in [-35.,20.]:lamp(Vector3(x,0,50.6),true)
	v.path(-51,53,45,53,5.,v.DUST)

func firewood():
	for j in 3:
		var pos=Vector3(-70.+j*16,0,61.+j*3.)
		for h in 6:
			for n in (10-h):
				k.b(pos+Vector3((n-4.5+h*.5)*.314,.161+h*.28,.024*sin(n*8.55)),Vector3(.32,2.136,.32),TIMBER,"board","pipe",Vector3(PI*.5,0,0))
		k.solid(pos+Vector3.UP*.731,Vector3(2.87,1.474,2.1))
	bench(Vector3(-33.,0,-24.),.04)
	bench(Vector3(-37.,0,-24.),-.04)
	fence(Vector3(67,0,-78),Vector3(98,0,-42))

func well():
	var q=Vector3(-21.,0,-13.)
	k.b(q+Vector3.UP*.138,Vector3(5.866,.27,5.866),"c3b29e","wall","round")
	k.b(q+Vector3.UP*.398,Vector3(5.03,.624,5.03),"ccc2a8","wall","round")
	k.b(q+Vector3.UP*.714,Vector3(4.828,.053,4.828),"478f8e","glass","round")
	k.solid(q+Vector3.UP*.32,Vector3(4.796,.7,4.792))
	for j in 24:
		var a=TAU*j/24.
		k.b(q+Vector3(2.396*sin(a),.814,2.396*cos(a)),Vector3(.623,.26,.46),"d9bf9d","stucco","box",Vector3(0,a,0))
	k.b(q+Vector3.UP*1.752,Vector3(1.159,2.169,1.159),"b2a390","wall","taper")
	k.b(q+Vector3.UP*2.248,Vector3(2.053,.313,2.053),BRASS,"steel","round")
	k.b(q+Vector3.UP*2.9,Vector3(.751,.781,.751),BRASS,"steel","ball")
	for j in 6:
		var a=TAU*j/6.
		bench(q+Vector3(5.8*sin(a),0,5.8*cos(a)),a+PI)
	v.e.county.reserve(w.xy(v.base+q),7.)

func vines():
	for field in [[86.,-102.,8,65.],[-141.,58.,8,52.],[83.,88.,11,34.]]:
		vineyard(field)
	bench(Vector3(74.,0.,73.),PI*.5)

func vineyard(field):
	if not trellis:trellis=preload("res://scripts/east30_ibera_trellis.gd").new(w.get("trees"))
	trellis.town(v,field,grapes)

func pluck(index:int,picked:bool=true)->bool:
	return trellis!=null and trellis.pluck(index,picked)

func lookout():
	var x=-83.
	fence(Vector3(x,0.,44.),Vector3(x,0.,73.),true)
	fence(Vector3(x,0.,73.),Vector3(-67.,0.,73.),true)
	for z in [50.,57.,64.]:
		bench(Vector3(x+3.,0.,z),-PI*.5)
	v.path(x+4.,22.,x+4.,64.,4.,v.DUST)
	lamp(Vector3(x+2.,0.,68.),true)

func step(dt,day):
	tide+=dt
