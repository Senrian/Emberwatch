extends RefCounted
# Plots are relative to the survey marker. Keep a crooked street opening
# towards a real landmark rather than placing rings of evenly spaced houses.
# x, z, front azimuth, shell.
const DESIGNS={
	35:[[-9,-17,16,"hearth"],[1,-23,-7,"chalet_ice"],[11,-26,-21,"hearth"],[24,-16,-59,"fort"],[-31,-16,61,"watch"],[3,26,-169,"hearth"]],
	36:[[-5,-13,16,"hearth"],[6,-16,-12,"hearth"],[19,-18,-36,"sawyer"],[29,-7,-65,"hearth"],[-22,-17,39,"chalet_ice"],[-14,-29,20,"hearth"],[3,-34,-7,"hearth"],[-27,13,138,"hearth"]],
	37:[[3,-15,-8,"hearth"],[19,-15,-41,"watch"],[-15,-24,31,"hearth"],[13,-31,12,"chalet_ice"],[31,7,-126,"hearth"],[-19,12,153,"hearth"]],
	38:[[-3,-16,6,"granite"],[12,-21,-21,"fort"],[26,-22,-47,"chalet_ice"],[-14,-23,29,"granite"],[-26,-6,83,"fort"],[16,20,-147,"watch"]],
	39:[[-5,-11,10,"hearth"],[6,-15,-16,"watch"],[-14,-23,33,"fort"],[26,-9,-74,"hearth"],[-34,19,117,"watch"],[16,23,-157,"chalet_ice"]],
	40:[[-6,-15,21,"machiya"],[6,-22,-3,"machiya"],[19,-20,-33,"onsen"],[-15,-27,42,"machiya"],[-28,14,148,"mill"],[-19,24,161,"machiya"]],
	41:[[-6,-17,13,"chalet"],[-17,-22,25,"apiary"],[-29,-10,61,"mill"],[32,13,-115,"croft"],[29,24,-133,"chalet"],[-39,13,111,"wheat"]],
	42:[[-4,-18,16,"funaya"],[6,-22,-10,"riggers"],[18,-19,-23,"funaya"],[-19,-18,27,"funaya"],[21,8,-91,"cape"],[14,18,-136,"granite"]],
	43:[[-9,-16,38,"sawyer"],[6,-21,6,"hearth"],[23,-14,-51,"hearth"],[-26,3,84,"hearth"],[-16,-33,22,"hearth"],[21,20,-148,"chalet_ice"]],
	44:[[-6,-14,9,"onsen"],[6,-19,-12,"machiya"],[-18,-21,51,"machiya"],[19,-24,-29,"onsen"],[30,-12,-62,"machiya"],[14,18,-127,"granite"]],
	45:[[-6,-16,17,"rescue"],[6,-21,-11,"hearth"],[19,-24,-29,"rescue"],[25,-9,-63,"watch"],[8,21,-148,"rescue"],[-22,-23,37,"fort"]],
	46:[[-3,-15,11,"mani"],[8,-17,-9,"mani"],[-15,-20,14,"fort"],[21,-19,-37,"granite"],[-25,-26,41,"mani"],[-14,-37,18,"watch"]],
	47:[[-4,-16,5,"croft"],[8,-18,-5,"apiary"],[21,-18,-29,"sawyer"],[38,-12,-60,"croft"],[-28,4,94,"chalet"],[-20,-20,39,"croft"]],
	48:[[-5,-16,14,"riggers"],[-17,-20,25,"cape"],[-28,-15,48,"funaya"],[24,-3,-99,"riggers"],[-28,13,145,"cape"],[28,20,-138,"funaya"]],
	49:[[-18,8,109,"pearl"],[-6,-17,13,"pearl"],[7,-14,-13,"riggers"],[18,-23,-17,"pearl"],[28,5,-99,"cape"],[-25,-17,48,"pearl"]],
	50:[[-9,-15,31,"granite"],[6,-20,-9,"glassworks"],[-20,-20,45,"cape"],[20,8,-121,"granite"],[-22,10,111,"pearl"],[13,-33,-19,"cape"]]
}
# Camera stops are on the public side of the workbench, looking diagonally
# along an open pocket of the lane. Magnitudes are expressed in metres.
const ARRIVAL={
	35:[1.8,8.1,-8.1,-3.7],36:[-.21,9.,5.82,-2.45],
	37:[1.2,5.88,-4.7,-5.74],38:[1.44,9.45,6.22,-2.15],
	39:[1.3,8.,-6.2,-3.77],40:[-.25,9.32,4.05,-1.08],
	41:[1.3,9.,6.82,.45],42:[1.65,10.4,-6.,-1.3],
	43:[-.8,10.,-5.47,-1.4],44:[-1.7,10.,4.78,-.25],
	45:[1.5,8.74,-5.21,-1.3],46:[-.29,10.1,5.42,-.3],
	47:[.38,9.14,6.15,-1.7],48:[2.,9.3,-5.92,.51],
	49:[-3.,3.57,-12.58,7.48],50:[1.6,9.46,6.15,-1.04]
}
const RECIPES={
	35:["星表","观星房在北坡，门口只有一盏红灯。","往北找青铜穹顶"],
	36:["灰烬","火塘里的炭得翻两次，才够值夜的人用。","给炉房送炭"],
	37:["冰纹","顺着木桩往北走，雪下面的冰比天空还要蓝。","踩上湖岸的冰"],
	38:["琥珀","夕阳从谷口照进来，琥珀屑就会发亮。","寻一块透光的石头"],
	39:["道班","南边的关口开着，别把车停在闸门底下。","沿驿路前往云栈关"],
	40:["枫叶","大风一过，坡底的红叶得用竹耙收。","沿着枫林走"],
	41:["花期","秋千在蜂箱东北边。等蜜蜂都进箱了，去荡一会儿。","花田秋千"],
	42:["渔汛","潮水从北岸石窗里钻过去，能听见很低的哨音。","看北岸石窗"],
	43:["木工","旧的雪橇板舍不得扔，拆开就是一双雪鞋。","找山里的伐木棚"],
	44:["汤院","沿着西边的枫树走，泉眼就在白汽里。","泡一池温泉"],
	45:["冰绳","天色一暗，就得给雪坡上的人亮灯。","寻找橙色救援帐"],
	46:["山风","山里有多少种风，院里的幡布就有多少个结。","看红白石院"],
	47:["树龄","最大的那棵树，得十来个人牵着手才能合抱。","仰望巨杉林"],
	48:["落帆","渔船早上才回来。帆布干了才能叠。","向东南看海"],
	49:["潮间","月牙湾的海珠总是成对的，别把两颗都放进一只筐。","海边采珠"],
	50:["夜灯","黑岩底下偶尔会露出玻璃似的绿色石头。","到火山岩滩走走"]
}
var art
var w
var k
var plans={}
var lanterns=[]
var by_town={}

func _init(owner):
	art=owner
	k=art.k
	w=art.w

func spot(id,dx,dz):
	var p=w.land.SITES[id]+Vector2(dx,dz)
	return Vector3(p.x,w.height(p.x,p.y),p.y)

func arrival(id):
	var row=ARRIVAL[id]
	var at=spot(id,row[0],row[1])
	return {"pos":at+Vector3.UP*.197,"yaw":atan2(row[0]-row[2],row[1]-row[3]),"pitch":-.035}

func street(id,cold,water,paint):
	var pads=[]
	var village=w.land.SITES[id]
	for house in art.houses.homes:
		if house.id==id:pads.append(house.tr.origin)
	var shop=art.sites[id].frame.origin
	pads.append(shop)
	pads.append(w.places.lodges[-1].tr.origin)
	var count=2
	for row in DESIGNS[id]:
		var p=spot(id,row[0],row[1])
		if w.land.trail(p.x,p.z)<6.4 or p.y< -3.5:continue
		var free=true
		for item in pads:
			if p.distance_squared_to(item)<85.:free=false
		if not free:continue
		if id==41 and (p.distance_to(Vector3(2510,52,621))<10. or p.z<606):continue
		pads.append(p)
		w.places.footprint(p,4.12)
		art.houses.cottage(p,deg_to_rad(row[2]),id,count,cold,water,paint,row[3])
		count+=1
	plans[id]=pads
	var row=0
	for home in art.houses.homes:
		if home.id!=id:continue
		if not by_town.has(id):by_town[id]=[]
		by_town[id].append(home)
		row+=1
		# Scatterings and low rails cut short before each threshold.
		if row>1 or id!=41:yard(home,row,cold,water,paint)
	var t=shop-v3(village,shop.y)
	var along=Vector3(t.z,0,-t.x).normalized()
	for j in [-1,1]:
		var p=shop+along*(j*3.12)-t.normalized()*.57
		if w.land.trail(p.x,p.z)<3.92:continue
		p.y=w.height(p.x,p.z)
		k.at(p,atan2(-t.x,-t.z))
		post(cold,id)
	if count<=3:print("Low street coverage ",id," ",count)
	k.at()

func v3(p,y):
	return Vector3(p.x,y,p.y)

func post(cold,id):
	var old=k.frame
	var dark="563c2f"
	k.b(Vector3(0,1.5,0),Vector3(.135,3.35,.149),dark,"boards")
	k.b(Vector3(0,.238,0),Vector3(.186,.478,.206),"604e45","rust")
	k.b(Vector3(.228,2.912,.0),Vector3(.766,.14,.108),"865136","boards")
	k.b(Vector3(.208,2.702,0),Vector3(.539,.077,.094),dark,"boards","box",Vector3(0,0,.793))
	for y in [.111,.438,2.43,2.922]:
		k.b(Vector3(0,y,0),Vector3(.181,.054,.193),"484546","steel")
	for j in 5:
		k.b(Vector3(.494,2.842-j*.047,0),Vector3(.027,.058,.027),"3b3030","rust","round")
	if cold:k.b(Vector3(.228,3.008,.0),Vector3(.869,.109,.181),"e3ebf2","frost","ball")
	k.model("@wooden_lantern_01",Vector3(.494,2.092,.0),.08*id,Vector3.ONE,64.)
	k.b(Vector3(.494,2.299,0),Vector3(.122,.21,.117),"ffbd64","glow","round")
	lanterns.append(k.frame*Vector3(.494,2.24,.1))
	k.solid(Vector3(0,1.56,0),Vector3(.14,3.18,.14))

func yard(home,number,cold,water,paint):
	var tr=home.tr
	var rc=home.extent.x
	var z=home.extent.y
	k.frame=tr
	var side=1. if number%2 else -1.
	var brown="875b3c" if not water else "6e5945"
	var base=art.ground(tr.origin,tr.basis.get_euler().y,side*rc,z+.67)-tr.origin.y
	if absf(base)>1.2:return
	# Clay and stone edging, small stacks of split logs, wood grain directed
	# along the firewood, and separate snow on the exposed bundle.
	if not water and number%3!=1:
		var root=Vector3(side*(rc-.5),base,z+.705)
		for i in 2:
			for j in (4-i):
				k.b(root+Vector3((j-1.5+.5*i)*.194,i*.157+.091,.0),Vector3(.179,.683,.182),brown if j%2==0 else "5b4334","boards","round",Vector3(PI*.5,.021*sin(i+j),.0))
				k.b(root+Vector3((j-1.5+.5*i)*.194,i*.157+.091,.345),Vector3(.153,.009,.151),"c8a473","boards","round",Vector3(PI*.5,0,0))
		if cold:k.b(root+Vector3(0,.363,0),Vector3(.804,.16,.664),"d2e2eb","frost","ball")
	elif water:
		k.model("@wooden_barrels_01",Vector3(side*(rc-.66),base,z+.718),.33,Vector3.ONE*.81,56.)
	else:
		k.model("+wicker_basket_01",Vector3(side*(rc-.39),base,z+.774),.36*number,Vector3.ONE*1.12,48.)
	if number%4==3:return
	var a=Vector3(-side*(rc+.45),0,z+.99)
	var b=Vector3(-side*1.23,0,z+1.288)
	var previous=Vector3.INF
	for j in 3:
		var post=a.lerp(b,j*.5)
		var at=tr*post
		if w.land.trail(at.x,at.z)<3.98:return
		post.y=w.height(at.x,at.z)-tr.origin.y
		var head=.887+.024*sin(number*42.+j*3.)
		var lean=Vector3(.021*sin(j),0,.039*cos(number+j))
		k.b(post+Vector3.UP*head*.402,Vector3(.121,head*1.2,.106),"584234","boards","box",lean)
		if cold:k.b(post+Vector3.UP*head,Vector3(.192,.097,.177),"e7edf3","frost","ball")
		if j:
			var diff=post-previous
			if absf(diff.y)>.42:return
			var slope=Basis(Quaternion(Vector3.RIGHT,diff.normalized())).get_euler()
			var mid=(post+previous)*.5
			for y in [.291,.721]:
				k.b(mid+Vector3.UP*y,Vector3(diff.length()+.167,.099,.062),paint if water else brown,"boards","box",slope)
				if cold:k.b(mid+Vector3.UP*(y+.066),Vector3(diff.length()+.131,.061,.096),"d8e7ed","frost","box",slope)
			k.solid(mid+Vector3.UP*.4,Vector3(diff.length(),.78,.088),null,slope)
		previous=post
