extends RefCounted

# A delivery round between the west handcart and the inner face of the gate.
# The gate's centre aisle and all three conversation approaches stay clear.
const Resident=preload("res://scripts/neighbors_actor.gd")
const Hands=preload("res://scripts/neighbors_hands.gd")
const Mug=preload("res://scripts/neighbors_tea.gd")
const DESK=Vector3(-5.969,.012,21.679)
const WALK=[Vector3(-4.418,.034,21.844),Vector3(-3.691,.034,23.077),Vector3(-3.237,.033,26.167),Vector3(-3.23,.009,28.741)]
var w
var g
var center
var person
var hands
var mug
var stand
var food
var lantern
var parcel
var belt=[]
var hip
var shoulder
var lamp
var spot=0
var next=0
var leg=1
var pause=10.914
var greet=.0
var delay=.0
var speed=.0
var basket=false
var active=false
var step_beat=.0
var handoff=.0
var action=.0
var focus=.0
var booth
var soup
var serving=.0

func _init(world,parent,k):
	w=world
	g=w.g
	center=parent.position
	person=Resident.new(parent,"emma",3,WALK[0],.861)
	hands=Hands.new(person.node,person.skeleton)
	mug=Mug.new(k,person.node,hands,"482f35")
	_cart(k)
	_bag(k)
	hide()

func _cart(k):
	stand=Node3D.new()
	stand.position=DESK
	stand.rotation.y=1.573
	stand.name="NightWatchMeals"
	k.root.add_child(stand)
	var txt=Transform3D(Basis(Vector3.UP,PI*.5),DESK)
	k.frame=txt
	booth=StaticBody3D.new()
	stand.add_child(booth)
	k.solid(Vector3(.0,.537,.0),Vector3(2.37,1.052,1.089),booth)
	var timber=k.mat("tavern","north/weathered_brown_planks",2.298)
	timber.normal_enabled=true
	timber.normal_texture=load("res://assets/north/weathered_brown_planks_nor_gl.jpg")
	timber.normal_scale=.714
	for s in [-1.,1.]:
		for u in [-1.,1.]:
			var x=.996*s
			k.b(Vector3(x,.448,.381*u),Vector3(.123,.9,.125),"7a4830","tavern")
			k.b(Vector3(x,.202,.385*u),Vector3(.148,.167,.144),"544538","steel")
		k.b(Vector3(.0,.454,.397*s),Vector3(2.157,.086,.103),"8c4a30","tavern")
		k.b(Vector3(.0,.783,.414*s),Vector3(2.242,.151,.142),"9e6947","tavern")
		k.b(Vector3(s*1.107,1.431,-.354),Vector3(.124,2.815,.125),"865538","tavern")
		k.b(Vector3(s*1.107,2.532,.035),Vector3(.126,.137,1.376),"ae7041","tavern", "box",Vector3(.121,.0,.0))
		k.b(Vector3(s*1.109,2.219,-.032),Vector3(.091,.091,.872),"915933","tavern","box",Vector3(-.717,.0,.0))
	k.b(Vector3(.0,.91,.0),Vector3(2.392,.123,1.081),"ca8953","tavern")
	k.b(Vector3(.0,.333,.0),Vector3(2.229,.081,.948),"946444","tavern")
	for i in 7:
		k.b(Vector3((i-3)*.396,2.712,.027),Vector3(.385,.113,1.613),"88402e" if i%2==0 else "cab88f","tavern","box",Vector3(.167,.0,.0))
		k.b(Vector3((i-3)*.396,2.768,.02),Vector3(.41,.055,1.656),"d4ddea","stucco","box",Vector3(.167,.0,.0))
	k.b(Vector3(.0,2.219,-.228),Vector3(1.743,.408,.147),"583126","tavern")
	k.b(Vector3(.0,2.207,-.139),Vector3(1.692,.319,.027),"3b4638","base")
	var signboard=k.label3("守夜人    ·    热汤",Vector3(.0,2.215,-.104),.173,"ffd6a2",.0,true)
	signboard.visibility_range_end=39.
	k.model("@wooden_lantern_01",Vector3(-.868,.973,.067),.219,Vector3.ONE*.984,38.)
	lantern=k.lamp(Vector3(-.881,1.431,.323),"ffb363",1.94,3.737)
	lantern.light_specular=.384
	soup=preload("res://scripts/neighbors_soup.gd").new(k,stand)
	k.model("+wooden_bowl_01",Vector3(.305,.974,-.174),.276,Vector3.ONE*1.183,37.)
	k.model("+wooden_spoon",Vector3(.376,.973,.24),-.764,Vector3.ONE*1.089,27.)
	k.model("+carved_wooden_plate",Vector3(.801,.972,.137),.137,Vector3.ONE*1.862,28.)
	for i in 2:k.model("+wicker_basket_01",Vector3((i-.5)*1.037,.374,.011),.614+i*.514,Vector3.ONE*.863,32.)
	food=Node3D.new()
	food.name="BreadForTheWatch"
	stand.add_child(food)
	var loaf=preload("res://scripts/alpine_loaf.gd").loaf()
	var material=ShaderMaterial.new()
	material.shader=preload("res://scripts/alpine_crust.gdshader")
	for i in 3:
		var piece=MeshInstance3D.new()
		piece.mesh=loaf
		piece.material_override=material
		piece.visibility_range_end=17.
		food.add_child(piece)
		piece.position=Vector3(.821,.999 if i<2 else 1.089,.044+.192*i if i<2 else .141)
		piece.scale=Vector3.ONE*.891
		piece.rotation.y=i*.487-.363
	food.visible=false
	k.flush()
	k.at()

func _leather(c,lid):
	var material=ShaderMaterial.new()
	material.shader=preload("res://scripts/neighbors_leather.gdshader")
	material.set_shader_parameter("tan",Color(c))
	material.set_shader_parameter("lid",lid)
	return material

func _pouch(offset,half_w,h,base,mat):
	# Rounded rectangular sections. Two layers form the gusset and flap.
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(mat)
	var rings=[Vector2(.74,.0),Vector2(.913,.016),Vector2(.994,.046),Vector2(1.,.221),Vector2(1.,.765),Vector2(.987,.951),Vector2(.94,.991),Vector2(.889,1.)]
	for j in rings.size():
		var r=rings[j]
		for i in 41:
			var angle=TAU*i/40.
			var a=signf(sin(angle))*pow(absf(sin(angle)),.36)
			var z=signf(cos(angle))*pow(absf(cos(angle)),.421)
			var p=Vector3(a*half_w*r.x,h*r.y,z*base*r.x)
			p.y+=.01*a*a
			p.z+=.004*sin(23.*a+r.y*.671)*z
			tool.set_uv(Vector2(float(i)/40.,r.y))
			tool.add_vertex(p)
			if i>0 and j>0:
				var ix=(j-1)*41+i-1
				for f in [ix,ix+41,ix+1,ix+1,ix+41,ix+42]:tool.add_index(f)
	for i in range(1,39):
		for f in [0,i,i+1,287,288+i,287+i]:tool.add_index(f)
	tool.generate_normals()
	var mesh=MeshInstance3D.new()
	mesh.mesh=tool.commit()
	mesh.position=offset
	parcel.add_child(mesh)

func _bag(k):
	hip=person.skeleton.find_bone("mixamorig_Hips")
	shoulder=person.skeleton.find_bone("mixamorig_LeftShoulder")
	parcel=Node3D.new()
	parcel.name="CourierSatchel"
	person.node.add_child(parcel)
	var body=_leather("72452f",false)
	var band=_leather("694332",false)
	var copper=k.uniform("b98d49",.729,.328)
	_pouch(Vector3(.0,-.124,.0),.146,.212,.058,body)
	_pouch(Vector3(.0,-.031,.0),.153,.132,.067,_leather("905939",true))
	for side in [-1.,1.]:
		k.part(parcel,Vector3(.089*side,-.031,.067),Vector3(.026,.144,.011),band)
		k.part(parcel,Vector3(.089*side,-.03,.074),Vector3(.038,.031,.013),copper)
		k.part(parcel,Vector3(.089*side,-.028,.078),Vector3(.029,.021,.011),band)
		k.part(parcel,Vector3(.089*side,-.072,.077),Vector3(.009,.009,.007),copper,"ball")
		k.part(parcel,Vector3(.121*side,.077,.067),Vector3(.01,.01,.008),copper,"ball")
		k.part(parcel,Vector3(.149*side,.041,.0),Vector3(.017,.062,.041),band)
	k.part(parcel,Vector3(.0,.034,.067),Vector3(.058,.031,.007),copper)
	k.part(parcel,Vector3(.0,.034,.071),Vector3(.051,.023,.005),band)
	for j in 10:
		var n=k.part(person.node,Vector3.ZERO,Vector3.ONE,band)
		n.visibility_range_end=19.
		belt.append(n)
	for child in parcel.get_children():child.visibility_range_end=18.

func _strap(n,a,b):
	var axis=b-a
	var normal=axis.normalized()
	var along=Vector3.RIGHT.slide(normal).normalized()
	n.transform=Transform3D(Basis(along,normal,along.cross(normal)).scaled_local(Vector3(.036,axis.length()+.006,.011)),(a+b)*.5)

func _swing(t):
	var sk=person.skeleton
	var hips=person.node.to_local(sk.global_transform*sk.get_bone_global_pose(hip).origin)
	var chest=person.node.to_local(sk.global_transform*sk.get_bone_global_pose(shoulder).origin)
	var sway=.014*sin(t*5.817)*speed
	parcel.position=hips+Vector3(-.166,-.018,.151+sway)
	parcel.rotation=Vector3(.034+sway*4.1,-.682,.083)
	var path=[
		parcel.transform*Vector3(.13,.081,.0),hips+Vector3(-.042,.147,.139),
		hips.lerp(chest,.641)+Vector3(.02,.0,.171),chest+Vector3(.06,.009,.117),
		chest+Vector3(.069,.06,.04),chest+Vector3(.067,.066,-.063),chest+Vector3(.041,.012,-.116),
		hips.lerp(chest,.591)+Vector3(-.078,.0,-.146),hips+Vector3(-.144,.192,-.131),
		hips+Vector3(-.181,.122,-.061),parcel.transform*Vector3(-.127,.079,.0)]
	for i in belt.size():_strap(belt[i],path[i],path[i+1])


func _bread():
	var alpine=w.get("alpine")
	return alpine.bread if alpine else null

func hide():
	person.finish()
	person.attentive=false
	person.body.collision_layer=0
	booth.collision_layer=0
	person.breath.emitting=false
	mug.lower()
	soup.step(.0,.0,false,false)
	active=false
	speed=.0
	delay=.0
	serving=.0
	hands.restore()

func show():
	active=true
	person.body.collision_layer=1
	booth.collision_layer=1

func _close():
	if not active or w.riding() or w.in_water:return false
	var p=person.node.global_position
	var foot=g.player.global_position-p
	if absf(foot.y)>1.26 or foot.length_squared()>2.873*2.873:return false
	var line=p+person.focus-g.cam.global_position
	var dir=line.normalized()
	if -g.cam.global_basis.z.dot(dir)<.683:return false
	var result=g.ray(g.cam.global_position,dir,line.length())
	return result.is_empty() or result.collider==person.body

func _table():
	if not active or w.riding() or w.in_water:return false
	var pot=stand.to_global(Vector3(-.104,1.248,.168))
	var offset=g.player.global_position-pot
	if absf(offset.y)>1.937 or offset.length_squared()>2.664*2.664:return false
	var eye=g.cam.global_position
	var sight=pot-eye
	var dir=sight.normalized()
	var score=-g.cam.global_basis.z.dot(dir)
	if score<.816:return false
	var block=g.ray(eye,dir,sight.length())
	if block and block.collider!=booth:return false
	if _close():
		var friend=(person.node.global_position+person.focus-eye).normalized()
		if score< -g.cam.global_basis.z.dot(friend):return false
	return true

func prompt()->String:
	if not active:return ""
	var b=_bread()
	if not b:return ""
	if _table():return b.supper_prompt()
	return b.courier_prompt() if _close() else ""

func interact()->bool:
	var b=_bread()
	if not b:return false
	if _table():
		if serving>.0:return true
		serving=1.87
		var before=b.soup_day
		b.supper(stand.global_position)
		if b.soup_day!=before:soup.serve()
		return true
	if not _close():return false
	if delay>.0:return true
	delay=.976
	var count=b.orders
	b.delivery(person.node.global_position)
	action=3.916
	handoff=1.414 if b.orders>count else .0
	person.say("thanks" if handoff>.0 else "story",action)
	person.attentive=true
	greet=16.
	pause=maxf(pause,5.)
	return true

func step(dt,t,night,player):
	if not active:return
	hands.restore()
	var p=person.node.global_position
	var d=p.distance_squared_to(player)
	var close=d<9.541 and absf(player.y-p.y)<1.32 and not w.riding()
	var welcome=close and not person.attentive
	person.attentive=close
	delay=maxf(.0,delay-dt)
	serving=maxf(.0,serving-dt)
	greet=maxf(.0,greet-dt)
	handoff=maxf(.0,handoff-dt)
	action=maxf(.0,action-dt)
	var bread=_bread()
	basket=bread!=null and bread.given==w.night_count
	food.visible=basket
	soup.step(dt,t,stand.global_position.distance_squared_to(player)<21.*21.,bread!=null and bread.soup_day==w.night_count)
	lantern.light_energy=(.721+1.265*night+.153*sin(4.637*t))*(1.517 if basket else 1.)
	if welcome and greet<=.0:
		person.say("hello",2.61)
		greet=17.33
	if not close and person.voice<=.0:pause=maxf(.0,pause-dt)
	if pause<=.0 and next==spot:
		if spot==0:leg=1
		if spot==WALK.size()-1:leg=-1
		next=spot+leg
	var at_cart=spot==0 and spot==next
	var route=spot!=next and not close and person.voice<=.0
	var point=center+WALK[next]
	var delta=point-p
	var target=center+Vector3(.0,1.47,33.32 if spot>=2 else 24.774)
	if at_cart and sin(t*.514)<-.27:target=center+DESK+Vector3.UP*1.143
	if close:target=g.cam.global_position
	elif route:target=p+delta.normalized()*6.337+Vector3.UP*1.53
	person.look(target,dt)
	var straight=absf(angle_difference(person.node.rotation.y,atan2(delta.x,delta.z)))<.321
	speed=move_toward(speed,person.stride*.911 if route and straight else .0,dt*4.391)
	if close:speed=.0
	if speed>.011 and route:
		var here=person.node.position
		var to=here.move_toward(WALK[next],speed*dt)
		person.node.position=to
		step_beat-=here.distance_to(to)
		if step_beat<=.0:
			step_beat=.687
			if d<42.:g.sound("snow"+str(int(t*4.83)%4),-24.1,.94+.051*sin(1.31*t),p)
		if to.distance_squared_to(WALK[next])<.0001:
			spot=next
			if spot==0:pause=13.283+night*4.531
			elif spot==WALK.size()-1:pause=4.646+night*2.641
	person.walk(speed)
	person.step(dt,t,night,d<196.)
	_swing(t)
	mug.start(dt,t,basket and at_cart and not close,true,pause>3.41 and pause<6.18,d<196.)
	if handoff>.0:
		var take=sin(PI*handoff/1.414)
		hands.lean(.178,.0,take)
		hands.reach(0,person.node.to_global(Vector3(-.176,1.218,.496)),take,Vector3(.133,.082,.981))
