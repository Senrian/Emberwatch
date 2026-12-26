extends RefCounted

# Songying self-service print shop. A wet print lives on the bench until
# collected. Neither changing negatives nor a second print mutates an old ID.
const OFFSET=Vector3(21.,0.,-10.)
const DARK=preload("res://scripts/studio_room.gd")
const TITLES=["极光长夜","红杉海湾","雨后河谷","白雪初照","彩虹航线","林火哨楼","金色海峡","林间流星"]
const TIMES=[0.,1.58,0.,2.39,0.,2.64,0.]
const NOTICE=["","遮光帘落下了。等相纸从放大机下滑进显影盘。","下一步，轻摇显影盘，让银盐影像慢慢浮现。","","影像显出来了。定影、水洗后，夹上晾片绳。","","照片晾好了。取下这张相片带在身上。"]
const LENS=Vector3(-1.98,0,.48)
const COUNTER=Vector3(.25,0,-2.37)
const SWITCH=Vector3(2.78,0,1.42)
const GATE=Vector3(0,0,3.71)
const PACK="res://assets/studio/"
var w
var g
var frame:Transform3D
var node:Node3D
var room
var stage=0
var prints=0
var last_day=-1
var current="plate0"
var picked=""
var elapsed=.0
var dark=false
var opened=false
var nearby=false
var cache={}
const CLIPS=["studio_mitt","studio_bell","studio_print","studio_winder"]

func _init(world):
	w=world
	g=w.g
	frame=Transform3D(Basis(Vector3.UP,-PI*.5),w.hearth.center+OFFSET)
	node=Node3D.new()
	node.name="SongyingStudio"
	w.root.add_child(node)
	node.transform=frame
	room=DARK.new(node,w.places.k,self)
	for key in CLIPS:
		g.audio[key]=load("res://assets/homecoming/"+key.trim_prefix("studio_")+".ogg")
	_display()

func local_point(p:Vector3)->Vector3:
	return frame*p

func arrival()->Dictionary:
	return {"pos":local_point(Vector3(.0,.13,4.91)),"yaw":-PI*.5,"pitch":-.043}

func inside(p:Vector3)->bool:
	var q=frame.affine_inverse()*p
	return absf(q.x)<3.38 and absf(q.z)<3.39 and q.y>-.41 and q.y<4.61

func print_id()->String:
	return picked

func print_texture()->Texture2D:
	return get_texture(picked)

func _plate(id:String)->bool:
	return id.length()==6 and id.begins_with("plate") and id.right(1) in ["0","1","2","3","4","5","6","7"]

func _personal(id:String)->bool:
	return id.length()>3 and id.length()<126 and id.begins_with("EW_") and id.is_valid_filename() and not id.contains(".")

func _archive(id:String)->String:
	return w.photo.folder.path_join("studio").path_join(id+".jpg")

func get_texture(id:String)->Texture2D:
	if cache.has(id):return cache[id]
	var image:Image
	if _plate(id):
		image=Image.new()
		var file=PACK+id+".land"
		if not FileAccess.file_exists(file):return null
		if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(file))!=OK:return null
	elif _personal(id):
		for file in [_archive(id),w.photo.folder.path_join(id+".png"),w.photo.folder.path_join(id+".jpg")]:
			if FileAccess.file_exists(file):
				image=Image.load_from_file(file)
				if image and not image.is_empty():break
	else:return null
	if not image or image.is_empty():return null
	var scale=minf(1.,1224./maxi(image.get_width(),image.get_height()))
	if scale<1.:
		image.resize(maxi(1,roundi(image.get_width()*scale)),maxi(1,roundi(image.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	var texture=ImageTexture.create_from_image(image)
	# Keep a bounded number of player negatives resident. The house and
	# the trail sign retain their own references to previously used textures.
	if _personal(id) and cache.size()>=11:
		for key in cache.keys():
			if _personal(key) and key!=picked and key!=current:
				cache.erase(key)
				break
	cache[id]=texture
	return texture

func _archive_print():
	if not _personal(picked) or FileAccess.file_exists(_archive(picked)):return
	var photo=print_texture()
	if not photo:return
	var folder=ProjectSettings.globalize_path(w.photo.folder.path_join("studio"))
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return
	# Keep a small independent copy so a later clean-out of the album cannot
	# silently replace the donated print in a public frame.
	var copy=photo.get_image()
	copy.clear_mipmaps()
	copy.save_jpg(_archive(picked),.965)

func _name(id):
	if _plate(id):return TITLES[int(id.right(1))]
	return "旅途底片  "+id.right(6)

func _display():
	var image=get_texture(current)
	if not image:
		current="plate0"
		image=get_texture(current)
	room.set_plate(image,_name(current))
	room.set_keepsake(print_texture() if not picked.is_empty() else get_texture("plate2"))

func _next():
	var files=[]
	var directory=w.photo.folder
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(directory)):
		var all=DirAccess.get_files_at(directory)
		all.sort()
		all.reverse()
		for file in all:
			var id=file.trim_suffix(".png")
			if file.ends_with(".png") and _personal(id):files.append(id)
	# Return to the stock drawer at either end of the player's contact sheet.
	files.push_front("plate0")
	for i in range(1,8):files.append("plate"+str(i))
	var index=files.find(current)
	for j in files.size():
		var id=files[posmod(index+j+1,files.size())]
		if get_texture(id):
			current=id
			break
	_display()
	room.rotate_dial()
	_play(3,LENS+Vector3.UP*1.44,.93)
	g.notice("已选   "+_name(current)+"    /    到后方放大机冲印，或再按 E 换一张。",3.)

func state()->Dictionary:
	return {"film":current,"print":picked,"count":prints,"last":last_day,"stage":stage,"time":elapsed,"safelight":dark}

func restore(data):
	stop()
	prints=clampi(int(data.get("count",0)),0,999999)
	last_day=int(data.get("last",-1))
	picked=str(data.get("print",""))
	if not _personal(picked) and not _plate(picked):picked=""
	current=str(data.get("film","plate0"))
	stage=clampi(int(data.get("stage",0)),0,6)
	elapsed=clampf(float(data.get("time",0.)),.0,TIMES[stage])
	if not get_texture(current):
		current="plate0"
		stage=0
		elapsed=.0
	dark=bool(data.get("safelight",false))
	_display()
	var q=frame.affine_inverse()*g.player.position
	if data.is_empty() and absf(q.x)<3.82 and absf(q.z)<3.94 and q.y<5.77 and q.y> -2.:
		var spawn=arrival()
		g.player.position=spawn.pos
		g.player.velocity=Vector3.ZERO
		g.yaw=spawn.yaw
		g.pitch=spawn.pitch
		q=Vector3(0,.13,4.91)
	opened=absf(q.z-GATE.z)<.83 and absf(q.x)<1.35 and q.y<2.84
	room.reset(opened,dark or stage in [1,2,3,4,5])
	room.process(stage,_fraction(),.0,opened,dark)

func stop():
	opened=false
	nearby=false
	if room:room.reset(false,false)

func _play(i,at,rate=1.):
	if g.testing:return
	g.sound(CLIPS[i],-8. if i==3 else -7.,rate,local_point(at))

func busy()->bool:
	return stage%2==1

func _fraction():
	return clampf(elapsed/TIMES[stage],.0,1.) if busy() else .0

func _focus():
	if not w.enabled or w.riding():return ""
	var q=frame.affine_inverse()*g.player.position
	if q.y<-.38 or q.y>1.74:return ""
	q.y=.0
	if absf(q.x)<1.23 and absf(q.z-GATE.z)<1.83:return "door"
	if q.z>3.15 or absf(q.x)>3.23 or q.z< -3.16:return ""
	if q.distance_to(LENS)<1.67:return "lens"
	if q.distance_to(SWITCH)<1.48:return "lamp"
	if absf(q.x-.276)<1.92 and q.z<-.615:return "bench"
	if q.x>1.62 and absf(q.z+.23)<.99:return "album"
	return ""

func prompt()->String:
	match _focus():
		"door":
			if opened:return "松影照相馆    /    合上移门"
			return "松影照相馆    /    推开移门"
		"lens":return ("换底片    /    "+_name(current)) if stage==0 else "后方冲印台还有一张相纸"
		"lamp":return "拨动灯绳    /    "+("点亮吊灯" if dark else "试亮暗房红灯") if stage in [0,6] else "冲印中    /    保持遮光"
		"album":return "翻看样片册    /    "+("尚未取片" if picked=="" else _name(picked))
		"bench":
			if busy():return ["放大曝光","托盘显影","定影水洗、夹上晾绳"][int(stage/2)]+"    %d%%"%floori(_fraction()*100.)
			return ["装片曝光    /    "+_name(current),"轻摇显影盘","定影、水洗并晾片","取下相片    /    "+_name(current)][int(stage/2)]
	return ""

func interact()->bool:
	match _focus():
		"door":
			var p=frame.affine_inverse()*g.player.position
			if opened and absf(p.z-GATE.z)<.71:
				g.notice("请先迈过门槛，再关门。")
				return true
			opened=not opened
			_play(1,GATE+Vector3.UP,1.16 if opened else .93)
			if opened and p.z>GATE.z and prints==0:g.notice("松影照相馆    /    左边换底片，后面冲印，右边看样片。",3.6)
		"lens":
			if stage==0:_next()
			else:g.notice("先完成后方冲印台上的相片，再换底片。")
		"lamp":
			if stage in [0,6]:
				dark=not dark
				g.sound("click",-10)
			else:g.notice("相纸还怕光，定影后再开灯。")
		"album":
			if picked.is_empty():g.notice("样片册    /    第一次取片后，这里会留下你的照片。")
			else:g.notice("样片册    /    第 %d 天   ·   %s   ·   累计 %d 张"%[last_day,_name(picked),prints],3.4)
			room.flip_book()
			_play(2,Vector3(2.5,1.,-.2),.83)
		"bench":
			if busy():return true
			if stage==6:
				picked=current
				_archive_print()
				prints+=1
				last_day=w.night_count
				stage=0
				elapsed=.0
				_display()
				_play(2,COUNTER+Vector3.UP*1.62,1.21)
				g.notice("已取相片   ·   "+_name(picked)+"    /    一张副印已夹进右侧样片册。",4.)
				g.save()
			else:
				stage+=1
				elapsed=.0
				_play(0 if stage==3 else 2,COUNTER+Vector3.UP,1.24 if stage==1 else .84)
				if stage==1:
					opened=false
					g.notice(NOTICE[stage],3.)
		_:return false
	return true

func step(dt):
	if not w.enabled:return
	var p=frame.affine_inverse()*g.player.position
	var close=p.length_squared()<84.*84.
	if not close and not nearby and not busy():return
	if absf(p.z-GATE.z)<.314 and absf(p.x)<1.19 and p.y<2.5:opened=true
	elif p.distance_to(GATE)>4.41:opened=false
	if busy():
		elapsed+=dt
		if elapsed>=TIMES[stage]:
			stage+=1
			elapsed=.0
			if inside(g.player.position):
				_play(2,COUNTER+Vector3.UP,.91+.064*stage)
				g.notice(NOTICE[stage],3.26)
	if close or nearby:
		room.process(stage,_fraction(),dt,opened,dark)
	nearby=close
