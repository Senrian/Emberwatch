extends RefCounted

const BUNCH=[
	[preload("res://assets/garden29/maple_tips.res"),preload("res://assets/garden29/maple_litter.res"),preload("res://assets/garden29/maple_drift.res")],
	[preload("res://assets/garden29/pear_tips.res"),preload("res://assets/garden29/pear_litter.res"),preload("res://assets/garden29/pear_drift.res")]
]
# Stations surveyed along the existing curved road, from west to east.
const WAY=[
	Vector2(2403,-888),Vector2(2421,-869),Vector2(2441,-850),
	Vector2(2461,-830),Vector2(2482,-810),Vector2(2502,-789),
	Vector2(2521,-768),Vector2(2538,-745),Vector2(2553,-722),
	Vector2(2566,-699)
]
var sprays=[[],[]]

func _init(g):
	for index in 2:
		var tree=g.palette[g.PEAR if index else g.MAPLE]
		var mat=tree.surface_get_material(1)
		var texture=mat.get_shader_parameter("foliage")
		mat.shader=preload("res://scripts/garden29_canopy.gdshader")
		mat.set_shader_parameter("foliage",texture)
		mat.set_shader_parameter("blossom",index==1)
		for stage in 3:
			var mesh=BUNCH[index][stage].duplicate()
			var material=ShaderMaterial.new()
			material.shader=preload("res://scripts/garden29_petals.gdshader")
			material.set_shader_parameter("stage",stage)
			material.set_shader_parameter("blossom",index==1)
			g.wood.climates.append(material)
			if stage==1:g.floor_layer.kit.soft.append(material)
			mesh.surface_set_material(0,material)
			sprays[index].append(mesh)

func scatter(g):
	match g.id:
		40:
			maple_road(g)
			court(g,Vector3(2508.,0.,-837.),Vector3(2497.,0.,-808.),g.MAPLE,5,4.98)
		8,27:
			var along=g.bearing.basis.z
			court(g,g.center-along*23.,g.center+along*17.,g.MAPLE,7,4.7)
		6,25,30:
			var slope=g.bearing.basis.x
			var nest=g.center+g.bearing.basis.z*3.3
			court(g,nest-slope*18.,nest+slope*14.,g.PEAR,6,3.6)
		54,55:
			var start=g.center
			court(g,start-g.bearing.basis.z*8.,start+g.bearing.basis.z*7.,g.PEAR if g.id==55 else g.MAPLE,3,3.86)

func maple_road(g):
	for index in WAY.size()-1:
		var a=Vector3(WAY[index].x,0.,WAY[index].y)
		var b=Vector3(WAY[index+1].x,0.,WAY[index+1].y)
		var side=(a-b).normalized().cross(Vector3.UP)
		g.center=a.lerp(b,.5)
		g.center.y=g._surface(g.center).y
		for direction in [-1.,1.]:
			var outward=side*direction
			for i in 4:
				var pt=a.lerp(b,(i+g._r(.16,.74))/4.)
				var root=pt+outward*g._r(6.37,7.46)
				if not g._open(root,1.32):root+=outward*1.56
				if not g._open(root,1.16) or not g._spacing(root,3.91):continue
				var slope=g._surface(root)
				if slope.x*slope.x+slope.z*slope.z>.49:continue
				root.y=slope.y
				if absf(slope.y-g._surface(pt).y)>2.29:continue
				var age=g._r(.043,.83) if i<3 else g._r(.679,1.063)
				var rise=g._r(.81,.974)
				var tint=Color(age,.42,g.rng.randf(),1.)
				var wide=g._r(.824,1.17)
				tree(g,g.MAPLE,root,g._r(-PI,PI),wide,rise,-outward*g._r(.121,.252),tint)
				var leaf=pt+outward*3.69
				for j in 16:
					var drift=leaf+outward*g._r(-.76,1.49)
					drift+=side.cross(Vector3.UP)*g._r(-3.7,3.7)
					litter(g,0,drift,tint)
		g._finish("VermilionRoad")

func court(g,a:Vector3,b:Vector3,kind:int,count:int,width:float):
	var along=(b-a).normalized()
	var across=along.cross(Vector3.UP)
	g.center=a.lerp(b,.5)
	g.center.y=g._surface(g.center).y
	for i in count:
		var track=a.lerp(b,float(i)/(count-1))
		for side in [-1.,1.]:
			var root=track+across*side*(width+g._r(-.73,.81))+along*g._r(-1.41,1.4)
			if not g._open(root,1.41) or not g._spacing(root,3.82):continue
			var slope=g._surface(root)
			if slope.y< -6.9 or slope.x*slope.x+slope.z*slope.z>.34:continue
			root.y=slope.y
			var age=g._r(.15,.91)
			var tint=Color(age,.47,g.rng.randf(),1.)
			var size=g._r(.46,.64) if kind==g.PEAR else g._r(.57,.859)
			tree(g,kind,root,g._r(-PI,PI),size,size*g._r(.89,1.13),-across*side*g._r(.073,.224),tint)
	g._finish("Orchard")

func tree(g,kind:int,p:Vector3,angle:float,wide:float,rise:float,lean:Vector3,tint:Color):
	var tree_root=p-Vector3.UP*.133
	g._put(g.palette[kind],tree_root,angle,wide,rise,330.,true,Vector3.ZERO,tint,lean)
	g._collider(p,wide*(1.+lean.length()*.41),false)
	if kind!=g.MAPLE and kind!=g.PEAR:return
	var index=1 if kind==g.PEAR else 0
	g._put(sprays[index][0],tree_root,angle,wide,rise,47.,false,Vector3.ZERO,tint,lean)
	for j in 18:
		var drift=Vector3.RIGHT.rotated(Vector3.UP,2.39996*j)*g._r(.74,4.37)*wide
		var landing=p+drift+lean*3.
		if j%2==0:litter(g,index,landing,tint)
		if not g._open(landing,.07):continue
		landing.y=g._surface(landing).y
		var rgb=Color(tint.r,g.rng.randf(),g.rng.randf(),1.)
		var size=g._r(.69,1.21) if index==0 else g._r(.91,1.67)
		g._put(sprays[index][2],landing,g._r(.0,TAU),size,size,74.,false,Vector3.ZERO,rgb)

func litter(g,index:int,pos:Vector3,tint:Color):
	var slope=g._surface(pos)
	if slope.x*slope.x+slope.z*slope.z>.39 or slope.y< -6.99:return
	pos.y=slope.y+.014
	var tone=Color(clampf(tint.r+g._r(-.15,.19),.01,1.),g.rng.randf(),g.rng.randf(),1.)
	var size=g._r(.69,1.68)
	g._put(sprays[index][1],pos,g._r(.0,TAU),size,size,85.,false,slope,tone)
