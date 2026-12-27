extends RefCounted
# The jetty axes face open water. Surface segments include continuous
# collision and a matching handrail, with two openings at the gangway.
const ROOTS=[Vector3(-1480.,0.,3612.),Vector3(-2936.,0.,4812.),Vector3(-600.,0.,6128.)]
const RUNS=[
	[Vector2(0,7.147),Vector2(11,7.74),Vector2(74,-5.03),Vector2(95,-6.814),Vector2(134,-6.814)],
	[Vector2(0,2.124),Vector2(6,2.226),Vector2(48,-6.814),Vector2(111,-6.814)],
	[Vector2(0,2.114),Vector2(9,2.229),Vector2(57,-6.814),Vector2(110,-6.814)]]
const HEAD=[.0,PI,PI*.5]
const NAMES=["月牙珠湾","白城港","暖流港"]
const SEA=-8.
const IRON="46524d"
const OCHRE="e1a446"
const CONCRETE="d6c8ab"
const JADE="336862"
const PANEL="295365"
const WOOD=["8a7056","9b8062","987a58","9a8360","a48963","a99073","98795f"]
var root=Node3D.new()
var w
var g
var k
var ramps=[]
var terminals=[]
var markers=[]
var slips=[]
var quay=[]
var seats=[]
var day=.0

func _init(world):
	w=world
	g=w.g
	root.name="客运码头"
	w.root.add_child(root)
	k=preload("res://scripts/east29_parts.gd").new(root)
	for i in ROOTS.size():
		k.region=2209+i
		k.at(ROOTS[i],HEAD[i])
		var line=RUNS[i]
		var n=line.size()-1
		var end=line[n].x
		var h=line[n].y
		ramps.append(k.frame)
		var aft=end-19.4
		var f=k.frame
		terminals.append(f*Vector3(-1.215,h+.027,aft-4.62))
		markers.append(f*Vector3(0.,line[0].y+.07,2.91))
		slips.append(f*Vector3(-5.741,SEA,aft))
		quay.append(f*Vector3(.0,h+.033,end-9.))
		for j in n:section(line[j],line[j+1],j==n-1,i)
		port(i,end,h)
		for j in range(3,roundi(end),16):pillar_sign(i,j)
		k.finish(763.)
		w.hamlets.shelter(w.xy(terminals[i]),32.)
		w.hamlets.shelter(w.xy(markers[i]),24.)

func ramp_y(idx,t):
	var line=RUNS[idx]
	for j in line.size()-1:
		var a=line[j]
		var b=line[j+1]
		if t<=b.x:return lerpf(a.y,b.y,inverse_lerp(a.x,b.x,t))
	return line[-1].y

func section(a,b,last,i):
	var wide=4.82 if last else 3.94
	var delta=b-a
	var slope=atan2(delta.y,delta.x)
	var rot=Vector3(-slope,0.,0.)
	var center=Vector3(0.,(a.y+b.y)*.5,(a.x+b.x)*.5)
	var length=delta.length()
	var tr=Basis(Vector3.RIGHT,-slope)
	k.solid(center+tr*Vector3.DOWN*.107,Vector3(wide,.214,length+.042),null,rot)
	var n=ceili(length/.307)
	for j in n:
		var p=center+tr*Vector3(0.,-.066,length*((j+.5)/n-.5))
		k.b(p,Vector3(wide,.126,length/n-.009),WOOD[(7*i+3*j+j/7)%WOOD.size()],"board","box",rot)
		if j%3==0:
			for s in [-1.,1.]:
				k.b(p+tr*Vector3(s*(wide*.5-.28),.065,.0),Vector3(.043,.011,.043),IRON,"steel","pipe",rot)
	var m=ceili(length/3.28)
	for s in [-1.,1.]:
		var x=(wide*.5-.182)*s
		k.b(center+tr*Vector3(x,-.254,0),Vector3(.319,.321,length+.14),"776951","board","box",rot)
		for j in range(m+1):
			var p=center+tr*Vector3(x,.0,length*(float(j)/m-.5))
			if j<m:
				var tip=p+tr*Vector3.BACK*(length/m)
				var boarding=last and s<.0 and tip.z>b.x-26. and p.z<b.x-13.
				if not boarding:
					for height in [.39,.786,1.091]:
						k.beam(p+Vector3.UP*height,tip+Vector3.UP*height,.085 if height>1. else .032,IRON if height<1. else "a68c69","steel" if height<1. else "board")
					k.solid((p+tip)*.5+Vector3.UP*.532,Vector3(.124,1.089,length/m+.024),null,rot)
				else:
					k.b((p+tip)*.5+Vector3.UP*.013,Vector3(.112,.026,length/m-.011),OCHRE,"steel","box",rot)
					k.solid((p+tip)*.5+Vector3.UP*.193,Vector3(.116,.414,length/m+.024),null,rot)
			var world_p=k.frame*p
			var bottom=minf(p.y-.557,w.height(world_p.x,world_p.z)-.31)
			var tall=p.y-bottom
			k.b(p-Vector3.UP*tall*.5,Vector3(.338,tall+.16,.333),"706452","board","round")
			if last and s<.0 and p.z>b.x-26. and p.z<b.x-13.:continue
			k.b(p+Vector3.UP*.536,Vector3(.104,1.231,.109),IRON,"steel","round")
			k.b(p+Vector3.UP*.074,Vector3(.166,.211,.169),"615546","steel","pipe")
			k.b(p+Vector3.UP*1.137,Vector3(.164,.108,.164),"86715e","board","round")

func pillar_sign(i,t):
	var p=Vector3(1.658,ramp_y(i,t),t)
	k.b(p+Vector3.UP*1.64,Vector3(.12,3.31,.12),IRON,"steel","taper")
	k.b(p+Vector3.UP*3.33,Vector3(.343,.41,.343),"fff5de","lamp_east","round")
	k.b(p+Vector3.UP*3.606,Vector3(.526,.165,.526),IRON,"steel","taper")
	k.b(p+Vector3.UP*3.14,Vector3(.393,.11,.393),IRON,"steel","round")
	if t==3:
		k.b(p+Vector3(-1.666,3.139,0),Vector3(3.58,.981,.128),PANEL,"steel")
		k.b(p+Vector3(-3.339,1.64,0),Vector3(.122,3.31,.122),IRON,"steel","taper")
		var name="前往  "+NAMES[1-i]+"    ›" if i<2 else "暖流港观海长堤"
		k.row_label(name,p+Vector3(-1.667,3.241,-.071),.326,"f4efce",PI,89.)
		k.row_label("潮汐 07    /    常年通航" if i<2 else "尽头有观海席",p+Vector3(-1.667,2.889,-.071),.144,"b9dad5",PI,48.)
		k.row_label(NAMES[i],p+Vector3(-1.667,3.156,.071),.391,"fff4d1",.0,89.)

func port(i,end,h):
	var through=i<2
	var signboard=Vector3(1.862,h,end-23.94)
	var roof=Vector3(.0,h,end-29.31)
	if through:
		k.b(signboard+Vector3.UP*1.46,Vector3(.213,2.98,.191),IRON,"steel")
		k.b(signboard+Vector3.UP*2.44,Vector3(.105,1.067,2.659),JADE,"board")
		k.row_label(NAMES[1-i],signboard+Vector3(-.071,2.581,0),.34,"ffedca",-PI*.5,72.)
		k.row_label("E   乘船    /    免费",signboard+Vector3(-.071,2.197,0),.189,"fff2c1",-PI*.5,41.)
		k.b(signboard+Vector3.UP*1.04,Vector3(.52,.734,.821),"dcca9d","steel")
		k.b(signboard+Vector3(-.282,1.06,.0),Vector3(.146,.544,.61),"2d4246","steel")
		k.b(signboard+Vector3(-.369,1.137,.0),Vector3(.029,.22,.449),"97c6c2","cool_east")
		for j in 3:
			k.b(signboard+Vector3(-.382,.937,(j-1)*.131),Vector3(.04,.064,.071),"d1d2c4","base")
		k.solid(signboard+Vector3.UP*1.114,Vector3(.57,2.24,.887))
		k.b(roof+Vector3.UP*3.079,Vector3(4.828,.19,6.776),"416d72","steel")
		k.b(roof+Vector3.UP*2.974,Vector3(3.944,.09,6.271),"d2b98e","board")
		for s in [-1.,1.]:
			for dir in [-1.,1.]:
				var foot=roof+Vector3(2.091*s,0.,2.846*dir)
				k.b(foot+Vector3.UP*1.495,Vector3(.182,3.128,.181),"496065","steel")
				k.solid(foot+Vector3.UP*1.495,Vector3(.182,3.128,.181))
			k.b(roof+Vector3(1.096*s,2.911,0),Vector3(.13,.067,2.056),"fff6ed","lamp_east")
			k.b(roof+Vector3(2.145*s,1.793,0),Vector3(.041,1.654,5.538),"b4d5d9","glass")
			k.solid(roof+Vector3(2.145*s,1.37,0),Vector3(.134,2.79,5.57))
	for s in [-1.,1.]:
		var point=Vector3(s*1.722,h,end-6.931)
		var seat=k.frame*Transform3D(Basis(Vector3.UP,-PI*.5*s),point)
		seats.append([seat,49 if i==0 else (241 if i==1 else 245)])
		for side in [-1.,1.]:
			k.b(point+Vector3(.0,.227,side*.783),Vector3(.52,.481,.127),IRON,"steel")
		for j in 5:k.b(point+Vector3(-s*(.23-j*.119),.483,0),Vector3(.11,.086,2.034),"c5986b","board")
		for j in 3:k.b(point+Vector3(s*.265,.615+j*.137,0),Vector3(.075,.114,2.044),"bd8d5d","board")
		k.solid(point+Vector3.UP*.26,Vector3(.58,.528,2.067))
		for z in [end-1.,end-11.817,end-26.42]:
			var p=Vector3(s*2.153,h,z)
			k.b(p+Vector3.UP*.216,Vector3(.323,.421,.323),IRON,"steel","round")
			k.b(p+Vector3.UP*.413,Vector3(.497,.103,.497),"ce9038","steel","round")
			for j in 4:k.b(p+Vector3.UP*(.083+j*.054),Vector3(.391,.051,.391),"978264","board","round")
	k.solid(Vector3(0.,h+.525,end-.111),Vector3(4.62,1.071,.153))
	for y in [.3,.662,1.06]:k.b(Vector3(.0,h+y,end-.119),Vector3(4.55,.093,.102),IRON,"steel")
	for post in [-1.91,.0,1.91]:k.b(Vector3(post,h+.547,end-.119),Vector3(.135,1.101,.135),IRON,"steel")
	if not through:
		for y in [.37,.79,1.114]:k.b(Vector3(-2.241,h+y,end-19.9),Vector3(.097,.09,16.82),IRON,"steel")
		k.solid(Vector3(-2.241,h+.54,end-19.9),Vector3(.134,1.07,16.82))

func step(light):
	if absf(day-light)>.021:
		day=light
		k.lit(light)
