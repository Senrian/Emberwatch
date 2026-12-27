extends "res://tools/craft29_forms.gd"
# Wind-bent linen, snow draining over the eaves and split fisher's tables.
# These are in the local frame of the neighbourhood bench, not world axes.
const TIMBER="7d5435"
const HEMP="c1a076"
const DARK="473629"
const FE="584f43"
const BRASS="c39651"
const WHITE="e8e3d4"
const TABLE=.853
var id
var tone
var ridge

func court(key,info,snow,metal,sky,quay):
	id=key
	rng.seed=47239+key*1227
	tone=info[5]
	ridge=2.456 if quay else (2.74 if snow else 2.58)
	if not quay and not sky:
		if snow or metal:_tin(snow)
		else:_shelter()
	if quay:_dock()
	if id in [23,25,27,31,40]:_dyer()
	if id in [4,17,26,49,52,102]:_drying()
	if id==46:_streamers()
	if id in [4,26,52]:
		push(Vector3(0,TABLE,.463),Vector3(0,-.036 if id==52 else .029,0))
		_fishrack(.799,.49,id==26,6)
		pop()
	if id in [8,19,30,41,44,47,51]:_drying_herbs()
	return finish()

func _shelter():
	# The textile follows a sewn catenary, with a separate, scalloped
	# valance curving down over the leading spar.
	var body=[]
	var trim=[]
	var pole=[]
	var panels=9 if id in [2,6,8,28] else 7
	var steps=panels*10
	var light=id in [2,6,8,21,28,30,41]
	for j in 16:
		var v=j/15.
		var line=[]
		for i in steps+1:
			var u=float(i)/steps
			var sag=sin(PI*u)
			var crease=.026*sin(u*panels*PI)*sin(u*panels*PI)
			var y=lerpf(ridge,2.33,v)+.096-.08*sin(v*PI)*sag+.068*pow(2.*u-1.,2.)-crease
			var z=-1.28+v*2.544
			line.append(Vector3((u-.5)*3.884,y,z))
			if j==15:pole.append(Vector3((u-.5)*3.884,y+crease-.027,z-.022))
		body.append(line)
	for j in 6:
		var v=j/5.
		var row=[]
		for i in steps+1:
			var u=float(i)/steps
			var wave=cos(u*panels*TAU)
			var tip=body[-1][i]
			var dy=.156+.053*(1.-wave)
			row.append(tip+Vector3(.006*v*sin(53.*u),-v*dy,.051*sin(2.49*v)+.024*wave*v))
		trim.append(row)
	layer=1. if light else 2.
	skin(body,tone,ROOF,false,false,true)
	layer=0.
	skin(trim,tone,ROOF,false,false,true)
	cord(pole,.023,TIMBER,WOOD,7)
	cord(trim[-1],.0061,"f4e5c2",CANVAS,5)
	for s in [-1.,1.]:
		var awning=Vector3(s*1.879,2.44,1.224)
		rod(Vector3(1.694*s,2.119,.888),awning,.019,FE,METAL,7)
		for j in 4:ring(Vector3(s*1.694,2.134+j*.013,.898),UP,.082,.0074,HEMP,ROPE,12,4)

func _tin(snow):
	var roof=[]
	var frost=[]
	var half=2.048
	var rise=.592 if snow else .173
	var n=48
	var depth=2.72
	for j in 14:
		var f=j/13.
		var row=[]
		var top=[]
		for i in n+1:
			var u=i/float(n)
			var tilt=absf(2.*u-1.)
			var arch=1.-pow(tilt,1.12 if snow else 1.578)
			var y=lerpf(ridge,2.33,f)+.077+arch*rise+.019*cos(27.*PI*u)
			var z=-1.393+depth*f
			row.append(Vector3((u-.5)*2*half,y,z))
			var thickness=.106+.021*sin(12.3*u+f*6.3)+.014*cos(f*9.7-13.8*u)+.019*sin(29.2*u)+rng.randf_range(-.008,.008)
			var snow_lip=f*f*f*(.033+.026*sin(u*41.2)+.017*cos(u*89.13))
			top.append(Vector3((u-.5)*(2*half+.05),y+thickness,z+snow_lip))
		roof.append(row)
		frost.append(top)
	skin(roof,"625650" if snow else tone,METAL,false,false,true)
	cord(roof[-1],.032,FE,METAL,7)
	cord(roof.front(),.029,FE,METAL,7)
	if snow:
		skin(frost,"e0e7eb",SNOW,false,false,true)
		var lip=[frost[-1],[]]
		for p in frost[-1]:
			var t=sin(42.*p.x)
			lip[-1].append(p+Vector3(0,-.098+.027*t,.009-.007*t))
		skin(lip,"d5dee7",SNOW,false,false,true)
		for j in 13:
			var i=rng.randi_range(1,n-1)
			var start=lip[-1][i]
			var tint="c5d7e5" if j%3 else "d9e9ea"
			var sz=rng.randf_range(.041,.212)
			lathe(start,-UP,[[-.055,.018],[.013,.016],[sz*.2,.012],[sz*.72,.008],[sz,.0001]],tint,GLASS,7,.13)
	for j in range(0,n+1,4):
		var p=roof.front()[j]
		var q=roof[-1][j]
		rod(p-UP*.017,q-UP*.017,.022,"716353" if snow else "564a3c",METAL,6)
	for j in [2,11]:
		for s in [-1.,1.]:
			var a=roof[j][0 if s<0 else -1]-.065*UP
			var b=roof[j][n/2]-.062*UP
			plank(a,b,.106,.111,TIMBER)
			if snow:plank(b-UP*.411,b+.035*UP,.096,.098,DARK)
	# Gutter drops behind the deck. Sloped chain instead of a straight pipe.
	var top=roof[1][0]+Vector3(.044,-.08,.03)
	var low=Vector3(-1.9,.06,-1.14)
	var steps=[]
	for i in 9:
		var u=i/8.
		steps.append(top.lerp(low,u)+Vector3(-.069,0,.065)*sin(u*PI))
	cord(steps,.021,FE,METAL,7)
	for n0 in 7:
		var p=top.lerp(low,.13+n0*.113)+Vector3(-.069,0,.065)*sin((.13+n0*.113)*PI)
		lathe(p,UP,[[-.047,.025],[.035,.069],[.041,.065],[0.,.04]],"a17343",METAL,10)

func _dock():
	for s in [-1.,1.]:
		var p=Vector3(1.723*s,0,.939)
		var length=2.192 if s<0 else 2.335
		rod(p,p+UP*length,.048,TIMBER,WOOD,8)
		for j in 4:ring(p+UP*(length-.138+j*.014),UP,.052,.0088,HEMP,ROPE,10,4)
		rod(p+UP*(length-.111),Vector3(1.696*s,ridge-.082,-.978),.037,"967154",WOOD,8)
		var rope=[]
		for i in 13:
			var u=i/12.
			rope.append(p+UP*(.88+u*1.198)+Vector3(s*.009,0,.011)*sin(u*15.1))
		cord(rope,.012,HEMP,ROPE,6)
	var tie=[]
	for j in 29:
		var t=j/28.
		var y=lerpf(2.116,2.25,t)-.164*sin(t*PI)
		var p=Vector3(3.45*t-1.725,y,.929+.019*sin(t*8.74))
		tie.append(p)
		if j in [11,18,20,23,26]:
			var h=.075+.051*sin(j*3.957)
			rod(p,p-UP*h,.006,HEMP,ROPE,5,-1.,false)
			var c=p-UP*(h+.037)
			ball(c,Vector3(.044,.061,.044),tone if j%2==0 else "d57b47",CERAMIC,9,.053)
			ring(c,UP,.044,.008,"ece6d8",CANVAS,11,4)
	cord(tie,.014,HEMP,ROPE)
	# Two softly folded corners of the leech are fixed to the back rail.
	var cover=[]
	for j in 12:
		var v=j/11.
		var row=[]
		for i in 25:
			var u=i/24.
			var tip=lerpf(2.121,2.269,u)
			var arch=.273*sin(PI*u)*sin(PI*v)
			var p=Vector3((u-.5)*3.571,lerpf(ridge+.087,tip,v)-arch+.029*sin(6*PI*u),lerpf(-1.12,.885,v))
			p.y+=.221*sin(u*PI)*(.32+v)
			row.append(p)
		cover.append(row)
	layer=2.
	skin(cover,"c3ac84" if id%3==0 else tone,ROOF,false,false,true)
	layer=0.
	cord(cover[-1],.018,HEMP,ROPE)


func _dyer():
	# Separate bamboo poles carry different lengths of cloth. The front
	# corners stay open so the worker's face is visible from the ramp.
	var palette=["133e75","174d8c","234e78","193b6e","244a88","1e3b7a"]
	if id==27:palette=["973a31","ba5b3b","b13b2b","c47432","2c4768","9c312b"]
	if id==23:palette=["ede2c5","c7c1a5","f3e9d1","ebdbb9","a2b6a8","f4e7c4"]
	if id==25:palette=["d6b881","bd2736","deb673","284884","5c9884","9d3546"]
	if id==31:palette=["636951","82795f","62654c","576157","746a4c","7f8563"]
	if id==40:palette[4]="963336"
	var edge=.889
	for j in 2:
		var start=Vector3(-1.808,2.322-j*.144,-edge+j*.108)
		var end=Vector3(1.804,2.35-j*.198,-edge+j*.108)
		rod(start,end,.027,TIMBER,WOOD,9)
		for i in range(1,17,2):
			var q=start.lerp(end,i/17.)
			ring(q,X,.027,.0057,"ccb878",ROPE,8,4)
		for s in [-1.,1.]:
			var point=start if s<0. else end
			var pin=Vector3(s*1.69,2.51,-.973)
			rod(pin,point,.011,HEMP,ROPE,5)
	if id==25:
		_chimes()
		return
	for i in 5:
		var c=Vector3((i-2)*.633,2.364+.007*(i-2),-.889)
		var h=1.197+.368*abs(sin(i*5.76+.5))
		if i>=3 and id in [23,27,40]:h=.846-.027*(i-3)
		var mat=VELLUM if id==23 else (WEAVE if id==31 else BATIK)
		_hanging(c,.606,h,palette[i],mat,i+id)
	for s in [-1.,1.]:
		var offset=Vector3(s*1.158,2.21,-.781)
		_hanging(offset,.627,1.706 if s<0. else (.661 if id in [23,27,40] else 1.264),palette[5 if s<0. else 2],BATIK if id not in [23,31] else VELLUM,3 if s<0. else 7)
		var pin=Vector3(s*1.647,2.151,.423)
		push(pin,Vector3(0,-s*PI*.5,0))
		rod(X*-.413,X*.413,.023,"9a7352",WOOD)
		_hanging(UP*.019,.635,.852 if id==31 else 1.16,palette[1 if s<0. else 0],BATIK if id!=23 else VELLUM,1)
		pop()
		rod(pin+Z*.405,Vector3(s*1.693,2.31,.911),.018,BRASS,METAL,6)
		rod(pin-Z*.398,Vector3(s*1.693,2.448,.011),.011,HEMP,ROPE,5)

func _hanging(p,width,height,dye,material,seed_n):
	var angle=float(seed_n)*1.73
	var rows=[]
	for j in 23:
		var v=j/22.
		var row=[]
		for i in 21:
			var u=i/20.
			var wave=sin(17.*u+angle+v*.89)+.57*cos(31.*u+v*.77+angle)+.21*sin(58.*u+v)
			var x=(u-.5)*width+.0138*sin(v*7.317+angle)*v
			var y=-v*height+.0195*v*(sin(angle+u*5.282)+.54*wave)
			var z=.041+.0267*wave*minf(v*8.,1.)+.03*v*v
			row.append(p+Vector3(x,y,z))
		rows.append(row)
	layer=float(seed_n%7)
	skin(rows,dye,material,false,false,true)
	layer=0.
	for side in [-1.,1.]:
		var hook=p+Vector3(side*width*.345,.024,.018)
		plate(hook,Vector3(.024,.093,.062),.006,"ae8b5a",WOOD,1)
		ring(hook,UP,.029,.0038,"654d39",ROPE,9,4,.61)

func _streamers():
	var colors=["4e78a3","d9d6c1","b1493b","468364","c28f37"]
	for side in [-1.,1.]:
		var first=Vector3(side*1.71,2.59,-.91)
		var end=Vector3(side*1.696,2.211,.887)
		var line=[]
		for j in 9:
			var u=j/8.
			var p=first.lerp(end,u)-UP*.166*sin(PI*u)
			line.append(p)
			if j==0 or j==8:continue
			push(p,Vector3(.0,-PI*.5,.0))
			_hanging(O,.211,.268+.051*sin(j*4.12),colors[j%5],SCREEN,j)
			pop()
		cord(line,.0081,HEMP,ROPE,5)

func _chimes():
	for i in 8:
		var p=Vector3((i-3.5)*.398,2.19-.078*sin(i*2.374),-.648)
		var color=["a9ded8","916b53","b83e32","4c839c"][i%4]
		rod(p+UP*.246,p,.0046,BRASS,METAL,5)
		lathe(p,-UP,[[-.048,.011],[0.,.062],[.039,.077],[.096,.083],[.1,.074],[.051,.069],[.016,.034]],color,GLASS,15,.05)
		ring(p-UP*.078,UP,.082,.0038,"f4ca7b",METAL,14,4)
		rod(p,p-UP*.166,.0049,HEMP,ROPE,5)
		_hanging(p-UP*.161,.068,.241,color,SCREEN,i+1)

func _drying():
	var start=Vector3(-1.631,2.138,-.814)
	var end=Vector3(1.631,2.138,-.814)
	rod(start,end,.032,"6a5336",WOOD,8)
	for post in [start,end]:
		rod(post,post+UP*.284-Z*.147,.014,HEMP,ROPE,6)
	if id in [17,49,102]:
		_hung_net(start,end)
		return
	if id==26:
		for i in 19:
			var at=start.lerp(end,(i+.5)/19.)
			_kelp_rope(at,i)
		for s in [-1.,1.]:
			for j in 7:
				var p=Vector3(1.719*s,2.154-.139*s,(j-3)*.176)
				var line=Vector3(1.719*s,lerpf(ridge-.082,(2.192 if s<0. else 2.335)-.111,(p.z+.978)/1.917),p.z)
				_kelp_rope(line,j+18+int(s),.81)
	else:
		for i in 12:
			var p=start.lerp(end,(i+.5)/12.)
			var lower=p-UP*(.17+.148*absf(sin(i*2.66)))
			rod(p,lower,.0067,HEMP,ROPE,5)
			push(lower,Vector3(1.516,.098*sin(i*1.44),-.201+.201*(i%3)))
			# Local Z increases from tail to head.
			_fish(.398,.111,false,i)
			pop()
		for s in [-1.,1.]:
			push(Vector3(1.359*s,1.264,-.404),Vector3(.185,PI*.5*s-.123,0))
			_fishrack(.805,.487,false,5)
			pop()
			for u in [-1.,1.]:
				var base=Vector3(s*1.53,0,-.404+u*.36)
				rod(base,base+UP*1.286,.032,TIMBER,WOOD,7)
			rod(Vector3(s*1.52,1.236,-.882),Vector3(s*1.52,1.236,.07),.041,TIMBER,WOOD,7)

func _hung_net(start,end):
	var net=[]
	for j in 9:
		var v=j/8.
		var r=[]
		for i in 21:
			var u=i/20.
			var p=start.lerp(end,u)+Vector3(.024*sin(i)*v,-v*(1.28-.31*cos(TAU*u)),.086*sin(23.*u)*v)
			p.y-=.114*sin(u*PI)
			p.x+=.053*v*(1 if (i+j)%2 else -1)
			r.append(p)
		net.append(r)
	for j in 9:
		for i in 21:
			if i==0 or j==0 or i==20 or j==8:
				if i<20 and j in [0,8]:rod(net[j][i],net[j][i+1],.0085,HEMP,ROPE,5,-1.,false)
			if j<8:
				rod(net[j][i],net[j+1][i],.0045,"517865",NET,4,-1.,false)
				if i<20 and (i+j)%2==0:
					rod(net[j+1][i],net[j][i+1],.0045,"758d6d",NET,4,-1.,false)
				elif i<20:
					rod(net[j][i],net[j+1][i+1],.0045,"758d6d",NET,4,-1.,false)
	for i in range(0,21,2):
		ball(net[0][i],Vector3(.077,.053,.049),"bf7847" if i%4==0 else WHITE,CANVAS,8)
		ball(net[8][i],Vector3(.039,.044,.041),FE,METAL,7)

func _kelp_rope(at,i,shrink=1.):
	var offset=UP*(.035+.057*absf(cos(i)))
	var start=at-offset
	cord([at+Z*.038,start+Z*.018,start-Z*.009,at-Z*.032,at+UP*.035],.006,HEMP,ROPE,5,true)
	var len=1.05+.27*cos(i*1.732)+.19*sin(i*4.236)
	var width=.139+.026*sin(i*6.131)
	push(start,Vector3(0,.636*sin(i*1.443),.056*sin(i*3.991)))
	_kelp(len*shrink,width,i,true)
	pop()

func _kelp(h,wide,seed_n,hung):
	var rows=[]
	for j in 22:
		var v=j/21.
		var cx=sin(9.24*v+seed_n)*.132*wide*v
		var dim=(.32+.668*pow(maxf(0.,sin(PI*pow(v,.74))),.39))
		_kelp_row(rows,cx,v,h,wide,dim,seed_n,hung)
	layer=float(seed_n%7)
	skin(rows,["365834","263f25","476341","1b422b","465b27"][seed_n%5],KELP if hung else NET,false,false,hung)
	layer=0.

func _kelp_row(rows,cx,v,h,wide,dim,seed_n,hung):
	var row=[]
	for i in 9:
		var u=(i/8.-.5)*2.
		var x=cx+u*.5*wide*dim*(.982+.105*sin(v*37.+seed_n))
		var z=.138*wide*sin(7.1*u+seed_n+14.*v)*u*u
		var wave=.24*wide*sin(8.23*v+seed_n*.79)
		if hung:row.append(Vector3(x,-v*h+.038*wide*u*u*cos(9.*v),z+wave+.022*u))
		else:row.append(Vector3(x,z*.59+.0058*abs(u),v*h))
	rows.append(row)

func _fishrack(w,d,kelp,count):
	# Actual woven strands behind the fish leave gaps for light.
	for i in 33:
		var x=w*(i/32.-.5)
		rod(Vector3(x,.019,-d*.5),Vector3(x,.019,d*.5),.0026,"486745" if i%2 else "63845d",NET,4,-1.,false)
	for i in 22:
		var z=d*(i/21.-.5)
		rod(Vector3(-w*.5,.02,z),Vector3(w*.5,.02,z),.0023,"426349",NET,4,-1.,false)
	for s in [-1.,1.]:
		plate(Vector3(0,.021,d*s*.5),Vector3(w+.024,.041,.028),.0045,TIMBER,WOOD,2)
		plate(Vector3(s*w*.5,.021,0),Vector3(.026,.041,d),.0036,"916b49",WOOD,2)
		for edge in [-1.,1.]:
			rod(Vector3(s*w*.5,.041,d*edge*.5),Vector3(s*w*.5,.044,d*edge*.5),.006,FE,METAL,6)
			for j in 3:
				ring(Vector3(s*(w*.5-.022-.009*j),.02,edge*d*.5),X,.025,.0027,HEMP,ROPE,9,4)
	for i in count:
		var length=d*rng.randf_range(.683,.823)
		var x=w*((i+.5)/count-.5)
		push(Vector3(x,.027,(length*.5+rng.randf_range(-.012,.012))*(1 if i%2==0 else -1)),Vector3(0,(PI if i%2==0 else 0.)+rng.randf_range(-.068,.068),0))
		if not kelp:_fish(length,w*.78/count,true,i)
		else:_kelp(length,w*.81/count,i,false)
		pop()

func _fish(length,width,split,index):
	var body=[]
	var belly=[]
	var detail=[]
	for j in 17:
		var t=j/16.
		var section=[]
		var cut=[]
		var swell=.15+.89*pow(maxf(.0,sin(PI*t)),.67)*(.7+.46*t)
		swell*=1.-.62*maxf(0.,(t-.915)/.085)
		var bend=.061*width*sin(6.42*t+.27*index)
		var z=(.188+.812*t)*length
		for i in 12:
			var a=TAU*i/12.
			var x=cos(a)*width*.49*swell+bend
			var h=sin(a)*width*(.116 if split else .279)*swell
			section.append(Vector3(x,h,z))
		for i in 9:
			var u=i/8.-.5
			var x=(u*width*.901*swell)+bend
			var y=width*(.134+.037*absf(sin(12.*u))+.03*sin(46.*t))*swell
			cut.append(Vector3(x,y,z))
		body.append(section)
		if t<.87:belly.append(cut)
		detail.append(Vector3(bend,width*.178*swell,z))
	skin(body,"708e91" if index%2 else "9caca0",SCALE)
	if split:
		skin(belly,"dfa179" if index%2 else "dfa487",FLESH,false,false,true)
		cord(detail.slice(1,14),.0035,"eac093",FLESH,5)
	else:
		for side in [-1.,1.]:
			ball(Vector3(side*.015,.013,.909*length),Vector3(.0095,.009,.009),"e5d8ac",CERAMIC,7)
			ball(Vector3(side*.016,.02,.909*length),Vector3(.006,.006,.006),"191b20",GLASS,7)
	var tail=[]
	for j in 5:
		var v=j/4.
		var row=[]
		for i in 7:
			var u=i/6.-.5
			var x=u*(.96-.674*v)*width
			var y=.047*width*sin(4.*u+.173*index)
			var z=(.039+.139*v-.069*abs(u)*(1.-v))*length
			row.append(Vector3(x,y,z))
		tail.append(row)
	skin(tail,"8f7857",SCALE,false,false,true)
	rod(Vector3(0,0,.149*length),Vector3(.023*width,0,.25*length),.079*width,"786d57",SCALE,7)

func _drying_herbs():
	var anchor=Vector3(-1.476,2.227,-.761)
	rod(anchor-X*.194,anchor+X*.98,.021,TIMBER,WOOD)
	rod(anchor+X*.923,anchor+X*.923+UP*.312-Z*.21,.0076,HEMP,ROPE,5)
	for i in 5:
		var a=anchor+X*(.165*i)
		var b=a-UP*rng.randf_range(.21,.33)
		rod(a,b,.0056,HEMP,ROPE,5)
		for j in 7:
			var end=b+Vector3(.062*sin(j*2.39),-.233+.058*sin(i+j),.072*cos(j*2.39))
			rod(b,end,.0038,"91753d",WOOD,5,-1.,false)
			ball(end,Vector3(.022,.058,.021),"bb9a50" if id in [30,41] else "758354",LEAF,7,.074)
		ring(b-UP*.033,UP,.023,.0088,"d39758",ROPE,8,5)
