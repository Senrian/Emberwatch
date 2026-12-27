extends "res://tools/craft29_forms.gd"
# Tailoring over the captured suit forearm. Two separate bellows meet at
# the elbow. Seams, leather patches and knitted ribs share one draw per limb.
const TWILL=4
const KNIT=20
const DIAL=25
const SHELL="465048"
const RIBS="383d35"
const SEAM="a99873"
const REINFORCED="373c30"
const LEATHER_DARK="4a3326"
const EDGE="6f533a"
const GUNMETAL="535456"
const BRONZE="b18a55"
const THREAD="82765e"
const DUCK="635f49"
var side=1.

func cut(key,forearm):
	side=key
	rng.seed=2564 if key==1 else 61237
	_gathered(forearm)
	return finish()

func wrist(key):
	side=key
	rng.seed=7763
	_knitted()
	if side<0.:_watch()
	else:_tab()
	return finish()

func _fit(v,a,forearm):
	# Compression forms angled opposing crease pairs rather than rings.
	var u=sin(a)
	var w=cos(a)
	var z=.069+.238*v if forearm else -.069+.507*v
	var r=.0
	if forearm:
		r=.051+.011*smoothstep(.009,.282,v)+.004*sin(PI*v)+.0036*v
	else:
		r=.058+.014*smoothstep(.0,.237,v)+.009*v
	var strain=sin(a*2.+v*5.261+side*.741)
	var pull=.781+.193*cos(a*2.+.67*side)+.14*sin(v*9.3-.254)
	var buckle=v+.071*strain+.027*cos(3.*a-v*7.77)
	var fold=sin(32.*buckle+.69*sin(11.83*v+a)+.273*side)
	var tuck=sin(56.3*v+4.*a+.67*cos(19.*v))
	var valley=pow(maxf(0.,-fold),3.)
	var wrinkle=(.0028*fold+.0021*tuck-.0039*valley)*pull
	var wave=.0014*cos(7.*a+v*7.221)+.0013*sin(4.*a-v*12.44)
	r+=wave+wrinkle*(.8 if forearm else 1.)
	if forearm:r+=.0037*sin(PI*clampf(v/.17,.0,1.))
	if v<.05:r-=.0079*pow(1.-v/.05,2.)
	if v>.812 and forearm:r-=.0111*smoothstep(.812,1.,v)
	var x=(r*(1.005+.044*sin(a*3.-.24))+.0024*cos(2.*a))*w
	var y=(r*.967+.0023*sin(3.*a))*u
	var drop=.0019*sin(v*9.2)+.0031*cos(v*13.53+a)
	z+=.0037*sin(a*3.+v*6.2)+.0017*sin(24.*v-a)
	return Vector3(x+side*.0021*sin(v*6.),y+drop,z)

func _gathered(forearm):
	var rows=[]
	var n=39
	var segments=43 if forearm else 39
	for j in segments+1:
		var line=[]
		for i in n:
			line.append(_fit(j/float(segments),TAU*i/n,forearm))
		rows.append(line)
	skin(rows,SHELL,TWILL)
	for j in [1,4,segments-3]:
		if j==segments-3 and not forearm:continue
		cord(rows[j],.00186,RIBS,CANVAS,6,true)
	if forearm:
		var lining=[]
		for j in 4:
			var line=[]
			for i in n:
				var p=rows[0][i]
				var dir=Vector3(p.x,p.y,0).normalized()
				line.append(p-dir*(.004+.0037*j)+Z*(.003*j-.004))
			lining.append(line)
		lining.push_front(rows[0])
		skin(lining,RIBS,KNIT,true,false,true)
		cord(rows[0],.00232,DUCK,CANVAS,6,true)
	for u in [.105,.375]:
		var path=[]
		var i=int(n*u)
		for j in segments:
			var p=rows[j][i]
			var normal=Vector3(p.x,p.y,0.).normalized()
			p+=normal*.0008
			path.append(p)
			if j%2==0:
				var q=rows[j+1][i]+normal*.0007
				var shift=Z.cross(normal)*.0036
				rod(p+shift,q+shift,.00056,THREAD,ROPE,4,-1.,false)
		cord(path,.0013,REINFORCED,CANVAS,5)
	# The elbow is reinforced with a darker outer panel and two rows of
	# running stitch. The pocket on the right forearm has a copper snap.
	if forearm and side>0.:
		_patch(rows,5,15,14,31,true)
	elif not forearm:
		_patch(rows,3,14,6,19,false)

func _patch(rows,a,b,start,end,pocket):
	var patch=[]
	for j in range(start,end+1):
		var line=[]
		for i in range(a,b+1):
			var p=rows[j][i]
			var normal=Vector3(p.x,p.y,0).normalized()
			var dx=(i-a)/float(b-a)
			var dz=(j-start)/float(end-start)
			var lift=.0029+sin(dx*PI)*sin(dz*PI)*(.0082 if pocket else .0041)
			line.append(p+normal*lift)
		patch.append(line)
	skin(patch,DUCK if pocket else REINFORCED,TWILL,false)
	var liner=[]
	for j in range(start,end+1):
		liner.append(rows[j].slice(a,b+1))
	_gusset(patch,liner)
	for edge in [0,-1]:
		var sidepath=[]
		for j in patch:sidepath.append(j[edge])
		cord(sidepath,.0021,RIBS,CANVAS,5)
		cord(patch[edge],.0018,DUCK,CANVAS,5)
	for i in [1,-2]:
		for j in range(1,patch.size()-1,2):
			rod(patch[j][i]+UP*.0012,patch[j+1][i]+UP*.0012,.00069,SEAM,ROPE,4,-1.,false)
	if pocket:
		var flap=[]
		for j in range(10,17):
			var line=[]
			for i in patch[j].size():
				var p=patch[j][i]
				var n=Vector3(p.x,p.y,0.).normalized()
				line.append(p+n*(.0081-(j-10)*.0009))
			flap.append(line)
		skin(flap,REINFORCED,TWILL,false)
		_gusset(flap,patch.slice(10,17))
		cord(flap[0],.0022,EDGE,LEATHER,7)
		for j in range(1,10):
			var p=flap[1][j-1]
			var q=flap[1][j]
			var n=Vector3(p.x,p.y,0).normalized()
			var raised=n*.0012
			rod(p+raised,p.lerp(q,.63)+raised,.00056,THREAD,ROPE,5,-1.,false)
		for i in [3,8]:
			var p=flap[2][i]
			var n=Vector3(p.x,p.y,0).normalized()
			rod(p,p+n*.0032,.0055,GUNMETAL,METAL,9)
			ring(p+n*.002,n,.0055,.0009,BRONZE,METAL,9,4)

func _gusset(outer,inner):
	# Close all four edges. The flap casts a dark seam at oblique angles.
	for end in [0,-1]:
		var front=[]
		var back=[]
		for j in outer.size():
			front.append(outer[j][end])
			back.append(inner[j][end])
		skin([front,back],RIBS,TWILL,false,false,end==0)
		skin([outer[end],inner[end]],RIBS,TWILL,false,false,end==-1)

func _knitted():
	# Short wrist gaiter overlaps the sleeve and glove at any working angle.
	var profile=[[-.017,.027],[-.016,.034],[-.011,.037],[-.003,.04],[.002,.038],[.021,.042],[.041,.044],[.062,.043],[.073,.047],[.086,.046],[.092,.04]]
	lathe(O,Z,profile,RIBS,KNIT,32,.031,false,1.183)
	for i in 6:
		var p=Z*(-.009+i*.0044)
		ring(p,Z,.037+.0007*i,.00174,"33372c",KNIT,27,4,1.196)
	for j in 29:
		var a=TAU*j/29.
		var axis=Vector3(cos(a)*1.181,sin(a),0)
		rod(Z*.054+axis*.044,Z*.079+axis*.046,.00132,DUCK,KNIT,4,-1.,false)
	lathe(O,Z,[[.012,.039],[.011,.043],[.013,.045],[.017,.046],[.055,.047],[.06,.046],[.061,.042]],LEATHER_DARK,LEATHER,32,.021,false,1.171)
	for z in [.015,.058]:
		ring(Z*z,Z,.045+.026*z,.00169,EDGE,LEATHER,31,5,1.181)
		for i in 36:
			var a=TAU*(i+.127)/36.
			var b=TAU*(i+.677)/36.
			var r=.0467+.026*z
			var p=Vector3(1.173*cos(a)*r,sin(a)*r,z)
			var q=Vector3(1.173*cos(b)*r,sin(b)*r,z)
			rod(p,q,.00051,SEAM,ROPE,4,-1.,false)

func _tab():
	push(Vector3(.0,.045,.036),Vector3(.0,.0,.073))
	plate(O,Vector3(.062,.004,.031),.004,"65422e",LEATHER,2)
	for s in [-1.,1.]:
		var p=X*.022*s
		rod(p+UP*.002,p+UP*.005,.0042,GUNMETAL,METAL,9)
		ring(p+UP*.005,UP,.0037,.0007,BRONZE,METAL,9,4)
	for j in 3:
		var p=X*((j-1)*.007)+UP*.0027
		rod(p-Z*.009,p+Z*.009,.0017,"9c7645",CANVAS,5,-1.,false)
	pop()

func _watch():
	var c=Vector3(0,.047,.036)
	for s in [-1.,1.]:
		var lug=c+X*.022*s
		plate(lug-UP*.003,Vector3(.019,.009,.032),.0034,GUNMETAL,METAL,2)
		rod(lug+Z*.016,lug-Z*.016,.0024,BRONZE,METAL,7)
	lathe(c,UP,[[-.005,.0],[-.005,.022],[.001,.026],[.009,.026],[.011,.024],[.011,.0195],[.008,.018],[.007,.0]],GUNMETAL,METAL,31)
	rod(c+UP*.0074,c+UP*.0092,.02,"14211f",DIAL,34)
	ring(c+UP*.0107,UP,.0211,.0013,BRONZE,METAL,28,6)
	for j in 12:
		var a=TAU*j/12.
		var d=Vector3(sin(a),0,-cos(a))
		rod(c+UP*.0095+d*.0158,c+UP*.0095+d*.0186,.00073,"dcd3a8",GLOW,5,-1.,false)
	rod(c+UP*.004+X*.024,c+UP*.004+X*.029,.0041,BRONZE,METAL,9)
	for h in [.024,.028]:
		ring(c+UP*.004+X*h,X,.0043,.00061,GUNMETAL,METAL,9,4)
