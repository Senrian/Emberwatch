extends RefCounted
# Each scene owns one gain envelope. Two channels suffice for a normal
# crossfade. A third lets a sudden alarm interrupt an unfinished fade.
const TITLES={
	"brisa":"白城海风", "quinta":"西屿暮曲",
	"pass":"山口巡行", "lake":"白帆与晨雾",
	"old_city":"第七街的灯", "east_city":"澄湾晚班车", "jiangnan":"桑塘水色",
	"islands":"南风过岛", "highlands":"雾岭来信", "north_snow":"雪落杉梢",
	"south_rail":"开往日暮坂", "river_valley":"溪流与白鹿", "western_pass":"山口风铃",
	"fortress":"长垣夜更", "straits":"远海商船", "valley":"北岸原野", "storm":"破城之前"
}
const DIR="res://assets/east29/music/"
const HOLD=1.68
const FADE=3.18
var w
var g
var voices=[]
var candidate=""
var stable=0.
var selected=""
var prior=Vector3.INF
var paused={}
var mix_level=.0
var switches=0
var known={}

func _init(world):
	w=world
	g=w.g
	for i in 3:
		var channel=AudioStreamPlayer.new()
		channel.name="RegionScore"+str(i)
		channel.volume_db=-80.
		g.add_child(channel)
		w.music.append(channel)
		voices.append({"node":channel,"gain":.0,"title":""})

static func path(name:String)->String:
	return ("res://assets/north/" if name in ["valley","storm"] else DIR)+name+".ogg"

static func region(q:Vector2)->String:
	var x=q.x
	var z=q.y
	if x<0. and z>4096.:
		if x> -2590. and z<5740. and x< -720.:return "quinta"
		return "brisa"
	if x>4096. and z< -1024.:
		if x>12360. or (x>7230. and x<11128. and z> -2670.):return "lake"
		return "pass"
	if z>4096. or (x>4096. and z>=-1024.):
		if x>9610.:
			if z>3750.:return "straits"
			if z<996. or z>2020.:return "highlands"
			if x>12183 and x<12941:return "east_city"
			return "jiangnan"
		if z>3470.:return "islands"
		if z>2220. or (x>=8470. and z>973.):return "straits"
		if x>6200. and x<7910. and z>608.:return "east_city"
		if z< -125. or (x<5100 and z<610):return "highlands"
		return "jiangnan"
	if z< -1230.:
		if absf(z-preload("res://scripts/ridgewall.gd").line(x))<105.:return "fortress"
		return "north_snow"
	if x< -2130.:return "western_pass"
	if z>2100.:return "south_rail"
	if z>1290.:return "islands"
	if z>650. and x> -1600. and x<450.:return "old_city"
	if z< -660. and x< -419.:return "river_valley"
	if z< -941. or (x>2000. and z<.0):return "north_snow"
	return "valley"

func wanted()->String:
	if not g.playing or g.loading:return ""
	if not w.enabled:return "storm" if g.fighting else "old_city"
	if w.in_battle():return "storm"
	if w.east and w.east.watch and w.east.watch.siren:return "fortress"
	var p=g.player.position
	if p.x>9960. and p.x<10264. and p.z>=-6. and p.z<238.:return "fortress"
	if w.flight and w.flight.active and w.flight.agl>150.:return "highlands"
	return region(Vector2(p.x,p.z))

func title()->String:
	return TITLES.get(selected,TITLES.get(wanted(),""))

func retain(voice):
	var n=voice.node
	if n.playing and n.stream and voice.title!="":
		paused[voice.title]=fposmod(n.get_playback_position(),maxf(.1,n.stream.get_length()))
	n.stop()
	n.stream=null
	voice.gain=.0
	voice.title=""

func choose(id):
	if selected==id:return
	selected=id
	switches+=1
	if id.is_empty():return
	var take=voices[0]
	for voice in voices:
		if voice.title==id:return
		if voice.gain<take.gain:take=voice
	if take.title!="":retain(take)
	var filename=path(id)
	if not known.has(id):known[id]=ResourceLoader.exists(filename)
	if not known[id]:
		push_warning("Soundtrack file missing: "+filename)
		return
	var song=load(filename)
	if not song:return
	song.loop=true
	take.title=id
	take.node.stream=song
	take.node.volume_db=-78.
	take.node.stream_paused=false
	take.node.play(paused.get(id,.0))

func step(dt:float,testing_audio=false):
	if g.testing and not testing_audio:return
	var next=wanted()
	var p=g.player.position
	var jumped=prior.distance_squared_to(p)>180.*180.
	prior=p
	if next!=candidate:
		candidate=next
		stable=.0
	stable+=dt
	var urgent=next=="storm" or next=="" or selected=="" or selected=="storm"
	if jumped or urgent or stable>=HOLD:choose(next)
	# Dialogue, thunder and the playable upright have space of their own.
	var quiet=1.
	if g.page in ["pause","settings","atlas","help","album"]:quiet=.6
	elif g.page in ["eastshop","neighbor","stone","cookfire","supper"]:quiet=.45
	elif g.page=="upright":quiet=.0
	elif w.enabled and w.weather:quiet*=1.-w.weather.level*.26
	if w.enabled and w.radio_t>.0:quiet*=.41
	if g.hurt>.0:quiet*=.67
	if not w.soundtrack:quiet=.0
	mix_level=move_toward(mix_level,quiet,dt*(2.86 if quiet<mix_level else 1.65))
	var speed=dt/(1.49 if selected=="storm" else FADE)
	for voice in voices:
		if voice.title=="":continue
		var target=1. if voice.title==selected else .0
		voice.gain=move_toward(voice.gain,target,speed)
		if voice.gain<.0001 and target==.0:
			retain(voice)
			continue
		var volume=sin(voice.gain*PI*.5)*mix_level
		var db=-9.8 if voice.title=="storm" else (-13.8 if voice.title=="valley" else -12.6)
		voice.node.volume_db=maxf(-80.,db+linear_to_db(maxf(.00001,volume)))
		voice.node.stream_paused=not w.soundtrack and mix_level<=.0001

func stop():
	for voice in voices:retain(voice)
	selected=""
	candidate=""
	prior=Vector3.INF
	stable=.0
	mix_level=.0
