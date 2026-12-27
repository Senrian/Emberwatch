extends "res://tools/east29_crops_writer.gd"
# Vertical shoot positioning on a low bilateral cordon. The useful unit is
# a single old vine, trained 0.94 m to either side along the bottom wire.
const DEST="res://assets/east30_ibera/"
const ANCHOR=Vector3(.286,1.171,.177)
const SECOND=Vector3(-.261,1.092,-.356)
const SIZE=384
const VEINS=[.0,.917,1.833]
const MAIN=[.661,.568,.392]

func _initialize():
	rng.seed=817241
	_venation()
	for i in 2:
		reset()
		_vine(i)
		_write("vine"+str(i),Vector3(.0079,.0231,.077))
	reset()
	_grapes()
	_write("bunch",Vector3(.0047,.016,.043))
	print("Vine set ",mass/1048576.," MiB")
	quit()

func _write(label,cuts):
	surface(cuts)
	shape.resource_name=label
	var result=ResourceSaver.save(shape,DEST+label+".res",ResourceSaver.FLAG_COMPRESS)
	print(label," ",shape.get_aabb()," status ",result)

func _venation():
	var img=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	for j in SIZE:
		var down=(j+.5)/SIZE-.68
		for i in SIZE:
			var u=(i+.5)/SIZE-.5
			var a=absf(atan2(u,-down))
			var length=Vector2(u,down).length()
			var span=.0
			var light=.0
			for l in 3:
				var turn=a-VEINS[l]
				var t=absf(turn)
				var d=MAIN[l]*(1.-.836*smoothstep(.03,.873,t))
				var tooth=absf(fposmod(turn*13.6,1.)-.5)*.057
				span=maxf(span,d-tooth+.014*sin(17.*turn)+.016*cos(28.*turn))
				var along=length*cos(turn)
				var crosswise=length*sin(turn)
				var vein=absf(crosswise+.004*sin(17.*along))
				var half=.0079-.0061*clampf(along/MAIN[l],.0,1.)
				var rib=1.-smoothstep(half*.76,half*1.46,vein)
				var groove=absf(fposmod((along-.716*vein)*15.27,.931)-.464)
				var secondary=(1.-smoothstep(.0,.061,groove))*(1.-smoothstep(.023,.242,vein))
				if t<.614:light=maxf(light,.36*rib+.171*secondary+.074*cos(vein*71.))
			if length>span or a>2.931:continue
			var v=.753+.127*length+light+r(-.064,.064)+.031*cos(92.*u+197.*down)
			var edge=smoothstep(span-.038,span,length)
			img.set_pixel(i,j,Color(v+.07*edge,v,v*.87,1.))
	img.fix_alpha_edges()
	img.generate_mipmaps()
	var texture=ImageTexture.create_from_image(img)
	print("Vine leaf ",ResourceSaver.save(texture,DEST+"vinifera.res",ResourceSaver.FLAG_COMPRESS))

func _blade(base,forward,normal,tone,rank):
	var side=forward.cross(normal).normalized()
	var up=side.cross(forward.normalized())
	var size=forward.length()
	var edge=r(.076,.124)
	var tilt=r(-.184,.181)
	var offset=v.size()
	for j in 3:
		var t=j*.5
		for i in 3:
			var s=i*.5-.5
			var p=base+forward*(t-.32)+side*size*s
			var pleat=edge*absf(s)-.071*(t-.32)+s*tilt
			p+=up*(size*pleat)
			var nrm=up+Y*.217-side*(s*.491+tilt)
			add(p,nrm,Vector2(s+.5,1.-t),tone*(.819+.163*t+.037*s),.431)
	for j in 2:
		var a=offset+j*3
		panel(0,a,a+1,a+3,a+4)
		panel(0,a+1,a+2,a+4,a+5)
	if rank>1:panel(1,offset,offset+2,offset+6,offset+8)
	if rank>2:panel(2,offset,offset+2,offset+6,offset+8)
	if rank>3:panel(3,offset,offset+2,offset+6,offset+8)

func _tendril(a,b,d):
	var bend=[a,a.lerp(b,.67)+d*.067,b]
	var width=[.0041,.0039,.0028]
	for j in 15:
		var angle=TAU*j/8.
		bend.append(b+Y*(.021*(cos(angle)-1.))+X*(sin(angle)*.029)+Z*(j*.0063))
		width.append(.0028-.0017*j/14.)
	pipe(bend,width,4,c("88a641"),.221,1)

func _vine(index):
	var wood=c("76462c")
	var bark=c("734d31")
	var tip=Vector3(.0,.711,.004)
	var bend=[Y*-.114,X*.016,Y*.26-X*.049,Y*.424+X*.039-Z*.054,
		Y*.56+X*.021+Z*.042,tip]
	pipe(bend,[.091,.067,.047,.054,.041,.048],9,wood,.031,4,.814,.231)
	for j in 3:
		var d=around(j*SPIN)
		pipe([Y*.08,d*.061+Y*.021,d*.244-Y*.056],[.039,.044,.031],6,wood,.031,2)
	# Each of the two cordons follows the row along Z. Flexible new
	# shoots reach the catch wires; wide blades bend both ways.
	for side in [-1.,1.]:
		var spur=[]
		var widths=[]
		for j in 6:
			spur.append(tip+Z*(.187*j*side)+Vector3(r(-.022,.022),r(-.023,.024),.0))
			widths.append(.036-.0047*j)
		pipe(spur,widths,6,bark,.037,4,.963,.163)
		for j in 5:
			var root=spur[j].lerp(spur[j+1],r(.21,.841))
			var d=X*(1. if (j+index)%2==0 else -1.)
			var high=r(.996,1.457)
			var shift=r(-.137,.149)
			var stalk=[]
			var radius=[]
			for k in 6:
				var t=k*.2
				stalk.append(root+Y*high*t+d*(.107*sin(t*PI)+.16*t*t)+Z*shift*t+X*r(-.048,.052))
				radius.append(.017-.0027*k)
			pipe(stalk,radius,5,c("789740"),.171,2)
			for k in 11:
				var f=(k+.57)/11.
				var slot=mini(4,int(f*5.))
				var p=stalk[slot].lerp(stalk[slot+1],f*5.-slot)
				var s=d if k%2==0 else -d
				var off=Z*r(-.61,.643)
				var reach=r(.192,.267)*(.73+.271*sin(PI*f))
				var shoot=p+(s+off)*r(.116,.227)+Y*r(-.073,.094)
				var leaf_axis=(s*r(.231,.837)+off-Y*r(.213,1.)).normalized()
				var nrm=(s+Y*.843+Z*r(-.436,.416)).normalized()
				var shade=c("506b24").lerp(c("a2be46"),clampf(r(.06,.77)+.241*f,.0,1.))
				var keep=4 if k%4==1 else (3 if k%2==0 else 2)
				if k in [0,2,7] and j%2==0:keep=1
				if k==4 and j%2==0:_tendril(stalk[slot],p+off*.093,s)
				lamina(p,shoot,off.normalized()*.0071,c("83923a"),.183,2)
				_blade(shoot,leaf_axis*reach*1.41,nrm,shade,keep)
	# These permanent pedicels terminate precisely at the detachable
	# cluster sockets. Harvesting leaves the trunk and vine intact.
	for peg in [ANCHOR,SECOND]:
		var base=peg-X*peg.x+Y*.051
		pipe([base-Y*.218,base,(base+peg)*.5+Y*.047,peg],[.011,.014,.011,.007],5,c("849944"),.176,2)

func _grapes():
	var stem_color=c("718939")
	var tip=Vector3(.006,-.249,.009)
	pipe([Vector3.ZERO,Y*-.067,tip],[.0071,.0051,.0031],6,stem_color,.174,3)
	var counts=[8,11,10,9,8,7,6,4,2,1]
	for j in counts.size():
		var frac=j/9.
		var radius=[.038,.049,.044,.04,.036,.032,.026,.02,.013,.0][j]
		var middle=Vector3(.006*frac,-.061-j*.0221,.009*frac)
		var turn=r(.0,TAU)
		for k in counts[j]:
			var offset=around(turn+k*TAU/counts[j])*radius
			var berry=middle+offset+Y*r(-.003,.003)
			var size=r(.0127,.0161)
			var tone=c("8780a6").lerp(c("392445"),r(.04,.87))
			var pigment=tone*(.887+.13*frac)
			stem(middle+Y*.023,berry,.0024,.0016,stem_color,.174,4,1)
			# A ripe skin and its pale powder bloom share the same normal
			# as the berry. Only the first level includes the fine stalk.
			ball(berry,Vector3(size,size*1.116,size),pigment,.811,2,7,5)
	var first=v.size()
	for j in 7:
		var f=j/6.
		var radius=[.017,.062,.061,.051,.041,.028,.002][j]
		for k in 9:
			var axis=around(TAU*k/8.+.173*j)
			var p=Vector3(.005*f,-.037-.243*f,.009*f)+axis*radius
			var normal=axis+Y*(.59-.927*f)
			add(p,normal,Vector2(k*.125,f),c("654b74")*r(.764,1.13),.891)
	for j in 6:
		for k in 8:
			var i=first+j*9+k
			panel(2,i,i+1,i+9,i+10)
	for j in [0,2,4]:
		for k in [0,2,4,6]:
			var i=first+j*9+k
			panel(3,i,i+2,i+18,i+20)
