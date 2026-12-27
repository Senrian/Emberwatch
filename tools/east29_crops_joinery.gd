extends "res://tools/east29_crops_writer.gd"
# Offline building kit for the footpaths. Work in local metres with +Z
# facing the view. Store a single connected set of collision triangles,
# using a continuous sloped tread for character motion on the steps.
const TIMBER=.077
const IRON=.191
const STONE=.314
const TILE=.437
const FABRIC=.553
const LUMEN=.699
const PAINT=.829
const TAR=.938
const W=preload("res://scripts/east29_plan.gd").COLS
const H=preload("res://scripts/east29_plan.gd").ROWS
var site={}
var root_p=Vector3.ZERO
var axes=Basis.IDENTITY
var faces=PackedVector3Array()
var nameplates=[]
var at=Vector3.ZERO
var seat=Vector3.INF
var look=Vector3.ZERO
var approach=Vector3.INF
var path=[]
var heights:PackedFloat32Array
var oak:Color
var rail:Color
var dark:Color
var wood:Color
var stone:Color
var charcoal:Color
var brass:Color
var cream:Color
var terracotta:Color
var crimson:Color
var moss:Color
var stations={}
var segments=0
var min_clearance=0.
var worst_pitch=.0

func configure():
	var a=FileAccess.open("res://assets/east29/delta.land",FileAccess.READ)
	a.seek((W-1)*4)
	heights=a.get_buffer(W*H*4).to_float32_array()
	a.close()
	charcoal=c("304447")
	brass=c("d39a50")
	cream=c("f2e7ce")
	terracotta=c("c05f3d")
	crimson=c("9e3025")
	moss=c("347369")
	stone=c("989085")
	dark=c("3e3129")

func begin(row):
	reset()
	site=row
	var id=int(site.id)
	rng.seed=21266+id
	root_p=Vector3(site.level[0],site.level[1],site.level[2])
	axes=Basis(Y,site.yaw)
	at=Vector3(.0,.0,1.967)
	look=Vector3(site.focus[0],site.focus[1],site.focus[2])
	approach=Vector3.INF
	seat=Vector3.INF
	path=[]
	faces=PackedVector3Array()
	nameplates=[]
	oak=c("bd9264") if id in [207,209] else c("ae8359")
	rail=c("95583b") if id==207 else c("364443")
	wood=c("814832") if id==207 else c("896446")
	min_clearance=999.
	worst_pitch=0.

func finish():
	var id=int(site.id)
	surface(Vector3(.027,.064,.141))
	var hull=ConcavePolygonShape3D.new()
	hull.backface_collision=true
	hull.set_faces(faces)
	var activity=root_p+axes*at
	var facing=atan2(activity.x-look.x,activity.z-look.z)
	var marker={"name":site.name,"at":activity,"focus":look,"use":site.use,
		"seat":root_p+axes*seat if seat.is_finite() else Vector3.INF,"face":facing,
		"start":root_p+axes*approach if approach.is_finite() else activity}
	stations[id]={"site":marker,"mesh":shape,"hull":hull,"notices":nameplates,
		"frame":Transform3D(axes,root_p),"way":path}
	print(id," ",site.name," ",marker.at," from ",marker.start,". Slope ",snappedf(worst_pitch,.001)," m/m. Clear ",snappedf(min_clearance,.001)," m. ",faces.size()/3," collision faces.")

func ground(p:Vector3)->float:
	var pos=root_p+axes*p
	var u=pos.x*.25
	var w=(pos.z+1024.)*.25
	var a=int(u)+W*int(w)
	u-=int(u)
	w-=int(w)
	return 4.*lerpf(lerpf(heights[a],heights[a+1],u),lerpf(heights[a+W],heights[a+W+1],u),w)-root_p.y

func metal(a:Vector3,b:Vector3,width:float,tint:Color,last:int=3,material:float=IRON):
	stem(a,b,width,width,tint,material,7,last)

func plate(a:Vector3,b:Vector3,d:Vector3,e:Vector3,tint:Color,material:float,last:int=4):
	var normal=(d-a).cross(b-a).normalized()
	var start=v.size()
	var index=a.distance_to(b)
	var depth=a.distance_to(d)
	var base=Vector2(r(.0,.91),r(.0,.91))
	add(a,normal,base,tint,material)
	add(b,normal,base+Vector2(index,.0),tint,material)
	add(d,normal,base+Vector2(.0,depth),tint,material)
	add(e,normal,base+Vector2(index,depth),tint,material)
	for j in last:panel(j,start,start+1,start+2,start+3)

func timber(a:Vector3,b:Vector3,width:float,high:float,tone:Color,material:float=TIMBER,last:int=4,up:Vector3=Y):
	var run=b-a
	var dir=run.normalized()
	if absf(dir.dot(up))>.999:up=Z
	var side=dir.cross(up).normalized()*width*.5
	var v=side.cross(dir).normalized()*high*.5
	var mid=a-v-side
	var end=b-v-side
	var face=side*2.
	var lift=v*2.
	plate(mid+lift,end+lift,mid+lift+face,end+lift+face,tone,material,last)
	plate(mid+face,end+face,mid,end,tone*.66,material,last)
	plate(mid,end,mid+lift,end+lift,tone*.88,material,last)
	plate(mid+face+lift,end+face+lift,mid+face,end+face,tone*.89,material,last)
	if last>1 or width>.137:
		plate(mid,mid+face,mid+lift,mid+face+lift,tone*.763,material,last)
		plate(end+face,end,end+face+lift,end+lift,tone*.763,material,last)

func hit(a:Vector3,b:Vector3,d:Vector3,e:Vector3):
	if (b-a).cross(d-a).y<=.0:
		faces.append_array(PackedVector3Array([a,b,d,d,b,e]))
	else:
		faces.append_array(PackedVector3Array([a,d,b,d,e,b]))

func ramp(a:Vector3,b:Vector3,side:Vector3):
	hit(a-side,a+side,b-side,b+side)

func wall(a:Vector3,b:Vector3,height:float):
	hit(a,b,a+Y*height,b+Y*height)

func solid(center:Vector3,half:Vector3,rise:float):
	var a=center-X*half.x-Z*half.z
	var b=center+X*half.x-Z*half.z
	var d=center-X*half.x+Z*half.z
	var e=center+X*half.x+Z*half.z
	wall(a,b,rise)
	wall(d,e,rise)
	wall(a,d,rise)
	wall(b,e,rise)
	hit(a+Y*rise,b+Y*rise,d+Y*rise,e+Y*rise)

func support(top:Vector3,diam:float=.19,lod:int=4):
	var bed=ground(top)
	if bed>=top.y:return
	var foot=Vector3(top.x,bed-.293,top.z)
	timber(foot,top,diam,diam,dark.lerp(wood,r(.14,.61)),TIMBER,lod)
	if top.y>bed+1.11:
		solid(foot,Vector3(diam*.57,.0,diam*.57),top.y-foot.y)
	if top.y>bed+.22:
		metal(foot-Y*.13,foot+Y*.541,diam*.961,stone,3,STONE)
		metal(foot+Y*.419,foot+Y*.603,diam*.763,charcoal,2)

func guard(a:Vector3,b:Vector3,style:int=0,limit:float=1.817):
	var wide=style==1
	var span=a.distance_to(b)
	if span<.04:return
	var steps=ceili(span/limit)
	var axis=(b-a).normalized()
	var lateral=axis.cross(Y).normalized()
	var length=1.026 if wide else 1.113
	for i in steps+1:
		var foot=a.lerp(b,i/float(steps))
		if wide:
			timber(foot-Y*.141,foot+Y*(length+.093),.118,.118,wood)
			metal(foot+Y*length,foot+Y*(length+.181),.073,wood,3,TIMBER)
			ball(foot+Y*(length+.177),Vector3(.079,.105,.079),wood,TIMBER,3,8,5)
		else:
			timber(foot-Y*.177,foot+Y*length,.058,.061,rail,IRON,4)
			metal(foot-Y*.031,foot+Y*.051,.069,rail,2)
			metal(foot+Y*.961,foot+Y*1.016,.041,brass,2)
			if style==2 and i%4==1:
				metal(foot+Y*.689,foot+Y*.811,.054,cream,2,LUMEN)
	if wide:
		timber(a+Y*.197,b+Y*.197,.094,.121,wood)
		timber(a+Y*.779,b+Y*.779,.078,.085,wood)
		for j in ceili(span/.19):
			var foot=a.lerp(b,(j+.5)/ceili(span/.19))
			timber(foot+Y*.222,foot+Y*.771,.036,.041,wood,TIMBER,2)
	else:
		for h in [.211,.428,.656,.868]:
			timber(a+Y*h,b+Y*h,.014,.014,charcoal,IRON,2)
	timber(a+Y*length,b+Y*length,.097,.079,oak if not wide else wood)
	wall(a,b,length+.031)

func deck(size:Vector2,style:int=0,center:Vector3=Vector3.ZERO,mouth:float=2.27,entrance:int=0):
	var x=Vector3.RIGHT*(size.x*.5)
	var z=Vector3.BACK*(size.y*.5)
	var count=ceili(size.y/.192)
	var width=size.y/count
	for i in count:
		var row=center-z+Z*(i+.5)*width-Y*.038
		timber(row-x,row+x,width-.009,.076,oak*r(.807,1.117))
	ramp(center-z,center+z,x)
	for sign_dir in [-1.,1.]:
		var p=center+sign_dir*z-Y*.164
		var q=center+sign_dir*x-Y*.164
		timber(p-x,p+x,.161,.222,wood)
		timber(q-z,q+z,.161,.222,wood)
	var nx=ceili(size.x/3.31)
	var nz=ceili(size.y/3.21)
	for i in nx*2+1:
		var u=(i/float(nx)-1.)*.901
		var joist=center+x*u-Y*.193
		timber(joist-z,joist+z,.161,.227,wood)
		if i%2:continue
		for j in nz+1:
			var top=joist+z*(2.*j/nz-1.)*.903
			support(top,.237)
			var next=top+z*(1.806/nz)
			if j<nz and top.y-ground(top)>3.:
				var base=top-Y*2.79
				timber(base,next,.123,.142,wood)
				timber(top,next-Y*2.79,.123,.142,wood)
				if i>0:
					var previous=top-x*(1.802/nx)
					timber(previous,base,.122,.122,wood)
					timber(previous-Y*2.79,top,.122,.122,wood)
	guard(center-x+z,center+x+z,style)
	var lanes=mouth*.5
	for side in [-1.,1.]:
		if entrance==int(side):
			guard(center+x*side+z,center+x*side+Z*lanes,style)
			guard(center+x*side-z,center+x*side-Z*lanes,style)
		else:
			guard(center+x*side+z,center+x*side-z,style)
		if entrance==0 and lanes<size.x*.5-.1:guard(center+x*side-z,center+X*side*lanes-z,style)
	if entrance!=0:guard(center+x-z,center-x-z,style)

func flight(from:Vector3,to:Vector3,side:Vector3,style:int,rails:bool):
	var run=to-from
	run.y=.0
	var span=run.length()
	var dh=to.y-from.y
	var slope=absf(dh)/span
	worst_pitch=maxf(slope,worst_pitch)
	var stairs=slope>.117
	var steps=ceili(absf(dh)/.176) if stairs else ceili(span/.247)
	var width=span/steps
	var lift=dh/steps
	segments+=steps
	for j in steps:
		var q=from.lerp(to,(j+.5)/steps)
		var tread=width-.009
		var plank=q-Y*.033
		timber(plank-side,plank+side,tread,.066,oak*r(.836,1.158))
		if stairs:
			var run_dir=run.normalized()
			var edge=q+run_dir*signf(dh)*width*.49-Y*absf(lift)*.5
			timber(edge-side,edge+side,.041,absf(lift)+.013,wood*r(.786,.991))
		min_clearance=minf(min_clearance,q.y-maxf(ground(q-side),maxf(ground(q+side),ground(q))))
	ramp(from+Y*.011,to+Y*.011,side)
	for sign_dir in [-1.,1.]:
		var a=from+sign_dir*side*.941
		var b=to+sign_dir*side*.941
		timber(a-Y*.171,b-Y*.171,.146,.242,wood)
		support(a-Y*.198,.159,3)
		if span>3.7:support((a+b)*.5-Y*.193,.151,3)
		if rails:guard(a,b,style,1.927)
		else:timber(a+Y*.041,b+Y*.041,.081,.08,wood)

func walk(to:Vector3,width:float,style:int=0,high:bool=false):
	var start=Vector3(site.start[0],root_p.y,site.start[1])
	var from=axes.inverse()*(start-root_p)
	from.y=ground(from)+.032
	var end=to
	end.y=.0
	var forward=(end-Vector3(from.x,.0,from.z)).normalized()
	var side=forward.cross(Y).normalized()*width*.5
	var run=Vector2(to.x-from.x,to.z-from.z).length()
	var spans=maxi(3,ceili(run/4.14))
	var x=run/spans
	var samples=PackedVector3Array()
	approach=from
	for j in spans+1:
		var t=j/float(spans)
		var q=from.lerp(to,t)
		if high:
			q.y=lerpf(from.y,to.y,t)
		elif j>0 and j<spans:
			var bed=maxf(ground(q),maxf(ground(q+side),ground(q-side)))
			q.y=bed+.39
			for sign_dir in [-1.,1.]:
				var p=q+forward*sign_dir*x*.391
				var across=maxf(ground(p),maxf(ground(p+side),ground(p-side)))
				q.y=maxf(q.y,(bed+across)*.5+.286)
		samples.append(q)
	for j in range(spans-1,0,-1):
		samples[j].y=maxf(samples[j].y,samples[j+1].y-x*.614)
	for j in range(1,spans):
		samples[j].y=maxf(samples[j].y,samples[j-1].y-x*.614)
	for j in spans+1:
		var q=samples[j]
		path.append(root_p+axes*q)
		if j==spans:continue
		var st=0 if style==1 else style
		var rails=(j>0 or high) and not (site.id==220 and j<13)
		if style==1 and j>=spans-2:st=1
		flight(q,samples[j+1],side,st,rails)
	notice(from+side*1.716,atan2(-forward.x,-forward.z),site.name,site.use+"  /  "+str(roundi(run))+" m")

func notice(p:Vector3,yaw:float,top:String,bottom:String):
	var axis=Basis(Y,yaw)
	var place=p
	place.y=maxf(ground(place),p.y-.068)
	var x=axis.x
	var z=axis.z
	for sign_dir in [-1.,1.]:
		var a=place+x*.714*sign_dir
		timber(a-Y*.32,a+Y*1.864,.097,.097,wood)
		metal(a-Y*.13,a+Y*.199,.098,charcoal)
		wall(a-x*.041,a+x*.041,1.86)
	wall(place-x*.923+Y*.972,place+x*.923+Y*.972,.703)
	var mid=place+z*.064+Y*1.319
	timber(mid-x*.923,mid+x*.923,.084,.683,moss,IRON)
	for sign_dir in [-1.,1.]:
		timber(mid-x*.924+Y*.357*sign_dir,mid+x*.924+Y*.357*sign_dir,.123,.041,oak)
		metal(mid-x*.787*sign_dir+z*.04,mid-x*.787*sign_dir+z*.067,.023,brass)
	nameplates.append([top,mid+z*.054+Y*.077,yaw,.234])
	nameplates.append([bottom,mid+z*.055-Y*.176,yaw,.104])

func bench(p:Vector3,span:float=1.817,angle:float=.0,sit:bool=false):
	var x=Basis(Y,angle).x
	var z=Basis(Y,angle).z
	for i in 5:
		var q=p+z*(i-2.)*.098+Y*.431
		timber(q-x*span*.5,q+x*span*.5,.089,.053,oak*r(.91,1.077))
	for i in 3:
		var q=p-z*(.244+i*.031)+Y*(.611+i*.119)
		timber(q-x*span*.5,q+x*span*.5,.053,.106,oak*r(.941,1.183))
	for s in [-1.,1.]:
		var heel=p+x*span*.361*s
		for d in [-1.,1.]:
			metal(heel+z*.189*d,heel+z*.13*d+Y*.39,.03,rail)
			metal(heel+z*.189*d-Y*.03,heel+z*.189*d+Y*.036,.061,rail)
		metal(heel-z*.28+Y*.378,heel+z*.264+Y*.378,.031,rail)
		metal(heel-z*.213+Y*.313,heel-z*.357+Y*.897,.031,rail)
	wall(p-x*span*.49-z*.213,p+x*span*.49-z*.213,.89)
	ramp(p-z*.22+Y*.451,p+z*.221+Y*.451,x*span*.49)
	if sit:seat=p+z*.23
