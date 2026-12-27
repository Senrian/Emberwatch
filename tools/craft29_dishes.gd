extends "res://tools/craft29_work.gd"
# Each recipe is built at tabletop scale. Its uncooked ingredients and
# plated portion have a common local origin on the board / porcelain.
const CRUST=53
const FISH=54
const SILK=55
const MUSHROOM=56
const YOLK=57
const GLAZE=58
const CHINA=59
const FRUIT=60
const BROTH=61
const COAL=62
const GRAIN=63
const PORCELAIN="f1eadd"
const COBALT="214c73"
const GINGER="c99548"
const BROWN="845134"
const SCALLION=["618839","53813e","9fa74a","3d7936","9db958"]
const LEAVES=["3b7230","335c2c","4e8138","6c923d","365f34"]
const PASTA="efcd8d"

func dish(index,raw):
	rng.seed=8407+index*971+(67 if raw else 0)
	if raw:_uncooked(index)
	else:
		match index:
			0:_pancake()
			1:_soup()
			2:_glazed()
			3:_scramble()
			4:_noodle()
			5:_tea()
			6:_platter()
			7:_rice()
	return finish()

func _angle(j):
	return j*2.399963

func _radial(j,r):
	var a=_angle(j)
	return Vector3(cos(a)*r,.0,sin(a)*r)

func _greens(c,n,span):
	for j in n:
		var p=c+_radial(j,span*sqrt((j+.72)/n))
		var d=Vector3(.58*sin(3.41*j),1.,.52*cos(5.14*j)).normalized()
		var w=.0041+.00136*sin(j*.81)
		ring(p,d,w,.00149,SCALLION[j%5],LEAF,7,4,1.14)
		if j%3==2:
			push(p+X*.006,Vector3(.26,j*.67,.38))
			rod(-X*.004,X*.004,.0031,SCALLION[(j+1)%5],LEAF,6,-1.,false)
			pop()

func _sesame(c,n,span,pepper=false):
	for j in n:
		var p=c+_radial(j,span*sqrt((j+.127)/n))
		var tone="5c351c" if pepper and j%2==0 else ("f0d69b" if j%3 else "ae753f")
		var a=j*13.957
		var d=(sin(a)*X+cos(a)*Z)*.0018
		rod(p-d,p+d,.00116,tone,SILK,5,.00087,false)

func _pancake():
	# One spiral of laminated dough beneath three fan-cut portions.
	lathe(O,UP,[[.0,.0],[.0,.147],[.006,.168],[.013,.169],[.018,.15],[.019,.0]],"c1873e",CRUST,37,.031)
	for j in 3:
		var a=j*TAU/3.
		var centre=Vector3(.014*cos(a),.019+.002*sin(a),.014*sin(a))
		push(centre,Vector3(.018*sin(a),-a,.024*cos(a)))
		var top=[]
		for k in 13:
			var line=[]
			for i in 24:
				var u=k/12.
				var t=lerpf(-1.015,1.015,i/23.)
				var w=u*(.16+.004*sin(8.*t+j)+.006*cos(4.*t))
				var y=.021+.0016*sin(31.*u+3.1*t)+.0018*cos(i*3.76+k*1.61)
				line.append(Vector3(w*cos(t),y,w*sin(t)))
			top.append(line)
		skin(top,"e4ae51",CRUST,false)
		var rim=[]
		for k in 12:rim.append(top[k][0])
		rim+=top[-1]
		for k in range(11,-1,-1):rim.append(top[k][-1])
		var sides=[]
		for k in 5:
			var edge=[]
			for p in rim:
				edge.append(Vector3(p.x,p.y-.00472*k,p.z))
			sides.append(edge)
		skin(sides,"c88036",CRUST,false,false,true)
		for k in [1,3]:cord(sides[k],.00128,"f1c17a",SILK,4)
		for i in 18:
			var p=top[rng.randi_range(1,11)][rng.randi_range(1,22)]
			var d=Vector3(.0036*sin(i*2.777),0.,.0042*cos(i*2.321))
			rod(p-d,p+d,.0031,SCALLION[i%5],LEAF,6)
		for k in [4,8,11]:cord(top[k],.0011,PASTA,CRUST,4)
		pop()
	_sesame(UP*.041,64,.157)
	_greens(UP*.047,18,.059)

func _liquid(hue,r=.163):
	lathe(O,UP,[[-.019,.0],[-.017,r*.926],[.0,r],[.001,r*.936],[.0,.0]],hue,BROTH,36)
	for j in 33:
		var p=_radial(j,r*.926+.004*sin(j*3.314))
		ball(p,Vector3(.0024,.0015,.0034),"f7d9a7" if j%3 else hue,GLAZE,6)

func _kelp(c,twist,part):
	var width=.033+.006*sin(part)
	var rows=[]
	for j in 13:
		var v=j/12.
		var row=[]
		for i in 5:
			var u=(i/4.-.5)
			var y=.004+.007*sin(v*7.63+part*.911)+.006*cos(3.14*u+v*6.1)+.004*u*cos(v*7.4)
			row.append(Vector3(width*u+.006*sin(v*5.3),y,(v-.5)*.096))
		rows.append(row)
	push(c,Vector3(.111*sin(part),twist,.125*cos(part)))
	skin(rows,"405e30" if part%2 else "384c2e",KELP,false,false,true)
	for i in [0,-1]:
		var edge=[]
		for row in rows:edge.append(row[i])
		cord(edge,.0014,"84904d",LEAF,4)
	pop()

func _soup():
	_liquid("925727")
	for j in 12:_kelp(_radial(j,.05+.065*sqrt(j/12.)),j*.635,j)
	for j in 9:
		var p=_radial(j,.124*sqrt((j+.062)/9.))
		push(p+UP*(.009+.003*sin(j)),Vector3(.16*cos(j),.394*j,.23*sin(j)))
		plate(O,Vector3(.044,.035,.041),.003,["e6d6ac","f2e1c8","ead7aa"][j%3],SILK,2)
		pop()
	_greens(UP*.023,21,.096)
	_greens(UP*.038,11,.039)

func _lotus(c,r,tone,tilt):
	# Perforated rhizome. Seven or eight canal walls pass all the way
	# through each slice, including small ribs around the centre.
	push(c,tilt)
	var n=8
	var thick=.0127
	for j in n:
		var a=j*TAU/n
		var u=X*cos(a)+Z*sin(a)
		var v=-X*sin(a)+Z*cos(a)
		var span=PI/n
		var box=[]
		for i in 6:box.append(Vector2(1.,lerpf(-span,span,i/5.)))
		for i in 3:box.append(Vector2(1.-.293*(i+1),span))
		for i in 5:box.append(Vector2(.121,lerpf(span,-span,(i+1)/5.)))
		for i in 2:box.append(Vector2(.121+(i+1)*.293,-span))
		var near=[]
		var far=[]
		var inside=[]
		var centre=Vector2(.566+.036*sin(4.2*j+c.x*11.1),.0)
		for tag in box:
			var p=Vector2(cos(tag.y),sin(tag.y))*tag.x
			var d=p-centre
			var q=centre+d/(d/Vector2(.264,.128+.017*cos(j))).length()
			near.append((u*q.x+v*q.y)*r)
			inside.append(near[-1]-UP*thick)
			far.append((u*p.x+v*p.y)*r)
		skin([near,far],tone,GLAZE)
		skin([near,inside],"8e4526",GLAZE,true,false,true)
		cord(near,.00093,"e2a660",GLAZE,4,true)
	lathe(O,UP,[[-thick,r*.967],[-thick*.88,r],[.0,r]],"b86a36",GLAZE,40)
	ring(O,UP,r,.00136,"d18749",GLAZE,26,4)
	pop()

func _glazed():
	rod(O,UP*.002,.148,"b05b2a",GLAZE,26)
	for j in 6:
		var a=j*TAU/6.
		var p=Vector3(.101*cos(a),.023,.101*sin(a))
		_lotus(p,.063,"c27038" if j%2 else "d57d3d",Vector3(.158,-a,.114))
	_lotus(UP*.046,.073,"d18349",Vector3(-.048,.1,.097))
	for j in 27:
		var p=_radial(j,.057*sqrt((j+.71)/27.))+UP*.048
		if j%4==0:petal(p,.0062,"e7bc41",4)
		else:ball(p,Vector3(.004,.0031,.0028),"eaae46",GLAZE,6)
	sprig(Vector3(-.112,.028,.044),Vector3(-.062,.03,.046),FOREST,5,.021)

func _tomato(c,r,rot):
	push(c,rot)
	var skin0=[]
	var core=[]
	for j in 10:
		var t=lerpf(-1.394,1.394,j/9.)
		var row=[]
		var inside=[]
		for i in 9:
			var u=i/8.-.5
			var a=u*1.051
			var p=Vector3(.914*sin(t),cos(t)*cos(a),cos(t)*sin(a))*r
			row.append(p)
			inside.append(Vector3(p.x,p.y*.29,p.z*.213))
		skin0.append(row)
		core.append(inside)
	skin(skin0,"c42a1a",FRUIT,false)
	for e in [0,-1]:
		var ridge=[]
		var inner=[]
		for j in 10:
			ridge.append(skin0[j][e])
			inner.append(core[j][e])
		skin([ridge,inner],"ed5934",FRUIT,false,false,e<0)
		var strip=[]
		for j in 10:strip.append(ridge[j].lerp(inner[j],.556))
		cord(strip,r*.083,"d9823c",GLAZE,5)
		for j in [2,4,5,7]:bead(strip[j]+Z*r*.083*(1. if e<0 else -1.),r*.049,"e9c47d",SILK,5)
	pop()

func _egg(c,w,angle):
	push(c,Vector3(.107*sin(angle),angle,.227*cos(angle)))
	var rows=[]
	for j in 10:
		var row=[]
		for i in 13:
			var u=i/12.
			var v=j/9.
			var curd=.006*sin(i*1.752+j*1.643)*sin(u*9.1)+.003*cos(j*5.26+i*2.79)
			var x=(u-.5)*w+.011*cos(7.1*u+6.*v)
			var z=(v-.5)*w*.648+.0026*sin(7.*u)
			row.append(Vector3(x,.012+.009*sin(v*8.67)+curd,z))
		rows.append(row)
	skin(rows,"f3b437" if angle>5. else "efc052",YOLK,false,false,true)
	for edge in [0,-1]:cord(rows[edge],.0032,"edb239",YOLK,5)
	pop()

func _scramble():
	rod(O,UP*.003,.154,"bd552a",GLAZE,31)
	for j in 12:
		var p=_radial(j,.125*sqrt((j+.31)/12.))
		p.y=.016+.021*(1.-j/12.)
		_egg(p,.08+.017*sin(j),j*2.391)
	for i in 11:
		var p=_radial(i+7,.129*sqrt((i+.512)/11.))
		p.y=.019+.029*(1.-i/11.)
		_tomato(p,.041+.011*sin(i),Vector3(.663*cos(i),2.568*i,.322*sin(i)))
	_greens(UP*.06,18,.041)

func _cap(c,r,turn):
	push(c,Vector3(.098*cos(turn),turn,.16*sin(turn)))
	lathe(O,UP,[[-.022,.012],[-.021,r*.784],[-.014,r],[-.002,r*1.027],[.009,r*.902],[.017,r*.645],[.023,r*.34],[.024,.0]],"754027",MUSHROOM,19,.038)
	for i in 3:
		var a=i*PI/3.
		var d=X*cos(a)+Z*sin(a)
		cord([-d*r*.636+UP*.017,-d*r*.315+UP*.022,UP*.025,d*r*.317+UP*.023,d*r*.711+UP*.016],.00197,"d9b889",SILK,5)
	pop()

func _noodle():
	_liquid("ad713a")
	for j in 21:
		var strand=[]
		for i in 45:
			var u=i/44.
			var a=TAU*u*1.107+j*2.341
			var r=.021+.084*sqrt((j+.5)/21.)+.019*sin(a*3.29+j)
			var y=.009+.006*sin(31.*u+j*1.725)+.009*cos(a*3.742)
			strand.append(Vector3(r*cos(a),y,r*sin(a)))
		cord(strand,.0042,PASTA,SILK,6)
	for j in range(3):
		var root0=Vector3(-.092+.023*j,.017,.082-.012*j)
		var d=Vector3(-.023-.017*j,.016,-.161+.013*j)
		cord([root0,root0+d*.36+UP*.022,root0+d*.674+UP*.013],.0099,"a7c574",LEAF,8)
		for side in [-1.,1.]:
			leaf(root0+d*.163,d*.836+X*.027*side,.041,LEAVES[j],.024)
	for i in 3:_cap(Vector3(.043+.045*sin(i*2.391),.03+.002*i,.06*(i-1)),.043,i*2.445)
	_greens(UP*.039,13,.038)

func _tea():
	_liquid("a98940",.097)
	for i in 22:
		var p=_radial(i,.072*sqrt((i+.513)/22.))
		var a=i*2.811
		var d=Vector3(cos(a),.087,sin(a))*.027
		leaf(p-d*.4,d,.0069,SCALLION[i%5],.0016)
		if i%4==0:petal(p+UP*.002,.0049,"ddaa42",4)
	for i in 8:
		var p=_radial(i,.082)
		ring(p+UP*.001,UP,.0025,.0006,"faf2bf",GLAZE,6,4)

func _yellow_fish(c,turn,flipped,grilled=true):
	push(c,Vector3(.044,turn,.062))
	var rows=[]
	var tail=1. if flipped else -1.
	for j in 21:
		var u=j/20.
		var line=[]
		var swell=pow(maxf(0.,sin(PI*u)),.653)*(1.1-.557*u)
		for i in 17:
			var a=i*TAU/17.
			var x=(u-.543)*.247*tail
			var y=.024*(swell+.174*u)*sin(a)+.006*sin(2.63*u)
			var z=.043*(swell+.158*u)*cos(a)+.011*cos(5.21*u)
			line.append(Vector3(x,y,z))
		rows.append(line)
	skin(rows,"bd742f" if grilled else "b5ad85",FISH,true,false,flipped)
	for s in [-1.,1.]:
		var sheet=[]
		for j in 7:
			var line=[]
			for i in 5:
				var t=i/4.
				var p=Vector3(.109*tail,0,.007*s)
				var x=(.025+.026*j/6.)*tail
				line.append(p+Vector3(x,.004*sin(j),s*.034*j/6.)*t)
			sheet.append(line)
		skin(sheet,"bc7631",CRUST,false)
		for j in range(0,7,2):cord(sheet[j],.00077,"bb7b3a",CRUST,4)
		var base=Vector3(-.052*tail,.009,.036*s)
		skin([[base,base+X*.052*tail],[base+Vector3(.041*tail,.001,.016*s),base+Vector3(.087*tail,.004,.009*s)]],"8f5031",CRUST,false)
	var eye=Vector3(-.092*tail,.021,-.003)
	bead(eye,.0061,"322918",GLAZE,9)
	ring(eye+UP*.001,UP,.0062,.0019,GINGER,CRUST,11,4)
	arc(eye+X*.016*tail,X*.015*tail,Z*.025,-1.45,1.46,.0022,"684024",CRUST,13,4)
	for j in 4:
		var start=6+j*2
		var cut=[]
		for i in range(1,8):
			cut.append(rows[start+int(i/5)][i]+UP*.0007)
		cord(cut,.0017,"744120" if grilled else "a88064",CRUST,5)
	pop()

func _platter():
	for i in 3:
		var p=Vector3(.004,.023+.003*i,.083*(i-1))
		_yellow_fish(p,.118*sin(i*1.57),i==1)
	for i in 9:
		var p=Vector3(.034*cos(i*2.154),.054,.073*sin(i*2.277))
		ring(p,Vector3(.42*sin(i),1.,.22*cos(i)).normalized(),.0063,.002,"b83521",FRUIT,9,5)
	_greens(UP*.052,28,.084)
	_sesame(UP*.052,43,.121,true)
	for j in [1.,-1.]:
		sprig(Vector3(.139*j,.022,.033),Vector3(.027*j,.016,-.073),FOREST,4,.022)

func _rice():
	# A pressed dome, with individual grains covering only the visible skin.
	var radius=.137
	var profile=[]
	for i in 13:
		var a=PI*.5*i/12.
		profile.append([.088*sin(a),radius*cos(a)])
	lathe(O,UP,profile,"ead091",GRAIN,28,.043)
	for j in 939:
		var k=(float(j)+.517)/939.
		var rise=1.-k
		var r=radius*sqrt(1.-rise*rise)
		var p=_radial(j,r)+UP*(.088*rise)
		var d=Vector3(sin(j*2.416),.34*cos(j*1.115),cos(j*2.416))
		if j%11==0:
			ball(p,Vector3(.012,.008,.008),"f6bc42",YOLK,6,.381)
		elif j%17==0:bead(p,.0067,SCALLION[j%5],LEAF,6)
		elif j%23==0:
			push(p,Vector3(.33*j,.781*j,-.16))
			plate(O,Vector3(.011,.009,.012),.001,"da6527",FRUIT,1)
			pop()
		else:
			var tint=["f5dc9e","e4b974","eaca84","f3da91"][j%4]
			rod(p-.0047*d,p+.0047*d,.0033,tint,GRAIN,5,.0025,false)
	_greens(UP*.092,13,.047)
	_sesame(UP*.092,21,.039)

func _uncooked(index):
	match index:
		0:
			lathe(O,UP,[[0.,.0],[.0,.138],[.009,.161],[.018,.158],[.024,.123],[.027,.0]],"e6d4af",SILK,33,.039,false,1.24)
			_greens(UP*.027,73,.128)
			_sesame(UP*.026,47,.146)
		1:
			for j in 13:_kelp(Vector3((j-6)*.023,.004,.016*sin(4.41*j)),.072*sin(j),j)
			for j in 3:plate(Vector3(.053*(j-1),.022,-.122),Vector3(.051,.045,.051),.004,PORCELAIN,SILK)
		2:
			for j in 5:_lotus(Vector3(.073*(j-2),.042,.003*sin(j)),.061,"dfc092",Vector3(.027,.0,.481))
			lathe(Vector3(-.011,.0,-.127),UP,[[.0,.0],[.0,.058],[.01,.064],[.061,.064],[.067,.051],[.068,.0]],"b4752d",GLAZE,18)
		3:
			for j in 5:_tomato(Vector3(.061*(j-2),.003,.006*cos(j)),.058,Vector3(-1.01,.049,.02))
			for j in 2:ball(Vector3(.079*(j-.5),.032,-.122),Vector3(.031,.033,.043),"dcc3a3",SILK,15,.047)
		4:
			for i in 24:
				var p=X*(-.137+.012*i)+UP*.006
				cord([p-Z*.076,p+UP*.003,p+X*.014+Z*.071],.0064,PASTA,SILK,6)
			for j in 3:_cap(Vector3(.082*(j-1),.028,-.131),.032,j)
		5:
			pan(O,.142,.032,WICKER,"a77546",25)
			floor_pile(UP*.024,79,.111,.027,"739347",LEAF,.017)
			jar(Vector3(.177,.0,-.106),.041,.107,"bc7c29",true,HONEY)
		6:
			_yellow_fish(UP*.026,.053,false,false)
			_yellow_fish(UP*.026-Z*.091,.092,true,false)
			floor_pile(Vector3(.128,.006,.093),31,.043,.018,IVORY,SILK,.0068)
		7:
			pan(O,.136,.068,ENAMEL,PORCELAIN,24)
			rod(UP*.026,UP*.046,.122,"d69b36",YOLK,26)
			for i in [1.,-1.]:ball(UP*.047+X*.043*i,Vector3(.031,.021,.032),"ea8f25",GLAZE,15)
			for j in 5:
				var p=Vector3(.163+.009*sin(j*2.411),.01+.007*j,.079*cos(j*2.391))
				rod(p-Z*.077,p+Z*.079,.0065,SCALLION[j],LEAF,7)
