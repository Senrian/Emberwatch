extends "res://tools/east29_crops_writer.gd"
# Seasonally dry slopes, parish paths and white dunes. Small tufts have
# no solid footprint and bend with the existing wind and passage texture.
const DEST="res://assets/east30_ibera/"
const HERBS=["brome","rockrose","poppy","rosemary","agave","barbaryfig","sandlily"]
func _initialize():
	for i in HERBS.size():
		reset()
		rng.seed=19139+i*237
		match i:
			0:_brome()
			1:_rose(false)
			2:_rose(true)
			3:_rosemary()
			4:_agave()
			5:_fig()
			6:_dune()
		surface(Vector3(.012,.039,.121))
		shape.resource_name=HERBS[i]
		print(HERBS[i]," ",ResourceSaver.save(shape,DEST+HERBS[i]+".res",ResourceSaver.FLAG_COMPRESS))
	quit()

func _brome():
	for j in 32:
		var d=around(j*SPIN)
		var a=d*r(.047,.379)-Y*.036
		var length=r(.087,.283)
		var height=r(.096,.373)
		var size=r(.0047,.017)
		var side=d.cross(Y)*size
		var tone=c("777729").lerp(c("b7a450"),r(.06,.914))
		var p=a+d*length+Y*height
		var q=p+d*length*.19-Y*(.169*height)
		var first=v.size()
		for k in 3:
			var t=k*.5
			var at=a.lerp(q,t)+Y*sin(t*PI)*(.214*height)
			for s in [-1.,1.]:
				add(at+s*side*(1.-.89*t),d+Y*t,Vector2(.5+.5*s,t),tone*(.474+.59*t),.113)
		panel(0,first,first+1,first+2,first+3)
		panel(0,first+2,first+3,first+4,first+5)
		triangle(1,first,first+1,first+4)
		if j%2:triangle(2,first,first+1,first+4)
		if j%4==1:triangle(3,first,first+1,first+4)
	for j in 7:
		var d=around(SPIN*j)
		var a=d*r(.01,.23)-Y*.032
		var rise=r(.274,.446)
		var p=a+Y*rise+d*r(.097,.221)
		var side=d.cross(Y)
		var q=p+d*.076+Y*r(.073,.141)
		var tint=c("c89442").lerp(c("e1ca80"),r(.16,.87))
		lamina(a,p,side*.004,c("a29742"),.177,2)
		lamina(p,q,side*.013,tint,.541,3)
		for k in 6:
			var dir=around(SPIN*k+j*.19)
			var o=p.lerp(q,k/6.)
			lamina(o,o+Y*.042+dir*.013,dir.cross(Y)*.0041,tint,.551,1)

func _corolla(p:Vector3,normal:Vector3,size:float,tone:Color,seed:Color,petals:int,fold:float,marked:bool):
	var left=normal.cross(Z).normalized()
	var away=normal.cross(left)
	var center=v.size()
	for j in petals:
		var a=TAU*j/petals
		var d=left*cos(a)+away*sin(a)
		var side=normal.cross(d)
		var half=sin(PI/petals)*size*1.041
		var q=p+d*size*.47+normal*(size*fold*.361)
		var tip=p+d*(size*r(.903,1.116))+normal*(size*fold)
		var base=tone.lerp(seed,.56 if marked else .13)
		var origin=v.size()
		var nrm=normal-d*fold
		add(p,nrm,Vector2(.5,.0),base,.734)
		for s in [-1.,1.]:
			add(q+side*half*.594*s,nrm-side*s*.13,Vector2(.5+s*.29,.43),tone*.83,.741)
		for s in [-1.,.0,1.]:
			var dent=size*(.11 if s==.0 else .0)
			add(tip+side*half*s+normal*(absf(s)*.21*size)-d*dent,nrm-side*s*.23,Vector2(.5+s*.5,1.),tone,.746)
		triangle(0,origin,origin+1,origin+2)
		triangle(0,origin+1,origin+3,origin+4)
		triangle(0,origin+1,origin+2,origin+4)
		triangle(0,origin+2,origin+4,origin+5)
		triangle(1,origin,origin+3,origin+5)
		triangle(2,origin,origin+3,origin+5)
		triangle(3,origin,origin+3,origin+5)
		if marked:ball(p+d*size*.279+normal*size*.094,Vector3.ONE*(size*.113),c("6b1f32"),.771,1,4,3)
	ball(p+normal*size*.079,Vector3.ONE*(size*.196),seed,.671,2,5,3)

func _rose(red:bool):
	var leaves=c("527037") if red else c("445531")
	for i in 6:
		var d=around(SPIN*i)
		var p=d*r(.04,.13)-Y*.034
		var h=r(.271,.493) if red else r(.334,.456)
		var q=p+d*r(.056,.19)+Y*h
		var bend=p.lerp(q,.436)-d*.039
		var tint=leaves.lerp(c("91a342"),r(.04,.674))
		pipe([p,bend,q],[.0041,.0029,.0017] if red else [.011,.0061,.0031],4,tint,.194,2)
		lamina(p,q,d.cross(Y)*.008,tint,.194,4)
		for k in (6 if red else 11):
			var f=around(k*SPIN+i)
			var a=bend.lerp(q,k*.069) if k%2==1 else p.lerp(bend,k*.086)
			lamina(a,a+f*r(.051,.117)+Y*r(.013,.069),f.cross(Y)*r(.013,.031),tint,.321,2 if k%3 else 3,r(.004,.026))
		var norm=(Y+d*r(.116,.816)).normalized()
		var color=c("e53926").lerp(c("bf1c17"),r(.03,.67)) if red else c("fff0de")
		_corolla(q,norm,r(.034,.058),color,c("432633") if red else c("eeb030"),4 if red else 5,.47 if red else .19,true)

func _rosemary():
	for i in 13:
		var d=around(i*SPIN)
		var root=d*r(.01,.161)-Y*.042
		var q=root+d*r(.087,.194)+Y*r(.369,.609)
		var tint=c("516735").lerp(c("869157"),r(.01,.761))
		lamina(root,q,d.cross(Y)*.014,tint,.234,4)
		for j in 15:
			var a=root.lerp(q,r(.12,.891))
			var f=around(i*.719+SPIN*j)
			var size=r(.059,.107)
			lamina(a,a+f*size+Y*r(.019,.097),f.cross(Y)*.0084,tint,.277,2 if j%2 else 1)
		if i%3!=1:
			var purple=c("a28bce").lerp(c("735997"),r(.1,.74))
			for j in 7:
				var axis=around(SPIN*j)
				var a=q+Y*(j*.007)+d*(j*.0027)
				var tip=a+axis*.031+Y*.029
				lamina(a,tip,axis.cross(Y)*.015,purple,.674,3)

func _agave():
	for i in 26:
		var d=around(SPIN*i)
		var t=i/25.
		var tip=d*(.916-.731*t)+Y*(.131+.914*t)
		var shade=c("43716a").lerp(c("98ada0"),.17+.641*t)
		var side=d.cross(Y)
		var p=Y*-.069+d*.086
		var bend=p+tip*.471+Y*.21
		leaf(p,tip,Y,.091*(1.-t*.517),.026,shade,.417,4,.112)
		lamina(p+tip-Y*.027,p+tip+tip*.081,side*.009,c("773b29"),.176,1)
		for j in range(2,8):
			var u=j/9.
			var center=p+tip*u+Y*(sin(PI*u)*.143-.023*u)
			var width=.091*(1.-.517*t)*sin(u*PI)
			for s in [-1.,1.]:
				var a=center+side*width*s
				lamina(a,a+side*s*.013+Y*.018,d*.008,c("d9bb81"),.221,1)

func _pad(base,d,reach,width,level):
	var size=Vector3(width,.5*reach,width*.23)
	var color=c("527143").lerp(c("8b9d53"),r(.0,.731))
	var start=v.size()
	var axis=(Y+d*r(.04,.89)).normalized()
	var right=axis.cross(Z).normalized()
	var normal=axis.cross(right)
	var p=base+axis*reach*.43
	ball(p,size,color,.363,3,9,7)
	for i in range(start,v.size()):
		var delta=v[i]-p
		v[i]=p+right*delta.x+axis*delta.y+normal*delta.z
		n[i]=(right*n[i].x+axis*n[i].y+normal*n[i].z).normalized()
	for j in 13:
		var angle=SPIN*j
		var amp=r(.167,.86)
		var tip=p+right*(cos(angle)*width*amp)+axis*(sin(angle)*reach*.5*amp)
		var s=normal*(1. if j%2 else -1.)
		tip+=s*width*.216*sqrt(1.-amp*amp)
		lamina(tip,tip+s*.016+Y*.013,right*.005,c("e2bf76"),.629,1)
	var end=p+axis*reach*.44
	lamina(base,end,right*width,color,.377,4)
	if level>0:
		for side in [-1.,1.]:
			_pad(end+right*width*.31*side,d+right*side*.811,reach*r(.71,.91),width*.814,level-1)
	elif r(.0,1.)>.32:
		ball(end+Y*.041,Vector3(.04,.076,.04),c("d55235"),.771,2,6,4)
		ball(end+Y*.106,Vector3(.026,.027,.026),c("f9ae2f"),.762,1,5,3)

func _fig():
	for i in 3:
		var d=around(SPIN*i)
		_pad(d*.11-Y*.048,d,.594,.174,2)

func _dune():
	for j in 16:
		var d=around(SPIN*j)
		leaf(Y*-.043,d*r(.193,.44)+Y*r(.086,.277),Y,.026,r(.041,.211),c("7c924d"),.413,3,.174)
	for i in 3:
		var d=around(SPIN*i)
		var tip=Y*r(.257,.41)+d*.136
		lamina(Y*-.029,tip,d.cross(Y)*.013,c("728840"),.211,3)
		var dir=(Y+d*.47).normalized()
		_corolla(tip,dir,.063,c("fffce1"),c("fac85d"),6,.79,false)
		var bud=tip+dir*.043
		_corolla(bud,dir,.031,c("fff6dd"),c("dbac31"),6,.47,false)
