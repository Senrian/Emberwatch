extends RefCounted
# Hand-drawn street plans measured from the local survey pins. Entries
# include their own setback, streetside retail and service access.
const Sites=preload("res://scripts/east29_sites.gd")
const W=-PI*.5
const E=PI*.5
const N=PI
const KIOSKS=[
	[19.,-16.,W,"通关补给","BORDER STORES","8b4433"],
	[-29.,22.,N,"白帆烘焙","BÄCKEREI","355b65"],
	[12.,-22.,.0,"花甸早市","KÄSE UND EIER","467053"],
	[-12.,22.,N,"河谷杂货","ALIMENTARI","9b5446"],
	[-14.,-21.,.0,"雪岭热食","BERGCAFÉ","994644"],
	[-20.,15.,E,"广场果蔬","ORTO E FRUTTA","4a746c"],
	[-13.,24.,N,"果园小摊","LA VIGNA","794853"],
	[26.,21.,N,"杉谷邮局","POSTSTATION","40654d"]]
const NAMES=["FICHTENPASS","SEEBLICK","BLUMENALM","PONTE ALTO","SCHNEEHAUS","CAMPANILE","VIGNA MARE","TANNENTAL"]
const PAVE=Color.RED
const DUST=Color.GREEN
const LAWN=Color.BLUE
var e
var w
var k
var root=Node3D.new()
var id
var table
var center
var base
var tile
var mats=[]
var shade=-1.
var serial=0
var layers:Array[Image]=[]
var squares=PackedVector2Array()
var market=[]
var settlers=[]
var warm=[]
var plans=[]
var anchor={}
var reach=[]
var cabins=[]
var surfaces
var lookup
var seed=RandomNumberGenerator.new()
var shops=[]
var labels=[]
var scenery
var isle
var cartography={}
var plazas={}
var landmarks={}

func _init(host):
	e=host
	w=e.w
	root.name="湖山边境"
	w.root.add_child(root)
	k=preload("res://scripts/east29_parts.gd").new(root)
	scenery=preload("res://scripts/east30_valley.gd").new(self)
	var index=Image.create_empty(320,96,false,Image.FORMAT_R8)
	index.fill(Color.BLACK)
	var land=w.land.marches
	for i in land.pads.size():
		id=233+i
		seed.seed=2205+id
		k.region=id
		table=land.pads[i]
		center=Vector2(table[0],table[1])
		base=Vector3(center.x,table[4],center.y)
		squares.append(center)
		anchor[id]=base
		k.at(base)
		var pixel=Vector2i(((center-Vector2(4096.,-4096.))/32.).round())
		index.fill_rect(Rect2i(pixel-Vector2i(8,8),Vector2i(16,16)),Color((i+1)/255.,0.,0.))
		tile=Image.create_empty(512,512,false,Image.FORMAT_RGB8)
		tile.fill(Color.BLACK)
		draw_plan()
		k.at(base)
		kiosk(i)
		k.at(base)
		scenery.place(i)
		k.finish(571.)
		layers.append(tile)
	tile=null
	lookup=ImageTexture.create_from_image(index)
	isle=preload("res://scripts/east30_isle.gd").new(self)
	print("MOUNTAIN AND COAST ",plans.size()," homes and workshops, ",market.size()," market stalls, ",cabins.size()," beds")

func finish_ground():
	var land=w.land.marches
	for layer in layers:layer.generate_mipmaps()
	surfaces=Texture2DArray.new()
	surfaces.create_from_images(layers)
	layers.clear()
	land.ground.set_shader_parameter("villages",surfaces)
	land.ground.set_shader_parameter("squares",squares)
	land.ground.set_shader_parameter("settlements",lookup)
	land.ground.set_shader_parameter("inhabited",true)
	isle.finish_ground()

func paint(x,z,sx,sz,mark=PAVE):
	var a=Vector2i(roundi(256.+x-sx*.5),roundi(256.+z-sz*.5))
	var box=Rect2i(a,Vector2i(roundi(sx),roundi(sz))).intersection(Rect2i(0,0,512,512))
	if box.has_area():
		tile.fill_rect(box,mark)
		if not cartography.has(id):cartography[id]=[]
		cartography[id].append([box,mark])

func path(x,z,u,t,width=3.,mark=PAVE):
	var a=Vector2(x,z)
	var b=Vector2(u,t)
	var count=maxi(1,ceili(a.distance_to(b)))
	for n in range(count+1):
		var p=a.lerp(b,float(n)/count)
		paint(p.x,p.y,width,width,mark)

func board(pos,yaw,name):
	k.at(base+pos,yaw)
	for s in [-1.,1.]:
		k.b(Vector3(2.224*s,1.344,0),Vector3(.218,2.804,.206),"d5c1a2","board")
		k.solid(Vector3(2.224*s,1.344,0),Vector3(.239,2.804,.232))
		k.b(Vector3(2.224*s,.27,0),Vector3(.474,.553,.474),"d0bea0","wall")
	k.b(Vector3(0,1.991,0),Vector3(4.64,1.24,.192),"755f44","board")
	k.b(Vector3(0,1.994,.113),Vector3(4.395,1.052,.081),"294744","steel")
	k.row_label(name,Vector3(0,2.183,.166),.431,"fff0cd",0.,103.)
	k.row_label(NAMES[id-233],Vector3(0,1.709,.168),.216,"f5dcad",0.,66.)
	for s in [-1.,1.]:
		k.b(Vector3(0,2.79,.34*s),Vector3(5.212,.142,.874),"834535","board","box",Vector3(.389*s,0,0))
	k.b(Vector3(0,2.99,0),Vector3(5.338,.128,.16),"784231","steel")
	k.at(base)

func house(kind,x,z,angle,label=""):
	var name=label
	if name.is_empty():name=Sites.name_of(id)+"  "+str(serial+1)+" 号"
	var p=base+Vector3(x,.0,z)
	p.y=w.height(p.x,p.z)
	serial+=1
	var v=e.props.lot(kind,p,angle,name,id,serial)
	if not v.is_empty():
		plans.append(v)
		if v.spec.has("bed"):cabins.append(v)
		if kind in ["church","capela","farol","moinho","bodega"]:landmarks[id]=v
		if kind in ["cheese","pergola","tasca","bodega","moinho"]:shops.append(v)
		elif kind in ["inn","barn","church","capela","farol"] and v.spec.has("npc"):
			settlers.append([v.tr*v.spec.npc,angle,"innkeeper",id])
		e.county.corners.append(v.area.grow(.47))
	var front=Basis(Vector3.UP,angle).z
	var radius={"chalet":7.,"inn":8.5,"cheese":6.,"barn":9.5,"hut":5.,"church":14.,"pergola":4.,"capela":10.,"farol":7.,"casa":7.,"tasca":7.5,"bodega":9.,"moinho":8.}.get(kind,6.)
	var tail=Vector2(x+front.x*radius,z+front.z*radius)
	path(tail.x,tail.y,tail.x+front.x*9.,tail.y+front.z*9.,3.,DUST if kind in ["hut","barn"] else PAVE)

func lots(rows):
	for r in rows:house(r[0],r[1],r[2],r[3],r[4] if r.size()>4 else "")

func draw_plan():
	match id:
		233:
			paint(0,0,24,219)
			paint(-2,-2,76,66)
			paint(0,49,198,6,DUST)
			paint(-60,6,6,122)
			paint(62,-9,5,154,DUST)
			lots([
				["inn",38,17,W,"入境旅馆"],["cheese",38,-26,W,"关口乳品店"],["chalet",77,-42,W],["chalet",74,25,W],
				["barn",-44,-28,E,"山地救援仓"],["hut",-35,18,E,"巡护员小屋"],["chalet",-76,-35,E],["chalet",-82,7,E],
				["hut",82,63,N],["barn",-76,71,N],["hut",-100,8,E],["chalet",55,85,N]])
			board(Vector3(-13.14,0,37),PI*.77,Sites.name_of(id))
		234:
			paint(-5,-1,281,25)
			paint(0,3,85,56)
			paint(0,75,9,139)
			paint(8,69,217,6)
			paint(9,-68,220,6)
			for x in [-78,68]:paint(x,.0,5,167)
			lots([
				["inn",-39,-38,0,"湖景旅店"],["cheese",-7,-33,0,"月台烘焙"],["chalet",26,-36,0],
				["inn",43,42,N,"白帆会馆"],["chalet",-43,45,N],["pergola",21,43,W,"湖边咖啡"],
				["chalet",-98,-31,0],["chalet",-121,-34,.08],["barn",93,-43,0.],["hut",124,-30,-.18],
				["chalet",64,-90,0.],["chalet",36,-86,0.],["chalet",-11,-86,0.],["hut",-42,-86,0.],
				["chalet",-95,36,N],["hut",-120,41,N],["pergola",-62,88,N*.25,"帆船俱乐部"],
				["chalet",89,85,W],["hut",109,42,N],["chalet",86,35,N]])
			board(Vector3(15,0,-13.8),-.24,Sites.name_of(id))
		235:
			paint(-4,0,254,21,DUST)
			paint(27,-5,84,46,DUST)
			path(-75,-81,-47,77,6,DUST)
			path(69,33,-100,63,4,DUST)
			path(12,-54,113,-59,4,DUST)
			lots([
				["cheese",28,-39,.12,"牧场直售"],["barn",58,-39,-.09,"风干房"],["barn",-99,-37,.28,"西牧场马厩"],
				["chalet",-34,29,N],["hut",-81,34,N],["hut",96,-30,0],["hut",55,-87,-.36],
				["barn",-98,79,1.93],["inn",-27,-35,.0,"牧人客栈"],["chalet",74,28,N],["chalet",-26,86,N]])
			board(Vector3(-21,0,13),PI+.14,Sites.name_of(id))
		236:
			paint(5,0,255,22)
			paint(-15,2,69,55)
			paint(10,63,216,4,DUST)
			for x in [-86,42]:paint(x,.0,4,164)
			lots([
				["chalet",-24,-38,0],["inn",2,-37,0,"松溪旅馆"],["cheese",-56,35,N,"石桥杂货"],
				["chalet",13,39,N],["chalet",-61,-37,0.],["hut",60,39,N],["chalet",65,-31,.22],
				["hut",87,-36,0.],["pergola",85,42,N,"河畔小馆"],["barn",110,40,N],
				["barn",-106,46,E],["chalet",-65,82,N],["hut",19,82,N],["chalet",66,84,N]])
			board(Vector3(26,0,13.4),N-.29,Sites.name_of(id))
		237:
			paint(-7,-2,217,22)
			paint(-30,-9,79,39)
			path(-37,-11,-84,-58,5,DUST)
			path(-72,66,42,13,5,DUST)
			paint(47,-24,6,75,DUST)
			lots([
				["inn",-40,-42,.0,"雪岭山庄"],["chalet",-2,-42,0.],["cheese",25,-29,0.,"滑雪学校补给"],
				["hut",-79,-31,.5],["hut",54,-65,-.48],["barn",71,-28,.15],
				["chalet",71,36,N],["chalet",42,54,N],["chalet",-48,24,N],["chalet",-101,34,N],
				["hut",-36,77,3.36],["hut",-94,75,1.96]])
			board(Vector3(14,0,13.),N-.34,Sites.name_of(id))
		238:
			paint(0,-3,22,202)
			paint(-6,1,79,76)
			for x in [-75,81]:paint(x,0,6,178)
			for z in [-44,43]:paint(2,z,193,8)
			lots([
				["church",-54,-9,E,"河谷礼拜堂"],["chalet",-50,-65,E],["chalet",-50,67,E],
				["cheese",40,3,W,"钟楼下的面包店"],["chalet",42,-25,W],["chalet",41,26,W],
				["inn",50,71,N,"广场旅舍"],["chalet",41,-73,0.],["chalet",95,86,N],["hut",102,-63,0.],
				["pergola",65,-3,W,"回廊咖啡馆"],["chalet",-103,-44,E],["chalet",-112,4,E],
				["chalet",-112,42,E],["chalet",107,0,W],["chalet",109,27,W]])
			board(Vector3(12,0,33),W-.38,Sites.name_of(id))
		239:
			paint(8,0,280,24)
			paint(-41,9,91,39)
			path(-31,1,-90,93,6,DUST)
			path(9,54,132,73,4,DUST)
			paint(-5,-48,6,112,DUST)
			lots([
				["pergola",-39,31,N,"海崖藤廊"],["inn",-74,41,N-.15,"坡顶酒庄"],["barn",-62,-33,.0,"酒窖"],
				["chalet",-29,-37,.02],["cheese",24,-35,0,"起司与果酱"],["barn",65,-42,-.25],
				["hut",-122,33,3.17],["chalet",-133,-33,.16],["pergola",54,39,3.1,"果园午餐"],
				["chalet",-39,81,.09],["chalet",-10,84,.24],["chalet",27,94,2.97],["hut",111,86,2.98]])
			board(Vector3(21,0,12.5),N+.24,Sites.name_of(id))
		240:
			paint(0,0,195,23)
			paint(17,4,62,45)
			paint(-24,7,6,123)
			path(-41,60,70,53,5,DUST)
			lots([
				["inn",14,-34,.0,"老邮局客房"],["chalet",-47,29,N],["chalet",16,76,N],["chalet",54,70,N],
				["cheese",-51,-28,.0,"杉谷食杂铺"],["hut",-76,-47,E],["hut",54,-31,-.37],
				["barn",61,32,N],["barn",-48,-63,E]])
			board(Vector3(42,0,-13),-.39,Sites.name_of(id))

func kiosk(i):
	var plan=KIOSKS[i]
	var p=base+Vector3(plan[0],.0,plan[1])
	var color=plan[5]
	paint(plan[0],plan[1],9,9)
	k.at(p,plan[2])
	var tr=k.frame
	var r=Rect2(w.xy(p)-Vector2(2.69,2.69),Vector2(5.38,5.38))
	e.county.corners.append(r)
	var mark={"title":plan[3],"tr":tr,"town":id,"visitor":tr*Vector3(0,.04,2.341),"npc":tr*Vector3(0,.081,.33),
		"kind":"post","center":p,"front":tr.basis.z,"counter":tr*Vector3(0,1.121,1.43),"area":r}
	e.props.stores.append(mark)
	market.append(mark)
	# Glazed back wall, turned latches, open counter and canvas canopy.
	k.b(Vector3(0,.062,0),Vector3(4.38,.132,3.114),"bea687","board")
	k.b(Vector3(0,1.518,-1.39),Vector3(4.43,2.933,.141),"bc956d","board")
	k.solid(Vector3(0,1.518,-1.39),Vector3(4.43,3.02,.178))
	k.b(Vector3(0,.554,1.315),Vector3(4.265,1.07,.572),color,"board")
	k.b(Vector3(0,1.106,1.33),Vector3(4.517,.09,.815),"e4c493","board")
	k.solid(Vector3(0,.57,1.33),Vector3(4.487,1.18,.798))
	for s in [-1.,1.]:
		k.b(Vector3(2.09*s,1.07,.0),Vector3(.125,2.128,2.61),color,"board")
		k.solid(Vector3(2.09*s,1.44,.0),Vector3(.178,2.858,2.831))
		for z in [-1.326,1.389]:
			k.b(Vector3(2.097*s,1.515,z),Vector3(.168,2.966,.169),"dab28a","board")
			k.b(Vector3(2.097*s,.227,z),Vector3(.212,.467,.221),color,"steel")
		k.b(Vector3(s*1.297,3.229,0),Vector3(2.808,.181,3.95),color,"board","box",Vector3(0,0,-.304*s))
		k.b(Vector3(s*1.572,1.781,-1.252),Vector3(.672,1.27,.032),"17323a","glass")
		k.b(Vector3(s*1.572,1.026,-1.13),Vector3(1.059,.082,.399),"784f36","board")
		k.b(Vector3(1.482*s,1.279,1.341),Vector3(1.031,.281,.564),"d69a75","board")
		for n in 7:
			var f=Vector3(s*(1.161+.161*(n%5)),1.442+(.157 if n>=5 else .0),1.342+sin(n*77.)*.124)
			if i%3==0:
				k.b(f+Vector3.UP*.082,Vector3(.159,.334,.159),"d3d3ac" if n%2 else "3d6344","steel","pipe")
				k.b(f+Vector3.UP*.279,Vector3(.071,.114,.071),color,"glass","pipe")
			elif i%3==1:k.b(f,Vector3(.19,.216,.424),"d99144","base","ball")
			else:k.b(f,Vector3.ONE*(.219+.028*sin(n*24.7)),["df8837","e5b841","7ca553","a43026"][n%4],"base","ball")
		k.b(Vector3(s*1.83,2.338,1.807),Vector3(.117,.361,.117),"fff2cf","lamp_east","pipe")
		k.b(Vector3(s*1.83,2.514,1.807),Vector3(.267,.132,.264),color,"steel","taper")
	k.b(Vector3(.0,3.65,.0),Vector3(.19,3.998,.19),color,"steel","pipe",Vector3(PI*.5,0,0))
	k.b(Vector3(.0,1.914,-1.21),Vector3(2.03,1.521,.098),"2f3c37","base")
	for n in 4:
		k.b(Vector3(.0,.814+n*.542,-1.002),Vector3(2.2,.072,.48),"876044","board")
		for j in 7:
			var q=Vector3((j-3)*.269,.986+n*.542,-.946)
			k.b(q,Vector3(.21,.24+.083*sin(n+j),.22),["a9543b","e4af70","698879","93aab1"][posmod(n*7+j,4)],"base","round")
			k.b(q+Vector3.UP*(.116+.041*sin(n+j)),Vector3(.23,.055,.23),IVORY,"steel","round")
	for j in 17:
		var x=(j-8)*.286
		var hue=color if j%2==0 else "f3dfb8"
		k.b(Vector3(x,2.874,1.661),Vector3(.287,.062,1.806),hue,"base","box",Vector3(.273,0,0))
		k.b(Vector3(x,2.56,2.512),Vector3(.286,.211,.04),hue)
		k.b(Vector3(x,2.451,2.512),Vector3(.284,.172,.036),hue,"base","ball")
	k.b(Vector3(0,2.964,2.13),Vector3(3.535,.598,.131),color,"board")
	k.row_label(plan[3],Vector3(0.,2.976,2.21),.302,"fff6dc",.0,51.)
	k.row_label(plan[4],Vector3(0.,.567,1.617),.213,"fff5d0",.0,33.)
	k.solid(Vector3(0,3.065,0),Vector3(4.719,.243,3.675))
	k.at(base)

const IVORY="f6edd7"

func step(dt,day):
	if absf(shade-day)>.016:
		shade=day
		k.lit(day)
	scenery.step(dt,day)
