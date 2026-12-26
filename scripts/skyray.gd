extends RefCounted
# A slow migration over the settlement. Geometry is authored in local space
# so each animal banks independently while the fins propagate a travelling wave.
var w
var g
var flock=[]
var time=0.
var seen=false
var focus=0.
var pointed=false
var active=false
var seen_today=-1
var call_wait=0.
var landmark

func _init(world):
	w=world
	g=w.g
	var mesh=make_body()
	for i in 3:
		var root=Node3D.new()
		root.visible=false
		w.root.add_child(root)
		var mat=ShaderMaterial.new()
		mat.shader=load("res://scripts/sky_ray.gdshader")
		mat.set_shader_parameter("rim",Color(["6cdce9","a5d7ff","a0e6cc"][i]))
		var body=MeshInstance3D.new()
		body.mesh=mesh
		body.material_override=mat
		body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.extra_cull_margin=3.2
		root.add_child(body)
		for s in [-1,1]:
			var fin=g.k.part(root,Vector3(.55*s,-.06,-1.59),Vector3(.28,.252,1.31),g.k.uniform("356474",.21,.34,.42),"ball",Vector3(-.23,-s*.23,0))
			fin.cast_shadow=0
			g.k.part(root,Vector3(s*.61,-.107,-1.22),Vector3(.121,.143,.144),g.k.uniform("ffc569",.05,.26,2.24),"ball").cast_shadow=0
		flock.append([root,mat])
	landmark=w.hearth.center

func make_body():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1.,-1.]:
		for ix in 58:
			for iz in 19:
				for pt in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
					var u=(ix+pt.x)/58.
					var v=(iz+pt.y)/19.
					var a=absf(2.*u-1.)
					var z=-1.62+2.95*pow(a,.86)+(3.48-3.46*pow(a,.94))*v
					var h=sin(PI*v)*(.32*exp(-a*a*18.)+.13*(1.-a))
					st.set_uv(Vector2(u,v))
					st.set_normal(Vector3((u-.5)*.32,side,-.32*cos(v*PI)).normalized())
					st.add_vertex(Vector3(4.41*(2.*u-1.),side*h,z))
	for i in 26:
		for j in 8:
			for p in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var t=(i+p.x)/26.
				var a=(j+p.y)*TAU/8.
				var n=Vector3(cos(a),sin(a),0.)
				st.set_normal(n)
				st.set_uv(Vector2(t,.008))
				st.add_vertex(Vector3(0,0,1.58+5.98*t)+n*(.125-.119*t))
	st.index()
	return st.commit()

func tick(dt):
	var p=g.player.position
	var above=w.hour>=18.75 or w.hour<5.4
	var close=p.distance_to(landmark)<172.
	active=above and close
	pointed=false
	if not active:
		for a in flock:a[0].visible=false
		focus=0.
		return
	time+=dt
	call_wait-=dt
	if call_wait<=0.:
		g.sound("ping",-19,.41,p+Vector3.UP*9.)
		call_wait=29.
	for i in 3:
		var node=flock[i][0]
		node.visible=true
		var phase=time*.149-.38*i
		var size=[1.42,.93,.78][i]
		var path=Vector3(40.*sin(phase),22.+3.6*i+3.51*cos(phase*2.37),-7.-28.*cos(phase)+7.*i)
		var velocity=Vector3(40.*cos(phase),-8.32*sin(phase*2.37),28.*sin(phase))
		var basis=Basis.looking_at(velocity.normalized(),Vector3.UP).rotated(velocity.normalized(),.21+.16*sin(phase*2.))
		node.transform=Transform3D(basis.scaled_local(Vector3.ONE*size),landmark+path)
		flock[i][1].set_shader_parameter("clock",time*(1.+i*.09)+2.*i)
		if w.binoculars:
			var delta=node.global_position-g.cam.global_position
			if delta.normalized().dot(-g.cam.global_basis.z)>.994 and not g.ray(g.cam.global_position,delta.normalized(),delta.length()-.1):
				pointed=true
	if not w.binoculars:focus=0.
	focus=move_toward(focus,1. if pointed else 0.,dt*(1.45 if pointed else 2.))
	if focus>=1. and seen_today!=w.night_count:
		seen_today=w.night_count
		if not seen:
			seen=true
			g.points(100)
			g.skill_pts+=1
			g.notice("北境手记   /   星潮鳐     +100 经验    +1 技能点",4.5)
			g.save()
		else:g.notice("星潮鳐    /    它们借着夜风越过雪松镇",3.7)
		g.sound("ping",-8,.55)

func draw(u):
	if not active:return
	if w.binoculars and focus>.0:
		u.box(626,612,348,62,Color("071921db"))
		u.txt("星 潮 鳐    /    "+("已收录" if seen else "保持观察"),800,644,18,u.GREEN,u.cn,1)
		u.bar(647,658,306,4,focus,u.GREEN)
	elif not seen and not w.hearth.inside(g.player.position) and w.hearth.hot=="":
		u.txt("天空传来长鸣    ·    N  举起望远镜观察星潮鳐",800,151,17,u.GREEN,u.cn,1,true)
