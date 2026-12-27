extends RefCounted
# The main shells, window returns, skylines and near joinery are authored
# offline. Only the ground contact and stairs are fitted at runtime.
const Frames=preload("res://scripts/houses29_frames.gd")
const Interiors=preload("res://scripts/houses29_lantern.gdshader")
const Paint=preload("res://scripts/houses29_paint.gdshader")
const SHELL={
	1:["mill","croft"],2:["wheat","chalet"],3:["astral","granite"],
	4:["funaya","cape"],5:["signaler","granite"],6:["granite","mill"],
	7:["funaya","cape"],8:["croft","mill"],9:["fort","granite"],
	10:["croft","mill"],11:["hearth","chalet_ice"],13:["fort","hearth"],
	14:["watch","hearth"],15:["fort","hearth"],16:["granite","cape"],
	17:["funaya","cape"],18:["cape","funaya"],20:["watch","hearth"],
	21:["machiya","hearth"],22:["chalet_ice","watch"],23:["mill","croft"],
	24:["hearth","watch"],25:["machiya","funaya"],26:["funaya","machiya"],
	27:["machiya","mill"],28:["chalet","mill"],29:["chalet_ice","fort"],
	30:["chalet","croft"],31:["air","cape"],32:["watch","hearth"],
	33:["watch","chalet_ice"],34:["air","mill"],
	35:["aurora","hearth","watch","fort"],
	36:["hearth","croft","hearth","fort"],
	37:["hearth","chalet_ice","watch","hearth"],
	38:["fort","granite","hearth","fort"],
	39:["hearth","fort","watch","chalet_ice"],
	40:["machiya","chalet","croft","machiya"],
	41:["chalet","mill","granite","chalet"],
	42:["funaya","cape","funaya","granite"],
	43:["sawyer","croft","hearth","chalet_ice"],
	44:["onsen","machiya","granite","croft"],
	45:["rescue","watch","hearth","rescue"],
	46:["mani","fort","mani","hearth"],
	47:["apiary","chalet","croft","mill"],
	48:["riggers","cape","funaya","signaler"],
	49:["pearl","funaya","pearl","cape"],
	50:["glassworks","granite","signaler","mill"],
	51:["croft","chalet"],52:["cape","funaya"],53:["granite","mill"],
	54:["croft","mill"],55:["cape","mill"],56:["granite","croft"],
	57:["cape","granite"],101:["cape","granite"],102:["funaya","cape"],
	103:["signaler","cape"]
}
const DUSK_MATS=["room","soft","bulb","shoji","cloth","sail"]
const PLANKS="north/weathered_brown_planks"
const DARK="563c2a"
const SALT="ab967b"
const OCHRE="bf936b"
const WALL="968677"
const PIER="695345"
var w
var k
var homes=[]
var catalog={}
var paints={}
var models={}
var counts={}
var pools=[]
var wet_surfaces=[]
var wetness=-1.
var night=-1.
var timer=0.
var last_place=Vector3.INF

func _init(world,with_lamps=true):
	w=world
	k=w.places.k
	_materials()
	if not with_lamps:return
	# Reuse just a few porch lights around the player. Distant rooms use
	# their own emissive glass and do not pay for hidden omni lights.
	for j in 4:
		var lamp=OmniLight3D.new()
		lamp.visible=false
		lamp.light_color=Color("ffb567")
		lamp.omni_range=4.81
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=26.
		lamp.distance_fade_length=16.
		w.root.add_child(lamp)
		pools.append(lamp)

func _pbr(key,source,rough,metal=0.,normal=true,rmap=false):
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness=rough
	m.metallic=metal
	if source!="":
		var path="res://assets/"+source
		m.albedo_texture=load(path+"_Diffuse.jpg")
		if normal:
			m.normal_enabled=true
			m.normal_texture=load(path+"_nor_gl.jpg")
			m.normal_scale=1.07
		if rmap:m.roughness_texture=load(path+"_Rough.jpg")
	catalog[key]=m
	if key not in ["glass","leaf","snow"]:wet_surfaces.append([m,rough])
	return m

func _materials():
	_pbr("oak","bastion/medieval_wood",.77)
	_pbr("boards",PLANKS,.98,0.,true,true)
	_pbr("stone","north/old_stone_wall_02",.97,0.,true,true)
	_pbr("roof","bastion/roof_slates_03",.76)
	_pbr("plaster","plastered_wall_03",.89,0.,false)
	_pbr("brick","bastion/castle_brick_01",.81)
	_pbr("iron","rusty_metal_02",.52,.45,false)
	_pbr("snow","north/snow_02",.91)
	_pbr("copper","",.38,.72)
	_pbr("ceramic","",.51)
	var foliage=_pbr("leaf","",.83)
	foliage.cull_mode=BaseMaterial3D.CULL_DISABLED
	var pane=_pbr("glass","",.24,.04)
	pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color=Color(1.,1.,1.,.081)
	for i in DUSK_MATS.size():
		var m=ShaderMaterial.new()
		m.shader=Interiors
		m.set_shader_parameter("layer",i)
		catalog[DUSK_MATS[i]]=m

func _paint(colour):
	var key=colour.to_html(false)
	if not paints.has(key):
		var m=ShaderMaterial.new()
		m.shader=Paint
		m.set_shader_parameter("pigment",colour)
		m.set_shader_parameter("timber",catalog.boards.albedo_texture)
		m.set_shader_parameter("pores",catalog.boards.normal_texture)
		m.set_shader_parameter("wear",catalog.boards.roughness_texture)
		m.set_shader_parameter("rain",maxf(0.,wetness))
		paints[key]=m
	return paints[key]

func _asset(style,paint,frame,near):
	var key=style+("_near" if near else "")
	if not models.has(key):models[key]=load("res://assets/houses29/"+key+".res")
	var mesh=models[key]
	var item=MeshInstance3D.new()
	item.name="Joinery" if near else "Cottage"
	item.mesh=mesh
	item.transform=frame
	for s in mesh.get_surface_count():
		var mat=mesh.surface_get_name(s)
		item.set_surface_override_material(s,paint if mat=="paint" else catalog[mat])
	item.visibility_range_end=53. if near else 351.
	item.visibility_range_end_margin=6. if near else 18.
	if near:
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Only small joinery crosses the transparent transition band. Keep
		# the opaque shell available to the occlusion pass at all times.
		item.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	w.root.add_child(item)
	return item

func _ground(frame:Transform3D,x:float,z:float)->float:
	var p=frame*Vector3(x,0.,z)
	return w.height(p.x,p.z)-frame.origin.y

func _seat(frame,dims):
	var highest=frame.origin.y
	var lowest=highest
	for a in [-1.,-.5,0.,.5,1.]:
		for b in [-1.,0.,1.]:
			var h=frame.origin.y+_ground(frame,dims.x*a,dims.y*b)
			highest=maxf(highest,h)
			lowest=minf(lowest,h)
	return Vector2(lowest,highest)

func _brace(a,b,r,col):
	var d=b-a
	if d.length_squared()<.0001:return
	k.b((a+b)*.5,Vector3(r,d.length(),r),col,"boards","box",Quaternion(Vector3.UP,d.normalized()).get_euler())

func _base(frame,size,drop,stilt):
	var x=size.x
	var z=size.y
	if not stilt:
		k.b(Vector3(0,-drop*.5,0),Vector3(x*2.+.07,drop,z*2.+.07),WALL,"moss")
		k.b(Vector3(0,-.114,0),Vector3(x*2.+.145,.19,z*2.+.144),SALT,"block")
		k.solid(Vector3(0,-drop*.5,0),Vector3(x*2.,drop,z*2.))
		if drop>.82:
			for s in [-1.,1.]:
				for j in [-1.,1.]:
					k.b(Vector3((x-.095)*s,-drop*.5,(z-.092)*j),Vector3(.36,drop,.346),SALT,"block")
		return
	k.b(Vector3(0,-.111,0),Vector3(2*x+.21,.216,2*z+.23),DARK,"boards")
	k.solid(Vector3(0,-.107,0),Vector3(2*x+.21,.218,2*z+.23))
	var posts={}
	for ix in range(-1,2):
		for iz in range(-1,2):
			var a=ix*(x-.143)
			var b=iz*(z-.143)
			var length=maxf(.4,-_ground(frame,a,b)+.34)
			var p=Vector3(a,-length*.5,b)
			var base=Vector3(a,-length+.36,b)
			k.b(p,Vector3(.226,length,.226),PIER,"boards")
			k.b(base,Vector3(.351,.54,.351),WALL,"block")
			k.b(Vector3(a,-.296,b),Vector3(.263,.115,.263),"5c4836","rust")
			if length>.86:k.solid(p,Vector3(.247,length,.247))
			posts[Vector2i(ix,iz)]=base
	for ix in range(-1,2):
		for iz in range(-1,2):
			if ix==0 and iz==0:continue
			var a=posts[Vector2i(ix,iz)]
			if a.y>-.94:continue
			for d in [Vector2i.RIGHT,Vector2i.DOWN]:
				if (d.x and iz==0) or (d.y and ix==0):continue
				var key=Vector2i(ix,iz)+d
				if not posts.has(key):continue
				var b=posts[key]
				_brace(a,Vector3(b.x,-.231,b.z),.111,PIER)
				if b.y<-.96:_brace(b,Vector3(a.x,-.241,a.z),.095,OCHRE)

func _camp(tr,size,drop):
	# Round tent and foundation share one convex hull. A rectangular
	# obstacle would snag players walking around the folded corners.
	k.b(Vector3(0.,-drop*.5,0.),Vector3(2.*size.x+.164,drop,2.*size.y+.154),WALL,"moss","round")
	k.b(Vector3(0.,-.084,0.),Vector3(2.*size.x+.239,.144,2.*size.y+.233),SALT,"block","round")
	var points=PackedVector3Array()
	for ring in [Vector2(-drop,1.),Vector2(.986,1.),Vector2(2.421,.892),Vector2(3.51,.61),Vector2(4.104,.135)]:
		for j in 16:
			var a=j*TAU/16.
			points.append(Vector3(size.x*ring.y*sin(a),ring.x,size.y*ring.y*cos(a)))
	var hull=ConvexPolygonShape3D.new()
	hull.points=points
	var body=k.solid(Vector3.ZERO,Vector3.ONE)
	body.shape=hull
	k.solid(Vector3(0.,1.212,size.y-.281),Vector3(2.204,2.417,.896))
	k.occlude(Vector3(0.,1.342,0.),Vector3(3.161,2.472,2.315))
	# Extend the lower eye of each tent stake to the actual snowbank.
	for s in [-1.,1.]:
		for i in 3:
			var a=s*(.111+.137*i)*TAU
			var px=sin(a)*(size.x+.807)
			var pz=cos(a)*(size.y+.774)
			var length=maxf(.197,-_ground(tr,px,pz)+.205)
			k.b(Vector3(px,.024-length*.5,pz),Vector3(.045,length,.045),"826d57","rust","pipe")

func _rack(tr,size,style):
	var sign_x=1. if style=="sawyer" else -1.
	var px=sign_x*(size.x+.593)
	var full_z=3.84 if style=="sawyer" else 3.223
	var h=.79 if style=="sawyer" else 1.391
	for z in [-full_z*.439,0.,full_z*.439]:
		var height=maxf(.213,-_ground(tr,px,z)+.174)
		k.b(Vector3(px,-height*.5,z),Vector3(.163,height,.163),PIER,"boards")
	k.solid(Vector3(px-sign_x*.187,h*.5,0.),Vector3(.798,h,full_z))

func _cover(style,plan):
	# The same masks serve body movement, incoming rounds and the rain
	# probe. A covered stoop shelters a player who has just stepped inside.
	var profile=Frames.ROOFS[style]
	if style=="rescue":
		k.solid(Vector3(0.,2.445,plan[0].y+.38),Vector3(2.422,.198,.79))
		return
	var dims:Vector2=plan[0]
	var height:float=plan[1]
	var across:bool=profile[3]
	var span:float=dims.y if across else dims.x
	var depth:float=dims.x if across else dims.y
	var run:float=span+profile[1]
	var drop:float=profile[0]*run/span
	var cap:float=profile[4]
	var deck:Vector3=profile[5]
	var normal=Basis(Vector3.UP,PI*.5 if across else 0.)
	var y=height+profile[0]+.043+.5*cap-.5*drop
	var length=2.*(depth+profile[1]-.68*profile[2])
	for sign_x in [-1.,1.]:
		var pos=normal*Vector3(sign_x*run*.5,y,0.)
		var rot=normal*Basis(Vector3.BACK,-sign_x*atan2(drop,run))
		k.solid(pos,Vector3(Vector2(run,drop).length()+.041,.139+cap*.769,length),null,rot.get_euler())
	if profile[2]>.01:
		# Close the gable ends in the small hipped portion outside the eaves.
		for s in [-1.,1.]:
			var end=normal*Vector3(0.,height-.168,s*(depth+profile[1]-.316*profile[2]))
			k.solid(end,Vector3(run*1.63,.222,.695*profile[2]),null,normal.get_euler())
	# Keep a descending player and skyward rays above the occupied
	# cross-gables, signal gallery and the two chart-room turrets.
	match style:
		"wheat":
			k.solid(Vector3(0.,3.862,1.921),Vector3(2.02,2.179,.979))
		"mill","granite":
			var x=.714 if style=="mill" else -.828
			k.solid(Vector3(x,height+profile[0]-.749,1.063),Vector3(1.326,.915,.592))
		"signaler":
			k.solid(Vector3(.624,height+profile[0]+.722,.036),Vector3(1.408,1.612,1.366))
		"astral","aurora":
			var frost=style=="aurora"
			var r=1.049 if frost else 1.137
			var y0=height+profile[0]+(.994 if frost else .763)
			var node=k.solid(Vector3(-.174 if frost else .173,y0,-.07),Vector3.ONE)
			var dome=SphereShape3D.new()
			dome.radius=r
			node.shape=dome
	var porch:float=plan[5]
	k.solid(Vector3(deck.x,deck.y,dims.y+porch*.5),Vector3(deck.z*2.,.187,porch))
	if style in ["funaya","machiya","cape","onsen","riggers","pearl"]:
		for s in [-1.,1.]:
			k.solid(Vector3(s*(deck.z-.117),deck.y*.5,dims.y+porch-.064),Vector3(.151,deck.y,.16))

func _steps(tr,door,style,sill):
	var dock=style in ["cape","funaya","machiya","onsen","riggers","pearl"]
	var x=door.x
	var z=door.z
	var inset=sill if dock else .1
	if dock:
		var wide=Frames.ITEMS[style][0].x*2.+.298
		var p=Vector3(0,-.087,z+inset*.5)
		k.b(p,Vector3(wide,.162,inset+.13),PIER,"boards")
		k.solid(p,Vector3(wide,.162,inset+.13))
		for sign_x in [-1.,1.]:
			var edge=sign_x*(wide*.5-.159)
			var len_m=maxf(.27,-_ground(tr,edge,z+inset)+.231)
			k.b(Vector3(edge,-.5*len_m,z+inset-.066),Vector3(.191,len_m,.191),PIER,"boards")
		if style=="funaya":x=1.442
	# The porch and firewood rack actually carry the bundles and sacks.
	if style in ["hearth","croft","wheat","sawyer"]:
		var xs=[-1.534,1.797] if style=="wheat" else [-1.566]
		for cx in xs:
			var wid=.733 if cx>0. else 1.682
			var span=.732 if style=="wheat" else .564
			k.b(Vector3(cx,-.053,z+span*.5),Vector3(wid,.118,span+.047),PIER,"boards")
			for sign_x in [-1.,1.]:
				var px=cx+sign_x*(wid*.5-.093)
				var foot=maxf(.19,-_ground(tr,px,z+span)+.126)
				k.b(Vector3(px,-foot*.5,z+span-.087),Vector3(.144,foot,.129),PIER,"boards")
			k.solid(Vector3(cx,.291,z+span*.49),Vector3(wid,.673,span))
	if style in ["hearth","watch","fort","aurora","sawyer","apiary"]:
		var cx=Frames.ITEMS[style][0].x-.786
		for side in [-1.,1.]:
			var edge=cx+side*.611
			var length=maxf(.176,-_ground(tr,edge,z+.527)+.177)
			k.b(Vector3(edge,-length*.5,z+.527),Vector3(.119,length,.127),PIER,"boards")
	var depth=maxf(.128,-_ground(tr,x,z+inset+.52))
	var count=clampi(ceili(depth/.189),1,6)
	var run=minf(1.49-inset,.266*count)
	var grade=maxf(.124,-_ground(tr,x,z+inset+run))
	# Very steep riverbanks need a transverse flight along the facade.
	if grade>1.13 or grade>run*1.044:
		var s=-1. if _ground(tr,x-1.5,z+inset+.46)>_ground(tr,x+1.5,z+inset+.46) else 1.
		if x>.95:s=-1.
		if x<-.95:s=1.
		var home=Vector3(x,-.106,z+inset+.351)
		k.b(home,Vector3(1.22,.219,.822),OCHRE,"boards")
		k.solid(home,Vector3(1.139,.217,.821))
		var room=clampf(2.71-x*s-.56,1.2,3.17)
		for sign_x in [-1.,1.]:
			var px=home.x+sign_x*.498
			var l=maxf(.243,-_ground(tr,px,home.z+.302)+.194)
			k.b(Vector3(px,-l*.5,home.z+.302),Vector3(.147,l,.137),DARK,"boards")
		var landing=Vector3(x+s*(.56+room),0.,home.z)
		var fall=maxf(.17,-_ground(tr,landing.x,landing.z))
		var n=clampi(ceili(fall/.202),2,13)
		for j in n:
			var foot=Vector3(x+s*(.56+(j+.5)*room/n),-fall*(j+.75)/n,home.z)
			k.b(foot,Vector3(room/n-.006,.143,.779),OCHRE,"boards")
			if j%3==0:
				var l=maxf(.24,foot.y-_ground(tr,foot.x,foot.z)+.178)
				k.b(foot-Vector3.UP*l*.5,Vector3(.121,l,.505),DARK,"boards")
		var offset=Vector3(x+s*(.56+.5*room),-fall*.5-.061,home.z)
		var tilt=Vector3(0.,0.,-s*atan2(fall,room))
		k.solid(offset,Vector3(Vector2(fall,room).length(),.142,.781),null,tilt)
		_brace(Vector3(x+s*.54,-.146,home.z+.349),Vector3(landing.x,-fall-.074,home.z+.349),.102,DARK)
		var rail_start=Vector3(x+s*.569,.817,home.z+.364)
		var rail_end=Vector3(landing.x,.803-fall,home.z+.364)
		for t in [.0,.5,1.]:
			var peg=rail_start.lerp(rail_end,t)
			k.b(peg-Vector3.UP*.436,Vector3(.072,.907,.07),PIER,"boards")
		_brace(rail_start,rail_end,.064,OCHRE)
		return
	for j in count:
		var pz=z+inset+run*(j+.5)/count
		var py=-grade*(j+.5)/count
		var thickness=maxf(.158,py-_ground(tr,x,pz)+.176)
		k.b(Vector3(x,py-thickness*.5,pz),Vector3(1.311,thickness,run/count-.003),SALT,"block")
	k.solid(Vector3(x,-grade*.5-.079,z+inset+run*.5),Vector3(1.313,.148,Vector2(grade,run).length()),null,Vector3(atan2(grade,run),0.,0.))

# An explicit style selects one of Frames.ITEMS while retaining this
# street's numbering and palette. For example, use "hearth" for the deep
# snow log cabin or "croft" for an unburied homestead. Empty selects the
# district rotation in SHELL. Returns tr, extent and world-space door,
# lamp and (where present) smoke positions for the surrounding yard.
func cottage(p,a,id,j,snow,coast,trim,style=""):
	var seen=counts.get(id,0)
	counts[id]=seen+1
	var choices=SHELL.get(id,["hearth" if snow else ("cape" if coast else "mill")])
	if not Frames.ITEMS.has(style):style=choices[posmod(maxi(seen,j),choices.size())]
	var plan=Frames.ITEMS[style]
	var size:Vector2=plan[0]
	var tr=Transform3D(Basis(Vector3.UP,a),p)
	var range_y=_seat(tr,size)
	var stilt=style in ["cape","funaya","pearl","riggers"] or range_y.y-range_y.x>1.86
	tr.origin.y=range_y.y+(.417 if stilt else .119)
	k.frame=tr
	var tone=Color(trim).lightened(.146+.12*(seen%3))
	if style=="funaya":tone=Color("d0c3a3")
	if style=="machiya":tone=Color("995b38")
	if style=="onsen":tone=Color("956b59")
	if style=="mani":tone=Color("8e382e")
	if style=="pearl":tone=Color("458d83")
	var paint=_paint(tone)
	var shell=_asset(style,paint,tr,false)
	_asset(style,paint,tr,true)
	var drop=tr.origin.y-range_y.x+.294
	if style=="rescue":_camp(tr,size,drop)
	else:_base(tr,size,drop,stilt)
	if style in ["sawyer","apiary"]:_rack(tr,size,style)
	_steps(tr,plan[2],style,plan[5])
	_cover(style,plan)
	var high=plan[1]
	if style!="rescue":
		k.solid(Vector3(0.,high*.5,0.),Vector3(size.x*2.+.044,high,size.y*2.+.044))
		k.occlude(Vector3(0,high*.5,0),Vector3(size.x*2.-.744,high-.46,size.y*2.-1.034))
	if style=="mani":
		k.solid(Vector3(-.251,high+.563,-.132),Vector3(2.62,1.184,2.46))
	var id_text="%02d  ·  %02d"%[id,seen+1]
	var plate=Vector3(-.793,1.446,size.y+.259)
	if style in ["funaya","machiya","air","onsen"]:plate=Vector3(-size.x+.219,1.31,size.y+.119)
	if style=="rescue":plate=Vector3(-.794,1.443,size.y+.246)
	k.b(plate-Vector3.BACK*.081,Vector3(.378,.127,.156),PIER,"boards")
	k.b(plate,Vector3(.43,.203,.047),DARK,"boards")
	var label=k.label3(id_text,plate+Vector3.BACK*.031,.091,"ffefa9",.0,true)
	label.visibility_range_end=23.
	label.visibility_range_end_margin=2.5
	var record={"id":id,"style":style,"tr":tr,"extent":size,"door":tr*plan[2],
		"smoke":tr*plan[4] if plan[4].is_finite() else Vector3.INF,
		"lamp":tr*(plan[3]+Vector3(.0,-.014,.217)),"mesh":shell}
	homes.append(record)
	return record

func step(dt):
	timer-=dt
	var p=w.g.player.position
	var n=clampf(w.land.night,0.,1.)
	var wet=clampf(w.weather.wet,0.,1.)
	if timer>0. and last_place.distance_squared_to(p)<169.:return
	timer=.327
	last_place=p
	if absf(wet-wetness)>.041 or absf(n-night)>.008:
		for key in DUSK_MATS:
			var mat=catalog[key]
			mat.set_shader_parameter("night",n)
			mat.set_shader_parameter("rain",wet)
		night=n
	if absf(wet-wetness)>.041:
		wetness=wet
		for pair in wet_surfaces:pair[0].roughness=pair[1]*(1.-wet*.46)
		for mat in paints.values():mat.set_shader_parameter("rain",wet)
	var lights=[]
	if n>.075 or wet>.27:
		for home in homes:
			var d=home.lamp.distance_squared_to(p)
			if d<1764.:lights.append([d,home.lamp,home.style])
		lights.sort_custom(func(a,b):return a[0]<b[0])
	for i in pools.size():
		var light=pools[i]
		if i>=lights.size():
			light.visible=false
			continue
		light.position=lights[i][1]
		var filtered=lights[i][2]=="aurora"
		light.light_color=Color("e96249") if filtered else Color("ffb567")
		light.light_energy=(.18+1.38*n+.284*wet)*(.69 if filtered else 1.)
		light.visible=true
