extends SceneTree
var wood:SurfaceTool
var foliage:SurfaceTool
var rng=RandomNumberGenerator.new()
var species=0
var up=Vector3.UP
func _initialize():call_deferred("run")
func point(st,v,n,c,uv):
	st.set_color(c)
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(v)
func twig(a,b,ra,rb,sides):
	var stem=b-a
	var dir=stem.normalized()
	var start=dir.cross(Vector3.FORWARD).normalized()
	if start.length_squared()<.01:start=dir.cross(Vector3.RIGHT).normalized()
	var base=a.y*.42
	for n in sides:
		var left=start.rotated(dir,TAU*n/sides)
		var right=start.rotated(dir,TAU*(n+1)/sides)
		for id in [0,1,2,2,1,3]:
			var d=left if id<2 else right
			var t=id%2
			var uv=Vector2((n+(1 if id>=2 else 0))*1./sides,base+t*stem.length()*.51)
			point(wood,(b+d*rb if t else a+d*ra),d,Color.WHITE,uv)
func leaf(a,end,width,angle,shade):
	var dir=end-a
	var side=dir.cross(Vector3.UP).normalized()
	if side.length_squared()<.01:side=Vector3.RIGHT
	side=side.rotated(dir.normalized(),angle)*width*.5
	var outward=Vector3(a.x,.5,a.z).normalized()
	var c=Color(shade,shade,shade,1.)
	for i in [0,2,1,2,3,1]:
		var s=1 if i%2 else -1
		var t=1 if i>=2 else 0
		var pos=(end if t else a)+s*side
		var normal=(outward+.55*up+.41*dir.normalized()+side.normalized()*.4*s).normalized()
		point(foliage,pos,normal,c,Vector2(i%2,1-t))
func tree(type):
	rng.seed=871+type
	species=type
	var conifer=type in [0,3]
	var tall=[16.,10.5,13.,13.2][type]
	var rad=[.34,.28,.26,.27][type]
	var broad=[3.9,4.9,3.77,3.7][type]
	wood=SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	foliage=SurfaceTool.new()
	foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cnt=96 if conifer else 32
	var last=Vector3.DOWN*.27
	var stride=2.39996
	var lean=Vector3(.21,0,-.24)*rng.randf_range(.5,2.4)
	for i in cnt+1:
		var age=float(i)/cnt
		var p=lean*age*age+up*tall*age
		if i%4==0:
			var r=rad*pow(1.01-age,.76)
			twig(last,p,r*(1.67 if i==0 else 1.11),r,9 if i<cnt*.48 else 6)
			last=p
		if age<(.179 if conifer else .27):continue
		var out=Vector3.FORWARD.rotated(up,i*stride+rng.randf_range(-.22,.22))
		var reach=broad*(1.06-age)**.66 if conifer else broad*pow(sin((age-.13)*PI),.83)
		reach*=rng.randf_range(.81,1.2)
		var angle=lerpf(-.51,.9,age) if conifer else .7+rng.randf_range(-.4,.5)
		var a=p
		for j in 4:
			var t=(j+1)*.25
			var q=p+reach*(out*t+up*(angle*t+(.28 if conifer else -.13)*t*t))
			q+=out.cross(up)*sin(i*2+j)*.13
			var r=.051 if conifer else .117
			twig(a,q,r*(1.25-t)*(1.-age*.6),r*(1.06-t)*(1.-age*.6),4)
			a=q
			for side in [-1,1]:
				var spray=out.rotated(up,side*(.99-t*.44))*rng.randf_range(.65,1.13)
				var tip=q+spray*(.31+.18*(1.-age))*reach+up*rng.randf_range(-.15,.31)
				if conifer:
					var size=rng.randf_range(.79,1.29)*(1.42-.53*age)
					var v=q+spray*size+up*(angle*size-.36)
					leaf(q-out*.31,v,size*1.1,rng.randf_range(.13,1.47),rng.randf_range(.45,.98))
					leaf(q-out*.38,v+up*.35,size*1.29,rng.randf_range(-1.37,-.32),rng.randf_range(.6,1.))
				else:
					twig(q,tip,.035,.011,3)
					for n in 5:
						var l=tip.lerp(q,.24*n)
						var d=spray.rotated(up,n*2.42)*rng.randf_range(.56,1.01)+up*rng.randf_range(-.64,1.06)
						var size=rng.randf_range(1.12,1.72)
						leaf(l,l+d*size,size,rng.randf_range(-1.24,1.35),rng.randf_range(.45,.99))
		if conifer:
			for j in 2:leaf(a-out*.64,a+out*.58+up*.43,1.39,j*1.34,.88)
	var trunk=StandardMaterial3D.new()
	trunk.cull_mode=BaseMaterial3D.CULL_DISABLED
	trunk.albedo_texture=load("res://assets/wood_table_001_Diffuse.jpg")
	trunk.albedo_color=Color("604d40") if type!=2 else Color("dbc7b4")
	trunk.roughness=.89
	wood.set_material(trunk)
	wood.index()
	var mesh=wood.commit()
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=load("res://assets/north/leaves_"+["pine","oak","aspen","pine"][type]+".png")
	mat.albedo_color=Color(["7fada2","bcd37f","ffb371","bed3dc"][type])
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold=.34
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.83
	mat.backlight_enabled=true
	mat.backlight=Color(.16,.18,.12)
	foliage.set_material(mat)
	foliage.index()
	foliage.commit(mesh)
	return mesh
func run():
	var vp=SubViewport.new()
	vp.size=Vector2i(512,512)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.msaa_3d=Viewport.MSAA_4X
	root.add_child(vp)
	var cam=Camera3D.new()
	vp.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-42,-37,0)
	sun.light_energy=1.02
	vp.add_child(sun)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(.93,.94,1.)
	env.ambient_light_energy=.97
	cam.environment=env
	for i in 4:
		var model=MeshInstance3D.new()
		model.mesh=tree(i)
		ResourceSaver.save(model.mesh,"res://assets/north/grove_"+str(i)+".res",ResourceSaver.FLAG_COMPRESS)
		vp.add_child(model)
		cam.size=[19.,17.,17.,16.][i]
		cam.position=Vector3(0,cam.size*.47,29)
		for f in 3:await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://assets/north/stand_"+str(i)+".png")
		model.queue_free()
		print(i," ",model.mesh.get_aabb())
	quit()
