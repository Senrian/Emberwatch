extends RefCounted
const VEGETABLE={
	"pakchoi":[preload("res://assets/east29_fields/pakchoi.res"),.417],
	"scallion":[preload("res://assets/east29_fields/scallion.res"),.373],
	"tomato":[preload("res://assets/east29_fields/tomato.res"),.826],
	"melon":[preload("res://assets/east29_fields/melon.res"),.949]
}
const TUNNEL=Vector2(7.,24.)
const HUT=Vector2(3.,4.)
const UP=Vector3.UP
var herbs={}
var tea:Mesh
var distant_tea:Mesh
var greenhouse:Mesh
var shed:Mesh

func _init(g):
	var garden=ShaderMaterial.new()
	garden.shader=preload("res://scripts/east29_crops_grove.gdshader")
	garden.set_shader_parameter("bark",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
	garden.set_shader_parameter("seams",preload("res://assets/models/tree_small_02_tree_small_02_branch_nor_gl.jpg"))
	garden.set_shader_parameter("moss",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	garden.set_shader_parameter("habit",7)
	garden.set_shader_parameter("reach",109.)
	g.climate(garden)
	var leaves=garden.duplicate()
	leaves.set_shader_parameter("pull",true)
	g.climate(leaves)
	for name in VEGETABLE:
		var mesh=VEGETABLE[name][0].duplicate()
		mesh.surface_set_material(0,leaves if name in ["scallion","pakchoi"] else garden)
		herbs[name]=mesh
	var bud=ShaderMaterial.new()
	bud.shader=preload("res://scripts/east29_crops_tea.gdshader")
	tea=preload("res://assets/garden29/camellia.res").duplicate()
	tea.surface_set_material(0,bud)
	g.climate(bud,true)
	var rows=ShaderMaterial.new()
	rows.shader=preload("res://scripts/east29_crops_distant_tea.gdshader")
	distant_tea=preload("res://assets/east29_fields/tea_cloud.res").duplicate()
	distant_tea.surface_set_material(0,rows)
	g.climate(rows)
	var frame=ShaderMaterial.new()
	frame.shader=preload("res://scripts/east29_crops_shed.gdshader")
	frame.set_shader_parameter("boards",preload("res://assets/bastion/medieval_wood_Diffuse.jpg"))
	frame.set_shader_parameter("patina",preload("res://assets/models/exterior_aircon_unit_exterior_aircon_unit_rusted_01_diff.jpg"))
	g.climate(frame)
	var film=ShaderMaterial.new()
	film.shader=preload("res://scripts/east29_crops_plastic.gdshader")
	film.set_shader_parameter("dew",preload("res://assets/north/snow_02_nor_gl.jpg"))
	g.climate(film)
	shed=preload("res://assets/east29_fields/shed.res").duplicate()
	shed.surface_set_material(0,frame)
	greenhouse=preload("res://assets/east29_fields/greenhouse.res").duplicate()
	greenhouse.surface_set_material(0,frame)
	greenhouse.surface_set_material(1,film)

func plot(g,plan):
	var tr:Transform3D=plan.frame
	var yaw=atan2(tr.basis.z.x,tr.basis.z.z)
	plan["produce"]=[]
	match plan.kind:
		"orchard":
			orchard(g,plan)
		"tea":
			plantation(g,plan,yaw)
		"vegetable":
			patch(g,plan,yaw)
		"shed","greenhouse":
			shelter(g,plan,yaw)

func orchard(g,plan):
	var s:Vector2=plan.size
	var nx=maxi(1,roundi(s.x/plan.opt.get("row",4.36)))
	var nz=maxi(1,roundi(s.y/plan.opt.get("spacing",3.67)))
	var stride=Vector2(s.x/nx,s.y/nz)
	var tr:Transform3D=plan.frame
	for i in nx:
		var x=(i+.5-nx*.5)*stride.x
		for j in nz:
			var z=(j+.5-nz*.5)*stride.y
			var p=tr*Vector3(x+g.r(-.117,.113),.0,z+g.r(-.086,.099))
			p.y=g.w.height(p.x,p.z)
			var spin=g.r(-PI,PI)
			var scale=g.r(.911,1.253)*plan.opt.get("scale",1.)
			if g.plants.tree(g,"mandarin",p,spin,scale,plan.opt):
				var point=g.point(plan,p,"mandarin")
				g.bind_crop(plan,point,g.plants.trees.mandarin)
				for k in 4:
					var q=p+Vector3.RIGHT.rotated(UP,k*2.4)*g.r(.27,.71)
					g.plants.tuft(g,q,spin,.71,true)

func plantation(g,plan,yaw:float):
	var s:Vector2=plan.size
	var tr:Transform3D=plan.frame
	var rows=maxi(1,roundi(s.x/plan.opt.get("row",1.94)))
	var count=maxi(1,roundi(s.y/.863))
	var phase=g.r(.0,TAU)
	var arc=minf(s.x*.083,plan.opt.get("bend",1.37))
	var pad=maxf(.21,s.x-2.*arc)
	var width=pad/rows
	var distant=[]
	var pigments=[]
	for u in range(0,rows,8):
		for v in range(0,count,16):
			var end=mini(rows,u+8)
			var last=mini(count,v+16)
			g.center=tr*Vector3((u+end-rows)*width*.5,.0,(v+last-count)*s.y/(2.*count))
			g.center.y=g.w.height(g.center.x,g.center.z)
			for j in range(v,last):
				var z=(j+.5-count*.5)*s.y/count
				var bend=sin(.109*z+phase)*arc
				var angle=yaw+atan(.109*arc*cos(.109*z+phase))
				for i in range(u,end):
					var x=(i+.5-.5*rows)*width+bend
					var p=tr*Vector3(x+g.r(-.093,.11),.0,z+g.r(-.077,.091))
					if not g.free_at(p,.57):continue
					var t=g.surface(p)
					if t.x*t.x+t.z*t.z>.937 or t.y< -7.76:continue
					p.y=t.y-.048
					var size=Vector3(g.r(1.08,1.27),g.r(.87,1.16),g.r(.86,1.21))*plan.opt.get("scale",1.)
					var tint=Color(g.r(.427,.919),g.rng.randf(),g.rng.randf(),1.)
					g.place(tea,p,angle+g.r(-.36,.31)+PI*((i+j)%2),size,166.,true,tint,t)
					var far:Transform3D=g.groups[tea][0][-1]
					far.origin=p-tr.origin
					distant.append(far)
					pigments.append(tint)
					if j%5==mini(2,count-1):
						var point=g.point(plan,p,"tea")
						g.bind_crop(plan,point,tea)
			g.emit("Tea")
	if not distant.is_empty():g.tea_rows(plan,distant,pigments)

func bed(g,plan,x:float,length:float,width:float,yaw:float,key:String,offset:float=.0):
	var tr:Transform3D=plan.frame
	var count=maxi(1,roundi(length/VEGETABLE[key][1]))
	var rows=2 if width>.916 and key in ["pakchoi","scallion"] else 1
	var parts=maxi(1,ceili(length/2.67))
	for j in parts:
		var p=tr*Vector3(x,.0,offset+(j+.5-parts*.5)*length/parts)
		if not g.free_at(p,.31):continue
		var t=g.surface(p)
		if t.y< -7.67 or t.x*t.x+t.z*t.z>.34:continue
		p.y=t.y-.021
		g.place(g.water.berm,p,yaw-PI*.5,Vector3(length/parts+.073,.166,width),136.,true,Color(g.r(.31,.79),g.rng.randf(),.0,1.),t)
	var width_in_plants=4 if rows>1 else 2
	var sites={}
	for i in rows:
		var slot=x+(i+.5-.5*rows)*width*.381
		for j in count:
			var z=offset+(j+.5-.5*count)*length/count
			var p=tr*Vector3(slot+g.r(-.019,.028),.0,z+g.r(-.031,.023))
			if not g.free_at(p,.18):continue
			p.y=g.w.height(p.x,p.z)
			if p.y< -7.67:continue
			p.y+=.109
			var spin=yaw+g.r(-PI,PI)
			var scale=g.r(.819,1.126)
			var height=.993 if key=="melon" else g.r(.891,1.096)
			var hue=Color(g.rng.randf(),g.rng.randf(),g.rng.randf(),1.)
			g.place(herbs[key],p,spin,Vector3(scale,height,scale),127.,true,hue)
			var batch=j/width_in_plants
			if not sites.has(batch):sites[batch]=g.point(plan,p,key)
			g.bind_crop(plan,sites[batch],herbs[key])

func patch(g,plan,yaw:float):
	var s:Vector2=plan.size
	var n=maxi(1,roundi(s.x/1.49))
	var names=["scallion","pakchoi","tomato","pakchoi"]
	var start=g.rng.randi_range(0,3)
	for i in n:
		var x=(i+.5-.5*n)*s.x/n
		var crop=plan.opt.get("crop",names[(i+start)%4])
		if not VEGETABLE.has(crop):crop="pakchoi"
		bed(g,plan,x,maxf(.32,s.y-.69),s.x/n*.782,yaw,crop)

func block(body:StaticBody3D,p:Vector3,size:Vector3,scale:Vector3):
	var box=BoxShape3D.new()
	box.size=size*scale
	var shape=CollisionShape3D.new()
	shape.position=p*scale
	shape.shape=box
	body.add_child(shape)

func structure(g,plan):
	var tunnel=plan.kind=="greenhouse"
	var s:Vector2=plan.size
	var sc=s/(TUNNEL if tunnel else HUT)
	var scale=Vector3(sc.x,1.,sc.y)
	var tr:Transform3D=plan.frame
	if plan.opt.get("solid",true):
		var body=StaticBody3D.new()
		body.transform=tr
		body.name="CropTunnel" if tunnel else "FarmHut"
		g.root.add_child(body)
		if tunnel:
			for side in [-1.,1.]:
				block(body,Vector3(3.413*side,.997,.0),Vector3(.177,2.26,24.),scale)
				block(body,Vector3(2.231*side,1.23,12.),Vector3(2.55,2.76,.117),scale)
			block(body,Vector3(.0,1.254,-12.),Vector3(7.,2.67,.117),scale)
			block(body,Vector3(.0,3.09,.0),Vector3(6.8,.16,24.),scale)
		else:
			for side in [-1.,1.]:
				block(body,Vector3(1.47*side,1.12,.0),Vector3(.104,2.51,4.),scale)
				block(body,Vector3(1.109*side,1.177,2.),Vector3(.819,2.56,.119),scale)
			block(body,Vector3(.0,1.183,-2.),Vector3(3.,2.58,.116),scale)
			block(body,Vector3(.0,2.467,.0),Vector3(3.29,.159,4.43),scale)
			block(body,Vector3(.0,.407,-1.503),Vector3(2.57,.89,.77),scale)

func shelter(g,plan,yaw:float):
	var tunnel=plan.kind=="greenhouse"
	var s:Vector2=plan.size
	var sc=s/(TUNNEL if tunnel else HUT)
	var scale=Vector3(sc.x,1.,sc.y)
	var tr:Transform3D=plan.frame
	var tint=Color(g.rng.randf(),g.rng.randf(),g.rng.randf(),1.)
	g.place(greenhouse if tunnel else shed,tr.origin,yaw,scale,391.,true,tint)
	g.point(plan,tr*Vector3(.0,.0,s.y*.5+.338),"entry")
	structure(g,plan)
	if tunnel:
		for x in [-2.19,-1.19,1.19,2.19]:
			var key="melon" if absf(x)>1.8 else "tomato"
			if VEGETABLE.has(plan.opt.get("crop","")):key=plan.opt.crop
			bed(g,plan,x*sc.x,s.y*.923,.881*sc.x,yaw,key)
	else:
		g.point(plan,tr*Vector3(.0,.89,-1.29),"bench")
	for side in [-1.,1.]:
		for j in maxi(4,roundi(s.y*.51)):
			var p=tr*Vector3(side*(s.x*.5+g.r(.12,.37)),.0,g.r(-.487,.49)*s.y)
			g.plants.tuft(g,p,yaw,.694,true)
