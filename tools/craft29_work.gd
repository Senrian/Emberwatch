extends "res://tools/craft29_forms.gd"
# Each workbench has a fixed assembly, a single moving assembly and a
# physical result. The moving mesh is relative to a hinge, shaft or slide.
const TIE=28
const WICKER=29
const COMB=30
const ICE=31
const NAVY=32
const WAX=33
const BURLAP=34
const THREAD=35
const PRISM=36
const LIGHT=37
const MESSAGE=38
const STAMP=39
const COPPER="b86c44"
const BRASS="c79749"
const GILT="e0b76a"
const OAK="72513c"
const PINE="a67b51"
const MAPLE="cfaa74"
const HEMP="bb965f"
const SILVER="a8afb0"
const FE="4a4a47"
const BLACK="2b3031"
const AQUA="499898"
const LEAD="616873"
const HIDE="8d4e2f"
const CLOTH="e4d8bb"
const IVORY="ede3cf"
const SCARLET="bd4530"
const FOREST="4a6852"
const TEAL="345461"
const BONE="d9c7a8"
const BLUSH="f0bc76"
const INK="172c42"
const WATER_BLUE="6f9fa4"
const HUE=["b6b77d","698545","8b974c","9e9b5d","749363","5a714c"]
var id:int
var trim:String
var asset:Dictionary
var action:String

func create(key,info):
	id=key
	trim=info[5]
	rng.seed=23911+id*1193
	asset={"name":info[2],"staged":true}
	build()
	assert(stack.is_empty())
	end()
	if id!=0:
		assert(asset.has("bed"))
		assert(asset.has("part"))
		assert(asset.has("made"))
	return asset

func build():
	pass

func motion(mode,pivot=O,amplitude=1.):
	assert(not asset.has("bed"))
	asset.bed=finish()
	asset.action=mode
	asset.pivot=pivot
	asset.amp=amplitude
	action=mode
	push(-pivot)

func result():
	assert(not asset.has("part"))
	pop()
	asset.part=finish()
	reveal(1.)

# Encode visibility in the fractional part of the finish channel. Different
# pieces can appear at separate milestones without a node for each stitch.
func reveal(progress):
	gate=clampf(progress,0.,1.)*.375

func end():
	if not asset.has("bed"):asset.bed=finish()
	else:
		assert(asset.has("part"))
		asset.made=finish()

func wire(a,b,r=.002,tint=HEMP,material=ROPE,n=5):
	rod(a,b,r,tint,material,n,-1.,false)

func bead(c,r,tint,material=METAL,n=7):
	ball(c,Vector3.ONE*r,tint,material,n)

func bolt(c,axis=UP,r=.011,height=.005,tint=BRASS):
	rod(c-axis*.003,c+axis*height,r,tint,METAL,6)
	rod(c+axis*height,c+axis*(height+.002),r*.43,FE,METAL,6)

func board(c=Vector3(0,.012,0),w=.61,d=.426,tone=PINE):
	plate(c,Vector3(w,.024,d),.019,tone,WOOD)
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			rod(c+Vector3(x*(w*.5-.023),.009,z*(d*.5-.024)),c+Vector3(x*(w*.5-.023),.0128,z*(d*.5-.024)),.0045,FE,METAL,6,-1.,true)

func pan(c,r=.213,h=.061,material=WOOD,tint=PINE,n=32):
	lathe(c,UP,[[0.,0.],[0.,r*.786],[h*.066,r*.85],[h*.28,r*.954],[h*.879,r],[h*.962,r],[h,r-.004],[h*.96,r-.009],[h*.76,r*.932],[h*.24,r*.885],[h*.166,r*.763],[h*.145,0.]],tint,material,n,.011)
	ring(c+UP*h*.9,UP,r-.002,.0048,MAPLE if material in [WOOD,WICKER] else GILT,METAL if material not in [WOOD,WICKER] else ROPE,n,5)

func twine(c,r,loops,thickness,tint,material=ROPE,axis=UP,pitch=0.,aspect=1.,n=21):
	var u=perpendicular(axis)
	var v=axis.cross(u)
	var path=[]
	for i in loops*n+1:
		var t=TAU*i/n
		var b=.957+.034*sin(t*3.+i*.038)+.013*cos(t*7.+i*.041)
		var w=(cos(t)*u*aspect+sin(t)*v)*b
		path.append(c+w*(r+pitch*i/n)+axis*(.0013*sin(t*5.)+thickness*1.686*i/n))
	cord(path,thickness,tint,material,6)
	return path[-1]

func knot(c,axis,tint=HEMP,gauge=.0035,r=.019):
	var n=axis.normalized()
	var v=perpendicular(n) if absf(n.y)>.956 else (UP-n*n.y).normalized()
	var u=v.cross(n)
	for i in 3:ring(c+(i-1)*n*gauge*1.66,n,r,gauge,tint,ROPE,10,5)
	cord([c+v*r,c+u*.019+v*(r+.019),c+v*(r+.023)+n*.019,c-u*.021+v*r+n*.003,c+v*r],gauge,tint,ROPE,5)
	for s in [-1.,1.]:
		cord([c+v*r,c+v*(r+.015)+u*.014*s,c+v*(r+.021)+u*.032*s-Vector3(0,(s+2.)*.008,0)],gauge,tint,ROPE,5,false,gauge*.46)

func rope_end(p,d,tint=HEMP):
	var q=p+d
	wire(p,q,.0087,tint)
	knot(q-d*.17,d.normalized(),CLOTH,.0016,.009)
	for j in 5:
		wire(q,q+d.normalized()*.017+Vector3(.006*sin(j*3.2),.007*cos(j*2.4),.007*sin(j*5.93)),.0023,tint)

func buckle(c,width=.052,length=.066,tint=BRASS):
	var x=width*.5
	var z=length*.5
	var loop=[Vector3(-x+.006,0,-z),Vector3(x-.006,0,-z),Vector3(x,0,-z+.006),Vector3(x,0,z-.006),Vector3(x-.006,0,z),Vector3(-x+.006,0,z),Vector3(-x,0,z-.006),Vector3(-x,0,-z+.006)]
	push(c)
	cord(loop,.0036,tint,METAL,6,true)
	wire(-X*x,X*x,.0034,tint,METAL)
	wire(O,X*.005+Z*z+UP*.001,.002,tint,METAL)
	pop()

func band(c,dimension,tone,material=CANVAS):
	plate(c,dimension,.004,tone,material,1)
	var long_x=dimension.x>dimension.z
	var a=X if long_x else Z
	var b=Z if long_x else X
	var width=dimension.dot(b)
	var h=dimension.y*.5+.0006
	var len=dimension.dot(a)*.5-.005
	for s in [-1.,1.]:
		var t=c+UP*h+b*s*(width*.5-.004)
		var n=maxi(3,int(len*95.))
		for i in n:
			var p=t+a*lerpf(-len,len,float(i)/n)
			wire(p,p+a*.013,.00084,BONE,THREAD,4)

func leaf(p,d,w,col,curve=.015):
	var a=perpendicular(d.normalized())
	if absf(d.y)<.79*d.length():a=d.cross(UP).normalized()
	var n=a.cross(d).normalized()
	if n.y<0:n=-n
	var rows=[]
	for j in 7:
		var v=j/6.
		var b=pow(maxf(0.,sin(PI*v)),.78)
		var c=p+d*v+n*(b*curve)+a*(curve*.283*sin(2*PI*v))
		var spread=a*(.003+.5*b)*w
		var curl=n*w*b*.169
		rows.append([c-spread+curl,c,c+spread+curl])
	skin(rows,col,LEAF,false)
	return p+d

func sprig(p,d,col,n=4,w=.035):
	wire(p,p+d,.0024,"839049",LEAF)
	var stem=d.normalized()
	var u=perpendicular(stem)
	var v=stem.cross(u)
	for j in n:
		var a=2.37*j
		var side=cos(a)*u+sin(a)*v
		var c=p+d*(.187+j*.69/n)
		leaf(c,(stem*.513+side)*w*2.1,w,col if j%3==1 else HUE[j%6],.012)

func petal(c,r,color,count=5):
	for j in count:
		var a=TAU*j/count
		var end=c+Vector3(r*cos(a),.18*r,r*sin(a))
		leaf(c,end-c,r*.675,color,.103*r)
	bead(c+UP*.003,r*.173,"d5a740",WAX,7)

func jar(c,r=.049,h=.12,tint=TEAL,cap=true,mat=ENAMEL):
	lathe(c,UP,[[0.,0.],[0.,r*.76],[.004,r*.921],[.019,r],[h*.702,r],[h*.771,r*.944],[h*.81,r*.82],[h*.864,r*.569],[h*.94,r*.56],[h*.943,r*.68],[h*.994,r*.68],[h,r*.56],[h,r*.49],[h*.861,r*.494],[h*.61,r*.894],[.023,r*.83],[.02,.0]],tint,mat,18,.009)
	if cap:rod(c+UP*h*.918,c+UP*(h+.014),r*.506,MAPLE,WOOD,14)
	for y in [.184,.684]:ring(c+UP*h*y,UP,r*.983,.0021,IVORY if mat==ENAMEL else BRASS,mat if mat==ENAMEL else METAL,16,4)

func radial(c,axis,outer,inner,width,n,tint,material):
	var u=perpendicular(axis)
	var v=axis.cross(u)
	for i in n:
		var a=TAU*i/n
		var d=cos(a)*u+sin(a)*v
		wire(c+d*inner,c+d*outer,width,tint,material,6)

func ticks(c,axis,r,count,delta=.01,tint=GILT):
	var u=perpendicular(axis)
	var v=axis.cross(u)
	for j in count:
		var a=TAU*j/count
		var d=cos(a)*u+sin(a)*v
		wire(c+d*(r-delta*(1.651 if j%5==0 else 1.)),c+d*r,.00161 if j%5==0 else .00079,tint,METAL,4)

func wheel(c,axis,r,tint=BRASS,spokes=6):
	ring(c,axis,r,.0092,tint,METAL,24,7)
	ring(c,axis,r*.43,.0034,tint,METAL,16,5)
	radial(c,axis,r,.012,.0056,spokes,tint,METAL)
	rod(c-axis*.014,c+axis*.016,.0218,tint,METAL,12)
	bolt(c+axis*.016,axis,.012)
	var a=c+perpendicular(axis)*r
	rod(a+axis*.004,a+axis*.027,.0086,SILVER,METAL,8)
	lathe(a+axis*.019,axis,[[0.,.014],[.006,.013],[.03,.017],[.039,.017],[.045,.013],[.048,.0]],HIDE,WOOD,10)

func gauge(c,r=.044,tint=BRASS):
	lathe(c,Z,[[-.026,0.],[-.026,r*.83],[-.018,r],[.0,r],[.005,r*.967],[.005,r*.887],[.0,r*.85],[.0,0.]],tint,METAL,19)
	rod(c-Z*.003,c+Z*.001,r*.874,CLOTH,PAPER,18)
	ticks(c+Z*.002,Z,r*.77,25,.004,FE)
	wire(c+Z*.003,c+Vector3(-.38,.574,.043)*r,.002,SCARLET,METAL)
	bead(c+Z*.003,.0038,FE,METAL)

func fabric(c,d,tint,material=CANVAS,puff=.009):
	var back=[]
	var front=[]
	for j in 13:
		var v=j/12.
		var r=[]
		var q=[]
		for i in 16:
			var u=i/15.
			var h=(.33*sin(12.7*u+34.*v)+.23*sin(29.*u+6.1*v)+.24*sin(29.*u-31.6*v))
			var center=sin(PI*u)*sin(PI*v)
			var off=Vector3(d.x*(u-.5)+.004*h,0,d.z*(v-.5)+.003*h)
			var loft=d.y*(.183+.533*center)+puff*.37*h
			r.append(c+off+UP*(loft+.004))
			q.append(c+off-UP*(loft*.71+.003))
		front.append(r)
		back.append(q)
	skin(front,tint,material,false,false,true)
	skin(back,tint,material,false)
	for i in [0,-1]:
		var edge1=[]
		var edge2=[]
		for j in front.size():
			edge1.append(front[j][i])
			edge2.append(back[j][i])
		skin([edge1,edge2],tint,material,false,false,i<0)
		skin([front[i],back[i]],tint,material,false,false,i==0)
		cord(edge1,.0025,BONE,ROPE,4)
		cord(front[i],.0022,BONE,ROPE,4)

func ticket(c,turn=0.,tint="dfc89d",wide=.097,ink="826146",seal=true):
	push(c,Vector3(0,turn,0))
	plate(O,Vector3(wide,.002,wide*.642),.003,tint,PAPER,1)
	for j in 4:
		var y=wide*(float(j)*.114-.198)
		wire(Vector3(-wide*.394,.002,y),Vector3(wide*(.067+.22*sin(j*.81)),.002,y),wide*.009,ink,PAPER,4)
	if seal:
		ring(Vector3(wide*.307,.002,wide*.164),UP,wide*.089,.0012,SCARLET,WAX,10,5)
		rod(Vector3(wide*.307,.001,wide*.164),Vector3(wide*.307,.003,wide*.164),wide*.054,SCARLET,WAX,7)
	pop()

func floor_pile(c,count,r,h,col,material=LEAF,size=.012,steps=0):
	for j in count:
		if steps>0:reveal((.9+floorf(j*steps/float(count)))/steps)
		var a=2.391*j
		var t=sqrt((j+.5)/count)
		var p=c+Vector3(r*t*sin(a),h*(1.-t*t),r*t*cos(a))
		if material==LEAF:
			var v=.71+sin(j*4.3)*.254
			leaf(p,Vector3(sin(j*.644)*size*3.8,.005,cos(j*.644)*size*3.8),size*1.76*v,HUE[j%6] if j%2 else col,.007)
		else:
			push(p,Vector3(j*2.11,j*.274,j*5.6))
			ball(O,Vector3(.913+.24*sin(j*.681),.74,1.+.38*cos(j*5.4))*size,col,material,7,.21)
			pop()

func burlap(p,w=.052,h=.132,tint="c19b65"):
	lathe(p,UP,[[0.,0.],[.002,w*.82],[h*.139,w],[h*.556,w*.945],[h*.789,w*.738],[h*.911,w*.347],[h*.941,w*.292],[h*1.11,w*.577],[h*1.128,w*.525],[h*.97,w*.237],[h*.63,w*.784],[h*.38,0.]],tint,BURLAP,19,.14,false,1.189)
	knot(p+UP*h*.92,UP,HEMP,.0029,w*.297)

func loom(c,len,h=0.,thick=.021,tone=PINE):
	lathe(c-X*len*.5,X,[[0.,0.],[.002,thick*.72],[.008,thick*.718],[.011,thick],[len-.011,thick],[len-.008,thick*.812],[len-.002,thick*.812],[len,0.]],tone,WOOD,14,.013)
	for s in [-1.,1.]:
		ring(c+X*(s*(len*.5-.018)),X,thick,.0036,BRASS,METAL,13,4)
		if h>0.:
			var p=c+X*(s*len*.49)
			push(p)
			plate(Vector3(0,-h*.5,0),Vector3(.021,h,thick*1.626),.003,OAK,WOOD,2)
			rod(-X*.011,X*.011,thick*.793,BRASS,METAL)
			bolt(X*.011*s,X*s,thick*.412)
			pop()

func mallet(at,scale_factor=.98):
	push(at,Vector3(0,.153,0))
	lathe(Vector3(.0,.006,-.028),Z,[[0.,.0],[.005,.011],[.161,.012],[.189,.016],[.238,.018],[.274,.016],[.28,0.]],"95613a",WOOD,11,.02)
	for i in 4:ring(Z*(.191+.011*i)+UP*.006,Z,.016,.0023,HEMP,ROPE,10,4)
	var w=scale_factor*.073
	lathe(-X*w,X,[[0.,.0],[.0,.024],[.004,.026],[.025,.026],[.031,.02],[.06,.018],[.066,.024],[.094,.024],[.109,.019],[w*1.892,.008],[2.*w,0.]],LEAD,METAL,9,.024,false,.88)
	pop()

func helix(c,axis,r,length,coils,tint,gauge=.002):
	var u=perpendicular(axis)
	var v=axis.cross(u)
	var path=[]
	for i in coils*14+1:
		var t=i/14.
		var a=t*TAU
		path.append(c+(u*cos(a)+v*sin(a))*r+axis*t*length/coils)
	cord(path,gauge,tint,METAL,5)

func panel(c,w,d,h,tint=OAK):
	plate(c+UP*h*.5,Vector3(w,h,d),.009,tint,WOOD)
	var b=c+UP*h
	for s in [-1.,1.]:
		wire(b+X*s*(w*.5-.008)-Z*(d*.5-.007),b+X*s*(w*.5-.008)+Z*(d*.5-.007),.0035,BRASS,METAL)
		wire(b+Z*s*(d*.5-.008)-X*(w*.5-.007),b+Z*s*(d*.5-.008)+X*(w*.5-.007),.0035,BRASS,METAL)
		for e in [-1.,1.]:
			rod(b+Vector3(s*(w*.5-.014),-.004,e*(d*.5-.014)),b+Vector3(s*(w*.5-.014),.002,e*(d*.5-.014)),.006,BRASS,METAL,6)
	return b

func cleat(c,tint=BRASS):
	plate(c+UP*.009,Vector3(.134,.018,.068),.009,tint,METAL)
	for s in [-1.,1.]:
		var p=c+X*.031*s
		rod(p,p+UP*.049,.015,tint,METAL,10,.012)
		bolt(c+X*.049*s+UP*.018,UP,.007)
	lathe(c-.098*X+.052*UP,X,[[0.,.0],[.004,.006],[.044,.015],[.079,.017],[.134,.017],[.177,.01],[.193,.007],[.196,.0]],tint,METAL,10)

func pail(c,r=.156,h=.127,tint=OAK,liquid=INK):
	lathe(c,UP,[[0.,0.],[0.,r*.853],[.004,r*.899],[h-.004,r],[h,r*.993],[h,r*.938],[h*.968,r*.927],[.013,r*.846],[.013,0.]],tint,WOOD,29,.011)
	for j in 21:
		var a=TAU*j/21.
		var d=X*cos(a)+Z*sin(a)
		wire(c+d*r*.892+UP*.008,c+d*r*.996+UP*(h-.003),.00135,"422d24",WOOD,4)
	for j in [.163,.832]:
		var p=c+UP*h*j
		var w=r*(.899+j*.109)
		lathe(p,UP,[[-.009,w-.004],[-.009,w+.002],[.009,w+.002],[.009,w-.004]],"545758",METAL,24)
		for i in 7:
			var t=TAU*i/7.
			bead(p+(X*sin(t)+Z*cos(t))*(w+.002),.0043,BRASS)
	if liquid!="":
		var surface=c+UP*h*.81
		rod(surface-UP*.012,surface,r*.913,liquid,WATER,34)
		for i in 9:
			var a=TAU*i/9.
			bead(surface+(X*sin(a)+Z*cos(a))*r*.801,.004*(1.+.51*sin(3.1*i)),WATER_BLUE,WATER,6)

func turn_handle(c,axis=UP):
	var u=perpendicular(axis)
	wire(c,c+u*.087,.0087,BRASS,METAL,8)
	var p=c+u*.087
	rod(p-axis*.006,p+axis*.019,.013,BRASS,METAL,9)
	lathe(p+axis*.014,axis,[[0.,.009],[.016,.011],[.044,.015],[.071,.014],[.081,.008],[.082,.0]],OAK,WOOD,10)
	bead(c,.014,BRASS,METAL,10)
