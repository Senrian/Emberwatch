extends RefCounted
const COAST=[4,5,7,16,17,18]
const SNOW=[11,12,13,14,15,20,21,22,24]
const STONE=[3,9,12,15,16,20,22]
const ACCENTS=["933f2c","466247","b07029","385264","356865","a4482e","6f3942","224660","8b5327","52514e","735132","943d35","343d4a","3a565c","a34e29","454750","556376","467462","8f4c2d","664b33","597ca2","426c62","314255","90372b","365545"]
var k
var w
var crafts

func _init(world):
	w=world
	crafts=preload("res://scripts/relay_crafts.gd").new(w)
	k=w.places.k

func span(a,b,r,tone,mat="boards",kind="box"):
	var axis=b-a
	k.b((a+b)*.5,Vector3(r,axis.length(),r),tone,mat,kind,Quaternion(Vector3.UP,axis.normalized()).get_euler())

func prop(key,p,yaw=0.,size=1.):
	return k.model(key,p,yaw,Vector3.ONE*size,72.)

func draw_stand(id,tr,title,stock):
	k.region=620+id
	k.at(tr.origin,tr.basis.get_euler().y)
	var snow=id in SNOW
	var coast=id in COAST
	var stone=id in STONE
	var tone=ACCENTS[id%ACCENTS.size()]
	var mats="block" if stone else "boards"
	var post="54412f" if not coast else "97826a"
	var top=.112
	var office=id>30
	if office:top=.062
	else:
		# Separate, scribed foundation on the relief and a low threshold.
		for j in 18:
			var z=-1.693+j*.208
			k.b(Vector3(0,.057,z),Vector3(5.84,.11,.203),"b89a77" if j%4 else "97755c","boards")
		k.solid(Vector3(0,-.31,.04),Vector3(5.8,.83,3.6))
		for side in [-1.,1.]:
			for end in [-1.,1.]:
				var p=Vector3(side*2.64,0,end*1.56)
				k.b(p+Vector3.UP*.12,Vector3(.269,5.26,.267),post,"boards")
				k.b(p+Vector3.UP*.27,Vector3(.36,.39,.344),"888077","block")
				for y in [.57,2.19,2.51]:k.b(p+Vector3.UP*y,Vector3(.302,.074,.301),"4f4438","rust")
				span(p+Vector3.UP*2.03,p+Vector3(-side*.591,2.64,0),.127,post)
				span(p+Vector3.UP*2.03,p+Vector3(0,2.64,-end*.592),.125,post)
			k.b(Vector3(0,2.628,side*1.56),Vector3(5.99,.22,.18),post,"boards")
		var closed=snow or stone
		var h=2.54 if closed else 1.15
		k.b(Vector3(0,.11+h*.5,-1.58),Vector3(5.22,h,.161),"947b60" if not stone else "9a978d",mats)
		k.solid(Vector3(0,.11+h*.5,-1.58),Vector3(5.22,h,.168))
		if not coast:
			for side in [-1.,1.]:
				k.b(Vector3(2.66*side,.638,0),Vector3(.16,1.09,3.06),tone,"boards")
				k.solid(Vector3(2.66*side,.638,0),Vector3(.16,1.09,3.06))
				k.b(Vector3(2.66*side,1.2,0),Vector3(.24,.093,3.22),post,"boards")
		if closed:
			var x=.78 if id%2 else -.71
			k.b(Vector3(x,1.76,-1.48),Vector3(1.63,.951,.079),"f1bd72","glow")
			for j in range(-2,3):k.b(Vector3(x+j*.398,1.76,-1.425),Vector3(.041,1.11,.044),post,"boards")
			for j in range(-1,2):k.b(Vector3(x,1.76+j*.47,-1.41),Vector3(1.88,.061,.058),post,"boards")
			prop("@barrel_stove",Vector3(-2.01,.106,-.897),.26,.9)
			k.b(Vector3(-2.07,2.447,-1.023),Vector3(.143,3.173,.141),"373936","rust","round")
			k.b(Vector3(-2.07,4.06,-1.023),Vector3(.33,.105,.333),"414646","rust","cone")
		if snow:
			for side in [-1.,1.]:
				var r=Vector3(0,0,-side*.349)
				k.b(Vector3(side*1.542,3.23,0),Vector3(3.39,.131,4.49),tone,"boards","box",r)
				k.b(Vector3(side*1.546,3.344,0),Vector3(3.39,.117,4.526),"ebf1fc","frost","box",r)
				for j in [-1.,1.]:span(Vector3(0,3.73,j*2.237),Vector3(side*3.078,2.627,j*2.237),.165,post)
		elif coast:
			# Sagged, two-colour sailcloth on the harbour stalls.
			for j in 13:
				var x=(j-6.)*.492
				for s in [-1.,1.]:
					var col=tone if j%2==0 else "dfd7b6"
					k.b(Vector3(x,2.973-.126*cos(x),s),Vector3(.501,.059,2.17),col,"base","box",Vector3(.249*s,0,.127*sin(x)))
					k.b(Vector3(x,2.617-.126*cos(x),s*2.017),Vector3(.493,.241,.04),col,"base")
		else:
			k.b(Vector3(0,2.961,0),Vector3(6.44,.166,4.49),tone,"steel","box",Vector3(-.126,0,0))
			for i in 15:k.b(Vector3((i-7)*.44,3.064,.0),Vector3(.051,.062,4.53),"413c37","rust","box",Vector3(-.126,0,0))
			span(Vector3(-2.797,2.67,-2.08),Vector3(2.79,2.67,-2.08),.113,"69605a","rust","pipe")
		k.b(Vector3(0,2.377,1.661),Vector3(2.79,.473,.109),tone,"boards")
		k.label3(title,Vector3(.0,2.371,1.722),.237,"ffebc1")
		prop("@wooden_lantern_01",Vector3(-2.472,1.183,1.39),-.74,.92)
		k.lamp(Vector3(-1.71,1.95,1.08),"ffc085",1.46,5.3)
		prop("wooden_crate_02",Vector3(-2.06,top,.86),.08,1.17)
		if not closed:prop("@wooden_barrels_01",Vector3(-1.82,top,-.82),.6,.82)
		if id in [2,4,6,8,11,17,21,23,24]:
			prop("+wicker_basket_01",Vector3(1.68,top,1.18),-.06,1.4)
			prop("+potted_plant_01",Vector3(-1.45,top,1.37),.13,1.3)
		else:prop("@wooden_military_crate",Vector3(1.942,top,1.146),-.09,.85)
		w.places.footprint(tr.origin,3.52)
	k.model("wooden_table_02",Vector3(0,top,.317),0.,Vector3(2.18,1.,1.06),92.)
	k.solid(Vector3(0,top+.385,.317),Vector3(2.45,.77,.751))
	if office:k.label3(title,Vector3(0,top+.57,.71),.159,"ffe5af")
	var y=top+.802
	var stock_asset={0:"+long_life_food",1:"+pot_enamel_01",3:"+wooden_bowl_01",4:"+binder_notebook",5:"+long_life_food",6:"+seadogs_compass",7:"+metal_toolbox",8:"+cross_pein_hammer",9:"+handsaw_wood",10:"ammo_box"}
	prop(stock_asset[stock],Vector3(-.665,y,.31),-.18,1.28)
	prop("+wooden_cutting_board" if stock<4 else "+binder_notebook",Vector3(.16,y,.275),.3,1.02)
	if stock in [0,1,3]:
		for n in 3:prop("+food_apple_01",Vector3(.061+.123*n,y+.02,.305+.077*cos(n*PI)),n*1.9)
	if id in [3,13,22]:prop("vintage_radio_transceiver",Vector3(.842,y,.213),-.24,.81)
	else:prop("@wooden_lantern_01",Vector3(.942,y,.32),-.28,.786)
	crafts.furnish(id,tr,tone)
	k.flush()

func guard(id,p,center,r):
	k.region=711+id
	k.at(p)
	var stone=id in STONE
	var coast=id in COAST
	var mat="block" if stone else "boards"
	var h=3.78 if not stone else 4.451
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			k.b(Vector3(side*.491,h*.5-.639,end*.491),Vector3(.22,h+1.31,.22),"654736",mat)
		span(Vector3(.48,0.,side*.511),Vector3(-.48,h,side*.511),.097,"49372b")
		span(Vector3(-.48,0.,side*.5),Vector3(.48,h,side*.5),.099,"765442")
	k.b(Vector3(0,h-.04,0),Vector3(1.79,.218,1.79),"635741","rust")
	k.solid(Vector3(0,h*.5-.55,0),Vector3(1.17,h+1.1,1.17))
	k.b(Vector3(0,h-.41,0),Vector3(1.215,.314,1.217),"253734","steel")
	k.b(Vector3(0,h-.41,0),Vector3(1.221,.065,1.223),"8fffd0","glow")
	# Broken runs face the exposed terrain. Leave paths to water and aircraft.
	if id!=1 and id<31 and id not in [12,23,24,14,15]:
		var heading=atan2(p.x-center.x,p.z-center.z)
		var radius=p.distance_to(Vector3(center.x,p.y,center.z))
		for j in range(-3,4):
			var a=heading+(j-.5)*3.7/radius
			var b=a+3.7/radius
			var left=center+Vector3(sin(a),0.,cos(a))*radius
			var right=center+Vector3(sin(b),0.,cos(b))*radius
			if id in [25,26,27] and (absf(left.x-center.x)<32. or absf(left.z-center.z)<11.):continue
			left.y=w.height(left.x,left.z)
			right.y=w.height(right.x,right.z)
			if minf(left.y,right.y)<-7. or absf(left.y-right.y)>2.4:continue
			var size=1.18 if coast else (2.63 if stone else 1.96)
			var n=left+Vector3.UP*(size*.5-.36)
			k.at()
			k.b(n,Vector3(.32,size+1.21,.32),"867460",mat)
			if j%3==0:
				k.b(left+Vector3.UP*(size+.32),Vector3(.168,.353,.173),"ffd49b","glow")
				k.b(left+Vector3.UP*(size+.52),Vector3(.43,.117,.44),"3d4642","steel")
			var d=right-left
			var ang=Vector3(0,atan2(-d.z,d.x),atan2(d.y,3.7))
			var mid=(left+right)*.5
			var panel=Vector3(d.length()+.055,size+.63,.238 if not stone else .489)
			k.b(mid+Vector3.UP*(size*.5-.36),panel,"88765c" if not stone else "948c7f",mat,"box",ang)
			k.solid(mid+Vector3.UP*(size*.5-.36),panel,null,ang)
			span(left+Vector3.UP*size,right+Vector3.UP*size,.239,"665649",mat)
			if id in SNOW:span(left+Vector3.UP*(size+.115),right+Vector3.UP*(size+.115),.193,"e8eef5","frost")
	k.flush()
	return p+Vector3.UP*(h+.07)

func mail_stand(id,tr,title):
	# The river bends and the instrument huts follow the towpath. Keep the
	# mailbox independent so that the walking route still works in either order.
	k.region=620+id
	k.at(tr.origin,tr.basis.get_euler().y)
	var paint=["52674a","3e5767","914a32","703e37","356e68","625740","504d5b"][id-35]
	for side in [-1.,1.]:
		for s in [-1.,1.]:
			var p=Vector3(side*1.661,-.13,s*1.19)
			k.b(p,Vector3(.176,5.41,.176),"604632","boards")
			k.b(p+Vector3.UP*1.107,Vector3(.195,.087,.196),"786956","rust")
			span(p+Vector3.UP*1.91,p+Vector3(-side*.71,2.54,0),.133,"71533f")
		k.b(Vector3(0,2.394,side*1.19),Vector3(3.83,.187,.182),paint,"boards")
		k.b(Vector3(side*1.638,.627,.0),Vector3(.134,.124,2.61),"72563e","boards")
	k.b(Vector3(0,2.615,.06),Vector3(4.091,.157,3.19),paint,"rust","box",Vector3(.081,0.,0.))
	k.b(Vector3(0,1.157,-1.204),Vector3(3.235,2.65,.125),"79654e","boards")
	k.solid(Vector3(0,1.11,-1.196),Vector3(3.29,2.68,.143))
	for j in 13:k.b(Vector3(0,.048,(j-6)*.22),Vector3(3.67,.124,.215),"996c51","boards")
	k.solid(Vector3(0,-.343,.02),Vector3(3.62,.893,2.85))
	var lip=tr*Vector3(.0,.0,1.96)
	var drop=clampf(tr.origin.y+.104-w.height(lip.x,lip.z),.09,.42)
	var tilt=Vector3(atan2(drop,.547),0,0)
	var board=Vector3(0,.066-drop*.5,1.69)
	var size=Vector3(2.39,.085,Vector2(.574,drop).length())
	k.solid(board,size,null,tilt)
	k.b(board,size,"947250","boards","box",tilt)
	k.b(Vector3(0,2.158,1.24),Vector3(2.47,.41,.14),paint,"boards")
	k.label3(title,Vector3(0,2.157,1.33),.189)
	prop("wooden_table_02",Vector3(-.64,.111,.415),0.,1.)
	k.solid(Vector3(-.64,.505,.415),Vector3(1.149,.81,.64))
	prop(["+potted_plant_01","+wooden_bowl_01","+handsaw_wood","+long_life_food","+binder_notebook","+cross_pein_hammer","+wooden_bucket_02"][id-35],Vector3(-.478,.915,.43),-.24,.91)
	prop("@wooden_lantern_01",Vector3(-1.036,.916,.47),.35,.72)
	k.lamp(Vector3(-.931,1.434,.358),"ffc894",1.46,4.37)
	prop("+wooden_stool_01",Vector3(1.377,.109,.859),.09)
	crafts.furnish(id,tr,paint)
	w.places.footprint(tr.origin,2.52)
	k.flush()
