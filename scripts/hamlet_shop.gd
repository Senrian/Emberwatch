extends RefCounted
# All dimensions in metres, local +Z faces the customer. Static pieces are
# handed to the hamlet's MultiMesh pass. Only the working parts move.
const TABLE=.8529
const BENCHES=preload("res://assets/craft29/benches.res")
const FITTINGS=preload("res://assets/craft29/fittings.res")
const COURTS=preload("res://assets/craft29/courts.res")
const FINISH=preload("res://scripts/craft29_surface.gdshader")
const VAPOUR=preload("res://scripts/craft29_vapour.gdshader")
const WOOD="ab8055"
const OAK="64432d"
const BRASS="b78744"
const IRON="4b4946"
const Spec=preload("res://scripts/craft29_specs.gd")
const HILLS=Spec.HILLS
const BOATS=Spec.BOATS
const AERIAL=Spec.AERIAL
const REPAIR=Spec.REPAIR
const TEXTILE=Spec.TEXTILE
var w
var k
var shop:Node3D
var tone:String
var serial:int
var craft=ShaderMaterial.new()
var panes={}
var tabletops={}
var mist=ShaderMaterial.new()
var wisp=QuadMesh.new()

func _init(world):
	w=world
	k=world.places.k
	mist.shader=VAPOUR
	wisp.center_offset=Vector3.UP*.5
	wisp.material=mist
	craft.shader=FINISH
	craft.set_shader_parameter("wood",preload("res://assets/north/weathered_brown_planks_Diffuse.jpg"))
	craft.set_shader_parameter("oxide",preload("res://assets/rusty_metal_02_Diffuse.jpg"))
	craft.set_shader_parameter("grain",preload("res://assets/north/weathered_brown_planks_Rough.jpg"))

func fit(id,info,cold):
	shop=Node3D.new()
	shop.name="Workplace_%03d"%id
	shop.transform=k.frame
	w.root.add_child(shop)
	tone=info[5]
	serial=id
	frame(id,info,cold)
	var key="site_%d"%id
	if COURTS.has_meta(key):
		var canopy=piece(COURTS.get_meta(key),"Awning",Vector3.ZERO,116.)
		canopy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if FITTINGS.has_meta(key):piece(FITTINGS.get_meta(key),"Fittings",Vector3.ZERO,45.)
	bench_finish(prop("wooden_table_02",Vector3(0,0,.46),0,Vector3(1.856,1.067,1.016)),id,cold)
	k.solid(Vector3(0,.419,.46),Vector3(2.078,.838,.682))
	stock(id,info[4])
	var lamp=prop("@wooden_lantern_01",Vector3(.945,TABLE+.006,.295),-.24,.576)
	var wick=k.part(lamp,Vector3(0,.206,0),Vector3(.107,.208,.107),k.uniform("ffc680",0.,.8,1.02),"round")
	wick.visibility_range_end=31.
	wick.cast_shadow=0
	var light=k.lamp(Vector3(.893,1.122,.468),"ffb165",.648,2.89)
	light.distance_fade_begin=14.
	light.distance_fade_length=7.
	var state={"id":id,"node":shop,"wick":wick,"lamp":light,"phase":id*1.948,"done":false}
	if BENCHES.has_meta(key):
		var job=BENCHES.get_meta(key)
		var stock_level=.003 if info[4] in ["医馆","面坊","蜂场","茶屋","染坊","观星","灯火"] else .0
		var point=Vector3(0,TABLE+stock_level,.46)
		var pivot=point+job.pivot
		var bed=piece(job.bed,"Assembly",point,26.)
		var tool=piece(job.part,"Tool",pivot,26.)
		if job.action=="weave":tool.position.x+=job.amp
		if job.action=="strike":tool.rotation.x=-job.amp
		var made=piece(job.made,"Finished",point,26.)
		made.visible=false
		if job.has("sources"):state.sources=job.sources
		state.merge({"staged":job.get("staged",false),"bed":bed,"tool":tool,"made":made,"origin":pivot,"mode":job.action,"amp":job.amp,"prev":-1.,"step":0.,"spin":0.,"last":-1.,"impact":0.,"burst":0.})
	# The kettle and cookpot are separate, offset GLBs. Attach steam to
	# the opening of each vessel, never to the worker's head.
	if id in [2,8,12,19,28,44,51]:
		var kettle=id in [8,19,44,51]
		steam(Vector3(-1.367,1.009 if kettle else .929,-.453),.248,.426)
		steam(Vector3(-1.394,3.255,-.858),.644,1.282,true)
	if id in [16,29,33,36,53,101]:
		steam(Vector3(1.226,3.772 if cold else 3.278,-.858),.823,1.677,true)
	if id==12:state.plume=steam(Vector3(-.101,1.002,.46),.396,.474)
	if id==44:state.plume=steam(Vector3(-.077,1.111,.46),.316,.423)
	if id in [27,40]:state.plume=steam(Vector3(-.042,.987,.471),.351,.262)
	if id==36 or id==53:
		state.glow=k.lamp(Vector3(-.041,1.159,.596),"ff7124",.179,1.067)
	elif id in [5,15,37,103]:
		state.glow=k.lamp(Vector3(-.087,1.16,.516),"ffba6c" if id!=37 else "9cdaff",.156,1.191)
	if state.has("glow"):
		state.glow.distance_fade_begin=9.
		state.glow.distance_fade_length=5.
	return state

func bench_finish(obj,id,cold):
	var tint="eadbc9"
	if cold:tint="dadbe0"
	elif id in BOATS:tint="c7d7e0"
	elif id in TEXTILE:tint="fbdfba"
	elif id in AERIAL:tint="bdab9b"
	elif id%2==0:tint="f3e7cd"
	if id in REPAIR and id!=31:tint="b4b4b7"
	for mesh in obj.find_children("*","MeshInstance3D",true,false):
		var mat=mesh.mesh.surface_get_material(0)
		if not mat or not mat is StandardMaterial3D:continue
		if not tabletops.has(tint):
			var finish=mat.duplicate()
			finish.albedo_color=Color(tint)
			tabletops[tint]=finish
		mesh.set_surface_override_material(0,tabletops[tint])

func steam(p,width,height,smoke=false):
	var m=MeshInstance3D.new()
	m.name="FlueSmoke" if smoke else "Vapour"
	m.mesh=wisp
	m.position=p
	m.scale=Vector3(width,height,width)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin=.41
	m.visibility_range_end=42. if smoke else 18.
	shop.add_child(m)
	m.set_instance_shader_parameter("offset",fmod(serial*2.298+p.y*6.23,52.))
	m.set_instance_shader_parameter("chimney",1. if smoke else .0)
	return m

func animate(props:Dictionary,t:float,progress:float,done:bool):
	var phase=t*6.7+props.phase
	props.lamp.light_energy=(.54+.12*sin(phase)+.028*sin(phase*2.32))*(1.26 if done else 1.+progress*.56)
	if props.done!=done:
		props.done=done
		props.wick.material_override=k.uniform("ffe0a4" if done else "ffc680",0.,.8,2.56 if done else 1.02)

	if props.has("tool"):workbench(props,t,progress,done)
	if props.has("glow"):
		if props.id in [36,53]:
			props.glow.light_energy=.174+.023*sin(phase*1.423)+.477*props.burst
		else:props.glow.light_energy=(.075 if not done else .618)+.031*sin(phase*.78)

# Convert discrete steps into short, bounded mechanical strokes. A long gap
# means the player travelled or loaded a save. Restore the exact state then.
func workbench(s,t,p,done):
	var target=1. if done else clampf(p,0.,1.)
	var dt=t-s.prev
	var reset=s.prev<0. or dt>.41 or dt<0. or target<s.last
	s.prev=t
	var previous=s.burst
	var stroke=clampf(s.get("hammer",0.),0.,1.)
	if s.mode=="strike" and target>s.last and s.last>=0. and not reset:
		s.impact=1.
		s.burst=1.
	if reset:
		s.impact=0.
		s.burst=0.
	else:
		s.impact=maxf(stroke,s.impact-dt*5.83)
		s.burst=maxf(0.,s.burst-dt*2.723)
	if previous!=s.burst:
		s.bed.set_instance_shader_parameter("impact",s.burst)
	var rate=1.96
	if s.mode=="pearl":rate=maxf(.986,(target-s.step)*4.78)
	var shown=target if reset else move_toward(s.step,target,dt*rate)
	var crank=target*2.+(.0 if done else s.get("turn",.0)/.63)
	var spin=crank if reset else move_toward(s.spin,crank,dt*3.138)
	var reveal=done or (s.staged and shown>.001)
	var change=shown!=s.step or s.made.visible!=reveal or s.last<0.
	s.step=shown
	s.spin=spin
	s.last=target
	if change:
		s.made.visible=reveal
		s.made.set_instance_shader_parameter("work",shown)
		if s.has("plume"):s.plume.set_instance_shader_parameter("warmth",shown)
		s.bed.set_instance_shader_parameter("work",shown)
		s.tool.set_instance_shader_parameter("work",shown)
	var a=s.amp
	var part=s.tool
	match s.mode:
		"wind_x":part.rotation.x=spin*TAU*a
		"wind_y":part.rotation.y=spin*TAU*a
		"wind_z":part.rotation.z=spin*TAU*a
		"breeze":part.rotation.y=t*1.376+spin*TAU*a
		"pass":part.position.x=s.origin.x+a*shown
		"serve":
			# Two ladlefuls. Clear the enamel rim before the move,
			# pause over each bowl and pour from the right lip.
			var u=fposmod(shown*2.,1.)
			var side=-1. if shown<.5 else 1.
			var travel=smoothstep(.137,.372,u)*(1.-smoothstep(.742,.916,u))
			var lift=smoothstep(.0,.142,u)*(1.-smoothstep(.915,1.,u))
			var lower=smoothstep(.327,.407,u)*(1.-smoothstep(.692,.764,u))
			var tilt=smoothstep(.374,.458,u)*(1.-smoothstep(.651,.711,u))
			part.position=s.origin+Vector3(.172*travel,.103*lift-.057*lower,.117*travel*side)
			part.rotation.z=-.822*tilt
		"pearl":
			var phase=shown*4.
			var j=mini(3,int(phase))
			var u=phase-j
			var src=s.sources[j]
			var next=s.sources[(j+1)%4]
			var theta=PI*(j+.5)*.5
			var dst=Vector3(.243+.052*cos(theta),.057,.028+.092*sin(theta))
			var returning=u>.577
			var local=(u-.577)/.423 if returning else u/.577
			var start=dst if returning else src
			var end=next if returning else dst
			if j==3 and returning:end=Vector3(.293,.045,.016)
			var point=start.lerp(end,smoothstep(.0,1.,local))
			point.y+=sin(local*PI)*.104
			part.position=s.bed.position+point
		"weave":part.position.x=s.origin.x+a*(.5+.5*cos(shown*6.*PI))
		"raise":part.position.y=s.origin.y+a*shown
		"dip":
			part.position.y=s.origin.y+a*(.5-.5*cos(shown*6.*PI))
			part.rotation.z=.041*sin(shown*6.*PI)
		"slide":part.position.z=s.origin.z+a*shown
		"strike":part.rotation.x=-a*(1.-s.impact)
		"press":part.position.y=s.origin.y+a*(.5-.5*cos(shown*8.*PI))
		"turn":part.rotation.y=shown*TAU*a
		"flip":part.rotation.x=spin*PI*.5*a

func piece(mesh,label,p,far=31.):
	var m=MeshInstance3D.new()
	m.mesh=mesh
	m.name=label
	m.material_override=craft
	m.position=p
	m.extra_cull_margin=.136
	m.visibility_range_end=far
	m.visibility_range_end_margin=far*.095
	shop.add_child(m)
	m.set_instance_shader_parameter("phase",float(serial)*.891)
	return m

func prop(asset,p,angle=0.,size=1.,distance=39.):
	var obj=k.model(asset,p,angle,size if size is Vector3 else Vector3.ONE*size,distance,shop)
	if asset in ["@wooden_lantern_01","+lantern_chandelier_01","industrial_wall_lamp"]:
		for mesh in obj.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				var base=mesh.mesh.surface_get_material(i)
				if not base or not base is StandardMaterial3D:continue
				if not base.resource_name.ends_with("_glass") and not base.resource_name.ends_with("_lamp"):continue
				if not panes.has(base):
					var lit=base.duplicate()
					lit.emission_enabled=true
					lit.emission=Color("ffac5c")
					lit.emission_energy_multiplier=1.28 if asset=="@wooden_lantern_01" else .82
					panes[base]=lit
				mesh.set_surface_override_material(i,panes[base])
	return obj

func strut(a,b,width,colour=WOOD,layer="boards",mesh="box"):
	var d=b-a
	k.b((a+b)*.5,Vector3(width,d.length(),width),colour,layer,mesh,Quaternion(Vector3.UP,d.normalized()).get_euler())

func frame(id,info,cold):
	var snow=cold or id in HILLS
	var dock=id in BOATS
	var metal=id in REPAIR
	var open_sky=id in AERIAL
	var wood="725441" if not dock else "b69467"
	var ridge=2.456 if dock else (2.74 if snow else 2.58)
	var rear=-.973
	for side in [-1.,1.]:
		var post=Vector3(side*1.693,0,rear)
		strut(post,post+Vector3.UP*ridge,.118,IRON if metal else wood,"rust" if metal else "boards","pipe" if dock else "box")
		k.solid(post+Vector3.UP*ridge*.5,Vector3(.13,ridge,.13))
		for h in [.16,ridge-.18]:
			k.b(post+Vector3.UP*h,Vector3(.15,.112,.15),IRON,"rust","pipe" if dock else "box")
		strut(post+Vector3.UP*(ridge-.616),post+Vector3(-side*.536,ridge-.089,0),.078,wood)
		if dock:
			k.solid(Vector3(side*1.723,1.08,.939),Vector3(.106,2.16,.106))
		elif not open_sky:
			var front=post+Vector3(0,0,1.872)
			strut(front,front+Vector3.UP*2.326,.11,wood,"boards","pipe" if id in TEXTILE else "box")
			strut(front+Vector3.UP*1.876,front+Vector3(-side*.417,2.306,0),.072,wood)
			k.solid(front+Vector3.UP*1.17,Vector3(.113,2.34,.113))
			for h in [.144,2.16]:
				k.b(front+Vector3.UP*h,Vector3(.132,.088,.132),IRON,"rust")
			strut(front+Vector3.UP*2.33,post+Vector3.UP*ridge,.093,wood)
	k.b(Vector3(0,ridge-.067,rear),Vector3(3.78,.13,.128),wood,"boards")
	if not dock and not open_sky:
		k.b(Vector3(0,2.31,.91),Vector3(3.81,.105,.111),OAK,"boards")
		# The weather system tests the roof directly above the camera.
		# Follow the real pitches and leave open-air trades unsheltered.
		var mid=(ridge+2.33)*.5
		if metal or snow:
			var arch=.592 if snow else .173
			var y=mid+.077+arch*.553+(.049 if snow else .0)
			for s in [-1.,1.]:
				var slopes=Vector3(atan((ridge-2.33)/2.72),0.,-s*atan(arch/2.048))
				k.solid(Vector3(1.021*s,y,-.033),Vector3(2.054,.119 if snow else .073,2.694),null,slopes)
		else:
			k.solid(Vector3(0,mid+.063,-.006),Vector3(3.834,.053,2.528),null,Vector3(atan((ridge-2.33)/2.544),0.,0.))
	if snow or metal:
		var height=1.98 if snow else .814
		k.b(Vector3(0,height*.5,rear-.038),Vector3(3.39,height,.075),wood,"boards")
		k.solid(Vector3(0,height*.5,rear-.038),Vector3(3.39,height,.075))
		for side in [-1.,1.]:
			strut(Vector3(side*1.596,.101,rear+.035),Vector3(side*.02,height-.11,rear+.035),.077,OAK)
	elif id in TEXTILE:
		var wall=Vector3(0,1.214,rear-.137)
		var dims=Vector3(3.41,2.428,.116)
		k.b(wall,dims,"eee7dc","stucco")
		k.solid(wall,dims)
		for j in 5:k.b(Vector3((j-2)*.677,.118,rear-.117),Vector3(.667,.229,.11),OAK,"block")
	var board=Vector3(-1.173,2.032,.99) if not open_sky else Vector3(-1.058,ridge-.379,rear+.078)
	if dock:board=Vector3(-1.12,1.818,.945)
	for s in [-1.,1.]:
		var at=board+Vector3(s*.369,.0,0)
		var hook=at+Vector3.UP*.298
		if dock:
			var u=(at.x+1.725)/3.45
			hook=Vector3(at.x,lerpf(2.116,2.25,u)-.164*sin(u*PI),.929+.019*sin(u*8.74))
		strut(at+Vector3.UP*.126,hook,.016,BRASS,"steel","pipe")
		for sign_y in [-1.,1.]:
			k.b(board+Vector3(s*.485,sign_y*.116,.046),Vector3(.022,.013,.022),BRASS,"steel","round",Vector3(PI*.5,0,0))
	k.b(board,Vector3(1.083,.334,.064),OAK,"boards")
	k.b(board+Vector3.BACK*.031,Vector3(1.031,.293,.019),tone,"boards")
	k.label3(info[0],board+Vector3.BACK*.043,.129 if info[0].length()<=6 else .108,"f6dfb7").visibility_range_end=37.
	if snow or metal:
		if not snow:
			strut(Vector3(.731,.769,rear),Vector3(.731,ridge-.097,rear),.109,IRON,"rust")
		prop("industrial_wall_lamp",Vector3(.731,1.748,rear+.044),0,.712)
		var wall_light=k.lamp(Vector3(.667,1.737,-.703),"ffba72",.946,2.384)
		wall_light.distance_fade_begin=15.
		wall_light.distance_fade_length=6.
	elif id in [8,25,27,28,30,40,41]:
		prop("+lantern_chandelier_01",Vector3(1.242,2.286,.876),-.29,.61)
		var tint=k.lamp(Vector3(1.173,1.778,.81),"ffd095",.719,2.157)
		tint.distance_fade_begin=13.
		tint.distance_fade_length=6.

func stock(id,craft):
	if craft in ["茶屋","医馆","面坊","染坊","蜂场"]:
		if id in [12,19,21,28,40]:
			prop("+drawer_cabinet",Vector3(1.144,.0,-.68),-.184,.71)
		else:
			prop("+wooden_bookshelf_worn",Vector3(1.115,0,-.66),-.173,.688)
		k.solid(Vector3(1.135,.61,-.654),Vector3(.853,1.22,.404))
		k.solid(Vector3(1.344,.228,.481),Vector3(.432,.456,.352))
		k.solid(Vector3(-1.344,.217,.581),Vector3(.423,.434,.39))
		prop("+wooden_stool_01",Vector3(-1.352,.0,.592),-.147,.96)
		prop("+wicker_basket_01",Vector3(-1.352,.419,.592),.123,.81)
		if craft in ["面坊","茶屋"]:
			prop("@barrel_stove",Vector3(-1.367,.0,-.502),.22,.892)
			prop("+pot_enamel_01" if craft=="面坊" else "+vintage_electric_kettle",Vector3(-1.367,.76,-.453),.434,.878)
		else:prop("+wooden_bucket_02",Vector3(-1.32,0,-.22),.353,1.02)
	elif craft in ["马具","木工","石工","铁匠","船坞"]:
		prop("@wooden_military_crate",Vector3(-1.393,.0,-.09),PI*.5,1.074)
		prop("+metal_toolbox",Vector3(-1.413,.499,.206),1.254,.99)
		prop("+wooden_stool_01",Vector3(1.36,0,.544),.145,1.03)
		k.solid(Vector3(-1.393,.25,-.09),Vector3(.524,.49,1.302))
		if craft=="铁匠":
			prop("@barrel_stove",Vector3(1.27,.0,-.451),-.287,1.021)
		elif craft!="船坞":
			prop("+wooden_bucket_02",Vector3(1.336,0,-.329),.353,1.02)
	elif craft in ["观星","灯火"]:
		prop("+Rockingchair_01",Vector3(-1.217,-.078,-.412),.681,.792)
		prop("wooden_crate_02",Vector3(1.376,.012,-.005),.012,.836)
		k.solid(Vector3(1.376,.191,-.005),Vector3(.454,.382,.973))
		prop("vintage_radio_transceiver",Vector3(1.365,.394,.204),-.52,1.016)
		prop("+binder_notebook",Vector3(.461,TABLE,.286),-.141,.748)
	else:
		prop("+wooden_bucket_02",Vector3(-1.263,.0,.197),.07,1.265)
		prop("@wooden_military_crate",Vector3(1.358,.0,.05),-PI*.5,1.08)
		k.solid(Vector3(1.358,.248,.05),Vector3(.528,.496,1.292))
		prop("+wicker_basket_01",Vector3(1.374,.5,.26),.207,1.198)
	match craft:
		"马具","船坞","铁匠","木工":
			prop("+bench_vice_01",Vector3(-.725,TABLE,.704),-.058,.846)
			prop("+cross_pein_hammer",Vector3(.627,TABLE+.014,.563),0,1.05).rotation=Vector3(PI*.5,.53,0)
		"石工":
			prop("@boulder_01",Vector3(-.657,TABLE+.013,.42),.215,.249)
			prop("+cross_pein_hammer",Vector3(.598,TABLE+.014,.548),0,1.014).rotation=Vector3(PI*.5,.21,0)
		"医馆","茶屋":
			prop("+wine_bottles_01",Vector3(-.907,TABLE,.281),.119,.625)
			prop("+carved_wooden_plate",Vector3(.561,TABLE,.516),.341,1.059)
		"面坊","蜂场":
			prop("+wooden_bowl_01",Vector3(-.727,TABLE,.386),.351,.926)
			prop("+food_apple_01",Vector3(-.762,TABLE+.039,.39),.24,.914)
			prop("+wooden_spoon",Vector3(.584,TABLE+.016,.587),-.774,.877)
		"染坊":
			prop("+planter_pot_clay",Vector3(-.714,TABLE,.394),-.27,1.128)
			prop("+wooden_spoon",Vector3(.584,TABLE+.016,.587),-.774,.877)
		"灯火":
			prop("@wooden_lantern_01",Vector3(-.729,TABLE+.006,.369),.144,.878)
		"观星":
			prop("+seadogs_compass",Vector3(-.668,TABLE,.42),-.271,1.87)
		"渔家":
			prop("+wicker_basket_01",Vector3(-.746,TABLE,.429),.392,1.057)
			prop("+seadogs_compass",Vector3(.658,TABLE,.49),.188,1.5)
