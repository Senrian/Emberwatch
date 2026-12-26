extends RefCounted
# Original mono Foley. The hearth and open west sash use independent emitters
# so moving from the gallery into the room changes the stereo image naturally.
const HOUSE=preload("res://scripts/lookout_lodge.gd")
const TRACK=Vector3(HOUSE.ENTRY,HOUSE.DECK+2.24,HOUSE.FRONT)
const WINDOW=Vector3(-HOUSE.WALL,HOUSE.DECK+1.603,.0)
const EQUIPMENT=HOUSE.RADIO+Vector3.UP*1.362
var g
var root
var voices={}
var last=Vector3.INF
var next=1.7
var step_count=0
var fade=.0
var active=false

func _init(parent,game):
	g=game
	root=parent
	_emit("track",TRACK,-13.8,4.,16.)
	_emit("winch",HOUSE.LEVER+Vector3.UP,-17.9,3.,13.)
	_emit("embers",HOUSE.STOVE+Vector3.UP*.674,-55.,2.82,9.,true)
	_emit("sash",WINDOW,-55.,2.88,9.74,true)
	_emit("station",EQUIPMENT,-18.86,3.3,12.)
	_emit("receipt",EQUIPMENT,-16.81,3.3,12.)
	_emit("cedar0",HOUSE.VERTICAL,-22.1,2.1,6.)
	_emit("cedar1",HOUSE.VERTICAL,-22.7,2.1,6.)

func _emit(id,p,volume,scale,reach,repeat=false):
	var voice=AudioStreamPlayer3D.new()
	voice.name="Sound_"+id
	var sample=load("res://assets/lookout/"+id+".wav")
	if repeat:
		sample=sample.duplicate()
		sample.loop_begin=0
		sample.loop_end=maxi(1,roundi(sample.get_length()*sample.mix_rate)-1)
		sample.loop_mode=AudioStreamWAV.LOOP_FORWARD
	voice.stream=sample
	voice.position=p
	voice.volume_db=volume
	voice.unit_size=scale
	voice.max_distance=reach
	voice.max_db=volume+6.
	voice.attenuation_filter_cutoff_hz=6970.
	voice.attenuation_filter_db=-12.
	root.add_child(voice)
	voices[id]=voice

func cue(id,rate=1.):
	if g.testing:return
	if id=="station":voices.receipt.stop()
	if id=="receipt":voices.station.stop()
	var voice=voices[id]
	voice.pitch_scale=rate
	voice.play()

func stop():
	for voice in voices.values():voice.stop()
	active=false
	last=Vector3.INF
	fade=.0

func _volume(voice,db,mix_value):
	voice.volume_db=db+linear_to_db(maxf(.001,mix_value))
	voice.max_db=db+4.+linear_to_db(maxf(.001,mix_value))
	if mix_value>.009:
		if not voice.playing:voice.play()
	elif voice.playing:voice.stop()

func step(dt,p,inside,house):
	if g.testing:return
	if p.distance_squared_to(HOUSE.VERTICAL)>29.*29.:
		if active:stop()
		return
	active=true
	fade=minf(1.,fade+dt*.824)
	var door_mix=1. if inside else (.113+.173*house._shut+.18*house._open)
	_volume(voices.embers,-20.9,house._heat*door_mix*fade)
	_volume(voices.sash,-28.1,house._open*fade*clampf(house.speed*.19,.2,1.05))
	voices.sash.pitch_scale=.803+house.speed*.026
	# A quiet creak every few metres, anchored to the board underfoot.
	if last!=Vector3.INF and g.player.is_on_floor():
		var stride=p.distance_to(last)
		var stairs=p.z< -3.03 and p.z> -11.804 and p.x> -7.63 and p.x<8.824 and p.y>4.988
		var deck=absf(p.y-HOUSE.DECK)<.14 and absf(p.x)<HOUSE.HALF and absf(p.z)<HOUSE.VERANDA
		if (stairs or deck) and stride<.441:
			next-=stride
			if next<=.0:
				step_count+=1
				next=2.181+.671*sin(step_count*5.36)
				var id="cedar0" if step_count%2==0 else "cedar1"
				voices[id].position=p
				cue(id,.731+.113*cos(step_count*7.561))
	last=p
