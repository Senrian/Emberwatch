extends "res://tools/east29_crops_writer.gd"
# Five native silhouettes, four mesh levels each. All tips are grown from
# a parent branch. A cut-off mesh keeps just the outermost live sprays.
const DEST="res://assets/east30_ibera/"
const KINDS=["stonepine","corkoak","olive","cypress","phoenix"]
const UPLIFT=.662
var pen=Image.create(512,512,false,Image.FORMAT_RGBA8)

func _initialize():
	rng.seed=441294
	_olive_bough()
	for i in KINDS.size():
		reset()
		rng.seed=36479+91*i
		match i:
			0:_pine()
			1:_cork()
			2:_olive()
			3:_cypress()
			4:_date()
		surface(Vector3(.018,.047,.106))
		var label=KINDS[i]
		shape.resource_name=label
		var err=ResourceSaver.save(shape,DEST+label+".res",ResourceSaver.FLAG_COMPRESS)
		print(label," ",shape.get_aabb()," saved: ",err)
	print("Unpacked tree meshes ",mass/1048576.," MiB")
	quit()

# A curved atlas sample for a compound olive twig. The geometry reproduces
# the sprays further out, the same narrow leaves grow in 3D near the eye.
func _stroke(a:Vector2,b:Vector2,width:float,tip:bool,tone:Color):
	var axis=a.direction_to(b)
	var side=axis.orthogonal()
	var length=a.distance_to(b)
	var u=Vector2.ONE*(width+1.)
	var low=(a.min(b)-u).max(Vector2.ZERO)
	var high=(a.max(b)+u).min(Vector2(511.,511.))
	for i in range(int(low.y),int(high.y)+1):
		for j in range(int(low.x),int(high.x)+1):
			var p=Vector2(j+.5,i+.5)-a
			var t=p.dot(axis)/length
			if t<0. or t>1.:continue
			var w=width*(pow(sin(t*PI),.83) if tip else (1.-.572*t))
			var v=p.dot(side)-(.39*w if tip else .0)
			if absf(v)>w:continue
			var light=.847+.137*t
			if tip:light+=.09*signf(v)+.293*exp(-2.14*absf(v))+.136*(1.-absf(v)/maxf(w,.03))
			var inked=tone*(light+r(-.102,.104))
			inked.a=1.
			pen.set_pixel(j,i,inked)

func _twig(root:Vector2,axis:Vector2,width:float,level:int):
	var count=12 if level==0 else (8 if level==1 else 4)
	var left=axis.normalized().orthogonal()
	var from=root
	var end=root+axis
	var wood=Color("74643c")
	var bow=r(-.118,.114)*axis.length()
	for j in count:
		var t=(j+1.)/count
		var p=root+axis*t+left*(bow*sin(PI*t))
		_stroke(from,p,width*(1.-.682*t),false,wood)
		var up=from.direction_to(p)
		for side in [-1.,1.]:
			var d=up.rotated(side*r(.42,1.08))
			if level<2 and t<.76 and (j%2==int(side>0.) or level==0 and j>4):
				var branch=d*(r(119.,163.) if level==0 else r(56.,73.))*(1.17-t*.514)
				_twig(p,branch,width*.496,level+1)
			elif j>0:
				var tip=p+d*r(29.,48.)+Vector2(.0,r(-3.,5.))
				var shade=Color("cfd5ad").lerp(Color("626c51"),r(.0,.93))
				_stroke(p,tip,r(3.17,7.21),true,shade)
		from=p
	_stroke(end,end+axis.normalized()*39.,4.82,true,Color("aeb986"))

func _olive_bough():
	pen.fill(Color.TRANSPARENT)
	for side in [-1.,1.]:
		_twig(Vector2(253.,459.),Vector2(133.*side,-204.),3.64,1)
	_twig(Vector2(254.,517.),Vector2(-51.,-466.),5.11,0)
	pen.fix_alpha_edges()
	pen.generate_mipmaps()
	var result=ImageTexture.create_from_image(pen)
	print("Olive bough ",ResourceSaver.save(result,DEST+"sprig.res",ResourceSaver.FLAG_COMPRESS))

func _spray(base:Vector3,tangent:Vector3,across:Vector3,tone:Color,last=4,depth=.12):
	var length=tangent.length()
	var l=tangent.normalized()
	var along=l.cross(across).normalized()
	var right=along.cross(l).normalized()
	var span=across.length()
	var lean=r(-.147,.149)*length
	var arch=r(-.14,.23)*length
	var start=v.size()
	for j in 3:
		var t=j*.5
		var origin=base+tangent*t+along*(sin(t*PI)*arch)+right*(lean*t*t)
		for i in 3:
			var s=float(i-1)
			var q=origin+right*span*(s+.044)+along*(s*s*length*depth)
			var up=along*(.48+.131*t)-right*s*.29+Y*.72+l*.069
			add(q,up,Vector2(i*.5,1.-t),tone*(.743+.246*t+.07*s),UPLIFT)
	for k in last:
		if k==0:
			for j in 2:
				var a=start+j*3
				panel(0,a,a+1,a+3,a+4)
				panel(0,a+1,a+2,a+4,a+5)
		elif k==1:
			panel(1,start,start+2,start+3,start+5)
			panel(1,start+3,start+5,start+6,start+8)
		else:panel(k,start,start+2,start+6,start+8)

func _flush(q:Vector3,outward:Vector3,radius:float,tone:Color,count:int,width:float,tilt:float):
	for j in count:
		var side=around(SPIN*j+r(-.241,.231))
		var dir=(side+outward*.717+Y*r(tilt-.819,tilt+.78)).normalized()
		var along=side.cross(Y)
		var crosswise=(along*cos(j*1.61)+dir.cross(along)*sin(j*1.61)).normalized()
		var high=radius*r(.761,1.151)
		var stage=4 if j<3 else (3 if j<6 else (2 if j<8 else 1))
		_spray(q,dir*high,crosswise*(high*width),tone*r(.811,1.156),stage,r(-.083,.216))

func _feet(start:Vector3,radius:float,tone:Color):
	for j in 7:
		var d=around(SPIN*j)
		var size=r(.61,1.14)*radius
		var p=start+d*.41*radius
		var q=p+d*size*1.52-Y*start.y
		pipe([p+Y*.21,q-d*.43*size+Y*.17,q,q+d*size*1.36-Y*.19],
			[.47*size,.66*size,.419*size,.117*size],7,tone,.036,2,.713,.14)

func _pine():
	var bark=c("754a2f")
	var trunk=[-.77*Y,Vector3.ZERO,Y*.56,Y*1.43+Z*.018,Y*2.84-X*.094,
		Y*4.36+X*.17+Z*.088,Y*5.51+X*.431+Z*.23,Y*6.51+X*.578,Y*7.43+X*.62-Z*.22]
	pipe(trunk,[.547,.446,.356,.321,.312,.276,.251,.227,.178],14,bark,.041,4,.93,.135)
	_feet(Y*.29,.413,bark)
	for j in 5:
		var q=trunk[j+3]
		var d=around(j*SPIN)*r(.26,.581)+Y*.211
		pipe([q,q+d*.71,q+d],[.112,.077,.041],6,bark,.029,2)
	# Flat-topped stone-pine crown, with one lower tier of spokes.
	for j in 12:
		var d=around(SPIN*j+.14)
		var side=d.cross(Y)
		var rise=j/11.
		var arc=(1.-rise*rise)*3.617+.311
		var a=trunk[6+mini(2,j/4)]
		var shoulder=a+d*(arc*.39)+Y*(1.17+r(-.31,.26))+side*r(-.47,.331)
		var b=X*1.243+d*arc+Y*(8.679+1.648*rise+r(-.32,.277))
		var elbow=shoulder.lerp(b,.61)+side*r(-.413,.314)-Y*.297
		pipe([a,shoulder,elbow,b,b+Y*.264],[.164,.109,.094,.059,.016],8,bark,.038,4,.871,.089)
		for k in 5:
			var origin=elbow if k<2 else b
			var shift=around(.73+k*SPIN)
			var tilt=(1.33 if k==4 else r(.29,.93))
			var crown=origin+shift*r(.39,1.039)+Y*tilt
			pipe([origin,crown-shift*.091-Y*.117,crown],[.052,.032,.017],5,bark,.035,2)
			_flush(crown,(shift+d*.37).normalized(),r(1.327,1.912),c("4f7351"),10,.516,.366)
			if k==1 and j%3==2:ball(crown-Y*.09,Vector3(.083,.119,.073),c("a3592b"),.822,1,7,4,.157)

func _cork():
	var bark=c("433933")
	var stripped=c("ae512b")
	var branch=[Y*-.76,Y*.02,Y*.41,Y*1.04+X*.063,Y*1.57+X*.13,Y*2.12+X*.104,Y*2.831-X*.18]
	pipe(branch,[.812,.611,.532,.491,.487,.526,.459],16,stripped,.085,4,.958,.17)
	_feet(Y*.422,.691,bark)
	for j in 8:
		var d=around(j*SPIN)
		var side=d.cross(Y)
		var up=j/7.
		var from=branch[5+int(j>3)]
		var a=from+Y*.665+d*.811+side*r(-.339,.263)
		var b=Y*(3.691+up*1.687)+d*(2.64-1.13*up)+side*r(.0,.719)
		var p=b+d*.673+Y*r(-.49,.661)
		var t=p+d*.492+Y*r(.414,.936)
		pipe([from,a,b,p,t],[.286,.208,.157,.111,.079],10,bark,.026,4,.918,.227)
		for k in 6:
			var q=[a,b,p,t,p,t][k]
			var right=around(k*2.127+j*.617)
			var to=q+right*r(.66,1.39)+Y*r(.38,1.751)
			var bend=q.lerp(to,.53)+d*r(-.35,.431)-Y*.195
			pipe([q,bend,to],[.091,.068,.028],6,bark,.026,3,.926,.118)
			_flush(to,right,r(1.397,2.111),c("6b884c"),10,.57,.283)
			_flush(bend,right,.994,c("647840"),4,.528,-.261)
			if k<4:
				var tip=bend+.629*right-Y*.132
				stem(bend,tip,.035,.017,bark,.041,5,2)
				_flush(tip,right,1.127,c("597039"),5,.565,.051)

func _olive():
	var wood=c("80684c")
	var path=[Y*-.42,Y*.07,Y*.49-X*.077,Y*.926+Z*.072,Y*1.391+X*.144,Y*1.851+X*.211]
	pipe(path,[.583,.414,.276,.334,.379,.23],15,wood,.039,4,.829,.293)
	_feet(Y*.29,.422,wood)
	for j in 5:
		var d=around(j*SPIN)
		var p=path[mini(5,j+2)]
		var q=p+Y*.339+d*.461
		var a=Y*r(1.92,2.911)+d*r(.767,1.611)+d.cross(Y)*r(-.461,.41)
		var b=a+d*.417+Y*r(.139,.576)
		pipe([p,q,a,b],[.191,.127,.084,.073],8,wood,.026,4,.866,.17)
		for k in 7:
			var start=[q,a,b][k%3]
			var f=around(SPIN*k+j*.67)
			var t=start+f*r(.52,.94)+Y*r(.139,.884)
			var bent=start.lerp(t,.686)+d*r(.14,.32)
			pipe([start,bent,t],[.051,.031,.009],6,wood,.037,3,.946,.091)
			_flush(t,f,r(.81,1.31),c("829460"),9,.487,.384)
			_flush(bent,d,.73,c("82997b"),4,.438,-.151)
			var left=f.cross(Y)
			var end=t+f*.486+Y*r(-.372,.2)
			stem(t,end,.01,.004,wood,.035,4,1)
			for l in 7:
				var eye=t.lerp(end,l/6.)
				for side in [-1.,1.]:
					var tip=eye+f*.084+left*side*.077+Y*r(-.05,.07)
					lamina(eye,tip,f*.014,c("77854b").lerp(c("afba8d"),r(.0,.76)),.448,1,.0096)
					if l%5==1 and k%2==0 and side>0.:
						ball(eye-Y*.023,Vector3(.016,.021,.014),c("4e3d2b") if k<3 else c("727931"),.819,1,5,4)

func _cypress():
	var wood=c("5b4633")
	var path=[Y*-.6,Vector3.ZERO,Y*.57,Y*1.533,Y*4.7,Y*7.51+X*.138,Y*10.3+X*.274,Y*13.113+X*.187]
	pipe(path,[.372,.291,.247,.178,.146,.119,.073,.033],9,wood,.041,4,.939,.127)
	_feet(Y*.212,.239,wood)
	for j in 107:
		var t=j/106.
		var d=around(j*SPIN)
		var scale=.447+.411*pow(1.-t,1.56)+.147*sin(t*PI)
		var radius=(.316+.557*pow(sin(t*PI),.587)+.264*(1.-t))*r(.88,1.11)
		var origin=Y*(1.098+11.91*t)+X*(.19*t)
		var b=origin+Y*.52*scale+d*(.384*radius)
		var p=b+d*(.204*radius)+Y*(.691*scale)
		pipe([origin,b,p],[.036,.019,.011],5,wood,.043,2)
		var tone=c("284638").lerp(c("4e7943"),r(.0,.411))*(.736+.421*t)
		for k in 6:
			var side=d.cross(Y)
			var tip=(Y+side*r(-.443,.443)+d*r(.0,.447)).normalized()
			var right=(side*cos(k*1.397)+d*sin(k*1.397)).normalized()
			var size=scale*r(1.347,2.142)
			_spray(p if k%2 else b,tip*size,right*(size*.316),tone,4 if k<2 else (3 if k<4 else 2))
	_spray(Y*13.312+X*.176,Y*1.017,X*.189,c("477444"))
	_spray(Y*13.312+X*.176,Y*1.049,Z*.169,c("476235"))

func _date():
	var wood=c("926e4f")
	var stem_path=[Y*-.57,Vector3.ZERO,Y*.34,Y*1.41,Y*2.293,Y*3.845+X*.127,
			Y*5.618+X*.221,Y*6.933+X*.351,Y*7.32+X*.356]
	pipe(stem_path,[.496,.418,.353,.312,.281,.289,.307,.412,.387],15,wood,.127,4,.953,.039)
	_feet(Y*.21,.381,wood)
	# Tiled old cut frond bases still spiral around the moist upper trunk.
	for i in 156:
		var t=i/155.
		var d=around(i*SPIN)
		var a=stem_path[6].lerp(stem_path[8],t)+d*.316
		lamina(a,a+d*r(.154,.266)+Y*r(.261,.44),d.cross(Y)*.116,c("9b6838"),.248,2,.052)
	var crown=stem_path[-1]
	for j in 37:
		var d=around(j*SPIN)
		var side=d.cross(Y)
		var t=j/36.
		var base=crown+d*.056+Y*(.36*t-.162)
		var span=1.41+2.583*pow(sin(t*PI),.72)
		var rise=1.316+3.12*t
		var fall=(1.-t)*3.671+1.21
		var arc=r(-.46,.37)
		var rachis=[]
		var widths=[]
		var green=c("455d2e").lerp(c("a6ac40"),t*.711)
		if j<3:green=c("965d37")
		for k in 9:
			var u=k*.125
			var p=base+d*span*u+Y*(rise*u-fall*u*u)+side*(arc*sin(PI*u))
			rachis.append(p)
			widths.append(.069-.061*u)
		pipe(rachis,widths,6,green,.227,4,.718)
		for k in 33:
			var u=.114+.883*k/32.
			var i=mini(int(floor(u*8.)),7)
			var p=rachis[i].lerp(rachis[i+1],u*8.-i)
			var size=(.157+.52*pow(sin(PI*(u-.11)/.892),.691))*r(.83,1.13)
			var forward=rachis[i].direction_to(rachis[i+1])
			for sign_dir in [-1.,1.]:
				var tip=p+size*(forward*r(.373,.82)+side*sign_dir-Y*r(.312,.731))
				var width=forward*(.041+.044*sin(PI*u))
				var tone=green*r(.677,1.274)
				lamina(p,tip,width,tone,.426,3 if k%2==0 else 2,.15*size)
		# A broad folded rib represents the pinnules beyond leaf scale.
		var first=v.size()
		for k in 5:
			var u=k*.25
			var size=.548*pow(sin(PI*u),.81) if k<4 else .016
			for l in [-1.,1.]:
				var q=rachis[k*2]+side*size*l-Y*(size*.26)+d*(.167*size)
				add(q,Y+side*.136*l,Vector2(.5+.5*l,u),green,.461)
		for k in 4:panel(3,first+2*k,first+2*k+1,first+2*k+2,first+2*k+3)
	for i in 6:
		var d=around(i*SPIN)
		var from=crown+d*.321
		var tip=from+d*.682-Y*.692
		pipe([from,from+d*.373,tip],[.033,.029,.013],5,c("c2944f"),.266,2)
		for j in 19:
			var p=tip+around(j*SPIN)*r(.06,.141)+Y*r(-.117,.152)
			ball(p,Vector3(.044,.066,.042),c("bb6120").lerp(c("e6a537"),r(.141,.91)),.821,1,5,4)
