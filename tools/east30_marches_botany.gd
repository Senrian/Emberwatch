extends "res://tools/east29_crops_writer.gd"
# Indexed leaves, seed heads and compact flowering clumps. The furthest
# index keeps the bent stem and petal mass instead of a camera-facing quad.
const DEST="res://assets/east30_marches/"
func _initialize():
	rng.seed=416511
	reset()
	fescue()
	store("fescue")
	for i in 3:
		reset()
		flowering(i)
		store(["marguerite","gentian","buttercup"][i])
	quit()

func store(name):
	surface(Vector3(.0097,.027,.061))
	shape.resource_name=name
	var code=ResourceSaver.save(shape,DEST+name+".res",ResourceSaver.FLAG_COMPRESS)
	print(name," ",code," ",shape.get_aabb())

func fescue():
	for j in 43:
		var yaw=j*SPIN
		var dir=around(yaw)
		var side=around(yaw+PI*.5)
		var s=j%7
		var q=around(s*SPIN)*(.298 if s>0 else .041)+dir*r(.012,.119)
		var arc=dir*r(.071,.276)+X*.087
		var rise=r(.173,.426)
		var width=r(.008,.023)
		var tint=c("699737").lerp(c("c7b751"),r(.0,.779))
		var first=v.size()
		for i in 4:
			var t=i/3.
			var p=q+Y*(rise*t-.039-.091*t*t*t)+arc*t*t
			var w=side*width*(1.-t*.819)
			var normal=Y*(.327+t)-dir
			for k in 2:add(p+w*(k*2.-1.),normal,Vector2(k,t),tint*(.466+.693*t),.093)
		for i in 3:panel(0,first+2*i,first+2*i+1,first+2*i+2,first+2*i+3)
		panel(1,first,first+1,first+4,first+5)
		triangle(1,first+4,first+5,first+6)
		if j%3!=2:triangle(2,first,first+1,first+6)
		if j%6==0:triangle(3,first,first+1,first+6)
	for j in 6:
		var dir=around(j*SPIN)
		var side=around(j*SPIN+1.58)
		var start=dir*.29-Y*.04
		var root=start+dir*r(.09,.23)+Y*r(.273,.531)
		var stalk=root+dir*r(.037,.098)+Y*r(.074,.127)
		var tint=c("bcad61").lerp(c("839034"),r(.06,.93))
		lamina(start,root,side*.0061,c("829a44"),.155,3,.021)
		for i in 7:
			var a=root.lerp(stalk,i*.119)
			var d=around(i*SPIN)
			lamina(a,a+Y*r(.032,.061)+d*.014,d.cross(Y)*.0049,tint,.544,1)
		lamina(root,stalk+Y*.016,side*.013,tint,.537,3)

func flowering(species:int):
	var bud=[c("fffbe8"),c("3855e6"),c("ffd43d")][species]
	var root_tint=[c("ac7739"),c("20235c"),c("b26014")][species]
	var count=[6,5,7][species]
	for i in count:
		var dir=around(i*SPIN)
		var start=dir*r(.063,.169)-Y*.026
		var height=r(.269,.449)*[1.,.714,.953][species]
		var end=start+Y*height+dir*r(.057,.197)
		var mid=start.lerp(end,.417)-dir*.04
		var branch=c("718f36").lerp(c("385c23"),r(.06,.874))
		pipe([start,mid,end],[.0048,.0036,.0027],4,branch,.127,2)
		lamina(start,end,dir.cross(Y)*.0071,branch,.143,4,.011)
		for j in 5:
			var d=around(i*.9+j*SPIN)
			var q=start.lerp(mid,.176+j*.169)
			var spread=d*r(.054,.114)+Y*r(.018,.071)
			var tint=c("3b6b29").lerp(c("8aa733"),r(.17,.913))
			leaf(q,spread,Y,.019 if species==1 else .012,.026,tint,.313,3,.027)
		var axis=(dir*r(.193,.938)+Y).normalized()
		var side=axis.cross(X).normalized()
		var along=axis.cross(side).normalized()
		var radius=r(.032,.051)
		var n=[13,5,6][species]
		var depth=[.217,1.432,.531][species]
		var w=[.213,.611,.571][species]
		var pigment=bud*r(.84,1.1)
		var off=v.size()
		add(end,axis,Vector2(.5,.0),root_tint,.711)
		for j in n:
			var a=TAU*j/n
			var outward=side*cos(a)+along*sin(a)
			var cross=outward.cross(axis)
			var norm=axis-outward*depth
			var tip=end+radius*(outward+axis*depth*r(.74,1.11))
			var midpt=end.lerp(tip,.587)-axis*radius*.113
			var dark=pigment.lerp(root_tint,.31)
			var broad=cross*w*radius
			add(midpt-broad,norm,Vector2(.0,.41),dark,.709)
			add(midpt+broad,norm,Vector2(1.,.41),dark,.709)
			add(tip-broad*.719,norm,Vector2(.0,.871),pigment,.72)
			add(tip+axis*radius*.071+outward*radius*.117,norm,Vector2(.5,1.),pigment,.72)
			add(tip+broad*.719,norm,Vector2(1.,.871),pigment,.72)
			var a0=off+1+5*j
			triangle(0,off,a0,a0+1)
			triangle(0,a0,a0+1,a0+3)
			triangle(0,a0,a0+2,a0+3)
			triangle(0,a0+1,a0+4,a0+3)
			triangle(1,off,a0+2,a0+4)
			triangle(2,off,a0+3,off+4+5*((j+1)%n))
		for j in 3:triangle(3,off,off+4+5*(j*n/3),off+4+5*(((j+1)%3)*n/3))
		ball(end+axis*.006,Vector3(.014,.013,.014),c("ffc431") if species!=1 else c("efd772"),.572,2,6,3)
