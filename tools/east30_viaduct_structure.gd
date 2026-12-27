extends "res://tools/east30_viaduct_form.gd"
const PYLONS=[727.,917.]
const RISE=43.31
const ARCH_START=332.
const ARCH_END=458.
const SEAM=Color("a89e8e")
const CEMENT="c9c8be"
const CHAR="484d4f"
const CAP="8b9894"
const RIB="ad4a2f"
const TRACK="e5b46a"

func _ledge(s,cable=false):
	var clear=drop(s,.0)
	var p=at(s)
	var y=direction(s,true)
	var basis0=Basis.looking_at(y)
	var right=basis0.x
	grab(p)
	if clear<5.3:
		var h=clampf(clear+4.,4.3,13.)
		frame(p-UP*(h*.5+.84),right,UP,Vector2(8.61,h),2.327,.211,"948d82",STAIN,2)
		solid(Transform3D(basis0,p-UP*(h*.5+.84)),Vector3(8.61,h,2.327))
		pack("Abutment",499.,false)
		return
	var high=clear>50.
	var top=p-UP*2.694
	var ht=2.29 if high else 1.36
	var cap1=top-UP*ht*.5
	var w=7.896 if not cable else 17.252
	var thick=4.73 if cable else (3.76 if high else 2.576)
	frame(cap1,right,UP,Vector2(w,ht),thick,.172,CEMENT,LIMESTONE,2)
	frame(top-UP*.187,right,UP,Vector2(w+.115,.386),thick+.296,.061,ROCK_FACE,STAIN,2)
	solid(Transform3D(basis0,cap1),Vector3(w,ht,thick))
	for side in [-1.,1.]:
		var bearing=top+right*side*1.752
		for k in range(5):
			var centre=bearing+UP*(.061+.106*k)
			frame(centre,right,UP,Vector2(1.431-.117*(k%2),.105),1.52,.016,ASH if k%2==0 else SOOT,STEELPLATE if k%2==0 else JOINT,1)
		var at_edge=cap1+right*side*(.5*w-.769)
		slat(at_edge,at_edge-right*side*1.13-UP*ht,.516,CEMENT,LIMESTONE,.761)
		if cable:
			var collar=top+right*side*6.832
			frame(collar+UP*1.042,right,UP,Vector2(2.957,2.253),4.056,.127,WHITE_FOG,LIMESTONE,2)
	# The two walls of a tall pier flare at the foot. Transverse ties
	# remain visible from the valley and do not cross the road above.
	var footing=Vector3(p.x,p.y-clear-3.11,p.z)
	var depth=top.y-footing.y
	if cable:depth+=5.84
	for side in [-1.,1.]:
		var lane=1.83 if high else 1.79
		var x=lane if not cable else 4.318
		var head=top+right*x*side-UP*(ht-.113)
		var bottom=head-UP*depth+right*side*(.561 if high else .073)
		var a=2.406 if high else 1.686
		var extra=.967 if high else .351
		if cable:a=3.561
		var thickness=thick-.592
		var upper=outline(head,right*a*.5,y*thickness*.5,.178,2)
		var lower=outline(bottom,right*(a+extra)*.5,y*(thickness+extra)*.5,.194,2)
		skin([lower,upper],CEMENT,STAIN)
		var pillar=(head+bottom)*.5
		solid(Transform3D(basis0,pillar),Vector3(a+extra*.53,depth,thickness+.463*extra))
		var base0=bottom+UP*1.31
		frame(base0,right,UP,Vector2(a+extra+1.72,3.76),thickness+2.54,.199,CAP,STAIN,2)
		if high:
			for f in [-1.,1.]:
				var h=head+y*thickness*.5*f
				var l=bottom+y*(thickness+extra)*.5*f
				slat(h,l,.126,"948e82",SUNKEN,.069)
			for k in range(1,int(depth/9.)):
				var t=k*9./depth
				var c=head.lerp(bottom,t)
				var length=a+extra*t+.033
				frame(c,right,UP,Vector2(length,.086),thickness+extra*t+.033,.019,"837e73",STAIN,1)
	if high:
		var n=ceili(depth/32.)
		for j in range(1,n):
			var c=top-UP*(ht+depth*float(j)/n)
			frame(c,right,UP,Vector2((10.64 if cable else 5.401),1.371),thick*.592,.136,CAP,STAIN,1)
	pack("Pier",830.,true)

func _tower(s):
	_ledge(s,true)
	var origin=at(s)
	var forward=direction(s,true)
	var basis0=Basis.looking_at(forward)
	var right=basis0.x
	grab(origin)
	for side in [-1.,1.]:
		var foot=origin+right*side*6.991-UP*.679
		var apex=origin+right*side*4.827+UP*RISE
		var low=outline(foot,right*1.142,forward*1.896,.233,3)
		var high=outline(apex,right*.812,forward*1.209,.121,3)
		skin([low,high],WHITE_FOG,LIMESTONE)
		for f in [-1.,1.]:
			var a=foot+forward*1.914*f
			var b=apex+forward*1.225*f
			slat(a,b,.269,FOG,PAINTED,.163)
		var top=apex+UP*.281
		frame(top,right,UP,Vector2(1.842,.666),2.772,.137,FOG,PAINTED,3)
		lathe(top+UP*.27,UP,[[.0,.161],[.164,.167],[.278,.151],[.361,.0]],"ff3933",BEACON,11)
		for s0 in [-1.,1.]:
			for k in 10:
				# All lower anchors sit on the outside ledge, with the first
				# metres of the stay high enough for the full road envelope.
				var bay=15.+8.376*k
				var j=s+bay*s0
				var support=at(j,6.903*side)
				var local=Basis.looking_at(direction(j,true))
				var shoe=support-UP*.433
				frame(shoe,local.x,UP,Vector2(2.57,1.031),1.532,.124,ASH,ZINC,2)
				var bottom=support+UP*.657
				var height=22.46+2.029*k
				var ratio=height/RISE
				var fixed=foot.lerp(apex,ratio)+forward*s0*(1.85-.648*ratio)
				var strand=fixed-bottom
				var d=strand.normalized()
				rod(bottom,fixed,.094,"e8efe8",TENDON,9)
				rod(fixed-d*1.42,fixed+d*.21,.194,PINE,PAINTED,9)
				rod(support,bottom+d*.281,.247,ASH,STEELPLATE,10)
				rod(bottom-d*.293,bottom+d*2.672,.157,FOG,PAINTED,9)
				rod(bottom+d*.817,bottom+d*1.11,.166,"f5b648",MARKER,9)
				rod(bottom+d*2.561,bottom+d*2.721,.172,SILVER,STEELPLATE,9)
				# Bounds at road level are verified even on the inside sweep.
				for h in [1.,2.5,4.5,5.7]:
					var u=(h+support.y-bottom.y)/strand.y
					var p=bottom.lerp(fixed,u)
					var chain=j+(s-j)*u
					var lateral=local.x.dot(p-at(chain))
					assert(lateral*side>5.08,"Stay encroaches on road headroom")
	var beam=origin+UP*19.07
	for h in [19.07,39.26]:
		var cross=origin+UP*h
		var width=12.822 if h<21. else 10.713
		frame(cross,right,UP,Vector2(width,1.434),2.137,.116,WHITE_FOG,LIMESTONE,3)
		for sign0 in [-1.,1.]:
			var shoe=cross+right*sign0*(width*.5-1.298)
			slat(shoe,shoe+right*sign0*1.469-UP*1.87,.665,WHITE_FOG,STAIN,1.216)
	# An inset name plate with a narrow illuminated frame.
	for sign0 in [-1.,1.]:
		var p=beam+forward*sign0*1.127
		frame(p,right,UP,Vector2(6.38,1.249),.094,.061,PINE,PAINTED)
		var tf=Transform3D(basis0*Basis(UP,PI if sign0>.0 else .0),p+forward*sign0*.079)
		label(tf,"杉 谷 特 大 桥",.782,"f8efd8",205.)
	pack("CableStay",1055.,true)

func _arch():
	_ledge(ARCH_START)
	_ledge(ARCH_END)
	var n=24
	grab(at((ARCH_START+ARCH_END)*.5))
	for side in [-1.,1.]:
		var prev=O
		for i in n+1:
			var t=float(i)/n
			var rise=23.64*sin(PI*t)
			var s=lerpf(ARCH_START,ARCH_END,t)
			var p=at(s,(6.62-.809*sin(t*PI))*side)
			var apex=p+UP*(rise-.527)
			if i>0:
				slat(prev,apex,.881,RIB,PAINTED,1.263)
				strut(prev+UP*.496,apex+UP*.496,.139,"c89573",RUST,9)
			var anchor=at(s,6.422*side)
			frame(anchor-UP*.501,pose(s).basis.x,UP,Vector2(1.994,1.107),1.633,.082,RIB,PAINTED,2)
			if i>0 and i<n:
				var direction=apex-anchor
				rod(anchor,apex,.067,WHITE_FOG,TENDON,8)
				rod(anchor,anchor+direction.normalized()*1.442,.132,FIRED,PAINTED,9)
				rod(anchor+UP*.482,anchor+UP*.627,.149,WARM,MARKER,9)
			if side<.0 and i>=4 and i<=n-4 and i%3==1:
				var peer=at(s,6.62-.809*sin(t*PI),rise-.527)
				strut(apex,peer,.315,"8e493a",PAINTED,9)
				if i<17:
					var next=t+3./n
					var f=lerpf(ARCH_START,ARCH_END,next)
					var opposite=at(f,6.62-.809*sin(next*PI),23.64*sin(next*PI)-.527)
					strut(apex,opposite,.139,"9e5740",PAINTED,8)
			if i==12:
				ball(apex+UP*.774,Vector3.ONE*.161,"ff4624",BEACON,9)
			prev=apex
	pack("FogArch",856.,true)

func _gallery():
	grab(at(727.))
	var n=16
	for side in [-1.,1.]:
		var last=O
		for k in n+1:
			var s=696.+k*4.
			var anchor=at(s,6.269*side)
			var basis0=pose(s).basis
			var f=-basis0.z
			var normal=basis0.x
			var c=anchor+UP*3.12
			frame(c,normal,UP,Vector2(.761,6.55),.871,.084,CEMENT,STAIN,2)
			var deck=anchor-UP*.486
			frame(deck,normal,UP,Vector2(1.322,1.18),1.353,.14,ASH,LIMESTONE,2)
			var elbow=anchor+UP*4.34
			slat(elbow,elbow-normal*side*1.717+UP*2.03,.487,ROCK_FACE,STAIN,.679)
			if k!=0:
				var center0=last+UP*6.679
				var center1=anchor+UP*6.679
				slat(center0,center1,.942,ROCK_FACE,LIMESTONE,1.182)
				if s>=712. and s<=748.:
					var block=(c+last+UP*3.12)*.5
					var fraction=sin(PI*(s-709.)/43.)
					frame(block+normal*side*.403,f,UP,Vector2(4.561,6.221),.569,.073,OLD_STONE,STAIN)
					for i in range(-3,4):
						var h=block+UP*.778*i
						strut(h-f*2.18,h+f*2.18,.034,PINE,STEELPLATE,6)
					if fraction>.44:
						frame(block+normal*side*1.618+UP*(3.318+fraction*1.39),f,UP,Vector2(4.719,fraction*3.147),1.544,.096,OLD_STONE,STAIN)
			if side<.0:
				var roof=at(s,.0,6.573)
				frame(roof,normal,UP,Vector2(13.728,.852),4.687,.12,ROCK_FACE,STAIN,2)
				var beam=roof-UP*.479
				slat(beam-normal*6.211,beam+normal*6.211,.189,ASH,STEELPLATE,.238)
				if k%2:
					var lamp=roof-UP*.649
					frame(lamp,normal,UP,Vector2(2.177,.156),.412,.047,ASH,STEELPLATE)
					frame(lamp-UP*.089,normal,UP,Vector2(2.085,.061),.376,.017,WARM,LED)
					traffic_lights.append(lamp-UP*.453)
			if k==0 or k==n:
				var fwd=f*(-1. if k==0 else 1.)
				for j in 18:
					var p=anchor+UP*(.307+j*.317)+fwd*.46
					frame(p,normal,UP,Vector2(.723,.317),.037,.031,BLACK if j%2 else OCHRE,MARKER,1)
			last=anchor
	pack("RockGallery",514.,true)

func _retaining():
	# Close the short spans at the apron and at each abutment.
	for segment in [[2,26 if west else 47],[count-10,count-1]]:
		grab(r.line[segment[0]])
		for side in [-1.,1.]:
			var shell=[]
			for j in range(segment[0],segment[1]+1):
				var at0=r.line[j]+r.right[j]*side*(r.rim[j]-.122)
				var base_y=minf(at0.y-2.23,r.base[j*5+(0 if side<.0 else 4)]-1.566)
				shell.append([at0-UP*.403,Vector3(at0.x,base_y,at0.z)])
			skin(shell,OLD_STONE,STAIN,false,false,side<.0)
		pack("Retaining",372.,true)

func build(branch):
	bind(branch)
	_retaining()
	if west:
		for s in range(47,620,38):_ledge(s)
		for s in range(1032,1905,42):_ledge(s)
		for s in PYLONS:_tower(s)
	else:
		for s in range(89,330,31):_ledge(s)
		for s in range(490,867,32):_ledge(s)
		_arch()
		_gallery()
	return self
