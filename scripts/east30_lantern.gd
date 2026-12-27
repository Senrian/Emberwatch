extends RefCounted
# A field post, the wreckage in the shaft of daylight and the shore
# signal tripod have separate batches and short visibility ranges.
const Kit=preload("res://scripts/east29_marine_mesh.gd")
const Shuttle=preload("res://scripts/east30_shuttle.gd")
const BRASS="c6995e"
const PAINT="246864"
const IVORY="eddfb9"
const BLUE="39697c"
const RUBBER="272e30"
const IRON="57646a"
const PAPER="f6ead4"
const RED="bb4936"
const ARC=Vector3(-3704.,-3.2,6073.)
const TENDER=Vector3(-3788.,-8.,6059.9)
var w
var root=Node3D.new()
var k
var parts=[]
var lamp
var cell
var key
var shine
var keel
var led
var sight
var backing
var cabin
var boat
var bright
var shore_flash
var glow
var markers=[]
var grain
var built=0

func _init(world):
	w=world
	root.name="西崖守望"
	w.root.add_child(root)
	k=Kit.new(root)
	k.illumination("amber","ffc679")
	k.mats.amber.emission_energy_multiplier=2.52
	k.mat("wash","north/weathered_brown_planks",.706,.0,.79)
	grain=RandomNumberGenerator.new()
	grain.seed=67143

func build(i,item):
	if built&(1<<i):return
	built|=1<<i
	k.region=916+i
	k.at(item.base,item.yaw)
	match i:
		0:kiosk()
		1:drift()
		2:signal_post()
	k.finish(99. if i==1 else 177.)

func plank(p,s,tint,roll=.0):
	k.b(p,s,tint,"wash","box",Vector3(.0,.0,roll))

func board(width,height,bottom):
	var y=bottom+height*.5
	for s in [-1.,1.]:
		var x=s*(width*.5-.133)
		plank(Vector3(x,(bottom+height)*.5,.0),Vector3(.107,bottom+height+.39,.123),"91664a")
		for z in [-.048,.048]:
			k.b(Vector3(x,.231,z),Vector3(.127,.633,.052),"81857c","rust")
		k.solid(Vector3(x,y*.63,0),Vector3(.122,y*1.37,.175))
		k.beam(Vector3(x,y-.099,-.028),Vector3(x,y+.419,-.324),.052,IRON,"steel")
	for i in 8:
		plank(Vector3(.0,bottom+(i+.5)*height/8.,.0),Vector3(width,height/8.-.006,.085),"cbab80" if i%3 else "deb789")
	for x in [-1.,1.]:
		k.b(Vector3(x*(width*.5-.036),y,.051),Vector3(.058,height,.043),PAINT,"steel")
	k.b(Vector3(.0,bottom+height+.061,.024),Vector3(width+.173,.065,.757),PAINT,"steel","box",Vector3(.154,0.,.0))
	k.b(Vector3(.0,bottom+height+.026,.39),Vector3(width+.191,.078,.036),IRON,"rust")
	k.solid(Vector3(.0,y,.041),Vector3(width,height,.161))

func kiosk():
	board(1.874,1.036,.84)
	k.b(Vector3(.0,1.704,.071),Vector3(1.69,.213,.028),"225361")
	k.row_label("西  崖  步  道     /     F A L É S I A",Vector3(.0,1.708,.088),.096,IVORY,.0,31.)
	k.b(Vector3(-.324,1.219,.074),Vector3(.967,.605,.021),"a2bcab")
	k.b(Vector3(-.689,1.219,.087),Vector3(.227,.605,.009),"4e8191")
	var start=Vector3(.064,1.423,.105)
	for i in 19:
		var end=Vector3(.064-i*.031,1.435-i*.021+.051*sin(i*.731),.106)
		k.beam(start,end,.019,"d15939")
		if i in [0,8,18]:k.b(end,Vector3(.047,.047,.015),IVORY,"base","ball")
		start=end
	k.row_label("潮洞    280 m",Vector3(-.333,.974,.103),.062,RUBBER,.0,14.)
	k.b(Vector3(.484,1.202,.087),Vector3(.515,.639,.034),PAPER,"base","box",Vector3(.0,.0,.046))
	k.row_label("交接簿",Vector3(.486,1.423,.114),.102,RED,.0,19.)
	k.row_label("守灯     /     周二",Vector3(.482,1.293,.111),.048,RUBBER,.0,14.)
	for i in 8:
		k.b(Vector3(.486,1.224-i*.032,.114),Vector3(grain.randf_range(.258,.41),.006,.008),IRON)
	for i in [-1.,1.]:
		k.b(Vector3(.489+.21*i,1.481,.122),Vector3(.025,.025,.023),RED,"steel","ball")
	k.b(Vector3(.0,.83,.169),Vector3(1.738,.05,.308),PAINT,"steel")
	k.b(Vector3(-.971,1.842,.071),Vector3(.13,.21,.147),RED,"steel","round")
	k.b(Vector3(-.971,1.959,.071),Vector3(.119,.178,.119),"f2ae68","amber","ball")
	k.lamp(Vector3(-.626,1.88,.344),"ffc686",.42,1.5)

func drift():
	# A banded crate, open lid, folded canvas and warped planking.
	for i in 7:
		plank(Vector3((i-3.)*.167,.614,.0),Vector3(.164,.062,.85),"d8b985")
	for s in [-1.,1.]:
		for j in 4:
			plank(Vector3(.0,j*.143+.083,.379*s),Vector3(1.14,.138,.059),"cfaa75" if j%2 else "ae805c")
			plank(Vector3(.543*s,j*.143+.083,.0),Vector3(.061,.138,.701),"9c7759")
		for j in [-1.,1.]:
			k.b(Vector3(.458*s,.314,.405*j),Vector3(.066,.627,.046),IRON,"rust")
			for l in [.062,.559]:k.b(Vector3(.457*s,l,.432*j),Vector3(.033,.033,.021),BRASS,"steel","ball")
		k.b(Vector3(.457*s,.65,.0),Vector3(.063,.021,.851),IRON,"rust")
	k.solid(Vector3(.0,.312,.0),Vector3(1.136,.659,.833))
	k.b(Vector3(.0,.324,.42),Vector3(.687,.243,.024),IVORY,"base")
	k.row_label("M A R    0 7",Vector3(.0,.357,.436),.082,PAINT,.0,23.)
	k.row_label("灯 务 所     /     怕 潮",Vector3(.0,.269,.436),.051,RED,.0,17.)
	for i in 3:
		k.b(Vector3(.0,.77+i*.147,-.496-i*.046),Vector3(1.141,.141,.075),"d2b27c","board","box",Vector3(-.326,.0,.0))
	for s in [-1.,1.]:k.b(Vector3(.431*s,.92,-.511),Vector3(.059,.622,.034),IRON,"rust","box",Vector3(-.326,.0,.0))
	k.b(Vector3(-.22,.796,.018),Vector3(.584,.299,.432),PAINT,"steel")
	k.b(Vector3(-.22,.943,.018),Vector3(.596,.015,.452),IVORY)
	k.b(Vector3(-.22,.816,.237),Vector3(.523,.244,.018),"16272b","steel")
	for n in 4:
		var x=-.402+n*.121
		k.beam(Vector3(x,.856,.246),Vector3(x,.856,.281),.086,BRASS if n==1 else RUBBER,"steel","round")
		k.b(Vector3(x,.878,.281),Vector3(.009,.031,.009),PAPER)
		k.b(Vector3(x,.767,.253),Vector3(.059,.016,.014),RED if n<2 else IVORY)
	key=k.part(root,k.frame*Vector3(-.225,.746,.262),Vector3(.074,.038,.036),k.uniform("ea6134",.05,.44,3.),"ball")
	k.beam(Vector3(-.438,.967,-.089),Vector3(-.382,1.668,-.055),.009,IRON,"steel")
	k.beam(Vector3(-.439,.968,-.089),Vector3(-.408,1.26,-.076),.019,RUBBER)
	k.b(Vector3(.177,.663,.221),Vector3(.303,.015,.314),PAPER,"base","box",Vector3(0,-.137,0))
	for j in 8:k.b(Vector3(.165,.674,.284-.021*j),Vector3(.167,.002,.006),RUBBER,"base","box",Vector3(0,-.137,0))
	var base=Vector3(.346,.661,-.098)
	var shades=[PAINT,BRASS,IRON,BRASS,IVORY,"b8d9ce","f3d799",BRASS,IRON,PAINT,PAINT]
	var form=[[.0,.136],[.047,.142],[.051,.104],[.112,.128],[.133,.115],[.155,.079],[.308,.114],[.327,.122],[.36,.168],[.411,.094],[.466,.063],[.472,.001]]
	var shell=k.revolve("fresnel",form,shades,24)
	k.component(root,shell,k.frame*base,45.,k.frame.basis)
	for s in [-1.,1.]:
		k.beam(base+Vector3(.125*s,.047,0),base+Vector3(.131*s,.366,.0),.018,BRASS,"steel")
		k.beam(base+Vector3(.124*s,.345,.0),base+Vector3(.083*s,.556,.0),.009,IRON,"steel")
	k.beam(base+Vector3(.082,.556,.0),base+Vector3(-.082,.556,.0),.012,RUBBER)
	cell=k.part(root,k.frame*(base+Vector3.UP*.231),Vector3(.191,.19,.191),k.uniform("ffdb97",.05,.4,4.3),"round")
	glow=k.lamp(base+Vector3(.0,.4,.335),"ffb778",1.,3.9)
	glow.shadow_enabled=false
	# The rope runs towards the mouth. A few separated twisted
	# strands and chipped timber point a walker towards the case.
	var coil=k.torus("coil",.222,.041,26)
	var mat=k.uniform("b68759",.0,.9)
	for j in 7:
		var p=k.frame*Vector3(-.939+.026*sin(j*2.29),.077+j*.039,-.103)
		p.y=w.height(p.x,p.z)+.056+j*.037
		k.component(root,coil,p,36.,Basis.from_euler(Vector3(.065,.041*j,.019*j)),mat)
	var prev=Vector3(-.802,.257,-.1)
	var source=k.frame
	for j in range(1,42):
		var tip=Vector3(-1.26-.319*sin(.781*j)-.5*sin(.291*j),.0,j*.333)
		var world=source*tip
		tip.y=w.height(world.x,world.z)+.036-source.origin.y
		if j not in [16,17,18,33,34]:
			k.beam(prev,tip,.033,"bc905d","base")
		elif j in [16,33]:
			for n in 5:k.beam(prev,prev+Vector3(.058*(n-2.),.035,.188),.008,IVORY)
		if j in [9,23,34,39]:
			var centre=tip+Vector3(-.342,.0,.0)
			k.b(centre,Vector3(.137,.059,1.176),"c6a06a","board","box",Vector3(.015,.21*sin(j),.04))
			k.b(tip+Vector3(.0,.125,.0),Vector3(.23,.255,.361),RED,"base","ball")
			k.b(tip+Vector3(.0,.103,.0),Vector3(.238,.268,.121),PAPER,"base","ball")
		prev=tip

func signal_post():
	for n in 3:
		var dir=Vector3(sin(n*TAU/3.),.0,cos(n*TAU/3.))
		var p=dir*.578
		k.beam(p-Vector3.UP*.15,dir*.088+Vector3.UP*1.092,.072,"cc8e4c","wash")
		k.beam(p-Vector3.UP*.138,dir*.515+Vector3.UP*.147,.094,IRON,"rust")
		k.beam(p*.5+Vector3.UP*.58,Vector3.UP*.47,.027,IRON,"steel")
		k.beam(p*.273+Vector3.UP*.931,p*.16+Vector3.UP*1.05,.091,IVORY,"steel")
	k.b(Vector3.UP*1.074,Vector3(.361,.077,.361),PAINT,"steel","round")
	k.b(Vector3.UP*1.145,Vector3(.208,.143,.208),BRASS,"steel","round")
	k.b(Vector3.UP*1.199,Vector3(.589,.078,.114),IRON,"steel")
	k.solid(Vector3.UP*.69,Vector3(.517,1.19,.452))
	for s in [-1.,1.]:
		k.b(Vector3(.276*s,1.351,.0),Vector3(.044,.376,.08),PAINT,"steel")
		k.beam(Vector3(.207*s,1.502,.0),Vector3(.34*s,1.502,.0),.103,BRASS,"steel","round")
		k.b(Vector3(.337*s,1.501,.0),Vector3(.041,.154,.158),RUBBER,"base","ball")
	lamp=Node3D.new()
	root.add_child(lamp)
	lamp.transform=k.frame*Transform3D(Basis.IDENTITY,Vector3.UP*1.502)
	backing=lamp.transform
	var rings=[[-.237,.001],[-.201,.092],[-.169,.16],[-.094,.202],[.144,.221],[.17,.249],[.199,.253],[.201,.211],[.172,.19]]
	var col=[IRON,PAINT,PAINT,"285661",BRASS,PAINT,BRASS,IVORY]
	k.component(lamp,k.revolve("signal",rings,col,36),Vector3.ZERO,115.,Basis(Vector3.RIGHT,PI*.5))
	k.part(lamp,Vector3(.0,.0,-.188),Vector3(.155,.157,.213),k.uniform(RUBBER,.1,.5),"ball")
	k.part(lamp,Vector3(.0,.0,.161),Vector3(.421,.037,.421),k.uniform("eeddb6",.51,.27),"round",Vector3(PI*.5,.0,.0))
	shine=k.part(lamp,Vector3(.0,.0,.188),Vector3(.395,.395,.059),k.uniform("fff7c2",.05,.17,7.3),"ball")
	shine.visible=false
	for i in 12:
		var phase=i*TAU/12.
		k.part(lamp,Vector3(sin(phase)*.235,cos(phase)*.235,.205),Vector3(.02,.02,.018),k.uniform(IRON,.61,.37),"ball")
	for j in range(-2,3):
		var width=2.*sqrt(.208*.208-pow(j*.072,2.))
		k.part(lamp,Vector3(.0,j*.072,.226),Vector3(width,.009,.038),k.uniform("303e43",.36,.51))
	shore_flash=k.lamp(Vector3(.0,1.49,.314),"ffecbc",.0,5.2)
	sight=k.row_label("西崖  07",Vector3(.0,1.076,-.187),.042,PAPER,PI,16.)
	led=k.part(root,k.frame*Vector3(.129,1.072,-.132),Vector3(.033,.037,.034),k.uniform("e1b667",.05,.76,2.9),"ball")
	var case_pos=Vector3(.975,.147,.3)
	k.b(case_pos,Vector3(.691,.375,.427),BLUE,"steel")
	k.b(case_pos+Vector3.UP*.174,Vector3(.717,.055,.452),"1e4a51","steel")
	k.solid(case_pos,Vector3(.72,.388,.445))
	for x in [-1.,1.]:
		k.b(case_pos+Vector3(.202*x,.031,.0),Vector3(.041,.374,.453),"ccae75","rust")
	k.row_label("M07  /  岸灯",case_pos+Vector3(.0,.03,-.223),.049,IVORY,PI,16.)
	k.b(case_pos+Vector3.UP*.2,Vector3(.32,.076,.127),RUBBER)
	k.beam(case_pos+Vector3(-.238,.19,.045),Vector3(.0,.257,.14),.029,RUBBER)
	k.beam(Vector3(.0,.257,.14),Vector3(.0,1.02,.043),.029,RUBBER)

func show_launch(dt,t,answer,light_on,rotation):
	if not boat:
		boat=Shuttle.new(w)
		boat.paint_name("远潮  12")
		bright=k.part(boat.node,Vector3(1.475,5.71,-.597),Vector3(.412,.419,.412),k.uniform("fff3c1",.01,.25,3.8),"ball")
		bright.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var path=TENDER+Vector3(sin(t*.082)*.93,.0,cos(t*.103)*.744)
	boat.pose(path,.471,.0,false,dt)
	bright.visible=answer
	shine.visible=light_on
	shore_flash.light_energy=3.1 if light_on else .0
	lamp.transform=backing*Transform3D(Basis(Vector3.UP,rotation),Vector3.ZERO)

func stop():
	if boat:boat.hide()
	if lamp:
		lamp.transform=backing
		shine.visible=false
		shore_flash.light_energy=.0

func tick(t,stage,near):
	if cell:
		var intensity=clampf(.37+.049*cos(t*3.41)+.03*sin(t*5.5),.11,1.)
		cell.visible=stage>=2
		key.visible=stage<2 and fmod(t,1.81)<.418
		glow.light_energy=(intensity+.83 if cell.visible else (.73 if key.visible else .231)) if near else .0
	if led:led.visible=stage!=3 or fmod(t,1.9)<.525
