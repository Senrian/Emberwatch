extends RefCounted
# Facades for the original playable Wayfarer rooms. Keep all interaction
# nodes, ledger IDs, furnished window apertures and collision intact.
# Use .new(world, houses) after all lodges have been registered. With a
# shared house palette, houses.step(dt) handles the porch weather too.
const Houses=preload("res://scripts/hamlet_houses.gd")
const PROFILES={
	1:["timber"],2:["meadow"],3:["quarry"],
	4:["port","timber","port"],5:["port"],
	6:["quarry","meadow","onsen","timber","kiln"],
	7:["port"],8:["timber","onsen"],9:["quarry"],10:["timber","meadow"],
	11:["spruce","frost","frost"],13:["frost"],17:["port"],18:["port"],
	35:["frost"],36:["spruce"],37:["spruce"],38:["frost"],39:["pass"],
	40:["onsen"],41:["meadow"],42:["port"],43:["spruce"],
	44:["onsen"],45:["frost"],46:["pass"],47:["meadow"],
	48:["port"],49:["port"],50:["kiln"]
}
const FINISH={
	"timber":["8c4430","5d794d"],"spruce":["a44935","407984"],
	"quarry":["477683","815331"],"meadow":["b34638","5d7750"],
	"onsen":["773628","93623b"],"port":["8fb9bf","789aa9","e7d5b1"],
	"pass":["9f372c"],"kiln":["ac5432"],"frost":["517989","ac422f"]
}
var w
var houses
var independent=false
var homes=[]
var timber
var piling

func _init(world,shared=null):
	w=world
	independent=shared==null
	houses=Houses.new(w,false) if independent else shared
	var seen={}
	for lodge in w.places.lodges:
		var id=lodge.site
		var order=seen.get(id,0)
		seen[id]=order+1
		var profiles=PROFILES.get(id,["timber"])
		var key=profiles[order%profiles.size()]
		_fit(lodge.tr,id,key,order)

func _fit(tr,id,style,order):
	var options=FINISH[style]
	var paint=houses._paint(Color(options[(id+order)%options.size()]))
	var name="inn_"+style
	var shell=houses._asset(name,paint,tr,false)
	var detail=houses._asset(name,paint,tr,true)
	shell.name="InnShell"
	detail.name="InnJoinery"
	shell.visibility_range_end=321.
	detail.visibility_range_end=64.
	if style=="port":_piles(tr)
	homes.append({"id":id,"order":order,"style":name,"tr":tr,"mesh":shell,"detail":detail,
		"extent":Vector2(4.25,3.41),"door":tr*Vector3(0.,.177,3.217),
		"lamp":tr*Vector3(.0,2.72,3.714),"smoke":tr*Vector3(-2.67,7.367,-1.68)})

func _piles(tr):
	# A visual skirt along the outer wall, below the existing room and
	# away from the entrance ramp. Fit each timber to its own bank height.
	if not piling:
		piling=CylinderMesh.new()
		piling.top_radius=.119
		piling.bottom_radius=.137
		piling.height=1.
		piling.radial_segments=9
		timber=houses.catalog.oak
	var posts=MultiMesh.new()
	posts.transform_format=MultiMesh.TRANSFORM_3D
	posts.mesh=piling
	posts.use_colors=true
	posts.instance_count=10
	var i=0
	for s in [-1.,1.]:
		for point in [Vector2(4.358*s,-3.14),Vector2(4.358*s,.0),Vector2(4.358*s,3.144),
				Vector2(s*2.21,-3.479),Vector2(s*3.928,3.475)]:
			var at=tr*Vector3(point.x,0.,point.y)
			var lower=minf(-.271,w.height(at.x,at.z)-tr.origin.y-.163)
			var h=.649-lower
			var b=Basis.IDENTITY.scaled_local(Vector3(1.,h,1.))
			posts.set_instance_transform(i,Transform3D(b,Vector3(point.x,.649-.5*h,point.y)))
			posts.set_instance_color(i,Color("af815b"))
			i+=1
	var item=MultiMeshInstance3D.new()
	item.name="HarbourPiles"
	item.transform=tr
	item.multimesh=posts
	item.material_override=timber
	item.visibility_range_end=121.
	item.visibility_range_end_margin=13.
	w.root.add_child(item)

func step(dt):
	if independent:houses.step(dt)
