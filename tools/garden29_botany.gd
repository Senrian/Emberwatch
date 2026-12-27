extends SceneTree
# Rebuild the agrarian clumps without exporting a dependency on the
# authoring script. The bundled meshes share their breeze and touch material.
# godot --headless --script res://tools/garden29_botany.gd
var prng=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var tex=PackedVector2Array()
var cuts=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
var level:int
var hues:Dictionary={}
const UP=Vector3.UP
const AXIS=2.3999632
const NAMES=["lavandin","spelt","silvergrass","cornrose","rosehip","thrift"]

func _initialize():
	for family in NAMES.size():
		vertices.clear()
		normals.clear()
		colors.clear()
		tex.clear()
		for lod in 4:
			level=lod
			cuts[lod]=PackedInt32Array()
			prng.seed=1203498+family*9227
			match family:
				0:lavandin()
				1:spelt()
				2:miscanthus()
				3:cornrose()
				4:rosehip()
				5:thrift()
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=vertices
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_TEX_UV]=tex
		data[Mesh.ARRAY_COLOR]=colors
		data[Mesh.ARRAY_INDEX]=cuts[0]
		var mesh=ArrayMesh.new()
		mesh.resource_name=NAMES[family]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.005:cuts[1],.014:cuts[2],.039:cuts[3]})
		var result=ResourceSaver.save(mesh,"res://assets/garden29/"+NAMES[family]+".res",ResourceSaver.FLAG_COMPRESS)
		print(NAMES[family]," ",result," ",vertices.size()," vertices ",cuts.map(func(q):return int(q.size()/3))," faces ",mesh.get_aabb())
		if result!=OK:quit(1)
	quit()

func rand(a:float,b:float)->float:
	return prng.randf_range(a,b)

func hue(code:String,brightness:float=1.)->Color:
	if not hues.has(code):hues[code]=Color(code).srgb_to_linear()
	return hues[code]*brightness

func ray(a:float)->Vector3:
	return Vector3(cos(a),0.,sin(a))

func v(p:Vector3,n:Vector3,c:Color,u:float,t:float,kind:float)->int:
	vertices.append(p)
	normals.append(n.normalized())
	colors.append(Color(c.r,c.g,c.b,kind))
	tex.append(Vector2(u,t))
	return vertices.size()-1

func tri(a:int,b:int,c:int):
	cuts[level].append(a)
	cuts[level].append(b)
	cuts[level].append(c)

# A continuous ribbon with both asymmetrical twisting and longitudinal curl.
# Wide sheaves only replace real blades and corollas below the pixel scale.
func blade(origin:Vector3,delta:Vector3,bend:Vector3,across:Vector3,widths:Array,colour:Color,kind:float,twist:float=.0,light:float=.68):
	var length=widths.size()-1
	var last=0
	for i in length+1:
		var t=float(i)/length
		var p=origin+delta*t+bend*(4.*t*(1.-t))
		var direction=(delta+bend*(4.-8.*t)).normalized()
		var side=across.rotated(direction,twist*t)
		var normal=direction.cross(side).normalized()
		if normal.y<-.03:normal=-normal
		var c=colour*lerpf(light,1.09,t)
		var index=v(p-side*widths[i]*.5,normal-.24*side,c,0.,t,kind)
		v(p+side*widths[i]*.5,normal+.24*side,c,1.,t,kind)
		if i>0:
			tri(last,index,last+1)
			tri(index,index+1,last+1)
		last=index

func leaf(base:Vector3,length:float,elevation:float,lift:float,angle:float,width:float,c:Color):
	var d=ray(angle)
	var widths=([width*.32,width,width*.57,.0007] if level==0 else [width*.49,width,.0013])
	blade(base,d*length+UP*elevation,UP*lift,d.cross(UP),widths,c,.18,rand(-.67,.58),.46)

func slim(base:Vector3,end:Vector3,arc:Vector3,angle:float,size:float,tone:Color):
	blade(base,end-base,arc,ray(angle),[size,size*.77,size*.53] if level==0 else [size,size*.64],tone,.03,1.17)

func lavandin():
	var foliage=hue("738253")
	var shade=hue("425039")
	var stem=hue("7e915d")
	var purple=hue("7152b9")
	var light=hue("9977de")
	var dark=hue("502885")
	# The silvery crown forms the irregular shoulder of a low rounded hedge.
	var count=[24,16,9,6][level]
	for i in count:
		var a=i*AXIS
		var spread=sqrt(float(i)/count)
		var dir=ray(a)
		var foot=dir*.06*spread
		var depth=rand(.22,.37)*spread
		var tip=foot+dir*depth+UP*(rand(.546,.618)-.197*spread*spread)
		var across=dir.cross(UP)
		var head=UP*rand(.095,.163)+dir*(.14*depth)
		var dye=dark.lerp(purple,rand(.35,.97))
		var girth=[.007,.014,.041,.184][level]
		var curve=dir*depth*.15
		if level<3:slim(foot,tip,curve,a,girth*.74,stem)
		if level==0 and (i%2==0 or i<3):
			# Six pairs of alternating whorls on each stalk. Side buds vary in
			# height so bands do not turn into a uniformly striped cylinder.
			var axis=head.normalized()
			for pair in 7:
				var t=pow(pair/7.,.81)
				var at=tip+head*t
				var length=rand(.008,.014)*(1.-.28*t)
				for j in 3:
					var radial=ray(a*2.1+pair*1.745+j*TAU/3.)
					var petal=(axis*.49+radial*.92).normalized()
					var side=axis.cross(radial).normalized()
					var far=at+petal*length
					var c=dye.lerp(light,rand(.18,.86))
					blade(at,far-at+axis*length*.74,axis*length*.23,side,[.008,.009],c,.62,.3,.41)
			blade(tip,head,Vector3.ZERO,across,[.011,.015,.006],dark,.57,1.14)
		elif level<=2:
			var w=.033 if level<=1 else .067
			blade(tip,head,dir*.005,across,[.76*w,w,.37*w],dye,.63,.98)
			if level<=1:blade(tip,head,Vector3.ZERO,dir,[.017,.021,.008],dye.lerp(light,.18),.63,.6)
		else:
			blade(foot,tip-foot,UP*.012,across,[.185,.277,.197],shade,.14,.52,.68)
			blade(tip-UP*.112,head+UP*.132,dir*.071,across,[.21,.269,.094],dye,.58,.38)
		for j in [3,2,1,0][level]:
			var at=foot.lerp(tip,rand(.23,.7))
			leaf(at,rand(.048,.129),rand(.026,.092),.019,a+j*2.4,[.013,.037,.083,.1][level],foliage)
	if level<3:
		for i in [37,18,9][level]:
			var a=i*AXIS
			leaf(ray(a)*.029,rand(.18,.37),rand(.14,.29),rand(.035,.097),a,[.036,.075,.18][level],foliage.lerp(shade,rand(.0,.87)))

func spelt():
	var straw=hue("c3933c")
	var sun=hue("f3d487")
	var leaf_colour=hue("a7934d")
	var count=[16,12,9,6][level]
	for j in count:
		var a=j*AXIS
		var tilt=rand(-.23,.36)
		var h=rand(.721,.973)
		var base=ray(a)*sqrt((j+.25)/count)*.291
		var tip=base+UP*h+ray(a)*tilt*.38
		var axis=(UP+ray(a)*tilt+Vector3(.25,0,.081)).normalized()
		var length=rand(.135,.184)
		var size=[.006,.016,.034,.106][level]
		var tone=straw.lerp(sun,rand(.29,.82))
		slim(base,tip,-ray(a)*tilt*.1,a,size,leaf_colour)
		for j2 in [4,2,1,1][level]:
			var p=base.lerp(tip,rand(.16,.76))
			leaf(p,rand(.16,.33),rand(-.15,.13),rand(.086,.172),a+j2*AXIS,[.025,.041,.092,.14][level],tone.lerp(leaf_colour,.52))
		if level==0 and j%2==0:
			for i in 11:
				var start=tip+axis*length*(i/11.)
				var direction=ray(a+i*2.99)
				var out=direction*rand(.011,.019)*(1.-i*.049)
				var step=axis*rand(.018,.028)
				var c=tone.lerp(sun,rand(.15,.78))
				blade(start,step+out,direction*.003,direction.cross(UP),[.005,.013,.003],c,.51,.44,.56)
				var whisker=(axis+direction*.23).normalized()*rand(.046,.089)
				blade(start+step+out,whisker,Vector3.ZERO,direction.cross(UP),[.0016,.00028],sun,.82)
		else:
			var wide=[.032,.034,.074,.147][level]
			blade(tip-axis*.043,axis*(length+.056),ray(a)*.019,ray(a+PI*.5),[wide*.72,wide,.48*wide],tone,.57,.42)
			if level<=1:blade(tip,axis*(length+.057),Vector3.ZERO,ray(a),[.022,.005],sun,.81,.35)

func miscanthus():
	var blade_colour=hue("a59354")
	var stalk=hue("ac895a")
	var fluff=hue("f2dfb1")
	for j in [33,20,12,9][level]:
		var angle=AXIS*j
		var foot=ray(angle)*rand(.03,.187)
		leaf(foot,rand(.17,.59),rand(.12,.78),rand(.17,.431),angle,[.035,.059,.081,.13][level],blade_colour.lerp(stalk,rand(.1,.9)))
	for j in [7,6,4,3][level]:
		var angle=j*AXIS
		var direction=ray(angle)
		var base=direction*.08
		var tip=base+direction*rand(.09,.27)+UP*rand(.894,1.51)
		var stem=(tip-base).normalized()
		slim(base,tip,-direction*.083,angle,[.009,.015,.036,.067][level],stalk)
		var length=rand(.269,.416)
		var end=stem*length+Vector3(.15,0,.04)
		if level<2:
			for i in [17,6][level]:
				var t=i/float([17,6][level])
				var p=tip+end*t
				var d=ray(i*AXIS+angle)
				var shooting=d*.082*(1.-t*.73)+end*rand(.18,.46)
				blade(p,shooting,-UP*.009,d.cross(UP),[.006,.023 if level==0 else .045,.001],fluff,.92,.68,.5)
				if level==0:
					for j2 in 2:
						blade(p+shooting*.35,shooting*.75+d*.025*signf(j2-.5),d*.003,d.cross(UP),[.006,.0008],fluff,.97,.3)
		else:blade(tip,end,UP*.071,direction,[.068,.102,.019],fluff,.93,.52,.56)

func cornrose():
	var leaf_colour=hue("78873e")
	for i in [4,4,3,2][level]:
		var a=AXIS*i
		var base=ray(a)*.138
		var top=base+UP*rand(.445,.721)+ray(a)*.135
		slim(base,top,-ray(a)*.051,a,[.006,.009,.021,.036][level],leaf_colour)
		var flower=hue("da3920").lerp(hue("eb6a36"),rand(0.,.73))
		for j in [7,5,4,3][level]:
			var out=ray(j*TAU/[7,5,4,3][level])
			var dest=out*.047+UP*rand(.021,.039)
			var width=[.045,.057,.07,.084][level]
			blade(top,dest,-UP*.006,out.cross(UP),[.004,width,width*.81] if level<=1 else [.015,width],flower,.66,rand(-.28,.28),.16)
		if level<=1:
			blade(top,UP*.025,Vector3.ZERO,ray(a),[.023,.017],hue("3e2436"),.44)
		for j in [5,3,1,0][level]:
			leaf(base.lerp(top,rand(.17,.71)),.126,.082,.023,a+j*AXIS,.036,leaf_colour)


# Rose hips have a fat hanging body and a dark dry calyx. Winter
# gardens also use a shorter, twiggy variety with frost-tipped leaves.
func berry(p:Vector3,r:float,c:Color):
	var count=[5,4,3,3][level]
	var rings=[3,3,2,2][level]
	var start=vertices.size()
	for j in rings+1:
		var t=float(j)/rings
		for i in count:
			var direction=ray(i*TAU/count)*sin(t*PI)
			var normal=direction-UP*cos(t*PI)
			var q=p+normal*Vector3(1.,1.142,1.)*r
			var colour=c*(.71+t*.31) if j>0 else hue("47251c")
			v(q,normal,colour,float(i)/count,t,.991)
			if j==0:continue
			var a=start+(j-1)*count+i
			var b=start+(j-1)*count+(i+1)%count
			tri(a,a+count,b)
			tri(b,a+count,b+count)

func rosehip():
	var wood=hue("62382d")
	var leaf_colour=hue("455c39")
	var count=[8,7,6,4][level]
	for j in count:
		var a=j*AXIS
		var direction=ray(a)
		var arc=UP*rand(.031,.121)
		var length=rand(.28,.517)
		var tip=UP*(rand(.574,.968)-.28*length)+direction*length
		var tone=wood.lerp(hue("966343"),rand(.11,.7))
		var h=[.015,.022,.038,.071][level]
		slim(Vector3.ZERO,tip,arc,a,h,tone)
		for k in [4,3,2,1][level]:
			var pivot=rand(.275,.817)
			var base=tip*pivot+arc*(4.*pivot*(1.-pivot))
			var turn=a+1.29*signf(k%2-.5)
			var axis=ray(turn)
			var head=base+axis*rand(.12,.31)+UP*rand(.041,.273)
			if level<2:slim(base,head,axis*.012,turn,h*.57,tone)
			for i in [3,2,1,1][level]:
				var foot=base.lerp(head,.24+i*.23)
				var radius=rand(.064,.137)
				var colour=leaf_colour.lerp(hue("839060"),rand(.0,.54))
				var w=[.048,.082,.149,.273][level]
				leaf(foot,radius,.019,.013,turn+.68*signf(i%2-.5),w,colour)
		for i in [3,3,2,1][level]:
			var place=tip+ray(i*AXIS)*rand(.016,.046)+UP*rand(-.043,.014)
			var pigment=hue("c52215").lerp(hue("f15021"),rand(.08,.77))
			berry(place,[.024,.032,.049,.073][level],pigment)

func thrift():
	var foliage=hue("566a39")
	var lime=hue("8a9e5e")
	for j in [38,20,13,8][level]:
		leaf(Vector3.ZERO,rand(.076,.246),rand(.084,.176),.051,j*AXIS,[.011,.022,.065,.087][level],foliage.lerp(lime,rand(.0,.82)))
	for i in [11,8,5,4][level]:
		var a=i*AXIS
		var dir=ray(a)
		var tip=dir*rand(.073,.214)+UP*rand(.248,.458)
		slim(Vector3.ZERO,tip,-dir*.026,a,[.004,.011,.017,.043][level],lime)
		var pink=hue("c54a70").lerp(hue("ffacc2"),rand(.14,.81))
		for j in [13,7,4,2][level]:
			var step=ray(j*AXIS)
			var outward=step*.023+UP*rand(.011,.029)
			var axis=step.cross(UP)
			var width=[.016,.025,.042,.069][level]
			blade(tip,outward,axis*.002,axis,[.005,width,width*.77] if level<2 else [.016,width],pink,.673,.18,.39)
