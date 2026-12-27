extends "res://tools/craft29_porch.gd"
# Full-scale scenic dressing in deck coordinates. It is baked separately
# from the silhouette so fine tools and contents vanish beyond the street.
const TABLE=.853
const RUG=40
const LABEL=51
const APIARY_LINEN=52
var spar=2.51

func dress(key,info):
	id=key
	trim=info[5]
	rng.seed=204609+id*1091
	var job=info[4]
	if info[6] in ["冰脊","冰湖","雪林"] or id in [9,29,38]:spar=2.679
	if id==57:spar=2.397
	if job in ["医馆","面坊","蜂场","茶屋","染坊"]:
		_larder(job)
		var linen=TIE if id in [27,40] else (APIARY_LINEN if job=="蜂场" else RUG)
		_runner(-.125+sin(id)*.183,1.119 if id in [23,27,40] else .932,.307+.133*absf(sin(id*.726)),linen)
		if job=="染坊" and id!=31:_dye_stock()
		elif job=="蜂场":_hive()
		else:_market(job)
	elif job in ["马具","木工","铁匠","石工"]:
		_rack(job)
		if id in [1,11,39,54]:_runner(-.341,.718,.308,RUG)
		else:_roll()
		if id in [16,29,33,36,53,101]:_flue()
	elif job in ["船坞","渔家"]:
		_gear()
	elif job in ["观星","灯火"]:
		if job=="观星":_survey()
		else:_vigil()
		_runner(.217,.729,.365,RUG)
	store_front(job)
	return finish()

func _runner(x,width,drop,material):
	var cloth=[]
	var top=TABLE+.0031
	var count=25
	var rows=[]
	for j in 6:
		var v=j/5.
		rows.append(Vector3(lerpf(.203,.782,v),top,0.))
	for j in 5:
		var a=PI*.5*(j+1)/5.
		rows.append(Vector3(.782+.056*sin(a),top-.039*(1.-cos(a)),.034*a))
	for j in 15:
		var v=(j+1)/15.
		rows.append(Vector3(.838+.025*sin(v*4.12)+.012*v,top-.039-drop*v,v))
	for p in rows:
		var row=[]
		for i in count:
			var u=i/float(count-1)
			var t=width*(u-.5)
			var x0=t+x+.011*sin(p.z*7.6+id)*p.z
			var h=p.y+.019*p.z*p.z*(sin(17.*u+id)+.46*sin(39.*u+id*2.731))
			var z=p.x+(.011*sin(37.*u+id)+.029*sin(22.*u+p.z*1.43)+.008*cos(58.*u-p.z))*p.z
			row.append(Vector3(x0,h,z))
		cloth.append(row)
	layer=float(id%7)
	var fabric_color=trim
	if material==APIARY_LINEN:fabric_color="bfac83" if id==41 else "c6a871"
	if id==40:fabric_color="723035"
	skin(cloth,fabric_color,material,false,false,true)
	layer=0.
	cord(cloth[-1],.0038,HEMP,ROPE,5)
	for i in count-1:
		var p=cloth[-1][i]
		var q=cloth[-1][i+1]
		var tie=(p+q)*.5-Vector3(.002,.025+.007*sin(i*3.75),.004)
		var tip=tie+Vector3(.007*sin(i),-.032-.011*sin(i*4.37),-.004)
		cord([p,tie,q],.0019,CLOTH,ROPE,4)
		rod(tie,tip,.0025,BONE if i%3 else trim,THREAD,5,.0047,false)
		if i%2==0:bead(tie,.0047,BONE,CANVAS,6)

func _larder(job):
	var nectar=job=="蜂场"
	var chem=job=="医馆"
	var pigment=job=="染坊"
	var drawer=id in [12,19,21,28,40]
	var shelf=Vector3(1.144,0,-.68) if drawer else Vector3(1.115,0,-.66)
	var colors=["cab78c","8ea69a","aa603c","5f8877","c29471"]
	if nectar:colors=["af5a23","bb7133","eb993c","d67619","9c4d16"]
	if chem:colors=["368d7b","dec8a3","9e633e","507062","9c7549"]
	if pigment:colors=["475c80","8e462b","39767a","333759","af533e"]
	push(shelf,Vector3(0,-.184 if drawer else -.173,0))
	if drawer:
		for j in 4:
			var c=Vector3(-.267+.166*j,1.257,.083)
			var h=.153+.021*sin(j*3.2+id)
			if pigment:c.y=1.249
			if j==2 and not pigment:burlap(c,.053,h*.833)
			else:jar(c,.058,h,colors[(id+j)%5],true,ENAMEL)
	else:
		# Shelf tops are measured from the imported weathered bookshelf.
		var heights=[.05,.267,.458,.657,.875,1.145]
		for i in range(1,6):
			if i==1 and id%2:continue
			var h=heights[i]
			if i==2 or (pigment and i==3):
				for s in [-1.,1.]:
					for j in 3:
						var p=Vector3(s*.19,h+.022+j*.044,.061)
						plate(p,Vector3(.284,.041,.184),.018,colors[(j+i+id)%5],CANVAS,2)
						wire(p+Vector3(-.119,.0,.092),p+Vector3(.119,.0,.092),.0024,CLOTH,THREAD,5)
				continue
			var count=4 if i in [1,4] else 5
			for j in count:
				if (i*2+j+id)%9==1:continue
				var c=Vector3((j-(count-1)*.5)*.768/count,h,.039+.036*sin(j*2.447+i))
				var tint=colors[(id+3*j+i)%5]
				var sz=.051+.008*sin(j*7.7+i*2.73)
				var h0=.114+rng.randf_range(.0,.03)+(.039 if i>=4 else .0)
				if i==1 and j%3==2:
					burlap(c,sz,.127)
					continue
				var kind=1 if nectar else (2 if chem else (3 if pigment else (4 if job=="面坊" else 5)))
				push(c,Vector3(0.,.167*sin(i*4.31+j*2.43),0.))
				_provisions(sz,h0,tint,kind,j+i)
				pop()
	pop()

func _provisions(w,h,tint,kind,serial):
	# Honey in amber glass, medicines with a cork mouth, the rest in
	# ceramic crocks. A shortened shoulder leaves room under each shelf.
	var wide=kind==1 or kind==4
	var neck=w*(.792 if wide else .556)
	var shell=HONEY if kind==1 else (GLASS if kind==2 else ENAMEL)
	lathe(O,UP,[[0.,0.],[0.,.786*w],[.004,.937*w],[.011,w],[h*.633,w],[h*.724,.978*w],[h*.793,.903*w],[h*.862,neck],[h*.89,neck],[h*.892,neck+.003],[h*.939,neck+.003]],tint,shell,14,.009)
	var rim=UP*(h*.919)
	var brass=kind==1 and serial%3!=0
	var radius=neck+.005
	lathe(rim,UP,[[0.,radius-.005],[.002,radius],[.013,radius],[.016,radius-.002],[.017,radius-.005],[.016,.0]],BRASS if brass else OAK,METAL if brass else WOOD,13,.011)
	if serial%3==0:
		# Fluted paper tied over a few lids with a double strand of flax.
		var wrap=[]
		for j in 5:
			var row=[]
			for i in 21:
				var a=TAU*i/21.
				var fold=.004*cos(a*8.)+.002*sin(a*5.)
				var width=[.0,radius+.002,radius+.004+fold*.48,radius+.001,radius+.01+fold][j]
				var y=[.019,.018,.011,.003,-.014+.005*sin(a*6.)][j]
				row.append(rim+Vector3(cos(a)*width,y,-sin(a)*width))
			wrap.append(row)
		skin(wrap,"e1c898" if kind!=3 else "7b9497",CANVAS,true,false,true)
		ring(rim+UP*.004,UP,radius+.001,.0021,OAK,ROPE,14,4)
	# A paper band with irregular corners, printed in pigment. Leave the
	# seam at the back outside the player's view.
	var label=[]
	for j in 4:
		var line=[]
		for i in 15:
			var u=i/14.
			var v=[.0,.081,.916,1.][j]
			var corner=(.049 if j in [0,3] else .0)*signf(.5-u)*pow(2.*absf(u-.5),6.)
			var a=(u-.5+corner)*3.247
			var y=h*(.421+.019*sin(u*3.+serial))+(v-.5)*.044
			line.append(Vector3((w+.001)*sin(a),y,(w+.001)*cos(a)))
		label.append(line)
	layer=float(kind)
	skin(label,"e1d1ac" if serial%2 else "f4e2b9",LABEL,false)
	layer=.0

func _market(job):
	var hot=job in ["面坊","茶屋"]
	var tray=Vector3(-1.351,.462,.592)
	if hot:
		for j in 6:
			var p=tray+Vector3(.079*cos(2.4*j),.04 if j>=4 else .011,.047*sin(2.4*j))
			push(p,Vector3(.12,.721*j,.093*sin(j)))
			if job=="面坊":
				ball(O,Vector3(.048,.039,.084),"cb8549" if j%2 else "ad6a34",WAX,10,.073)
				for i in 3:
					var a=Vector3(.0,.032,.03*(i-1))
					wire(a+Vector3(-.028,0,-.011),a+Vector3(.028,.001,.006),.0038,MAPLE,ROPE)
			else:sprig(O,Vector3(.05,.124,.027),HUE[j%6],4,.037)
			pop()
		var c=Vector3(-1.363,.0,-.494)
		var flue=c+Vector3(.013,.693,-.179)
		_wireflue(flue,.055,2.593)
		for s in [-1.,1.]:
			for j in 2:
				var log=Vector3(-1.367+.079*s,.06+.109*j,.059)
				rod(log-X*.151,log+X*.145,.054,"865436",WOOD,9,.057)
				rod(log-X*.152,log-X*.148,.044,MAPLE,WOOD,9)
	elif job=="医馆":
		for j in 4:
			var p=tray+Vector3((j-1.5)*.061,.025+.015*sin(j*2.61),.0)
			rod(p-Z*.09,p+Z*.074,.039,CLOTH,BURLAP,13)
			ring(p+Z*.074,Z,.022,.0057,IVORY,ROPE,11,5)
		for i in 6:
			var p=Vector3(-1.314,.193,-.229)
			var stem=Vector3(.207*sin(i*2.41),.539+.08*cos(i),.151*cos(i*2.41))
			sprig(p,stem,HUE[i],5,.081)
			petal(p+stem,.057,"e5c5d4" if i%2 else IVORY)
	else:
		lathe(tray,UP,[[0.,.08],[.021,.11],[.047,.092],[.054,0.]],HEMP,BURLAP,15,.079)

func _dye_stock():
	for i in 6:
		var p=Vector3(-1.357+.085*sin(i*2.39),.455+.038*(i/3),.589+.043*cos(i*2.39))
		ball(p,Vector3(.043,.042,.043),[trim,INK,TEAL,IVORY,"92392f","477098"][i],WICKER,9,.025)
	for s in [-1.,1.]:
		for i in 3:
			var p=Vector3(-1.315+.084*sin(i*2.11+s),.164,-.22+.13*s)
			var q=p+Vector3(.22*cos(3.*i+s),.829-.216*cos(i*1.994),.08*s)
			rod(p,q,.018,PINE,WOOD,8,.018)
			var n=(q-p).normalized()
			lathe(q-n*.416,n,[[.0,.019],[.022,.052],[.315,.057],[.326,.05],[.33,.021]],trim if i%2 else INK,TIE if id!=23 else VELLUM,14,.04)
			for loc in [.03,.254]:
				ring(q-n*(.379-loc),n,.057,.006,BONE,ROPE,11,4)
	if id in [40,27]:
		jar(Vector3(.695,TABLE,.269),.067,.158,"b15c32" if id==27 else "4f7292",false)
		for i in 4:
			var v=Vector3(.033*sin(i*2.51),.334+.033*sin(i*4.37),.02*cos(i*2.1))
			var p=Vector3(.695,TABLE+.097,.269)
			wire(p,p+v,.0067,MAPLE,WOOD,7)
			lathe(p+v*.87,v,[[0.,.008],[.013,.009],[.034,.018],[.057,.015],[.074,.002]],"8d3d27" if i%2 else INK,LEAF,8)

func _hive():
	var c=Vector3(-1.353,0,-.241)
	for j in 7:
		var a=2.398*j
		var p=c+UP*.216
		var d=Vector3(.253*cos(a),.54+.18*absf(cos(2.36*j)),.224*sin(a))
		sprig(p,d,FOREST,5,.061)
		for i in 4:
			var q=p+d+Vector3(.036*cos(i*2.32),.041*sin(i),.035*sin(i*2.32))
			wire(p+d,q,.002,HUE[j%6],LEAF)
			petal(q,.039,["ecb354","e3c7e3","bd82bb","e6ddc4"][(i+j)%4],6)
	for j in 4:
		var p=c+Vector3(.196*cos(j*2.12),.951+.033*sin(j),.217*sin(j*2.19))
		layer=float(j)
		push(p,Vector3(.219,j*2.399,.091))
		ball(O,Vector3(.009,.008,.016),"ba7a33",BEE,8)
		for s in [-1.,1.]:
			ring(Z*.006*s,Z,.008,.0027,BLACK,BEE,8,4)
			ball(X*.009*s+UP*.009,Vector3(.0081,.002,.0111),"b8c2bf",BEE,6)
		bead(Z*.013,.0067,BLACK,BEE)
		pop()
	layer=0.
	for j in 4:
		var at=Vector3(-1.365+.064*sin(j*2.12),.459+.04*(j/3),.575+.071*cos(j*2.1))
		rod(at-X*.039,at+X*.039,.023,"bc7633",HONEY,8)
		rod(at+X*.039,at+X*.056,.016,BRASS,METAL,8)

func _rack(job):
	var metal=job=="铁匠"
	var saddle=job=="马具"
	var a=Vector3(-1.108,1.598,-.815)
	for side in [-1.,1.]:
		var p=a+X*.453*side
		wire(p,p+Vector3(0,spar-p.y,-.164),.009,HEMP)
		ring(p,X,.048,.009,HEMP,ROPE,11,5)
	plate(a,Vector3(1.094,.088,.064),.014,PINE,WOOD)
	for i in 6:
		var b=a+Vector3((i-2.5)*.159,.0,.083)
		rod(b-Z*.061,b+Z*.022,.0094,BRASS,METAL,7)
		bead(b+Z*.022,.017,OAK,WOOD,7)
		if i==5 or (saddle and i<4):
			push(b-UP*.229,Vector3(0,0,.104*sin(i*2.688)))
			var r=.075 if saddle else .082
			var tint=HIDE if i%2 else "ac6a34"
			if saddle:
				var profile=[]
				for j in 24:
					var t=TAU*j/24.
					profile.append([Vector3(r*cos(t),.244*sin(t),-.015),Vector3(r*cos(t),.244*sin(t),.015)])
				skin(profile,tint,LEATHER,false,true)
				ring(Vector3(0,-.243,0),Z,.042,.0056,BRASS,METAL,12,5)
				rod(Vector3(-.044,-.276,0),Vector3(.045,-.276,0),.009,BRASS,METAL,7)
			else:
				var duct=METAL if metal else ROPE
				for j in 4:ring(Vector3(.0,.0,-.027+j*.013),Z,.216,.0083,COPPER if metal else trim,duct,16,5,.433)
				knot(Vector3(.089,.0,-.013),UP,CLOTH,.0041,.025)
			pop()
		elif metal and i%2==0:
			var p=b-UP*.149
			var d=Vector3(.033,.146,.0)
			ring(b-UP*.026,Z,.044,.008,LEAD,METAL,10,6,.872)
			for side in [-1.,1.]:
				var c=p+Vector3(.064*side,-.157,.0)
				wire(c,p+Vector3(-.041*side,.096,.0),.012,FE,METAL,7)
				rod(c-UP*.078,c+UP*.035,.0154,OAK,WOOD,7)
				wire(p+Vector3(-.041*side,.096,.0),p+d,.01,SILVER,METAL)
			bolt(p+Z*.01,Z,.019,.011)
		else:
			push(b,Vector3(0,0,.073*sin(i*3.77)))
			ring(-UP*.019,Z,.034,.0053,BRASS,METAL,11,5,.651)
			var length=.159+.061*absf(sin(i*1.35))
			lathe(-UP*.043,-UP,[[.0,.0],[.001,.026],[.018,.022],[.033,.024],[length*.55,.029],[length-.009,.022],[length,.018],[length,.0]],PINE if i%3 else HIDE,WOOD,8)
			ring(-UP*(length+.031),UP,.022,.005,BRASS,METAL,10,4)
			var p=-UP*(length+.044)
			rod(p,p-UP*.163,.013,LEAD,METAL,8,.019)
			if job=="木工" or job=="石工":
				plate(p-UP*.169,Vector3(.061,.059,.018),.003,SILVER,METAL)
				wire(p-UP*.2-X*.03,p-UP*.2+X*.03,.003,IVORY,METAL)
			pop()
	if id in [1,10,11,24,39,43,54]:
		for i in 3:
			var p=Vector3(1.337+.051*i,.198,-.308+.026*i)
			var q=p+Vector3(-.19+.093*i,1.064+.089*cos(i),-.241)
			rod(p,q,.027,PINE,WOOD,8,.033)
			var tint="543726" if saddle else LEAD
			if saddle:lathe(q-(q-p).normalized()*.338,q-p,[[.0,.049],[.013,.077],[.257,.073],[.305,.047]],tint,LEATHER,12,.052)
			else:rod(q-UP*.263,q,.041,tint,METAL,7,.043)
		if saddle:
			var p=Vector3(1.323,1.496,-.669)
			ring(p,Z,.212,.026,HIDE,LEATHER,21,7)
			for s in [-1.,1.]:
				rod(p+X*s*.207,p+X*s*.21-UP*.391,.023,OAK,LEATHER,9)
				ring(p+X*s*.21-UP*.394,Z,.072,.0095,BRASS,METAL,11,5)
			rod(p+UP*.187,p+UP*(spar-p.y)-Z*.322,.014,HEMP,ROPE,6)

func _roll():
	var c=Vector3(-.639,TABLE,.269)
	lathe(c+UP*.047-X*.237,X,[[0.,.0],[.0,.048],[.024,.048],[.292,.043],[.397,.047],[.398,.0]],"7c5639",LEATHER,14,.043)
	for x in [-.19,.093]:
		ring(c+X*x+UP*.047,X,.046,.006,"372a25",LEATHER,12,4)
		bead(c+X*x+UP*.099,.007,BRASS,METAL)
	var p=c+X*.161+UP*.049
	for i in 3:ring(p,X,.022+.009*i,.0031,HEMP,ROPE,12,5)

func _wireflue(origin,r,roof):
	var bend=Vector3(origin.x,1.643,origin.z)
	var vert=Vector3(origin.x-.044,1.873,-.858)
	var top=Vector3(vert.x,roof+.483,vert.z)
	var tint="4c4641"
	cord([origin,bend-UP*.096,bend,bend-UP*.006-Z*.042,vert-UP*.051+Z*.043,vert,top],r,tint,METAL,11)
	for a in [origin+UP*.076,bend-UP*.153,vert+UP*.096,top-UP*.043]:
		rod(a-UP*.029,a+UP*.029,r+.009,FE,METAL,11)
	plate(Vector3(vert.x,roof,vert.z),Vector3(.391,.073,.286),.033,FE,METAL)
	lathe(top,UP,[[.0,r],[.041,r*1.413],[.052,r*1.476],[.059,r*1.376],[.053,.0]],FE,METAL,13)
	for i in 3:
		var d=Vector3(cos(i*TAU/3.),0,sin(i*TAU/3.))
		wire(top+UP*.054+d*r,top+UP*.129+d*r,.009,BRASS,METAL)
	lathe(top,UP,[[.129,r*2.11],[.143,r*2.11],[.189,.0]],"684334",METAL,14)

func _flue():
	var c=Vector3(1.27,.871,-.451)
	var h=3.135 if id in [29,33,36] else 2.638
	_wireflue(c-Z*.193-UP*.07,.084,h)
	var pan0=c+Z*.053
	pan(pan0,.18,.07,METAL,FE,22)
	floor_pile(pan0+UP*.045,39,.141,.028,"473b37",ROCK,.027)
	if id==36 or id==53:
		for j in 14:
			var p=pan0+Vector3(.13*cos(j*2.37),.073+.011*sin(j*5.626),.081*sin(j*2.37))
			ball(p,Vector3(.023,.012,.025),"cd4824",BURN,7,.183)
	else:
		for j in 3:
			var p=pan0+Vector3(.096*cos(j*2.1),.074,.084*sin(j*2.1))
			rod(p,p+UP*(.127+.041*sin(j*2.49)),.039,COPPER,METAL,9)
			ring(p+UP*.056,UP,.039,.007,BRASS,METAL,11,4)
	for j in 4:
		var v=Vector3(1.194+j*.121,.026,.094)
		rod(v,v+UP*(.259+.123*sin(j)),.038,PINE,WOOD,7)

func _gear():
	var fisher=id in [4,17,26,49,52]
	var c=Vector3(1.341,1.569,-.658)
	if id in [7,42,48,55]:
		# Two oars, a hoisted block and an attached throw ring.
		for s in [-1.,1.]:
			var a=Vector3(1.386+.139*s,.0,-.269)
			var b=Vector3(1.013+.227*s,2.029+.126*s,-.724)
			var d=(b-a).normalized()
			rod(a,b,.027,PINE,WOOD,8,.021)
			lathe(a,d,[[.0,.012],[.026,.034],[.137,.037],[.454,.027],[.535,.019],[.593,.021]],"c99656",WOOD,11,.038,false,2.241)
			rod(b-d*.15,b,.029,"754533",LEATHER,8,.034)
			knot(b-d*.17,d,BONE,.0048,.021)
		var upper=Vector3(-1.317,2.329,-.747)
		var hook=upper-UP*.58
		var lower=hook-UP*.451
		wire(upper,upper+Vector3(-.331,-.06,-.172),.021,HEMP)
		for s in [-1.,1.]:
			wire(hook+X*.08*s,upper+X*.076*s,.0116,HEMP)
		arc(hook,X*.081,UP*.083,PI,TAU,.012,HEMP,ROPE,15)
		rod(hook-Z*.049,hook+Z*.043,.084,OAK,WOOD,13)
		rod(hook-Z*.054,hook+Z*.057,.031,FE,METAL,9)
		ring(hook+Z*.049,Z,.063,.006,BRASS,METAL,16,4)
		wire(hook-UP*.08,lower,.013,HEMP)
		arc(lower,X*.076,UP*.114,-PI,.511,.011,BRASS,METAL,14)
		ring(c,Z,.277,.059,"c9512f",CANVAS,26,7)
		for i in 4:
			var a=TAU*i/4.
			arc(c,X*.278,UP*.278,a-.184,a+.184,.061,IVORY,CANVAS,5,8)
		ring(c,Z,.389,.012,HEMP,ROPE,22,5)
		radial(c,Z,.389,.326,.0084,5,HEMP,ROPE)
		wire(c+UP*.283,Vector3(1.434,2.393,-.938),.013,HEMP)
		for j in 4:twine(Vector3(1.291,.021+j*.034,-.523),.226,2,.0128,HEMP)
	elif fisher:
		var palm=Vector3(1.371,.533,.264)
		for j in 7:
			var p=palm+Vector3(.094*cos(j*4.399),.018+.031*(j/4),.079*sin(j*4.399))
			ball(p,Vector3(.037,.034,.047),trim if j%2 else "b2533c",CANVAS,8)
			ring(p,UP,.038,.006,IVORY,CANVAS,10,5,.92)
		for i in 3:
			var low=Vector3(-1.276+.039*i,.171,.128)
			var high=low+Vector3(.109*sin(i*2.61),1.327+.17*cos(i*.72),-.467)
			rod(low,high,.018,"9b703f",WOOD,9,.009)
			ring(high,UP,.016,.0034,BRASS,METAL,8,4)
			for j in 4:
				var p=low.lerp(high,.31+j*.175)
				ring(p,UP,.016,.0029,HEMP,ROPE,9,4)
			var float0=high-UP*.49
			wire(high,float0,.0027,IVORY)
			ball(float0,Vector3(.025,.068,.025),SCARLET,CANVAS,8)
	twine(Vector3(-1.34,.023,.786),.162,5,.0183,"966b40",ROPE,UP,.0012,1.243)
	var clew=Vector3(-1.329,.214,.761)
	twine(clew-UP*.043,.114,2,.013,BONE)

func _vigil():
	if id==25:return
	# City of candles, or fresnel prisms recovered from the headland.
	var y=1.507 if id!=103 else 1.378
	var mid=Vector3(-1.113,y,-.73)
	plate(mid,Vector3(.911,.045,.227),.012,PINE,WOOD)
	for s in [-1.,1.]:
		var p=mid+X*.397*s
		wire(p-Z*.071,p+Vector3(0,spar-p.y,-.214),.0111,HEMP)
		wire(p+Z*.074,p+Vector3(0,spar-p.y,-.214),.0111,HEMP)
	for j in 5:
		var p=mid+Vector3((j-2)*.159,.023,.021*cos(j*2.38))
		var h=.119+.091*sin(j*2.36+id)*.61
		if id==37:
			layer=1.
			lathe(p,UP,[[.0,.0],[.0,.057],[.034,.069],[h,.057],[h+.012,.042],[h*.911,.036],[h*.661,.0]],"a2d6ec",ICE,12,.093)
			layer=0.
		elif id==15:
			rod(p,p+UP*h,.039,"f4cd89",WAX,13)
			ball(p+UP*(h+.024),Vector3(.011,.026,.009),"ffd181",GLOW,8,.144)
			rod(p-UP*.001,p+UP*.011,.064,BRASS,METAL,14)
		else:
			lathe(p,UP,[[.0,.0],[.0,.073],[.033,.061],[.059,.058],[h+.127,.054],[h+.151,.031],[h+.163,0.]],TEAL if j%2 else WATER_BLUE,PRISM,10)
			for i in 10:ring(p+UP*(.041+.016*i),UP,.057,.0059,AQUA if j%2 else WATER_BLUE,PRISM,10,4)
			ring(p+UP*.046,UP,.059,.012,BRASS,METAL,11,4)
	if id==37:
		for side in [-1.,1.]:
			var top=Vector3(1.312*side,2.329,.734)
			var p=top-UP*(.334+.04*side)
			rod(top,p,.0084,HEMP,ROPE,7)
			for i in 6:
				var a=TAU*i/6.
				var u=Vector3(cos(a),0,sin(a))
				var low=p+u*.094-UP*(.207+.09*sin(i*2.372))
				wire(p+u*.093,low,.0041,BONE)
				var len=.114+.098*absf(cos(3.371*i))
				lathe(low,-UP,[[.0,.0],[.053,.032],[len*.677,.024],[len,.0]],"88c7e3",ICE,6,.038)
				wire(p,p+u*.094,.004,BRASS,METAL)
			ring(p,UP,.094,.0074,BRASS,METAL,12,5)

func _survey():
	if id in [34,13]:
		var anchor=Vector3(1.696,2.457,-.976)
		rod(anchor,anchor+UP*1.01,.024,FE,METAL,9)
		var top=anchor+UP*.982
		var path=[]
		for j in 21:
			var v=j/20.
			var o=top+Vector3(1.069*v,-.381*pow(v,1.38),.171*sin(2.08*v))
			var row=[]
			for i in 12:
				var a=TAU*i/12.
				var d=.148-.077*v
				row.append(o+Vector3(.044*v*sin(a),d*sin(a),d*cos(a)))
			path.append(row)
		skin(path,"c65833",WEAVE)
		for j in [3,10,17]:
			var stripe=[]
			for i in 3:
				var line=[]
				for z in 12:
					var pt=path[j+i][z]
					var a=TAU*z/12.
					line.append(pt+Vector3(0,.0019*sin(a),.0019*cos(a)))
				stripe.append(line)
			skin(stripe,"ead5aa",WEAVE)
		ring(top,X,.149,.009,BRASS,METAL,17,5)
		for s in [-1.,1.]:
			wire(anchor+UP*.549,Vector3(1.048*s,2.519,-.943),.0047,SILVER,METAL)
	else:
		# A brass terrestrial scope on turned, spread tripod feet.
		var base=Vector3(1.316,0,.673)
		var bearing=base+UP*1.178
		for j in 3:
			var a=TAU*j/3.+.59
			var off=X*cos(a)+Z*sin(a)
			var leg0=base+off*.279
			var leg1=bearing+off*.044
			rod(leg0,leg1,.019,PINE,WOOD,10,.032)
			for n in [.042,.661,.922]:ring(leg0.lerp(leg1,n),leg1-leg0,.025,.006,BRASS,METAL,10,4)
			wire(leg0.lerp(leg1,.551),base+UP*.77,.0074,FE,METAL)
		lathe(bearing,UP,[[-.041,.066],[-.022,.086],[.01,.089],[.018,.057],[.064,.051],[.126,.034]],FE,METAL,15)
		var body=bearing+UP*.137
		var axis=Vector3(.764,.516,-.537).normalized()
		var from=body-axis*.368
		lathe(from,axis,[[.0,.0],[.001,.036],[.009,.036],[.017,.023],[.067,.024],[.07,.034],[.163,.035],[.172,.061],[.248,.068],[.256,.082],[.684,.094],[.692,.111],[.848,.107],[.848,.099],[.831,.094]],"95713c",METAL,21)
		for d in [.177,.226,.326,.491,.641,.733,.846]:
			var r=.064 if d<.231 else (.089 if d<.649 else .108)
			ring(from+axis*d,axis,r,.009,"685441",METAL,16,5)
		rod(from+axis*.829,from+axis*.844,.099,"315973",GLASS,18)
		gauge(body+Z*.098)
	# Each observation post keeps its own marked paper roll and brass case.
	var bundle=Vector3(.621,TABLE,.659)
	for i in 3:
		var p=bundle+Vector3(.0,.023,.051*(i-1))
		rod(p-X*.176,p+X*.172,.023,CLOTH if i!=1 else OAK,PAPER,12)
		for s in [-1.,1.]:ring(p+X*.114*s,X,.024,.0034,HEMP,ROPE,11,4)
