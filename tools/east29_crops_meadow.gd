extends "res://tools/east29_crops_writer.gd"
# Native grasses, woody flowering shrubs and the last leaf clumps seen
# across the valley. The silhouettes carry through the last index level.
func _initialize():
	rng.seed=421954
	reset()
	distant_tea()
	save("tea_cloud")
	reset()
	grasses(false)
	save("silvergrass",Vector3(.014,.037,.089))
	reset()
	grasses(true)
	save("reedbed",Vector3(.019,.043,.091))
	reset()
	shrub()
	save("azalea",Vector3(.015,.034,.079))
	reset()
	beach()
	save("hibiscus",Vector3(.015,.034,.079))
	quit()

func distant_tea():
	var a=c("3a571d")
	var b=c("7b9e3f")
	var last=[]
	for h in 3:
		var ring=[]
		var size=[.339,.627,.409][h]
		var y=[-.091,.397,.738][h]
		for j in 6:
			var dir=around(j*TAU/6.+.217*h)
			var p=dir*size*r(.937,1.058)+Y*(y+r(-.056,.05))
			var normal=dir*[.91,.76,.366][h]+Y*[.04,.73,1.][h]
			var tone=a.lerp(b,h*.49)*r(.73,1.11)
			ring.append(v.size())
			add(p,normal,Vector2(j*.147,h*.5),tone,.37)
		if h:
			for j in 6:panel(0,last[j],last[(j+1)%6],ring[j],ring[(j+1)%6])
		last=ring
	add(Vector3(-.039,.873,.073),Y,Vector2(.5,1.),b,.37)
	for j in 6:triangle(0,last[j],last[(j+1)%6],v.size()-1)
	for j in 6:
		triangle(1,6+j,6+(j+1)%6,18)
		triangle(1,6+j,6+(j+1)%6,j)

func grasses(water:bool):
	var low=c("34501d") if water else c("45511f")
	var high=c("8f9f42") if water else c("8a9237")
	for j in 41:
		var d=around(j*SPIN)
		var origin=d*r(.019,.179)-Y*.064
		var width=around(j*SPIN+PI*.5)
		var rise=r(.497,1.29)
		var arc=r(.228,.657)
		if water:arc*=.61
		var col=low.lerp(high,r(.11,.94))
		var start=v.size()
		for k in 5:
			var t=k*.25
			var center=origin+d*arc*t*(.58+.42*t)+Y*(rise*t-arc*t*t*t*.734)
			var tip=width*lerpf(.028,.001,t)
			var normal=Y*(.11+t*t)-d+width*r(-.16,.11)
			for s in 2:
				add(center+tip*(s*2.-1.),normal,Vector2(s,t),col*(.484+.551*t),.116)
		for i in 4:panel(0,start+i*2,start+i*2+1,start+i*2+2,start+i*2+3)
		for i in 2:panel(1,start+i*4,start+i*4+1,start+i*4+4,start+i*4+5)
		if j%2:triangle(2,start,start+1,start+8)
		if j%6==1:triangle(3,start,start+1,start+8)
	for j in 13:
		var d=around(SPIN*j)
		var foot=d*r(.06,.271)-Y*.03
		var high_y=r(.873,1.493) if not water else r(.991,1.584)
		var head=foot+d*r(.06,.379)+Y*high_y
		var wind=(X*.23+Z*.07+d*.11)*r(.31,1.)
		var tip=head+wind+Y*r(.19,.45)
		if water:tip=head+d*.029+Y*.237
		var hue=c("743f24") if water else c("bca77b")
		var column=v.size()
		var side=around(SPIN*j+PI*.5)
		for p in [foot,foot.lerp(head,.51)-d*.037,head]:
			for s in 2:add(p+side*(s*2.-1.)*.007,d,Vector2(s,.5),high,.32)
		for tier in 3:
			panel(tier,column,column+1,column+2,column+3)
			panel(tier,column+2,column+3,column+4,column+5)
		if water:
			stem(head,tip,.024,.014,hue,.537,5,2)
		else:
			for k in 11:
				var u=k*.071
				var start=head.lerp(tip,u)
				var delta=around(k*SPIN)
				var end=start+delta*r(.013,.061)+Y*r(.041,.117)+wind*.34
				lamina(start,end,delta.cross(Y)*r(.0039,.01),hue*r(.73,1.178),.546,1 if k%3 else 2,.016)
		var thickness=.029 if water else .033
		lamina(head-Y*.014,tip,d*thickness,hue*.846,.557,4,.014)
		lamina(head-Y*.014,tip,side*thickness,hue,.557,4,.011)

func flowers(q:Vector3,normal:Vector3,hue:Color,size:float,big:bool):
	var u=normal.cross(X).normalized()
	var z=normal.cross(u).normalized()
	var start=v.size()
	var mid=q+normal*size*(.13 if big else .34)
	add(q,normal,Vector2(.5,.0),hue*.49,.716)
	for j in 5:
		var a=.4+j*TAU/5.
		var dir=u*cos(a)+z*sin(a)
		var side=dir.cross(normal)
		var tip=q+dir*size+normal*size*r(.16,.41)
		add(tip-side*size*.39,normal-dir*.23,Vector2(.0,1.),hue,.716)
		add(tip+normal*size*.071,normal,Vector2(.5,.879),hue*1.094,.716)
		add(tip+side*size*.396,normal-dir*.27,Vector2(1.,1.),hue,.716)
		for k in 3:
			triangle(0,start,start+1+3*j+k,start+1+(3*j+k+1)%15)
		triangle(1,start,start+2+j*3,start+2+((j+1)%5)*3)
	for lod in [2,3]:
		for j in 3:triangle(lod,start+2,start+5+j*3,start+8+j*3)
	if big:
		var stamen=mid+normal*size*.947
		stem(mid,stamen,.0031,.0017,c("e96c31"),.64,4,1)
		ball(stamen,Vector3.ONE*.009,c("ffc849"),.681,1,5,3)
	else:
		lamina(mid,mid+normal*size*.371,u*.006,c("ffe7a2"),.683,1)

func shrub():
	var low=c("305224")
	for j in 21:
		var dir=around(j*SPIN)
		var foot=dir*r(.04,.211)-Y*.086
		var distance=r(.093,.591)
		var height=.883+r(-.131,.141)-distance*distance*.982
		var crown=dir*distance+Y*height
		var middle=crown.lerp(foot,.499)-dir*r(.03,.11)
		pipe([foot,middle,crown],[.021,.019,.007],4,c("79513b"),.083,2)
		for k in 10:
			var axis=around(k*SPIN+.711*j)
			var q=crown.lerp(middle,.089*k)
			var reach=axis*r(.134,.271)+Y*r(.037,.157)
			var side=axis.cross(Y)*r(.053,.107)
			var hue=low.lerp(c("6f943b"),r(.03,.77))
			lamina(q,q+reach,side,hue,.419,4 if k%2 else 2,.034)
			if not k%3:
				var leaf_dir=around(r(.0,TAU))
				lamina(q+reach*.73,q+reach+leaf_dir*.127,leaf_dir.cross(Y)*.047,hue,.427,2,.032)
		for k in 5:
			var axis=around(k*SPIN+.31*j)
			var p=crown+axis*.101+Y*r(-.037,.089)
			flowers(p,(axis*.86+Y).normalized(),c("df5278").lerp(c("f099a9"),r(.05,.84)),r(.042,.087),false)

func beach():
	for j in 12:
		var d=around(j*SPIN)
		var foot=d*r(.016,.136)-Y*.07
		var top=d*r(.119,.517)+Y*r(.51,1.34)
		pipe([foot,foot.lerp(top,.62)-d*.091,top],[.026,.014,.003],5,c("866243"),.138,3)
		for k in 7:
			var q=top.lerp(foot,.091*k)
			var dir=around(j*.936+k*SPIN)
			var end=dir*r(.139,.268)+Y*r(.083,.169)
			var tone=c("32642b").lerp(c("729547"),r(.04,.491))
			leaf(q,end,Y+dir.cross(Y)*r(-.61,.638),r(.061,.137),.123,tone,.411,4,.046)
			if k<4:flowers(q+end,(dir+Y*.517).normalized(),c("b73e2f").lerp(c("ed8553"),r(.03,.58)),r(.059,.112),true)
