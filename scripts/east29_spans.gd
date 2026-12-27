extends RefCounted
# Nine road decks. The pier spacing and the collision chops use the same
# stationing as the road layer in the field atlas. The arch is continuous
# at either abutment, so a motorbike can cross at speed without a launch.
const Parts=preload("res://scripts/east29_parts.gd")
const NAMES=["青禾桥","涵碧大桥","澄江大桥","远帆海峡桥","鱼鳞洲大桥","南风大桥","椰南湾桥","望潮海峡桥","珑沙湾大桥"]
const COLOURS=["306364","a5bfc7","f4eedc","af4937","368782","edead9","4c8393","dee8e4","dc956b"]
var w
var e
var k
var decks=[]
var beams=[]
var piers=[]
var surface_wet=-1.
var section=0
var tr=Transform3D.IDENTITY
var l=0.
var r=0.
var shade=""
var gap=0.
var t_last=-1.

func _init(world):
	w=world
	e=w.land.east
	var group=Node3D.new()
	group.name="江海桥梁"
	w.root.add_child(group)
	k=Parts.new(group)
	for i in e.bridges.size():build(i)
	step(0.,1.)

func slab(y:float,origin:Vector3,basis:Basis,size:Vector3,col:String,key:String,solid=false):
	k.frame=Transform3D(basis,origin)
	k.b(Vector3(0,y,0),size,col,key)
	if solid:k.solid(Vector3(0,y,0),size)

func height(s:float):
	return e.arch(section,s/l)

func build(id):
	section=id
	k.region=id
	var b=e.bridges[id]
	var span=e.spans[id]
	var axis=span[2]
	var heading=atan2(axis.x,axis.y)
	tr=Transform3D(Basis(Vector3.UP,heading),Vector3(b[0],0,b[1]))
	l=span[3]
	r=b[7]*.5
	shade=COLOURS[id]
	var num=maxi(2,roundi(l/b[8]))
	if id in [2,3,5,7,8]:num=3*maxi(1,roundi(l/(b[8]*3.)))
	gap=l/num
	var divisions=ceili(gap/7.)*num
	var step_size=l/divisions
	var deck=ShaderMaterial.new()
	deck.shader=preload("res://scripts/east29_deck.gdshader")
	deck.set_shader_parameter("datum",span[0])
	deck.set_shader_parameter("axis",axis)
	deck.set_shader_parameter("width",b[7])
	deck.set_shader_parameter("interval",gap)
	deck.set_shader_parameter("tar",e.ground.get_shader_parameter("asphalt"))
	deck.set_shader_parameter("bump",e.ground.get_shader_parameter("asphalt_n"))
	decks.append(deck)
	k.mats["wear"]=deck
	for j in divisions:
		var a=j*step_size
		var y0=height(a)
		var y1=height(a+step_size)
		var rot=tr.basis*Basis(Vector3.RIGHT,-atan2(y1-y0,step_size))
		var pivot=tr*Vector3(0,.5*(y0+y1),a+step_size*.5)
		var length=Vector2(step_size,y1-y0).length()+.014
		slab(-.12,pivot,rot,Vector3(2.*r,.24,length),"ffffff","wear")
		# Monolithic deck and reinforced parapet collision. Rail posts,
		# anchors, light fixtures and underslung conduits remain visual.
		k.solid(Vector3(0,-.428,0),Vector3(2.*r,.856,length))
		k.b(Vector3(0,-.432,0),Vector3(2.*r-.03,.41,length),"c3c0b5","wall")
		k.b(Vector3(0,-.959,0),Vector3(2.*r-3.42,.72,length),"a9a89f","wall")
		for side in [-1,1]:
			k.solid(Vector3(side*(r-.215),.573,0),Vector3(.39,1.15,length))
			k.b(Vector3(side*(r-.195),.12,0),Vector3(.483,.24,length),"b1ac9d","wall")
			k.b(Vector3(side*(r-.175),.47,0),Vector3(.108,.111,length),shade,"steel")
			k.b(Vector3(side*(r-.175),.89,0),Vector3(.108,.105,length),shade,"steel")
			k.b(Vector3(side*(r-.175),1.115,0),Vector3(.13,.116,length),"bfba9f","steel")
			k.b(Vector3(side*(r-1.08),-.795,0),Vector3(.457,.875,length),shade,"steel")
			k.b(Vector3(side*(r-.18),-.51,0),Vector3(.296,.136,length),"536869","steel")
			for m in 3:
				var z=(m/3.-.5)*length
				k.b(Vector3(side*(r-.175),.63,z),Vector3(.12,.962,.124),shade,"steel")
			k.b(Vector3(side*(r-.26),.792,-length*.5),Vector3(.082,.17,.218),"ebc169","lamp_east")
	k.frame=tr
	for n in range(1,num):
		var at=n*gap
		base(at,id in [2,3,5,7,8] and n in [roundi(num/3.),roundi(num*2./3)])
	# Every inlet gets a separate structure and silhouette.
	match id:
		0:pass
		1:arch(.238*l,.762*l,31.,true)
		2:towers(53.,false,false)
		3:towers(91.,true,false)
		4:
			for a in 3:arch(l*(a+.5)/4.,l*(a+1.5)/4.,16.+6.*sin(PI*a*.5),false)
		5:towers(86.,false,true)
		6:
			arch(.2*l,.5*l,28.,true)
			arch(.5*l,.8*l,28.,true)
		7:towers(71.,false,false)
	k.finish(3730.)
	k.frame=tr
	var count=roundi(l/34.)
	for i in count:
		var x=l*(i+.5)/count
		k.fixture(Vector3(r-.25,height(x),x),-1.,7.14)
		if r>7.:k.fixture(Vector3(.25-r,height(x),x),1.,7.14)
	for end in [0,1]:
		var s=14. if end==0 else l-14.
		var side=1. if end==0 else -1.
		k.frame=tr*Transform3D(Basis(Vector3.UP,PI*end),Vector3((.43-r)*side,height(s),s))
		k.b(Vector3(0,1.92,0),Vector3(.101,3.84,.101),"a4a7a1","steel","pipe")
		k.b(Vector3(.65,3.73,0),Vector3(2.97,1.4,.122),"ece5d5")
		k.b(Vector3(.65,3.73,-.072),Vector3(2.86,1.294,.036),"176761")
		k.row_label(NAMES[id],Vector3(.65,3.912,-.11),.381,"fbfdef",PI,95.)
		k.row_label("全长  %d  m"%roundi(l),Vector3(.65,3.40,-.109),.212,"faf5dc",PI,72.)
	k.finish(802.)

func base(s,large):
	var h=height(s)
	var p=tr*Vector3(0.,h,s)
	var bed=minf(w.height(p.x,p.z)-2.,-11.7)
	for j in [-1,1]:
		var off=(r-1.76)*j
		var a=Vector3(off,bed,s)
		var b=Vector3(off,h-2.05,s)
		var dia=2.18 if not large else 3.24
		k.beam(a,b,dia,"b2afa5","wall","round")
		k.solid((a+b)*.5,Vector3(dia,b.y-a.y,dia))
		k.b(Vector3(off,-7.62,s),Vector3(dia+.27,.45,dia+.27),"666f6a","base","round")
		k.b(Vector3(off,-7.224,s),Vector3(dia+.16,.28,dia+.16),"e6bb4e","base","round")
		piers.append(tr*Vector3(off,-8.,s))
		k.beam(Vector3(off,h-6.,s),Vector3(off*.36,h-2.62,s),1.62,"c2bfaa","wall","box")
	k.b(Vector3(0,h-2.02,s),Vector3(r*2.-.37,1.38,2.73),"aca99e","wall")
	k.b(Vector3(0,h-2.71,s),Vector3(r*2.-.94,.252,2.51),shade,"steel")
	for j in [-1,1]:k.b(Vector3(j*(r-.52),h-2.11,s),Vector3(.308,.38,2.9),"c3f5e5" if j==1 else "ffd19e","lamp_east")

func arch(a,b,high,tie):
	var n=ceili((b-a)/5.6)
	var previous=Vector3.ZERO
	for sign_x in [-1,1]:
		var x=(r+.6)*sign_x
		for j in range(n+1):
			var f=j/float(n)
			var z=lerpf(a,b,f)
			var pos=Vector3(x*(1.-.085*sin(PI*f)),height(z)-1.19+4.*f*(1.-f)*high,z)
			if j>0:
				k.beam(previous,pos,1.08,shade,"steel","round")
				k.b(pos,Vector3(1.126,1.1,1.14),shade,"steel","ball")
			previous=pos
			if j==0 or j==n:continue
			k.beam(Vector3(x,-.31+height(z),z),pos,.12,"777a78","steel")
			if sign_x<0 and tie and f>.14 and f<.86 and j%2==0:
				k.beam(pos,Vector3(-pos.x,pos.y,pos.z),.492,shade,"steel")
			if j%2==0:k.b(pos+Vector3.UP*.55,Vector3(.316,.128,.321),"c7f2fa","cool_east","round")
			k.b(Vector3(x*.92,height(z)-.56,z),Vector3(2.16,.63,.74),"868a85","steel")

func towers(h,suspended,lean):
	for z in [l/3.,2.*l/3.]:
		var deck=height(z)
		var sign_z=1. if z<l*.5 else -1.
		var yaw=sign_z*h*.196 if lean else .0
		var foot=r+1.93
		var top=r+.32 if suspended else (r+3.2 if lean else 1.845)
		var cross=Vector3(0.,deck+12.,z)
		var width=minf(3.18,h*.038)
		k.b(Vector3(0,deck-1.74,z),Vector3(foot*2.+4.3,2.16,4.21),"9fa29d","wall")
		for sx in [-1,1]:
			var base_v=Vector3(sx*foot,deck-2.,z)
			var neck=base_v+Vector3.UP*15.
			var cap=Vector3(sx*top,deck+h,z+yaw)
			k.beam(base_v,neck,width+.25,shade,"wall","box")
			k.beam(neck,cap,width,shade,"wall","box")
			k.beam(base_v+Vector3.FORWARD*1.13,neck+Vector3.FORWARD*1.13,.33,"606d76","steel")
			k.beam(neck+Vector3.FORWARD*1.13,cap+Vector3.FORWARD*1.13,.31,"7a8487","steel")
			k.b(cap,Vector3(width+.42,1.19,width+.43),"746d64","steel")
			k.b(cap+Vector3.UP*.918,Vector3(.61,.66,.61),"e22c1a","tail_east","round")
			k.b(cap+Vector3.UP*1.7,Vector3(.143,3.49,.143),"968f83","steel","pipe")
			if suspended:
				if sign_z>0:suspension(sx*top,h)
				continue
			for sign_road in [-1,1]:
				var long_side=sign_road*sign_z<0
				var count=12 if long_side else 9
				for i in range(1,count+1):
					var t=i/float(count)
					var reach=.282 if long_side else .161
					var s=z+sign_road*l*lerpf(.026,reach,t)
					var a=Vector3(sx*(r+.32),height(s)-.34,s)
					var b=neck.lerp(cap,.36+.594*t)
					k.beam(a,b,.14 if long_side else .131,"dcdcce" if not lean else "d48846","base")
					k.beam(a,a.lerp(b,.052),.296,"736b60","steel")
					k.b(a,Vector3(1.38,.852,.91),shade,"steel")
		for v in ([.0,.47,.946] if suspended else [.0,.858]):
			var d=lerpf(foot,top,v)
			k.b(cross+Vector3.UP*(1.+(h-13.)*v)+Vector3.BACK*yaw*v,Vector3(d*2.+width,1.84,width*.87),shade,"wall")

func suspension(x,h):
	for interval in 3:
		var previous=Vector3.ZERO
		for i in 42:
			var t=i/41.
			var z=l*(interval+t)/3.
			var summit=height(l/3.)+h-.56
			var bed=height(l*.5)+8.8
			var y=lerpf(summit,bed,4.*t*(1.-t))
			if interval==0:y=lerpf(height(.0),summit,t*t*.65+.35*t)
			if interval==2:y=lerpf(height(l),summit,(1.-t)*(1.-t)*.65+.35*(1.-t))
			var a=Vector3(x,y,z)
			if i>0:k.beam(previous,a,.613,shade,"steel","round")
			if i%2==1 and y>height(z)+1.6:
				k.beam(a,Vector3(x,height(z)-.41,z),.115,"a4a2a0","steel")
				k.b(Vector3(x*.92,height(z)-.44,z),Vector3(1.36,.626,.78),shade,"steel")
			previous=a

func step(_dt,day):
	var wet=w.weather.wet
	if absf(surface_wet-wet)>.018 or (surface_wet!=wet and wet==.0):
		surface_wet=wet
		for mat in decks:mat.set_shader_parameter("wet",wet)
	if absf(t_last-day)>.016:
		k.lit(day)
		t_last=day
