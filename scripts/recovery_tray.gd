extends Node3D

# Removable contents and the hinged shield live on the right of the
# transceiver. The tray and its supporting collision stay after pickup.
var cover:Node3D
var item:Node3D
var indicators=[]
var off
var on
var opened=false

func setup(k,kind,seals,ready,taken):
	name="ServiceBay"
	position=Vector3(.344,.75,.016)
	var metal=k.uniform("675d4a",.78,.48)
	var black=k.uniform("242825",.29,.58)
	var rim=k.uniform("99997e",.86,.31)
	off=k.uniform("5d4229",.32,.52)
	on=k.uniform("61ecb3",.21,.33,2.06)
	k.part(self,Vector3.ZERO,Vector3(.535,.037,.395),black)
	for s in [-1.,1.]:
		k.part(self,Vector3(s*.257,.046,0),Vector3(.019,.115,.395),metal)
		k.part(self,Vector3(0,.012,s*.192),Vector3(.531,.058,.017),rim)
		k.part(self,Vector3(s*.176,.165,-.169),Vector3(.036,.108,.036),rim,"round",Vector3(0,0,PI*.5))
		k.part(self,Vector3(s*.217,.01,.203),Vector3(.018,.01,.018),black,"pipe",Vector3(PI*.5,0,0))
	for i in 3:
		indicators.append(k.part(self,Vector3((i-1)*.054,.01,.204),Vector3(.026,.014,.026),off,"round",Vector3(PI*.5,0,0)))
	cover=Node3D.new()
	add_child(cover)
	cover.position=Vector3(0,.165,-.169)
	k.part(cover,Vector3(0,0,.175),Vector3(.491,.007,.35),k.uniform("80b5b743",.1,.17,0.,true))
	for s in [-1.,1.]:
		k.part(cover,Vector3(s*.241,0,.174),Vector3(.014,.016,.361),rim)
		k.part(cover,Vector3(0,0,.175+s*.172),Vector3(.493,.019,.017),metal)
	k.part(cover,Vector3(0,.013,.353),Vector3(.127,.035,.045),black)
	if not taken:
		item=Node3D.new()
		add_child(item)
		item.position=Vector3(0,.021,.025)
		match kind:
			0:_cassette(k,black,rim)
			1:_meds(k,black,rim)
			2:_filter(k,black,rim)
	update_locks(seals,ready,taken,false)
	for part in find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end=17.
		part.visibility_range_end_margin=1.5
		part.cast_shadow=0

func _cassette(k,black,rim):
	item.name="FieldRecording"
	item.rotation=Vector3(.48,-.1,0)
	item.position.y+=.038
	var paper=k.uniform("e9d8b4",0.,.91)
	k.part(item,Vector3.ZERO,Vector3(.176,.024,.115),black)
	k.part(item,Vector3(0,.012,-.008),Vector3(.16,.002,.083),paper)
	k.part(item,Vector3(0,.014,-.034),Vector3(.158,.002,.012),"c3542f")
	k.part(item,Vector3(0,.014,.004),Vector3(.123,.002,.037),black)
	for s in [-1.,1.]:
		k.part(item,Vector3(s*.039,.016,.004),Vector3(.029,.005,.029),paper,"round")
		k.part(item,Vector3(s*.039,.019,.004),Vector3(.015,.004,.015),black,"pipe")
		k.part(item,Vector3(s*.064,.013,.044),Vector3(.008,.005,.008),rim,"round")

func _meds(k,black,rim):
	item.name="CoolPack"
	var ceramic=k.uniform("d7e3d6",.23,.42)
	k.part(item,Vector3(0,.034,0),Vector3(.312,.066,.178),ceramic)
	k.part(item,Vector3(0,.043,0),Vector3(.317,.013,.182),"207282")
	k.part(item,Vector3(0,.068,0),Vector3(.295,.01,.158),black)
	for i in 4:
		for j in 2:
			var p=Vector3((i-1.5)*.064,.094,(j-.5)*.069)
			k.part(item,p,Vector3(.048,.054,.048),k.uniform("703b1f",.2,.17),"round")
			k.part(item,p-Vector3.UP*.004,Vector3(.049,.027,.049),ceramic,"round")
			k.part(item,p+Vector3.UP*.03,Vector3(.037,.015,.037),rim,"round")
			k.part(item,p+Vector3.UP*.038,Vector3(.027,.004,.027),"299793" if j else "d89338","round")

func _filter(k,black,rim):
	item.name="FilterCartridge"
	var axis=Vector3(0,0,PI*.5)
	var pleats=k.uniform("dec89d",.05,.84)
	k.part(item,Vector3.UP*.066,Vector3(.109,.305,.109),pleats,"round",axis)
	for i in 13:
		k.part(item,Vector3((i-6)*.021,.066,0),Vector3(.115,.008,.115),rim,"round",axis)
	for s in [-1.,1.]:
		k.part(item,Vector3(s*.152,.066,0),Vector3(.129,.039,.129),black,"round",axis)
		k.part(item,Vector3(s*.174,.066,0),Vector3(.111,.014,.111),"c58f44","round",axis)
		k.part(item,Vector3(s*.196,.066,0),Vector3(.049,.037,.049),rim,"round",axis)

func update_locks(seals,ready,taken,animate=true):
	for i in indicators.size():
		indicators[i].material_override=on if not taken and (ready or seals>i) else off
	if ready and not opened:
		opened=true
		if animate:cover.create_tween().tween_property(cover,"rotation:x",-1.89,.36).set_trans(Tween.TRANS_SINE)
		else:cover.rotation.x=-1.89

func collect(camera):
	update_locks(3,true,true)
	if not item:return
	var target=to_local(camera.global_position+camera.global_basis*Vector3(.16,-.14,-.44))
	var motion=item.create_tween()
	if cover.rotation.x>-.95:motion.tween_interval(.17)
	motion.tween_property(item,"position",item.position+Vector3.UP*.245,.16).set_trans(Tween.TRANS_SINE)
	motion.tween_property(item,"position",target,.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	motion.tween_callback(item.queue_free)
	item=null
