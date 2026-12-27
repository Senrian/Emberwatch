extends SceneTree
# Botanical details at the two inland landings. Each flower is assembled
# around a stem and calyx, with individual curled petals and a seed head.
const DIR="res://assets/garden29/"
const U=Vector3.UP
const GOLD=2.39996323
var rng=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var uv=PackedVector2Array()
var pigments=PackedColorArray()
var triangles=[]

func _initialize():
	rng.seed=1771241
	reset()
	bloom(false)
	save("waterlily")
	reset()
	bloom(true)
	save("lotus")
	reset()
	pad(false)
	save("floating_leaf")
	reset()
	pad(true)
	save("lotus_leaf")
	reset()
	cattails()
	save("bulrush")
	quit()

func reset():
	vertices.clear()
	normals.clear()
	uv.clear()
	pigments.clear()
	triangles=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]

func save(name:String):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=pigments
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=triangles[0]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.0056:triangles[1],.017:triangles[2]})
	print(name," ",ResourceSaver.save(mesh,DIR+name+".res",ResourceSaver.FLAG_COMPRESS)," faces ",triangles.map(func(a):return int(a.size()/3)))

func rand(a:float,b:float)->float:return rng.randf_range(a,b)
func ray(a:float)->Vector3:return Vector3(cos(a),.0,sin(a))

func add(p:Vector3,n:Vector3,c:Color,u:float,t:float,part:float):
	vertices.append(p)
	normals.append(n.normalized())
	uv.append(Vector2(u,t))
	pigments.append(Color(c.r,c.g,c.b,part))

func surface(start:int,length:int,width:int,show:int=3):
	for lod in show:
		var step=1<<lod
		var across=mini(step,maxi(width/2,1))
		for i in range(0,length,step):
			for j in range(0,width,across):
				var a=start+i*(width+1)+j
				var b=a+mini(width-j,across)
				var off=mini(step,length-i)*(width+1)
				for k in [a,b,a+off,a+off,b,b+off]:triangles[lod].append(k)

func stem(base:Vector3,end:Vector3,r1:float,r2:float,colour:Color,part:float=.0,show:int=3):
	var first=vertices.size()
	var tangent=(end-base).normalized()
	var side=tangent.cross(Vector3.RIGHT).normalized()
	var along=tangent.cross(side)
	for i in 2:
		var sides=12 if part>.9 else 6
		for j in sides+1:
			var a=TAU*j/sides
			var normal=side*cos(a)+along*sin(a)
			add(base.lerp(end,i)+normal*lerpf(r1,r2,i),normal,colour,float(j)/sides,float(i),part)
	surface(first,1,12 if part>.9 else 6,show)

func petal(core:Vector3,a:float,r:float,width:float,lift:float,colour:Color,bottom:Color,lotus:bool):
	var first=vertices.size()
	var axis=ray(a)
	var side=axis.cross(U)
	for j in 7:
		var t=j/6.
		var spread=pow(sin(PI*t)*.95+.017,.78)
		var h=lift*pow(t,1.36)+.017*sin(PI*t)
		var splay=sin(t*PI*.57) if lotus else t
		for i in 5:
			var across=(i-2)*.5
			var cup=spread*across*across*width*.423
			var tip=axis*splay*r+U*(h+cup)
			tip+=side*width*spread*across
			var normal=U-axis*lift/maxf(.03,r)*t-side*across*.57
			var hue=bottom.lerp(colour,smoothstep(.16,.91,t))
			add(core+tip,normal,hue,.5+.5*across,t,.68)
	surface(first,6,4)

func bloom(lotus:bool):
	var core=U*(.624 if lotus else .038)
	var pink=Color("c44e78").srgb_to_linear()
	var cream=Color("f9eacd").srgb_to_linear()
	var green=Color("536623").srgb_to_linear()
	var heart=Color("e4ad1d").srgb_to_linear()
	stem(Vector3.DOWN*.55,core,.008,.006,green)
	for band in 3:
		var count=[11,9,7][band]
		for i in count:
			var angle=i*TAU/count+band*GOLD*.57
			var size=rand(.091,.124)*(.92-band*.174)
			var wide=rand(.021,.031)
			var h=rand(.016,.039)+.024*band
			var dye=cream.lerp(Color("ffeab5").srgb_to_linear(),rand(.02,.24))
			var bottom=Color("ecad23").srgb_to_linear()
			if lotus:
				wide*=1.514
				h*=1.417
				dye=pink.lerp(cream,rand(.034,.197))
				bottom=Color("f6e8d9").srgb_to_linear()
			petal(core,angle,size,wide,h,dye,bottom,lotus)
	for j in 19:
		var a=TAU*j/19.
		var dir=ray(a)
		var start=core+dir*.017
		var end=core+dir*.023+U*rand(.019,.037)
		stem(start,end,.0017,.0021,heart,.89,1)
		stem(end,end+U*.005,.0031,.0009,cream,.89,1)
	var center=core+U*.028
	stem(core,center,.007,.017,heart,.89)
	stem(center,center+U*.004,.017,.0003,Color("dfb72a").srgb_to_linear(),.89)

func pad(lotus:bool):
	var base=Vector3.UP*(.386 if lotus else .012)
	var hue=Color("5e842d").srgb_to_linear() if lotus else Color("46632f").srgb_to_linear()
	var dusk=Color("1d4626").srgb_to_linear()
	stem(Vector3.DOWN*.42,base,.007,.006,dusk)
	var start=vertices.size()
	var span=TAU-.27 if not lotus else TAU
	for j in 9:
		var t=j/8.
		for i in 49:
			var a=span*i/48.
			var radius=t*(.364 if lotus else .233)
			var wave=sin(3.*a+.23)+.47*cos(7.*a)+.18*sin(13.*a+.32)
			var undulation=.083*wave
			var height=radius*(.171+undulation*.92) if lotus else radius*(.043+undulation*.34)
			var ripple=.024*cos(18.*a)*t*t
			var p=ray(a)*radius*(.98+wave*.049+ripple)+U*height
			p.z*=.891
			if lotus:p.y+=radius*radius*.41+p.x*.167
			var normal=U-ray(a)*(.31+undulation)*t
			var shade=hue.lerp(dusk,.071+.48*absf(t-.68))
			add(base+p,normal,shade,a,t,.32)
	surface(start,8,48)

func cattails():
	var green=Color("758338").srgb_to_linear()
	var reed=Color("93944a").srgb_to_linear()
	var fur=Color("764931").srgb_to_linear()
	for j in 23:
		var dir=ray(GOLD*j)
		var side=dir.cross(U)
		var start=dir*rand(.048,.177)-U*.11
		var reach=rand(.19,.54)
		var rise=rand(.26,1.13)
		var size=rand(.026,.054)
		var base=vertices.size()
		for i in 9:
			var t=i/8.
			var root=start+dir*reach*t*t+U*(rise*t+.326*sin(PI*t))
			var right=side.rotated(dir,t*.69)
			var normal=(dir+U*(t-.5)).normalized()
			var shade=green.lerp(reed,t)
			var width=size*(1.-pow(t,3.)*.93)
			add(root-right*width*.5,normal,shade,0.,t,.0)
			add(root+right*width*.5,normal,shade,1.,t,.0)
		surface(base,8,1)
	for i in 5:
		var dir=ray(GOLD*i)
		var root=dir*rand(.061,.146)-U*.11
		var tip=root+U*rand(1.16,1.47)+dir*rand(.07,.24)
		var axis=(tip-root).normalized()
		var length=rand(.13,.226)
		stem(root,tip,.011,.008,green)
		stem(tip,tip+axis*.014,.009,.018,fur,.91)
		stem(tip+axis*.014,tip+axis*length,.018,.017,fur,.91)
		stem(tip+axis*length,tip+axis*(length+.012),.017,.003,fur,.91)
		stem(tip+axis*length,tip+axis*(length+.068),.003,.001,reed,.91,2)
