extends RefCounted
# Stable inventory keys. This side bag survives a trip between regions,
# independently of the city's fourteen-slot field pack. Non-food trades
# send the worker home with a share from the local larder.
enum { FLOUR, ONION, FISH, KELP, HONEY, LOTUS, EGG, MUSHROOM, TEA, SALT, TOMATO, TOFU, RICE, GREENS }
const FOODS=["麦粉","小葱","鲜鱼","海带","桂花蜜","莲藕","鸡蛋","香菇","茶叶","海盐","番茄","豆腐","大米","青菜"]
const KEYS=["flour","onion","fish","kelp","honey","lotus","egg","mushroom","tea","salt","tomato","tofu","rice","greens"]
const PLACES=[
	[2,11,14,22,23,39],
	[13,24,32,43],
	[4,17,37,42,52,102],
	[5,16,26,48,49,101],
	[6,30,41,47,55],
	[25,31,56],
	[1,15,28,29,33,46],
	[3,10,38,36],
	[8,19,44,27],
	[7,18,50,57,103],
	[9,40,21],
	[12,35,45],
	[34,54,53],
	[51,20],
]
# Restores describe a whole helping. A hot dish uses the existing warmth
# timer. Endurance and slow recovery effects share a single meal slot.
const DISHES=[
	{
		"name":"葱油饼","need":[FLOUR,ONION],"prep":"擀葱油面","cuts":4,
		"fire":"翻面","plate":"切开装盘","heat":1.97,"target":.654,
		"hint":"抹上葱油，卷起再擀开。饼子起了层才酥。",
		"full":48,"water":6,"energy":23,"warm":0,"length":96,"pace":2.1,"heal":.0
	},
	{
		"name":"海带豆腐汤","need":[KELP,TOFU],"prep":"切海带","cuts":3,
		"fire":"撇沫","plate":"把汤盛进碗里","heat":2.174,"target":.557,
		"hint":"汤快滚时轻轻下豆腐，别把嫩豆腐搅碎了。",
		"full":38,"water":39,"energy":12,"warm":188,"length":90,"pace":.0,"heal":.127
	},
	{
		"name":"桂花蜜藕","need":[LOTUS,HONEY],"prep":"切藕片","cuts":3,
		"fire":"收糖汁","plate":"淋桂花蜜","heat":2.152,"target":.714,
		"hint":"藕片焖到透亮，再让桂花蜜顺着孔隙流进去。",
		"full":29,"water":21,"energy":18,"warm":0,"length":81,"pace":.0,"heal":.286
	},
	{
		"name":"番茄炒蛋","need":[TOMATO,EGG],"prep":"切番茄","cuts":4,
		"fire":"倒入滑蛋","plate":"翻匀出锅","heat":2.323,"target":.727,
		"hint":"鸡蛋先滑熟盛出。番茄炒出红汁，再倒回去。",
		"full":66,"water":4,"energy":26,"warm":166,"length":137,"pace":1.51,"heal":.0
	},
	{
		"name":"香菇青菜面","need":[MUSHROOM,GREENS,FLOUR],"prep":"切面条","cuts":5,
		"fire":"挑散面条","plate":"添一勺菌汤","heat":1.893,"target":.574,
		"hint":"先煨出菇香，再下面，最后烫两棵小青菜。",
		"full":57,"water":27,"energy":18,"warm":132,"length":128,"pace":.0,"heal":.164
	},
	{
		"name":"龙井蜜茶","need":[TEA,HONEY],"prep":"拢茶叶","cuts":2,
		"fire":"离火","plate":"化开一勺蜂蜜","heat":1.738,"target":.489,
		"hint":"茶汤离火，等蒸汽散去一些再调蜜。",
		"full":11,"water":52,"energy":39,"warm":267,"length":80,"pace":1.43,"heal":.0
	},
	{
		"name":"椒盐小黄鱼","need":[FISH,SALT],"prep":"鱼身划刀","cuts":3,
		"fire":"翻鱼","plate":"撒上椒盐","heat":1.853,"target":.619,
		"hint":"贴锅煎到鱼皮金黄，临起锅再撒椒盐。",
		"full":56,"water":0,"energy":17,"warm":65,"length":109,"pace":.0,"heal":.241
	},
	{
		"name":"蛋炒饭","need":[RICE,EGG],"prep":"打散蛋液","cuts":3,
		"fire":"颠锅","plate":"扣碗装盘","heat":1.803,"target":.681,
		"hint":"把凉饭拨松。趁蛋液还嫩，一下锅就炒散。",
		"full":55,"water":3,"energy":32,"warm":0,"length":151,"pace":2.67,"heal":.0
	}
]

static func ingredient(key):
	if key is int:return key if key>=0 and key<FOODS.size() else -1
	if key is String or key is StringName:
		var token=str(key)
		var i=KEYS.find(token)
		return i if i>=0 else FOODS.find(token)
	return -1

static func produce(id):
	for i in PLACES.size():
		if PLACES[i].has(id):return i
	return -1

static func effect(dish):
	var label="脚力" if dish.pace>.0 else "恢复"
	var text=label+" %d 秒"%dish.length
	if dish.warm>0:text+="  ·  御寒 %d 秒"%dish.warm
	return text
