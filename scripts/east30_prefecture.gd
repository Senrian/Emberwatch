extends RefCounted
# Sites 224–232. Local site drawings in metres, +Z south. The co-op,
# ridgeline and coastal roads have different building lines; keep loading
# bays, the customs gate, the telescope dome and both berths walkable.
const E=PI*.5
const W=-PI*.5
var c
var k

func _init(county):
	c=county
	k=c.k

func place():
	match c.id:
		224:mill()
		225:mulberry()
		226:porcelain()
		227:timber()
		228:sky()
		229:spring()
		230:pottery()
		231:tide()
		232:oyster()

func lots(rows):
	for row in rows:
		c.lot(row[0],row[1],row[2],row[3] if row.size()>3 else .0,row[4] if row.size()>4 else "")

func mill():
	# Once a textile mill, now a gated compound with the former factory
	# canteen and the old red-brick boiler stack just across the highway.
	c.paint(0,0,427,54)
	c.paint(0,-86,46,164)
	c.paint(1,89,310,106,c.GREEN)
	for z in [58,98,142]:c.paint(0,z,343,8)
	for x in [-151,-72,21,101,149]:c.paint(x,91,9,123)
	lots([
		["warehouse",-115,-52,0.,"锦江织造一厂"],["warehouse",-171,-52,0.,"纺织仓库"],
		["garage",-59,-33,0.,"安顺车行"],["noodle",-36,-32,0.,"工人食堂"],["clinic",51,-34,0.,"锦江门诊"],
		["market",116,-43,0.,"惠民生鲜市场"],["shop",163,-29,0.,"纺都五金"],["mart",187,-29,0.,"日升供销"],
		["home",50,76,PI,"锦江宿舍八号"],["shop",2,77,PI,"红星商店"],["noodle",-20,77,PI,"母亲面馆"],
		["court",-111,79,PI,"工人俱乐部"],["school",104,119,PI,"机织厂小学"],["slab",114,73,PI],
		["courtyard",0,120,PI,"厂史陈列室"],["estate_gate",21,36,PI,"锦江织造家属区"]])
	for x in [-131,-85,-39,43]:
		c.lot("slab",x,119,PI)
	for x in [-164,-115,-66,54,103,152]:
		c.lot("slab",x,-123)
		c.line("camphor",x-16,-98,x+16,-98,2.5,.98)
	c.line("camphor",-156,50,10,50,3.1,1.16)
	c.line("camphor",32,50,154,50,3.1,1.13)
	c.garden("vegetable",76,79,14,18)
	c.garden("bamboo",-50,78,13,23)
	c.garden("water",185,94,36,102)
	c.line("willow",160,30,161,132,2.7,1.11)
	c.tree("banyan",-44,52,1.14)
	c.tree("camphor",-94,57,1.14)
	c.precinct[c.id]=[Rect2(-157,36,314,114),21.,8.4]
	stack(-80,-59,38.8)
	stack(-71,-59,27.5)
	for s in [-1.,1.]:
		for i in 4:k.fixture(Vector3(s*(36+i*43),0.,s*10.8),-s,7.5)

func stack(x,z,height):
	var ratio=height/35.
	var local=Vector3(x,.0,z)
	k.b(local+Vector3.UP*height*.5,Vector3(4.7,height,4.7)*Vector3(ratio,1,ratio),"ad7860","brick","taper")
	k.solid(local+Vector3.UP*2.,Vector3(4.*ratio,4.,4.*ratio))
	for j in 15:
		var t=(j+1.)/16.
		var d=(4.762-1.776*t)*ratio
		k.b(local+Vector3.UP*height*t,Vector3(d,.126,d),"615348","rust","round")
		if j>=11:k.b(local+Vector3.UP*(height*t-.46),Vector3(d+.025,.806,d+.025),"e7dabc" if j%2 else "ae4429","stucco","round")
	for n in 2:
		var base=local+Vector3.UP*(height-.069+n*.178)
		k.b(base,Vector3(3.4*ratio,.18,3.4*ratio),"5a4742" if n else "251e1d","rust","round")
	k.b(local+Vector3(-.36,height+.33,1.48*ratio),Vector3(.186,.35,.186),"f6291c","tail_east","pipe")

func mulberry():
	c.paint(0,3,403,46,c.SOIL)
	c.paint(-30,66,8,98,c.PAVED)
	c.paint(0,87,146,8)
	c.paint(-34,-67,6,106,c.SOIL)
	c.paint(1,-74,202,6,c.SOIL)
	lots([
		["farm",-76,34,PI],["farm",-102,34,PI],["home",-50,38,PI,"桑南小筑"],
		["noodle",-8,34,PI,"蚕乡面馆"],["mart",29,35,PI,"桑塘农资"],["shop",63,35,PI,"新丝织社"],
		["arcade",-52,-34,0.,"岭下小馆"],["garage",24,-32,0.,"丰收农机"],["farm",-99,-32],
		["farm",-74,-32],["courtyard",-6,-40,0.,"采桑人家"],["farm",72,-30],["farm",95,-30]])
	c.garden("lotus",24,65,90,30)
	c.garden("water",24,104,90,21)
	c.garden("rice",-90,83,67,54)
	c.garden("vegetable",-51,-56,28,19)
	c.garden("orchard",103,74,43,79)
	for sign_dir in [-1.,1.]:
		for i in 3:
			var x=sign_dir*(142.+34.*i)
			c.garden("rice" if i%2==0 else "seedling",x,85.,31.,111.)
			c.garden("rice",x,-88.,31.,104.)
		c.line("levee",128*sign_dir,12.,128*sign_dir,168.,2.4)
		c.line("willow",114*sign_dir,153.,209*sign_dir,153.,3.3,.98)
	for j in 4:c.garden("greenhouse",43+j*14,-102,9,41)
	c.garden("bamboo",-94,-122,40,36)
	c.line("willow",-25,56,-25,107,2.4,1.1)
	c.line("camphor",4,-57,99,-57,3.4)
	c.tree("banyan",-64,66,1.22)
	c.tree("willow",-52,93,1.11)
	c.tree("camphor",43,19,1.01)
	c.footbridge(1.,66.,34.)
	loom(-23.,33.,6)
	loom(-13.,-65.,9)
	loom(94.,19.,5)

func loom(x,z,sections):
	var axis=Vector3(x,0,z)
	var width=sections*1.41
	for i in [-1.,1.]:
		var off=axis+Vector3(.0,1.52,i*width*.5)
		k.b(off,Vector3(.098,3.04,.098),"987952","board","pipe")
		k.beam(off-Vector3.UP*1.3+Vector3.RIGHT*.92,off+Vector3.UP,.081,"a78462","board")
	k.beam(axis+Vector3(0,2.85,-width*.54),axis+Vector3(0,2.85,width*.54),.082,"b59a6f","board")
	for j in sections:
		var p=axis+Vector3(.0,2.806,1.41*(j+.5)-width*.5)
		var hue=["ede0cc","de854a","879dad","e4dac5","82a590","bc6b79"][j%6]
		for n in 6:
			var a=1.264/6.*(n-2.5)
			var tilt=sin(j*2.5+a*12.5)*.061
			var fall=1.71+.032*sin(j*13.7+a*4.5)
			k.b(p+Vector3(tilt*.16-fall*.025,-fall*.5,a),Vector3(.024,fall,.223),hue,"stucco","box",Vector3(.0,tilt*2.85,-.05))
		k.b(p+Vector3(-.089,-1.678,0.),Vector3(.03,.051,1.281),"f7eacf")
		k.b(p,Vector3(.045,.109,1.282),"fbebce","base")

func porcelain():
	# The main north-south coach line crosses Silk Avenue at the museum.
	c.paint(0,0,472,77)
	c.paint(0,0,66,501)
	for i in [-1.,1.]:
		c.paint(i*122,6,8,434)
		for j in [-1.,1.]:c.paint(i*123,j*137,212,10)
	c.paint(-64,79,103,107)
	c.paint(84,-74,76,95,c.GREEN)
	lots([
		["porcelain",-53,81,PI,"锦江陶瓷博物馆"],["office",-104,92,PI,"青花设计院"],
		["arcade",-104,30,PI,"釉色小馆"],["shop",-133,31,PI,"南窑手作"],["mart",-158,30,PI,"工艺美术商店"],
		["highrise",-155,82,PI],["highrise",-199,82,PI],["school",-164,176,PI,"锦江陶艺学校"],
		["office",-52,-45,0.,"海关大楼"],["clinic",-93,-42,0.,"西工路卫生中心"],
		["noodle",45,-38,0.,"汤粉馆"],["shop",65,-38,0.,"徽记釉料"],["arcade",89,-39,0.,"瓷都冰厅"],
		["market",66,55,PI,"陶艺集市"],["garage",137,-32,0.,"捷达汽修"],["slab",171,-32],
		["home",131,181,PI,"釉里红小院"],["mart",117,39,PI,"青花便利"],["clinic",171,40,PI,"市立医院"],
		["garage_ramp",93,93,PI],["highrise",60,101,PI]])
	for side in [-1.,1.]:
		for n in 4:
			c.lot("office" if n%2 else "highrise",side*(50+46*n),-103,.0)
			c.lot("slab",side*(51+46*n),-177,.0)
		for n in 6:
			var x=(28.+n*38.)*side
			k.fixture(Vector3(x,0,10.),-1.,8.3)
			k.fixture(Vector3(x,0,-10.),1.,8.3)
	for x in [148,198]:
		c.lot("office",x,96,PI)
		c.lot("slab",x,218,PI)
	c.garden("lotus",78,-70,68,24)
	c.garden("water",-74,167,52,43)
	c.garden("bamboo",82,183,23,43)
	c.line("willow",-107,148,-107,206,3.2,1.12)
	c.line("camphor",-92,45,-93,113,2.3,1.06)
	c.line("camphor",101,59,103,125,2.5,1.12)
	c.tree("camphor",-29,38,1.18)
	c.tree("camphor",-77,41,1.24)

func timber():
	c.paint(0,0,113,244,c.SOIL)
	c.paint(-62,8,97,161)
	c.paint(80,24,81,147)
	lots([
		["garage",38,-30,W,"松岭养护站"],["shop",38,-53,W,"林场供销点"],
		["home",66,-60,W,"松岭小木屋"],["farm",64,-26,W],["farm",61,7,W],
		["farm",61,36,W],["warehouse",96,31,W,"贮木场"],["mart",39,47,W,"上山补给"],
		["warehouse",-74,18,E,"林区储备库"],["clinic",-48,-39,E,"松岭救护站"],
		["noodle",-34,-8,E,"老兵面馆"],["farm",-75,-42,E,"民兵宿舍"],
		["slab",-89,78,E],["containers",52,96,E]])
	c.line("cedar",18,-143,18,-78,6.,1.28)
	c.line("cedar",-74,-87,-52,-130,3.1,1.13)
	c.line("camphor",-25,-53,-25,-64,2.8,.86)
	c.line("camphor",-27,-94,-27,-117,2.8,.86)
	c.line("cedar",41,128,127,138,11.,1.24)
	c.line("cedar",132,65,135,-123,12.,1.4)
	c.garden("bamboo",-136,47,16,72)
	c.garden("vegetable",97,-81,35,22)
	c.garden("shed",89,-37,9,17)
	c.precinct[c.id]=[Rect2(-118,-81,237,202),-10.08,15.,12.17]
	c.tree("cedar",-20,12,1.1)
	c.tree("cedar",47,-68,.93)
	c.tree("camphor",-37,76,1.04)

func sky():
	c.paint(0,5,219,64)
	c.paint(1,59,56,108)
	c.paint(-54,67,136,7)
	lots([["observatory",7,57,PI,"雾岭天文台"],
		["arcade",51,39,PI,"夜航咖啡"],["home",-70,38,PI,"天文台客舍"],["shop",-44,39,PI,"山顶商行"],
		["garage",75,-34,0.,"设备维护班"],["farm",30,-37,0.,"夜班宿舍"],["farm",2,-37],
		["courtyard",-44,-46,0.,"科考小院"]])
	c.garden("bamboo",-99,-53,26,62)
	c.garden("vegetable",-76,-32,16,18)
	c.line("cedar",-103,92,72,94,4.3,.98)
	c.line("cedar",86,78,95,26,5.4,1.31)
	c.line("camphor",-130,14,-78,15,3.4,.98)
	c.tree("cedar",34,51,.87)
	c.tree("cedar",-50,62,1.26)
	# A weather enclosure on short, braced stilts and the red walkway.
	for i in 7:
		for s in [-1.,1.]:
			var t=Vector3(6+s*5,0,17+i*4.2)
			k.b(t+Vector3.UP*.32,Vector3(.14,.66,.14),"8c989c","steel","pipe")
			k.b(t+Vector3.UP*.61,Vector3(.163,.071,.163),"f15426","tail_east","pipe")
	for j in 3:weather_box(-40+j*6,78,j)

func weather_box(x,z,idx):
	var p=Vector3(x,1.71,z)
	for s in [-1.,1.]:
		for t in [-1.,1.]:k.b(p+Vector3(.36*s,-1.02,.36*t),Vector3(.071,1.47,.071),"dddfda","steel")
	for j in 11:
		k.b(p+Vector3.UP*(.057*j-.3),Vector3(.82,.033,.87),"e3e6df","base")
	k.b(p+Vector3.UP*.38,Vector3(1.027,.05,1.041),"f5f3e8","steel")
	k.solid(p-Vector3.UP*.74,Vector3(.83,2.09,.87))
	c.reserve(c.center+Vector2(x,z),2.)
	k.row_label("WL 0"+str(idx+1),p+Vector3(.0,.177,.449),.082,"282b30",.0,16.)

func spring():
	c.paint(0,0,147,138,c.SOIL)
	c.paint(-48,0,88,9,c.PAVED)
	c.paint(34,16,46,124)
	lots([["onsen",-45,-6,E,"山涧汤池"],["home",-62,39,E,"泉眼人家"],
		["courtyard",-66,-53,E,"竹泉客舍"],["arcade",-35,49,E,"山泉茶寮"],
		["noodle",35,-25,W,"竹笋汤面"],["shop",34,6,W,"山间杂货"],["clinic",42,42,W,"理疗室"],
		["farm",75,42,W],["farm",75,16,W],["farm",75,-10,W],["farm",75,-36,W]])
	c.garden("bamboo",-82,-6,25,48)
	c.garden("bamboo",-39,-45,13,44)
	c.garden("bamboo",-82,60,9,31)
	c.garden("bamboo",101,2,18,112)
	c.garden("tea",-96,9,13,57)
	c.garden("water",-29,81,66,24)
	c.line("willow",-89,86,-72,44,3.85)
	c.line("cedar",22,-78,100,-79,6.5,.93)
	c.tree("camphor",-29,-19,.96)
	c.tree("banyan",52,-47,1.12)
	c.tree("willow",-41,66,.91)

func pottery():
	c.paint(0,9,146,181,c.SOIL)
	c.paint(-51,0,72,10,c.PAVED)
	c.paint(41,9,71,111)
	lots([["kiln",-61,0,E,"红泥柴窑"],["farm",-63,36,E,"拉坯间"],["farm",-63,-36,E,"晾坯房"],
		["shop",-36,-49,E,"窑口瓷铺"],["noodle",-41,61,E,"炊烟小馆"],
		["warehouse",63,-36,W,"高岭土原料库"],["garage",41,16,W,"窑场车队"],
		["home",43,53,W,"窑边小院"],["arcade",41,79,W,"落灰茶室"],
		["courtyard",-71,95,E,"陶工大院"],["farm",-75,-77,E]])
	c.line("bamboo",-102,-111,-105,136,6.,1.1)
	c.line("camphor",18,37,17,114,2.9,.97)
	c.garden("orchard",89,66,41,89)
	c.garden("vegetable",-42,-104,36,19)
	c.garden("bamboo",34,-99,29,34)
	c.tree("banyan",-33,40,1.11)
	c.tree("camphor",49,-76,1.03)
	for j in 3:tiles(-37.,-14.-j*2.2,11-j*2)
	for j in 4:tiles(-46.,28.+j*2.3,9-j)

func tiles(x,z,count):
	var base=Vector3(x,0,z)
	c.reserve(c.center+Vector2(x,z),2.1)
	for n in 3:
		var y=.12+n*.36
		k.b(base+Vector3.UP*y,Vector3(2.862,.073,.92),"c3a27e","board")
		for i in count:
			var p=base+Vector3((i-(count-1)*.5)*.236,y+.134,.0)
			k.b(p,Vector3(.211,.19,.211),"d48b67","stucco","taper")
			k.b(p+Vector3.UP*.095,Vector3(.141,.019,.141),"d69c72","stucco","round")
			k.b(p+Vector3.UP*.107,Vector3(.119,.013,.119),"79412d","base","round")
	for s in [-1.,1.]:
		for t in [-1.,1.]:k.b(base+Vector3(1.36*s,.51,t*.43),Vector3(.059,1.02,.069),"966349","board")
	k.solid(base+Vector3.UP*.51,Vector3(2.88,1.02,.91))

func tide():
	c.paint(0,3,356,79)
	c.paint(0,76,335,43)
	c.paint(0,52,13,85)
	c.reserve(c.center+Vector2(.0,88.),8.)
	lots([["office",56,-48,0.,"潮汐引航站"],["mart",96,-35,0.,"港务便利店"],
		["clinic",-69,-39,0.,"海员卫生站"],["noodle",-101,-36,0.,"阿潮海鲜面"],["garage",-129,-46,0.,"航运修理处"],
		["warehouse",121,53,PI,"潮汐冷库"],["warehouse",-94,48,PI,"散货集栈"],
		["arcade",-46,41,PI,"灯船茶饮"],["arcade",-26,41,PI,"港口冰室"],
		["home",39,42,PI,"望潮小院"],["shop",69,42,PI,"五洋船具"]])
	for i in 4:
		c.lot("slab",-100+44*i,-103,.0)
	c.garden("coconut",-158,37,33,68,.0,{"spacing":10.5})
	c.line("coconut",-114,72,-47,72,2.81,1.08)
	c.line("coconut",59,73,137,75,2.1,.91)
	c.tree("banyan",17,-35,1.21)
	c.tree("coconut",3,36,.88)
	c.tree("camphor",-16,-43,1.13)
	for x in [-90.,-58.,-12.,48.,95.]:k.fixture(Vector3(x,0.,77.),1.,6.71)

func oyster():
	c.paint(0,2,231,60,c.SOIL)
	c.paint(8,64,184,56)
	c.paint(8,39,11,91)
	c.reserve(c.center+Vector2(8.,81.),9.)
	lots([["shop",-20,36,PI,"蚝排渔具"],["arcade",-47,37,PI,"海湾饭铺"],["mart",35,38,PI,"惠渔供销社"],
		["farm",62,37,PI],["farm",83,37,PI],["farm",-72,37,PI],
		["home",8,-37,0.,"红绳小屋"],["courtyard",42,-38,0.,"养殖互助社"],
		["garage",71,-35,0.,"舷外机维修"],["noodle",-58,-33,0.,"阿嫂捞面"]])
	for z in [-76.,-104.]:
		for i in 5:c.lot("farm",-56+i*26,z)
	c.garden("banana",-106,-77,22,67)
	c.garden("vegetable",91,-79,24,45)
	c.line("coconut",-91,68,-59,67,3.1,1.17)
	c.line("camphor",111,50,106,-86,5.,1.04)
	c.tree("banyan",-53,56,1.18)
	c.tree("banyan",-20,-32,1.01)
	c.tree("coconut",86,65,.96)
