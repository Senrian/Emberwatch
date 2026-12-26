extends RefCounted
const NAMES = ["混凝土路障","地刺带","哨戒炮","爆破雷"]
const COST = [20,15,65,18]
const LIFE = [680.0,999999.0,345.0,1.0]
const TIPS = ["拦截尸群，吸引攻击","持续伤害并减速","自动追踪射击，射程 28 米","触发后对周围 6 米造成爆炸伤害"]
var k
var g
var items = {}
var ghost
var focus = Vector3i.ZERO
var slot = 0
var legal = false
var target
var parts = []
var preview_mat
var bad_mat

func _init(game):
	g=game
	k=g.k
	preview_mat = k.uniform("59ffc68a",0,.5,0,true)
	bad_mat = k.uniform("f95c458a",0,.5,0,true)
	ghost = Node3D.new()
	g.add_child(ghost)
	ghost.visible=false
	rebuild()

func rebuild():
	for n in ghost.get_children():n.queue_free()
	parts = []
	parts.append(k.part(ghost,Vector3(0,.09,0),Vector3(2.94,.046,2.9),preview_mat))
	var size=[Vector3(2.89,1.48,.55),Vector3(2.75,.38,2.71),Vector3(1.21,2.15,1.21),Vector3(1.16,.21,1.16)][slot]
	parts.append(k.part(ghost,Vector3(0,size.y*.5,0),size,preview_mat))
	for n in parts:n.cast_shadow = 0

func coord(key):
	return g.DIR[key.x]*(85.0+key.z*3.0)+g.DIR[(key.x+1)%4]*key.y*3.0

func select(n):
	slot=posmod(n,4)
	rebuild()

func preview():
	ghost.visible = g.building and g.page==""
	if not ghost.visible:return
	var cam = g.cam
	var f = g.closest()
	var dir = -cam.global_basis.z
	var dst = cam.global_position + dir*clamp(cam.global_position.y/max(.01,-dir.y),2.0,21.0)
	var side = g.DIR[(f+1)%4]
	var row = clampi(roundi((dst.dot(g.DIR[f])-85.0)/3.0),0,6)
	var lane = clampi(roundi(dst.dot(side)/3.0),-2,2)
	focus = Vector3i(f,lane,row)
	ghost.position = coord(focus)
	ghost.rotation.y = -f*PI/2.0
	target = items.get(focus)
	legal = not target and (g.cheats[2] or g.scrap>=COST[slot])
	for n in parts:n.material_override = preview_mat if legal else bad_mat

func install(key,type,hp=-1.0):
	var root = Node3D.new()
	g.add_child(root)
	root.position = coord(key)
	root.rotation.y = -key.x*PI/2.0
	var c = k.uniform("465356",.62,.43)
	var dark = k.uniform("202b32",.6,.52)
	var gold = k.uniform("db9132",.43,.56)
	var led = k.uniform("3affc5",.05,.25,1.4)
	var rot = null
	match type:
		0:
			for s in [-1,1]:
				k.model("concrete_road_barrier_02",Vector3(.736*s,0,0),0,Vector3(.94,1.14,1.18),0,root)
				k.part(root,Vector3(s*.742,1.28,0),Vector3(1.43,.053,.285),dark)
				for j in 3:
					k.part(root,Vector3(.74*s+(j-1)*.34,1.32,0),Vector3(.16,.022,.29),gold,"box",Vector3(0,.26,0))
		1:
			for s in [-1,1]:
				k.part(root,Vector3(1.32*s,.09,0),Vector3(.16,.17,2.86),k.mats.rust)
				for j in [-1,0,1]:k.part(root,Vector3(1.32*s,.18,j*.92),Vector3(.18,.05,.23),gold)
			var edge=k.uniform("89897e",.69,.36)
			for z in 4:
				k.part(root,Vector3(0,.085,z*.71-1.06),Vector3(2.92,.15,.22),k.mats.rust)
				for x in 6:
					var spot=Vector3(x*.45-1.12,.31,z*.71-1.06)
					k.part(root,spot,Vector3(.14,.68,.12),edge,"cone",Vector3(-.52,0,.19*(1 if x%2 else -1)))
					k.part(root,spot+Vector3(.1,-.1,.11),Vector3(.097,.48,.08),c,"cone",Vector3(.64,0,0))
		2:
			k.model("portable_generator",Vector3.ZERO,0,Vector3.ONE*1.42,0,root)
			k.part(root,Vector3(0,1,0),Vector3(.49,1.47,.49),c,"pipe")
			k.part(root,Vector3(0,1.57,0),Vector3(1,.19,1),gold,"pipe")
			rot = Node3D.new()
			root.add_child(rot)
			rot.position.y=2.03
			k.model("ammo_box",Vector3(0,-.31,0),0,Vector3(6.4,3.6,3.8),0,rot)
			k.model("power_box_01",Vector3(0,-.07,.425),0,Vector3.ONE*.75,0,rot)
			k.part(rot,Vector3(0,.45,.0),Vector3(.69,.18,.73),dark)
			k.part(rot,Vector3(0,.46,0),Vector3(.53,.075,.79),led)
			for s in [-1,1]:
				k.part(rot,Vector3(.32*s,0,-.92),Vector3(.18,1.63,.18),dark,"round",Vector3(PI/2,0,0))
				k.part(rot,Vector3(.32*s,0,-1.52),Vector3(.21,.24,.21),gold,"pipe",Vector3(PI/2,0,0))
		3:
			k.part(root,Vector3(0,.12,0),Vector3(1.17,.23,1.17),dark,"pipe")
			k.part(root,Vector3(0,.26,0),Vector3(.91,.13,.91),gold,"pipe")
			k.part(root,Vector3(0,.35,0),Vector3(.21,.11,.21),k.uniform("ff2a0c",0,.5,2),"round")
	items[key] = {"node":root,"type":type,"hp":LIFE[type] if hp<0 else hp,"time":0.0,"rot":rot,"key":key,"p":root.position}
	return items[key]

func buy():
	preview()
	if target:
		if target.type in [0,2] and target.hp<LIFE[target.type]:
			if not g.spend(6):return
			target.hp = LIFE[target.type]
			g.notice("设施修复完毕")
			g.sound("place")
		else:g.notice("该位置已占用    X   回收")
		return
	if not g.spend(COST[slot]):return
	install(focus,slot)
	g.sound("place")
	g.notice(NAMES[slot]+"  部署完成",1.0)

func remove(key,refund=false):
	if not items.has(key):return
	var obj=items[key]
	if refund:
		if not g.cheats[2]:g.scrap+=int(COST[obj.type]*.8)
		g.notice("已回收  "+NAMES[obj.type])
	else:g.sparks(obj.p+Vector3.UP,"db9c54",7)
	obj.node.queue_free()
	items.erase(key)

func quick(front):
	var plan={}
	var price=0
	for l in [-1,0,1]:
		for r in [1,2,3]:
			if r==1 and l!=0:continue
			var key = Vector3i(front,l,r)
			if items.has(key):continue
			var n = [0,2,0,1][r]
			plan[key]=n
			price+=COST[n]
	if not price:
		g.notice("该门已部署整套防线")
		return
	if not g.spend(price):return
	for key in plan:install(key,plan[key])
	g.sound("place")
	g.notice(g.N[front]+"  已部署  %d  座防御设施"%plan.size())

func step(d):
	for a in items.values():
		if a.type!=2:continue
		a.time-=d
		if a.time>0:continue
		a.time=.13
		var zbest
		var near=28.0
		for z in g.swarm.live:
			if z.gate!=a.key.x or z.dist<82.3:continue
			var dist=z.pos.distance_to(a.p)
			if dist<near:
				near=dist
				zbest=z
		if not zbest:continue
		a.time=.49/(1+g.skills[2]*.13)
		var goal=zbest.pos+Vector3.UP*1.13
		a.rot.look_at(goal)
		g.tracer(a.rot.global_position-a.rot.global_basis.z*1.48,goal,"ffbd5d")
		g.sound("shot",-15,1.37,a.p)
		g.swarm.hit(zbest,21+g.skills[2]*6,false,true)
