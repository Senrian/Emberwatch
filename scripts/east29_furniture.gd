extends "res://scripts/east29_buildings.gd"
# Grouped static fixtures. The returned node is a physical owner, while
# rendering is shared within a small cell. Use remove_lot() to move it.
const FIXTURES=preload("res://scripts/east29_structures_street_data.gd")
const LABELS={
	"laundry":["阳台晾衣架"],"recycling":["生活垃圾分类投放点","垃圾分类收集点"],
	"bottles":["旧瓶筐"],"pallet":["货运托盘"],"repair":["打气补胎","便民修车点"],"folding":["街边折叠椅"],
	"bike":["共享单车"],"trike":["电动货运三轮车"],"van":["厢式小货车"],
	"tea":["藤椅茶桌"],"xiangqi":["街头象棋"],"weiqi":["石桌围棋"],
	"dining":["夜市小桌"],"grill":["巷尾炭烤","老桥烧烤","海风烤串"],
	"produce":["新鲜蔬果","塘边时蔬","自家菜园"],
	"locker":["便民快递柜","邻里驿站"],"freezer":["冰棒  雪糕","冰凉饮品"],
	"drying":["摊青竹匾"],"fish":["渔家晒场"],"sorting":["水产分拣台"],
	"beach":["救生瞭望椅"],"tractor":["插秧机"],"forklift":["港口叉车"],
	"timber":["原木堆场"],"logger":["林场运材车"],"booth":["交通服务亭","社区警务亭"]
}

# Keep the service name and layout in the placement data. Product
# names here refer to the four shallow chalkboards on the counter.
const MARKET_TAGS=[
	["黄瓜","番茄","蜜橘","青菜"],
	["金柑","鲜橙","蜜橘","香柚"],
	["椰青","椰皇","椰肉","椰汁"],
	["豆沙","芝麻","蛋黄","艾草"],
	["新米","小米","红豆","绿豆"]
]

func _inventory(title:String)->int:
	if title.contains("椰"):return 2
	if title.contains("青团"):return 3
	if title.contains("新米") or title.contains("山货"):return 4
	for word in ["果篮","水果","鲜果","金柑","鲜橙","蜜柚"]:
		if title.contains(word):return 1
	return 0

func _init(g,parent:Node3D):
	super(g,parent)
	space.name="EastFurniture"

func _data():
	return FIXTURES

func _names()->Dictionary:
	return LABELS

func _sector_size()->float:
	return 34.

func _far_range(kind:String)->float:
	return 188. if kind in ["tractor","logger","van","booth","trike","forklift","beach","timber"] else 126.

func _mid_range(kind:String)->float:
	return 94. if kind in ["logger","booth","van","timber","beach"] else 73.

func _near_range(kind:String)->float:
	return 43. if kind in ["tractor","fish","logger","beach","booth"] else 36.

func spec(kind:String,variant:int=-1)->Dictionary:
	var info=super(kind,variant)
	if info.is_empty():return info
	match kind:
		"xiangqi","weiqi":
			info.board=Vector3(.0,.826,.0)
			info.seats=[Vector3(-.934,.478,.0),Vector3(.934,.478,.0)]
		"tea":
			info.seats=[Vector3(-1.026,.526,.0),Vector3(1.026,.526,.0)]
		"beach":info.lookout=Vector3(-.493,2.219,.0)
		"folding":info.seats=[Vector3(-1.033,.462,0),Vector3(-.361,.462,0),Vector3(.317,.462,0)]
		"bike":info.saddle=Vector3(0.,.891,-.199)
	return info

func place(kind:String,center:Vector3,yaw:float=0.,variant:int=0,shop_name:String="")->Node3D:
	if closed or not _data().BOXES.has(kind):return null
	var tr=Transform3D(Basis(Vector3.UP,yaw),center)
	var inventory=_inventory(shop_name) if kind=="produce" else 0
	var model="produce_v"+str(inventory) if inventory>0 else ""
	var id=_register(kind,tr,variant,model)
	var node=StaticBody3D.new()
	node.name=kind+"_"+str(id)
	node.transform=tr
	node.set_meta("east_lot",id)
	node.set_meta("east_kind",kind)
	node.set_meta("east_variant",variant)
	space.add_child(node)
	records[id].node=node
	_physical(node,kind,kind)
	var info=_data().SITES[kind]
	if info.sign_width>0.:
		var title=default_name(kind,variant) if shop_name.is_empty() else shop_name
		_plate(node,info.sign,title,minf(info.letter_height,info.sign_width/maxi(1,title.length())),33.,"fff3d4")
	if kind=="produce":
		var crops=MARKET_TAGS[inventory]
		for i in crops.size():
			_plate(node,Vector3((float(i)-1.5)*.648,1.069,.897),crops[i],.085,11.,"fff9dc")
	if kind=="recycling":
		var tags=["厨余垃圾","可回收物","有害垃圾","其他垃圾"]
		for i in tags.size():
			_plate(node,Vector3((float(i)-1.5)*.851,1.733,-.38),tags[i],.086,12.,"fff9db")
	return node

func _piece(holder,layer,kind,prefix):
	var key=prefix+["_far","_mid","_near"][layer]
	var piece=MultiMeshInstance3D.new()
	piece.name=["Silhouette","Body","Fittings"][layer]
	piece.material_override=skin
	piece.visibility_range_end=[_far_range(kind),_mid_range(kind),_near_range(kind)][layer]
	piece.visibility_range_end_margin=[12.,7.,5.][layer]
	if layer==2:
		piece.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(piece)
	var mm=MultiMesh.new()
	mm.mesh=_mesh(key)
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	piece.multimesh=mm
	return piece

func flush():
	if closed or not is_instance_valid(space):return
	waiting=false
	for key in dirty:
		var group=groups[key]
		var count=group.items.size()
		var holder=group.node
		if count==0:
			if is_instance_valid(holder):holder.queue_free()
			groups.erase(key)
			continue
		if not is_instance_valid(holder):
			holder=Node3D.new()
			holder.name=key
			holder.position=group.center
			space.add_child(holder)
			group.node=holder
			for layer in 3:_piece(holder,layer,group.kind,group.prefix)
		var poses=[]
		var colours=[]
		for id in group.items:
			var tr=group.items[id]
			tr.origin-=group.center
			poses.append(tr)
			colours.append(Color(float(posmod(records[id].variation,6)),0.,0.,1.))
		for piece in holder.get_children():
			var mm=piece.multimesh
			mm.instance_count=count
			var box=mm.mesh.get_aabb()
			var bounds=AABB()
			for i in count:
				mm.set_instance_transform(i,poses[i])
				mm.set_instance_custom_data(i,colours[i])
				var here=poses[i]*box
				bounds=here if i==0 else bounds.merge(here)
			mm.custom_aabb=bounds
	dirty.clear()
