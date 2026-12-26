extends RefCounted
# Merchant fittings are authored relative to the counter. The traversable
# strip (depth -.44 to -1.12) is reserved for the residents and mail route.
var k
var w
const TRADES=["","修 鞍    /    配 镫","今 早 出 炉","长 波   〇 七","晨 捕","灯 油","问 诊","船 帆","春 茶","修 旧","松 木","雪 靴","军 需","测 绘","急 救","寄 思","零 件","湖 鲜","护 鸟","","勘 探","温 泉","观 星","寄 信","防 火"]
const WOOL=["b59c71","944b32","6e8253","476068"]
func _init(world):
	w=world
	k=w.places.k

func rod(p,q,r,color,mat="boards"):
	var d=q-p
	k.b((p+q)*.5,Vector3(r,d.length(),r),color,mat,"pipe",Quaternion(Vector3.UP,d.normalized()).get_euler())

func prop(model,p,yaw=.0,size=1.):
	return k.model(model,p,yaw,Vector3.ONE*size,54.)

func cover(id,tr,base,wid,canopy,tone):
	var canopy_node=MeshInstance3D.new()
	canopy_node.mesh=QuadMesh.new()
	canopy_node.mesh.size=Vector2(wid,canopy)
	canopy_node.mesh.subdivide_width=46
	canopy_node.mesh.subdivide_depth=8
	var cloth=ShaderMaterial.new()
	cloth.shader=preload("res://scripts/canvas_wind.gdshader")
	cloth.set_shader_parameter("cloth",Color(tone))
	cloth.set_shader_parameter("trim",Color("f2cf94"))
	cloth.set_shader_parameter("seed",float(id)*.21)
	cloth.set_shader_parameter("panels",floorf(wid*2.1))
	canopy_node.material_override=cloth
	w.root.add_child(canopy_node)
	canopy_node.transform=tr*Transform3D(Basis(Vector3.RIGHT,-.884),base)
	canopy_node.visibility_range_end=128.
	canopy_node.extra_cull_margin=.35
	var p=base+Vector3(0,-.319*canopy,.389*canopy)
	for s in [-1.,1.]:
		rod(Vector3(s*2.64,2.025,1.617),p+Vector3(s*wid*.489,.04,0.),.037,"c09960","rust")
	rod(p-Vector3(wid*.516,.048,.013),p+Vector3(wid*.516,-.048,-.013),.044,"5f5545","rust")

func wheel(hub,r,ink,spokes=6):
	for j in spokes*2:
		var a=PI*j/spokes
		var b=PI*(j+1)/spokes
		var p=hub+Vector3(sin(a),cos(a),.0)*r
		var q=hub+Vector3(sin(b),cos(b),.0)*r
		rod(p,q,r*.124,ink)
		if j%2==0:rod(hub,p,r*.056,"ae8964")
	k.b(hub,Vector3(.076,.076,.139),"765331","rust","round",Vector3(.5*PI,0,0))

func lantern(p,color):
	var axis=Vector3.UP
	k.b(p,Vector3(.22,.317,.218),color,"glow","ball")
	rod(p+axis*.14,p+axis*.196,.167,"594835","rust")
	rod(p-axis*.14,p-axis*.181,.165,"57422f","rust")
	for i in 5:rod(p+axis*(.055*i-.114),p+axis*(.055*i-.105),.225-.022*absf(i-2),"87472c")

func pennants(a,b,tone):
	for i in 13:
		var p=a.lerp(b,i/13.)-Vector3.UP*.229*sin(i*PI/13.)
		var q=a.lerp(b,(i+1)/13.)-Vector3.UP*.229*sin((i+1)*PI/13.)
		rod(p,q,.013,"605f47")
		if i%2==0:
			k.b(p.lerp(q,.5)-Vector3.UP*.126,Vector3(.195,.25,.038),tone if i%4 else "d9b875","base","cone",Vector3(PI-.31,.154*i,.14*sin(i)))

func fish_rack(start,n):
	for s in [.0,1.]:
		var a=start+Vector3(s*.252*(n+1),0,0)
		rod(a+Vector3.UP*.026,a-Vector3.UP*.278,.029,"c5ad80")
	for j in [0,1]:
		var a=start-Vector3.UP*.263*j
		rod(a,a+Vector3(.252*(n+1),0,0),.035,"855a38")
	for i in n:
		var x=start+Vector3((i+1)*.252,0,0)
		var at=x-Vector3.UP*(.32+.054*cos(i*3.09))
		rod(x,at,.012,"b99659")
		k.b(at,Vector3(.13,.346,.088),"8d9e8b" if i%2 else "987d66","steel","ball",Vector3(.073,i*.792,.29))
		k.b(at+Vector3(-.022,0,.014),Vector3(.112,.32,.083),"e2c094","base","ball",Vector3(.073,i*.792,.257))
		k.b(at+Vector3(.066,-.107,.046),Vector3(.022,.022,.017),"1d201e","glass","ball")
		for s in [-1.,1.]:k.b(at+Vector3(-.055+s*.026,.173,0),Vector3(.074,.127,.041),"ab7c50","base","ball",Vector3(.0,0,-.47*s))

func cargo(p,tone):
	for n in 5:
		var at=p+Vector3(.28*(n%3),.141*floori(n/3.),0)
		k.b(at,Vector3(.253,.127,.316),"b8905b" if n%2 else tone,"boards")
		k.b(at,Vector3(.026,.132,.32),"e8cca1")
		k.b(at,Vector3(.258,.132,.022),"e8cca1")
		k.b(at+Vector3(.061,.0,.159),Vector3(.076,.044,.003),"ebd7ae")

func rescue(p):
	k.b(p,Vector3(.687,.623,.098),"e0d8b9","boards")
	for i in 2:k.b(p+Vector3(0,0,.058),Vector3(.104,.403,.023),"337062","base","box",Vector3(0,0,i*PI*.5))

func rolls(p):
	for j in 6:
		var a=p+Vector3((j%3)*.246,floori(j/3.)*.217,0)
		rod(a-Vector3(.0,.0,.182),a+Vector3(.02,.0,.17),.219,WOOL[j%4],"base")
		rod(a+Vector3(.02,0,.17),a+Vector3(.02,0,.182),.152,"e7d6ab","base")
		rod(a+Vector3(.02,0,.182),a+Vector3(.02,0,.188),.064,WOOL[j%4],"base")
		rod(a+Vector3(0,0,-.02),a+Vector3(0,0,.02),.237,"8c593b")

func rig(id):
	var p=Vector3(-1.722,2.825,-.426)
	rod(p-Vector3.UP*.552,p+Vector3.UP*2.23,.071,"58574d","steel")
	if id in [5,22]:
		k.b(p+Vector3.UP*1.727,Vector3(.42,.61,.42),"f1d78e","glow","round")
		k.b(p+Vector3.UP*2.113,Vector3(.853,.298,.853),"384244","rust","cone")
		k.b(p+Vector3.UP*1.38,Vector3(.799,.122,.798),"693a28","rust","round")
		for i in 6:
			var base=p+Vector3(.272*sin(i*PI/3.),1.393,.272*cos(i*PI/3.))
			rod(base,base+Vector3.UP*.606,.022,"493939","rust")
	else:
		for i in 5:
			var q=p+Vector3(.0,1.392+i*.219,0)
			var arm=Vector3(.94-.12*i,0,-.22)
			rod(q-arm,q+arm,.034,"ad9884","steel")
			k.b(q-arm,Vector3(.075,.076,.092),"a54f23","base","ball")
	k.b(p+Vector3.UP*2.26,Vector3(.15,.12,.143),"fe613b","glow","ball")

func furnish(id,tr,tone):
	if id>=35:
		_small(id)
		return
	if id>=31:
		_freight(id,tone)
		return
	if id in [1,2,6,8,10,17,18,21,23]:
		cover(id,tr,Vector3(0,2.775,2.168),5.83,1.39,tone)
	if id in [2,4,6,8,11,17,18,21,23]:
		pennants(Vector3(-2.655,2.466,1.744),Vector3(2.655,2.476,1.744),tone)
	if id in [3,5,13,20,22]:rig(id)
	var board=Vector3(-2.563,1.753,1.772)
	k.b(board,Vector3(.524,.965,.054),"755435","boards")
	k.b(board+Vector3(0,0,.032),Vector3(.454,.895,.024),"274438","boards")
	k.label3(TRADES[id].replace(" ","").replace("/","\n").replace("〇","\n〇"),board+Vector3(0,0,.052),.106,"ffdda3").visibility_range_end=24.
	for j in 2:
		for s in [-1.,1.]:
			k.b(board+Vector3(s*.167,.363*(1.-2.*j),.051),Vector3(.027,.027,.023),"b5804e","steel","ball")
	# Side shelving or slatted weather screens. The open fronts face the road.
	if id not in [4,5,7,16,17,18]:
		for side in [-1.,1.]:
			for h in 4:
				k.b(Vector3(side*2.643,1.403+h*.307,-.855),Vector3(.074,.279,1.414),tone,"boards","box",Vector3(.0,.0,.242*side))
	if id in [6,14]:
		rescue(Vector3(2.011,2.179,1.627))
		var shelf=Vector3(-1.832,1.289,-1.301)
		k.b(shelf,Vector3(1.136,.08,.269),"875b40","boards")
		for i in 7:
			var p=shelf+Vector3(.143*(i-3),.169,.023)
			rod(p+Vector3.UP*.099,p-Vector3.UP*.112,.098,"a88554" if i%3 else "b3916f","glass")
			rod(p+Vector3.UP*.131,p+Vector3.UP*.092,.048,"e4d9ac","base")
			rod(p-Vector3.UP*.011,p+Vector3.UP*.083,.104,"e6dfc0","base")
		prop("+wine_bottles_01",Vector3(.519,.914,.282),.01,.72)
	elif id in [4,17]:
		fish_rack(Vector3(-2.463,2.447,.122),6)
		wheel(Vector3(1.898,2.142,1.691),.322,"7c5135",8)
		prop("+wooden_bucket_02",Vector3(2.422,.115,.672),-.327,.83)
	elif id in [13,18,20,22]:
		# Refracting telescope with drawtube, brass collars and oak tripod.
		var hub=Vector3(-1.656,1.522,1.617)
		for j in 3:rod(hub,hub+Vector3(.393*sin(2.094*j),-1.407,.31*cos(2.094*j)),.045,"765235")
		var v=Vector3(-.861,.453,.351)
		rod(hub-v*.34,hub+v*.37,.133,"4e635b","steel")
		rod(hub-v*.55,hub-v*.29,.064,"493c35","rust")
		for t in [-.54,-.33,.19,.33]:rod(hub+v*t,hub+v*(t+.034),.157,"c59137","steel")
		rod(hub+v*.366,hub+v*.387,.122,"48707c","glass")
	elif id in [3,12,16,24]:
		prop("+metal_toolbox",Vector3(-1.191,.116,1.169),-.04,1.13)
		prop("ammo_box",Vector3(.471,.915,.318),.123,.738)
		if id==24:
			rod(Vector3(1.886,2.494,1.63),Vector3(1.886,2.447,1.63),.121,"ccaf66","rust")
			lantern(Vector3(1.886,2.276,1.63),"ffb451")
		else:
			cargo(Vector3(-2.064,.188,1.472),tone)
	elif id in [9,10]:
		# Stock lengths sorted by diameter, anvil and a dressed lintel.
		for j in 10:
			var p=Vector3(-2.356+(j%4)*.202,.219+.198*floori(j/4.),.06)
			if id==10:
				rod(p,p+Vector3(0,0,1.18),.204,"76513d")
				rod(p+Vector3(0,0,1.178),p+Vector3(0,0,1.185),.153,"dbbb83")
			else:k.b(p+Vector3(0,.0,.611),Vector3(.193,.174,1.058),"8d856a","block")
		prop("+bench_vice_01",Vector3(.602,.915,.235),.21,.864)
		prop("@wooden_axe_02",Vector3(-1.686,.115,1.348),.227,1.124)
	elif id in [1,7,11]:
		rolls(Vector3(-2.293,.236,1.278))
		wheel(Vector3(1.847,2.26,1.666),.348,tone,7)
		prop("+handsaw_wood",Vector3(.213,.921,.232),.376,.72)
	elif id in [2,8,21]:
		for side in [-1.,1.]:
			var p=Vector3(side*1.832,2.132,1.739)
			rod(p+Vector3.UP*.16,p+Vector3.UP*.541,.021,"6c5131")
			lantern(p,"fec783")
		if id==2:
			var loaves=Vector3(.36,.968,.26)
			for n in 4:
				var p=loaves+Vector3(n*.097,0,.054*sin(n*2.912))
				k.b(p,Vector3(.106,.105,.286),"c88346","base","ball")
				for j in [-1.,0.,1.]:k.b(p+Vector3(0,.048,j*.058),Vector3(.082,.016,.027),"f2be6f","base","ball",Vector3(0,.627,0))
		else:prop("+vintage_electric_kettle",Vector3(.59,.914,.387),.24,1.26)
	elif id==23:
		cargo(Vector3(.377,.982,.195),tone)
	else:
		for j in 6:
			var p=Vector3(-2.21+.166*j,2.484,.049)
			rod(p,p-Vector3.UP*.26,.017,"d1ac77")
			k.b(p-Vector3.UP*(.295+.07*cos(j)),Vector3(.119,.261,.064),tone,"wood")
			k.b(p-Vector3.UP*(.319+.07*cos(j)),Vector3(.083,.096,.073),"e1ce9e")

func _freight(id,tone):
	cargo(Vector3(-1.967,.138,.381),tone)
	cargo(Vector3(1.823,.131,.92),tone)
	if id==32:rescue(Vector3(-1.273,1.416,-1.386))
	if id==33:rolls(Vector3(-1.991,.465,.381))
	if id==34:wheel(Vector3(-1.069,1.508,-1.437),.419,"674132",9)
	# Backboard carries arrivals and the last post route at this airstrip.
	k.b(Vector3(-1.016,1.468,-1.501),Vector3(1.27,1.08,.098),"705039","boards")
	for x in [-1.434,-.626]:
		k.b(Vector3(x,.513,-1.501),Vector3(.069,1.076,.089),"523c2c","steel")
	if id==31:
		var tag=k.label3("南 境 航 邮\n转 东 湾",Vector3(-1.016,1.468,-1.431),.155,"f6e3be")
		tag.visibility_range_end=34.

func _small(id):
	var top=Vector3(.35,1.621,-1.076)
	match id:
		35:
			for j in 3:
				var p=Vector3(.661+.272*j,1.727-.286*(j%2),-1.026)
				rod(p-Vector3.UP*.617,p+Vector3.UP*.19,.032,"b59864")
				k.b(p,Vector3(.207,.617,.204),WOOL[j],"base","cone",Vector3(0,.021,.17))
		36:fish_rack(Vector3(-1.322,2.367,-1.04),7)
		37,40:
			wheel(top,.41,"775639",8)
			wheel(top+Vector3(-.789,.139,.0),.235,"a97a55")
		38:
			for i in 8:
				var a=top+Vector3(-1.2+.25*i,.612,0)
				rod(a,a-Vector3.UP*.342,.017,"c89954")
				k.b(a-Vector3.UP*.397,Vector3(.215,.271,.114),WOOL[i%4],"base","ball")
		39:
			for j in [-1,1]:lantern(Vector3(j*1.423,2.048,.0),"ff963d")
			wheel(top,.381,"755440",9)
		41:
			rolls(Vector3(.051,1.498,-.938))
			k.b(Vector3(.281,1.349,-.908),Vector3(1.355,.068,.404),"6d5736","boards")
