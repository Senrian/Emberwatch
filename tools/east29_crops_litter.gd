extends "res://tools/east29_crops_writer.gd"
# Small soil colonies. The orientation of their root plate is supplied by
# the terrain at placement. Lower LODs keep canes, needles and cap contours.
const STANDS=["tea_seedling","bilberry","fan_seedling","arbutus","fir_seedling","fruitwood","pinefall","broadfall","palmfall"]
const LEAF=.419
const TWIG=.798
const FRUIT=.663
const BARK=.988
const GILL=.958
const FIXED=.916

func _initialize():
	rng.seed=3192633
	for i in STANDS.size():
		reset()
		if i in [0,1,3]:_cane(i)
		elif i==2:_fan()
		elif i==4:_fir()
		else:_fallen(i)
		save("copse_"+STANDS[i],Vector3(.007,.019,.047) if i>=5 else Vector3(.009,.027,.074))
	quit()

func _cane(species:int):
	var mountain=species==1
	var west=species==3
	var shade=c("34572e") if west else (c("3b602a") if mountain else c("2a5835"))
	var fresh=c("989739") if west else c("87a145")
	var bark=c("87624b")
	var berry=c("314265") if mountain else c("c23f21")
	for j in 5:
		var d=around(j*SPIN)
		var root=d*.079-Y*.076
		var h=r(.261,.474) if mountain else r(.474,.926)
		var tip=root+d*r(.116,.297)+Y*h
		var knee=root.lerp(tip,.516)-d*.059
		pipe([root,knee,tip],[.016,.012,.003],5,bark,TWIG,2)
		lamina(root,tip,d.cross(Y)*.014,bark,TWIG,4)
		for k in 11:
			var axis=around(k*SPIN+.713*j)
			var start=knee.lerp(tip,.114*k) if k<9 else root.lerp(knee,(k-7)*.197)
			var sprig=axis*r(.063,.167)+Y*r(.017,.107)
			var mid=start+sprig*.41
			var tip_leaf=mid+sprig*.759
			lamina(start,mid,axis.cross(Y)*.005,bark,TWIG,2)
			var blade=shade.lerp(fresh,r(.09,.72))
			var width=r(.024,.039) if mountain else r(.036,.059)
			var up=Y+axis.cross(Y)*r(-.91,.91)
			leaf(mid,tip_leaf-mid,up,width,r(.017,.053),blade,LEAF,4,.031)
			if k%3:
				var end=mid+sprig.rotated(Y,-1.11)*.89
				lamina(mid,end,(end-mid).cross(Y).normalized()*width,blade*.857,LEAF,3,.034)
			if not mountain and not west:
				if k%7==0:_white(mid,axis)
				continue
			if k%5 or j%2:continue
			var bunch=mid+axis*.014-Y*.034
			stem(mid,bunch,.003,.002,c("967742"),TWIG,3,1)
			for i in 4:
				var fruit=bunch+around(i*SPIN)*.014-Y*.01*i
				var radius=.014 if mountain else .022
				var blush=berry.lerp(c("654674") if mountain else c("fa932c"),r(.0,.517))
				ball(fruit,Vector3.ONE*(r(.84,1.13)*radius),blush,FRUIT,2,6,4,.053)
				if mountain:ball(fruit-Y*radius*.94,Vector3(.006,.002,.006),c("211b2a"),FRUIT,1,5,2,.26)

func _white(at:Vector3,d:Vector3):
	for i in 5:
		var aim=around(i*TAU/5.+.21)
		lamina(at,at+aim*.024+Y*.019,aim.cross(Y)*.014,c("f4eedd"),.773,3,.0)
	ball(at+Y*.007+d*.002,Vector3(.009,.01,.009),c("c68b24"),.661,1,5,3)

func _fan():
	for j in 7:
		var d=around(SPIN*j)
		var joint=d*r(.11,.267)+Y*r(.251,.649)
		var root=d*.079-Y*.06
		var tip=joint+d*.31+Y*.116
		var half=.557+r(.0,.22)
		var tone=c("316428").lerp(c("89a933"),r(.16,.74))
		var side=Y.cross(d)
		stem(root,joint,.018,.009,tone,TWIG,5,2)
		lamina(root,joint,side*.011,tone,TWIG,4)
		for k in 13:
			var angle=(k/6.-1.)*half
			var axis=d.rotated(Y,angle)
			var len=r(.237,.439)-.106*angle*angle
			var start=joint+axis*r(.0,.019)
			var end=start+axis*len+Y*(.073+r(-.047,.063))
			var green=tone*r(.789,1.26)
			var e=Y.cross(axis)
			var width=e*len*.091
			var base=v.size()
			add(start,Y,Vector2(.5,.0),green*.48,LEAF)
			for i in [-1.,.0,1.]:
				var crease=joint.lerp(end,.561)+width*i+Y*(.117+.039*absf(i))
				add(crease,Y-e*i*.41,Vector2(.5+.5*i,.52),green,LEAF)
			add(end-Y*r(.0,.074),Y+axis*.51,Vector2(.5,1.),green*.84,LEAF)
			triangle(0,base,base+1,base+2)
			triangle(0,base,base+2,base+3)
			triangle(0,base+1,base+2,base+4)
			triangle(0,base+2,base+3,base+4)
			for lod in [1,2]:
				if lod==2 and k%3==0:continue
				triangle(lod,base,base+1,base+3)
				triangle(lod,base+1,base+3,base+4)
		lamina(joint,tip,side*.139,tone,LEAF,4,.126)

func _fir():
	var trunk=c("70503c")
	pipe([-Y*.11,Y*.53+X*.04,Y*1.147-X*.031],[.029,.016,.004],6,trunk,TWIG,3)
	for i in 23:
		var d=around(SPIN*i)
		var f=i/23.
		var tip=Vector3(.041*sin(PI*f)-.017*f,.167+f*.867,.0)
		var extension=r(.314,.437)*(1.-.661*f)
		var end=tip+d*extension+Y*r(.006,.147)
		var side=d.cross(Y)
		var bend=tip.lerp(end,.63)-Y*.066
		lamina(tip,bend,side*.012,trunk,TWIG,3)
		var color=c("2d462d").lerp(c("7d9e47"),r(.16,.41)+.21*f)
		lamina(tip,end,side*.062,color,LEAF,4,-.076)
		for j in 9:
			var axis=(d*.61+side*(1. if j%2 else -1.)+Y*.31).normalized()
			var dist=r(.09,.171)
			var q=tip.lerp(bend,j/6.) if j<6 else bend.lerp(end,(j-5)/3.)
			var p=q+axis*dist
			lamina(q,p,axis.cross(Y)*.024,color*.91,LEAF,2 if j%3 else 3,.013)
			for n in 3:
				var aim=axis.rotated(Y,n-.87)+Y*.34
				var base=q.lerp(p,.26*n)
				lamina(base,base+aim*.091,aim.cross(Y)*.008,color*1.04,LEAF,1)

func _mushroom(base:Vector3,axis:Vector3,size:float):
	var ivory=c("c6af7b")
	var dark=c("844324")
	var h=size*r(1.26,2.39)
	var top=base+axis*h
	var mantle=dark.lerp(c("dc8b34"),r(.11,.87))
	pipe([base-Y*.021,base.lerp(top,.47)+Z*.01,top],[size*.27,size*.14,size*.169],6,ivory,BARK,2)
	var radius=[.139,.556,1.,.936,.797,.53,.0]
	var rise=[-.16,-.129,-.12,.079,.323,.512,.613]
	var offset=v.size()
	for j in radius.size():
		for i in 13:
			var a=i*TAU/12.
			var d=around(a)
			var wriggle=.052*sin(5.*a+.12)+.043*cos(3.*a)
			var vtx=top+d*(size*radius[j]*(1.+wriggle))+axis*(rise[j]*size)
			var nrm=d*radius[j]+axis*(rise[j]*2.-.03)
			if j<2:nrm=-axis+d*.13
			var tone=(ivory if j<=2 else mantle)*(.617+.104*j)
			add(vtx,nrm,Vector2(float(i)/12.,radius[j]),tone,GILL if j<=2 else FIXED)
	grid(offset,6,12,3)

func _branch():
	var oak=c("68432c")
	var moss=c("677431")
	var a=Vector3(-.581,.043,.132)
	var b=Vector3(-.326,.057,.013)
	var q=Vector3(.117,.063,.062)
	var p=Vector3(.49,-.024,-.163)
	pipe([a,b,q,p],[.062,.101,.086,.039],10,oak,BARK,4,.846,.21)
	pipe([q,q+Z*.187+Y*.032,q+Z*.297+X*.14+Y*.096],[.058,.031,.014],5,oak,BARK,2)
	# Split end grain. Thick bark opens up onto the pale interior.
	pipe([a,a-X*.012],[.059,.0],10,c("b28a63"),FIXED,2)
	for i in 10:
		var t=r(.0,1.)
		var node=b.lerp(q,t)+Y*r(.043,.081)+Z*r(-.043,.053)
		ball(node,Vector3(r(.051,.121),.034,.061),moss*r(.721,1.187),FIXED,2,6,4,.173)
	for i in 6:
		var d=around(i*SPIN)
		var base=b.lerp(q,.71)+d*r(.017,.091)+Y*r(.06,.078)
		var rad=r(.029,.061)
		_mushroom(base,(Y+d*.419).normalized(),rad)
	for i in 4:
		var d=around(i*SPIN)
		var base=b-Z*.263+d*r(.039,.13)
		base.y=.002
		_mushroom(base,(Y+d*.239).normalized(),r(.041,.08))

func _cone(base:Vector3,axis:Vector3):
	var tone=c("7b4428")
	var center=base+Y*.051
	var edge=axis.cross(Y)
	var tip=center+axis*.067
	var root=center-axis*.067
	pipe([root,center,tip],[.017,.043,.014],7,tone,FIXED,3)
	for i in 32:
		var u=i/32.
		var d=Y.rotated(axis,SPIN*i)
		var p=root.lerp(tip,u)
		var size=.027+sin(PI*u)*.026
		var a=p+d*(size*.39)
		var b=p+d*size+axis*.019
		lamina(a,b,d.cross(axis)*.018,tone.lerp(c("ca8e48"),r(.21,.74)),FIXED,1,.007)

func _fallen(kind:int):
	var red=c("a85325")
	var fresh=c("a69447")
	var rust=c("77472c")
	var cpine=kind==6
	var palm=kind==8
	var shade=c("576625")
	if kind==5:_branch()
	if cpine:
		for i in 3:
			var pos=around(i*SPIN)*r(.114,.411)
			_cone(pos,around(r(.0,TAU)))
	if palm:
		var a=Vector3(-.576,.021,.221)
		var b=Vector3(.056,.087,-.041)
		var tip=Vector3(.636,.011,.027)
		pipe([a,b,tip],[.029,.017,.004],6,fresh*.716,BARK,3)
		for k in 28:
			var f=k/28.
			var pos=a.lerp(b,f*2.) if f<.5 else b.lerp(tip,(f-.5)*2.)
			var across=Z*(1. if k%2 else -1.)
			var axis=across*(.146+.194*sin(PI*f))+X*r(.13,.264)
			var nrm=Y+across*r(-.256,.346)
			leaf(pos,axis,nrm,.034,pos.y-.026,fresh.lerp(rust,r(.1,.8)),FIXED,3,.046)
	for i in (49 if cpine else 11):
		var d=around(SPIN*i)
		var a=d*r(.05,.534)+Y*r(.021,.043)
		var axis=around(r(.0,TAU))
		var tone=red.lerp(shade if i%5==0 else fresh,r(.03,.829))
		if cpine or i%4==0:
			lamina(a,a+axis*r(.067,.146),axis.cross(Y)*.0036,tone,FIXED,2 if i%3 else 3,.006)
		else:
			leaf(a,axis*r(.086,.173),Y+axis.cross(Y)*r(-.471,.419),r(.021,.046),.003,tone,FIXED,3,.012)
	for i in (2 if kind==5 else 4):
		var d=around(r(.0,TAU))
		var q=d*r(.0,.294)+Y*.016
		var end=q+d*r(.171,.331)
		pipe([q,q.lerp(end,.61)+Y*.034,end],[.012,.009,.003],4,rust,BARK,2)
	for i in (3 if palm else 6):
		var a=around(SPIN*i)*r(.031,.431)-Y*.031
		var color=shade.lerp(c("96a142"),r(.17,.39))
		for k in 6:
			var d=around(SPIN*k+i)
			var p=a+d*r(.041,.127)+Y*r(.064,.181)
			lamina(a,p,d.cross(Y)*r(.013,.021),color,LEAF,3,.039)
