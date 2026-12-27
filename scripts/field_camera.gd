extends RefCounted
# Each actual print lives outside the save slot. A slot remembers which
# subjects have earned survey credit, even if the player later moves a print.
const FILES="user://field_album"
const QA_FILES="user://verification_album"
const THEMES=["原色","暖调","松青","黑白"]
const TITLES=["白鹿木桥","双瀑潭","雾落潭","海角风车","潮汐灯塔","雪松人家","极光塔","金穗风车原"]
const STOPOVERS=[23,23,23,7,5,19,13,2]
const HORIZONS=["林海哨楼","日暮坡街","海萤茶房","山门寄愿","风铃村口","白岩缆车","湖上群峰","潮风航邮"]
const REGIONS=[24,25,26,27,28,29,30,31]
const TRAIL=["在林火瞭望站东侧仰拍木塔和窗廊。","到日暮坂站的南侧，抬头拍下坡街小店。","从海萤站北面找到挂着暖帘的茶房。","沿雾津石阶抬头看铃殿。","从牧谷南面的村口拍下木屋与街道。","到白岩山口，回望缆车上站的车棚。","站在夏牧场西岸，镜头朝向开阔的湖心。","走到潮风机场的停机坪，拍下亮灯的航站。"]
var second=false
var southern=false
var g
var w
var active=false
var composing=false
var stamps=[]
var records=[]
var targets=[]
var focus=100.
var locked=false
var optics=CameraAttributesPractical.new()
var depth=0
var lens=32.
var compensation=0
var filter=0
var guide=false
var folder=""
var saved_hud=false
var saved_attributes
var subheading=""
var keyname=""
var subject=""
var distance=0.
var timer=0.
var snapped=0.
var result=""
var reveal=false
var page=0
var selected=-1
var thumbs={}
var original
var serial=0
var prior_env=[]
var film_seq=0
var mounted=""
var at_frame=false
var guest=-1

func _init(world):
	w=world
	g=w.g
	folder=QA_FILES if g.testing else FILES
	var r=w.rivers
	targets=[r.BRIDGE+Vector3.UP*.71,r.PLUNGE[1]+Vector3(-4.,11.,1.5),r.PLUNGE[0]+Vector3(-2.,8.,-3.),w.point(7)+Vector3(-10,6,-14),w.point(5)+Vector3(-8,10,-6),w.hearth.center+w.hearth.HOUSE+Vector3.UP*2.4,w.point(13)+Vector3.UP*12.,w.point(2)+Vector3(-10.,6.,-14.)]
	targets.append_array([w.point(24)+Vector3.UP*14.8,Vector3(-536.,38.,2286.),Vector3(136.,12.,2526.),Vector3(748.,72.,2318.),Vector3(-2456.,115.,251.),Vector3(-2680.,322.,-735.),Vector3(-2681.,76.,1035.),Vector3(-1250.,78.,2465.)])

func state():
	return {"stamps":stamps.duplicate(),"focal":lens,"grid":guide,"filter":filter,"blur":depth,"mounted":mounted}

func restore(data):
	stop()
	mounted=""
	w.hearth.display_photo()
	var tag=str(data.get("mounted",""))
	if tag.begins_with("EW_") and tag.is_valid_filename() and not tag.contains("."):
		set_print(tag)
	stamps=data.get("stamps",[]).duplicate()
	lens=clampf(float(data.get("focal",32.)),15.,245.)
	guide=data.get("grid",false)
	filter=clampi(data.get("filter",0),0,3)
	depth=clampi(data.get("blur",0),0,2)
	compensation=0

func from_home(room=-1):
	open()
	if not active:return
	at_frame=true
	guest=room
	gallery()

func set_print(tag):
	if tag=="":
		mounted=""
		w.hearth.display_photo()
		return true
	var file=folder.path_join(tag+".png")
	if not FileAccess.file_exists(file):return false
	var image=Image.load_from_file(file)
	if not image or image.is_empty():return false
	var scale=minf(1.,1280./maxi(image.get_width(),image.get_height()))
	if scale<1.:
		image.resize(maxi(1,roundi(image.get_width()*scale)),maxi(1,roundi(image.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	var m=load_metadata(tag)
	w.hearth.display_photo(ImageTexture.create_from_image(image),str(m.subject)+"    ·    第 %d 天"%int(m.day))
	mounted=tag
	return true

func open():
	if w.riding() or w.in_battle() or g.hurt>.01 or not g.playing:
		g.notice("在安全处下马、放下钓具后再拍照")
		return
	if active:return
	active=true
	composing=false
	film_seq+=1
	locked=false
	remember_environment()
	w.binoculars=false
	g.ads=false
	g.burst=0
	g.reload_time=0
	g.arms.visible=false
	saved_hud=g.hud_hidden
	g.hud_hidden=false
	saved_attributes=g.cam.attributes
	g.cam.attributes=optics
	refresh_optics(0.)
	g.msg_time=0
	g.banner_time=0
	timer=0.
	snapped=0.
	result=""
	measure()
	refresh_optics(.0)
	g.sound("load",-13,.85)

func remember_environment():
	var env=g.city.env
	prior_env=[env.tonemap_exposure,env.adjustment_saturation,env.adjustment_contrast,env.ambient_light_color]

func stop():
	if not active:return
	film_seq+=1
	guest=-1
	at_frame=false
	active=false
	composing=false
	if g.page=="album":g.menu("")
	g.hud_hidden=saved_hud
	g.cam.attributes=saved_attributes
	g.cam.fov=69.
	g.arms.visible=true
	var env=g.city.env
	if prior_env.size()==4:
		env.tonemap_exposure=prior_env[0]
		env.adjustment_saturation=prior_env[1]
		env.adjustment_contrast=prior_env[2]
		env.ambient_light_color=prior_env[3]
	clean()

func step(dt):
	if not active or g.page!="":return
	if g.hurt>.01 or w.in_battle() or w.riding():
		stop()
		return
	snapped=maxf(0.,snapped-dt)
	timer-=dt
	g.arms.visible=false
	if timer<=0. and not composing:
		timer=.093
		measure()
	refresh_optics(dt)

func measure():
	var eye=g.cam.global_position
	var heading=-g.cam.global_basis.z
	var test=g.ray(eye,heading,1200.)
	distance=eye.distance_to(test.position) if test else 1200.
	var range_score=cos(deg_to_rad(g.cam.fov)*.248)
	subject=""
	keyname=""
	var choice=-1
	for i in targets.size():
		var dir=targets[i]-eye
		var score=heading.dot(dir.normalized())
		if score<range_score or dir.length()<2.1 or dir.length()>minf(470.,lens*6.7):continue
		var radius=[13.,7.,7.,5.,6.,6.,10.,6.,7.,8.,8.,9.,9.,11.,48.,9.][i]
		if dir.length()>radius and g.ray(eye,dir.normalized(),dir.length()-radius):continue
		range_score=score
		choice=i
	if choice!=-1:
		subject=TITLES[choice] if choice<8 else HORIZONS[choice-8]
		keyname=("place_" if choice<8 else "vista_")+str(choice%8)
		distance=targets[choice].distance_to(eye)
	if w.east and w.east.activities and w.east.here():w.east.activities.civic.record(self)
	var nature=w.wildlife
	var near_animals=nature.targets+ nature.rider_ctrl.tethered
	if nature.rider_ctrl.mount:near_animals.append(nature.rider_ctrl.mount)
	var best=cos(deg_to_rad(g.cam.fov)*.16)
	for animal in near_animals:
		if animal.dead:continue
		var relative=animal.body_pos-eye
		var score=relative.normalized().dot(heading)
		if score<=best or relative.length()>minf(184.,lens*1.4):continue
		if not nature._can_reach(eye,animal.body_pos):continue
		best=score
		distance=relative.length()
		subject=nature.NAMES[animal.kind]
		keyname="wild_"+str(animal.kind)
	var avians=w.get("avians")
	if avians:
		var species=avians.observed(g.cam)
		if not species.is_empty():
			subject=species
			keyname="bird_"+species
			distance=avians.observed_distance
	if nature.has_method("observed"):
		var local=nature.observed(g.cam)
		if local!="":
			subject=local
			keyname="trail_"+local
			distance=nature.observed_distance
	if not locked:focus=clampf(distance,.45,1200.)
	subheading=w.site_name(w.nearest)
	if w.distance>216.:
		var p=g.player.position
		subheading="北境雪原" if p.z< -930. else ("红枫丘陵" if p.x< -320. else "青岚旷野")
		if w.land.stream_sample(p.x,p.z).x<18.:subheading="白鹿河谷"
		if p.x< -2010.:subheading="西境山地"
		elif p.z>2048.:subheading="南境海岸"

	if w.east and w.east.here():subheading=w.east.name_of_place()

func refresh_optics(dt):
	# Use a 36 mm wide still frame, convert to the camera's vertical FOV.
	var aspect=g.get_viewport().get_visible_rect().size.aspect()
	var fov=rad_to_deg(2.*atan(18./(aspect*lens)))
	g.cam.fov=clampf(fov,4.6,89.)
	optics.dof_blur_far_enabled=depth>0 and focus<245.
	optics.dof_blur_near_enabled=depth>0 and focus>1.4
	optics.dof_blur_amount=[.0,.051,.137][depth]
	optics.dof_blur_far_distance=focus*1.17+.17
	optics.dof_blur_far_transition=clampf(focus*.8,.9,38.)
	optics.dof_blur_near_distance=minf(focus*.74,11.)
	optics.dof_blur_near_transition=clampf(focus*.68,.24,9.)
	# Lighting has already been evaluated for the current time of day.
	var env=g.city.env
	var bright=pow(2.,compensation/3.)
	env.tonemap_exposure=.96*bright
	env.adjustment_saturation=[.931,1.117,.847,.0][filter]
	env.adjustment_contrast=[1.036,1.047,1.063,1.105][filter]
	if dt>0 and filter in [1,2]:
		env.ambient_light_color=env.ambient_light_color.lerp(Color("ffb971") if filter==1 else Color("67959e"),.198)

func pan(rel):
	var gain=clampf(.00205*g.sens*(g.cam.fov/69.),.000046,.006)
	g.yaw=wrapf(g.yaw-rel.x*gain,-PI,PI)
	g.pitch=clampf(g.pitch-rel.y*gain,-1.49,1.46)
	g.update_cam()

func button(code):
	if composing:return true
	if g.page=="album":
		if code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			browse(1 if code==MOUSE_BUTTON_WHEEL_DOWN else -1)
			return true
		if code==MOUSE_BUTTON_RIGHT:
			back()
			return true
		return false
	match code:
		MOUSE_BUTTON_LEFT:shutter()
		MOUSE_BUTTON_RIGHT:
			if not locked:measure()
			locked=not locked
		MOUSE_BUTTON_WHEEL_UP:zoom(1.128)
		MOUSE_BUTTON_WHEEL_DOWN:zoom(.8865)
	return true

func zoom(scale):
	lens=clampf(lens*scale,15.,245.)
	refresh_optics(0.)
	timer=0.

func key(code):
	if composing:return true
	if g.page=="album":
		if reveal and code in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
			edition(-1 if code in [KEY_A,KEY_LEFT] else 1)
			return true
		match code:
			KEY_ESCAPE,KEY_TAB,KEY_T:back()
			KEY_LEFT,KEY_A:browse(-1)
			KEY_RIGHT,KEY_D:browse(1)
			KEY_ENTER,KEY_SPACE:
				if selected==-1 and not records.is_empty():view(page*6)
				else:back()
			KEY_O:action("film_files")
			KEY_V:action("film_mount")
		return true
	match code:
		KEY_T,KEY_ESCAPE:stop()
		KEY_ENTER,KEY_SPACE:shutter()
		KEY_TAB:gallery()
		KEY_G:guide=not guide
		KEY_F:depth=(depth+1)%3
		KEY_R:filter=(filter+1)%4
		KEY_LEFT,KEY_MINUS:compensation=maxi(-6,compensation-1)
		KEY_RIGHT,KEY_EQUAL:compensation=mini(6,compensation+1)
		KEY_1:zoom(18./lens)
		KEY_2:zoom(46./lens)
		KEY_3:zoom(148./lens)
		KEY_UP:zoom(1.128)
		KEY_DOWN:zoom(.8865)
		KEY_BACKSPACE:
			lens=32.
			compensation=0
			filter=0
			locked=false
			depth=0
			guide=false
		KEY_F11,KEY_F12:return false
	return true

func next_file():
	var stamp=Time.get_datetime_string_from_system().replace("-","").replace(":","").replace("T","_")
	serial+=1
	var prefix="EW_"+stamp+"_%03d"%serial
	while FileAccess.file_exists(folder.path_join(prefix+".png")):
		serial+=1
		prefix="EW_"+stamp+"_%03d"%serial
	return prefix

func describe():
	var pos=g.player.global_position
	return {
		"target":keyname,"subject":subject if subject!="" else subheading,
		"area":subheading,"day":w.night_count,"time":w.time_text(),
		"x":roundi(pos.x),"z":roundi(pos.z),"altitude":roundi(pos.y+8),
		"focal":roundi(lens),"tint":THEMES[filter],"ev":compensation,
		"weather":w.weather.description(pos,w.weather.now())
	}

func shutter():
	if not active or composing or g.page!="" or snapped>.37:return
	if DisplayServer.get_name()=="headless":return
	composing=true
	var order=film_seq
	measure()
	var metadata=describe()
	g.hud.queue_redraw()
	g.sound("click",-4,.75)
	# Consume a complete clean render after the overlay has been retired.
	await RenderingServer.frame_post_draw
	if film_seq!=order or not active:return
	if g.page!="":
		composing=false
		return
	var image=g.get_viewport().get_texture().get_image()
	var ok=image and not image.is_empty() and develop(image,metadata)
	composing=false
	if not ok:
		result="照片未能写入，请检查本地存储空间"
		snapped=3.
		return
	credit(metadata)
	g.hud.queue_redraw()

func develop(image,metadata):
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:return false
	var tag=next_file()
	var prefix=folder.path_join(tag)
	# The PNG is the durable original. The JPG is only a thumbnail; a
	# missing thumbnail can always be reconstructed in the local viewer.
	if image.save_png(prefix+".png")!=OK:return false
	var log=FileAccess.open(prefix+".json",FileAccess.WRITE)
	if log:
		log.store_string(JSON.stringify(metadata))
		log.close()
	var small=image.duplicate()
	small.resize(472,maxi(1,roundi(472./image.get_size().aspect())),Image.INTERPOLATE_BILINEAR)
	small.save_jpg(prefix+".jpg",.9)
	return true

func credit(metadata):
	var id=metadata.target
	result="已保存到本地相册"
	snapped=1.72
	if id!="" and not id in stamps:
		stamps.append(id)
		var points=45 if id.begins_with("place_") else 65
		g.points(points)
		if id.begins_with("wild_"):
			var k=int(id.trim_prefix("wild_"))
			w.journal_animal(subject,k>=3,false)
		result=metadata.subject+"    /    首次拍摄    +%d XP"%points
		if stamp_count("place_")==TITLES.size() and id.begins_with("place_"):
			g.skill_pts+=2
			result="山河长卷    /    八景集齐    +2 技能点"
		if stamp_count("vista_")==8 and id.begins_with("vista_"):
			g.skill_pts+=3
			result="长路归来    /    新八景集齐    +3 技能点"
		if stamp_count("coast_")==8 and id.begins_with("coast_"):
			g.skill_pts+=3
			result="江风和海岸    /    东岸八景集齐    +3 技能点"
		if stamp_count("trail_")==2 and id.begins_with("trail_"):
			g.skill_pts+=1
			result="林间足迹    /    欧獾和水獭    +1 技能点"
		if stamp_count("bird_")==4 and id.begins_with("bird_"):
			g.skill_pts+=2
			result="山林来客    /    四种飞鸟集齐    +2 技能点"
		g.sound("rank",-13,1.35)
		snapped=2.55
	g.save()

func stamp_count(prefix):
	var total=0
	for s in stamps:
		if str(s).begins_with(prefix):total+=1
	return total

func clean():
	thumbs.clear()
	records.clear()
	original=null
	selected=-1
	page=0
	reveal=false

func gallery():
	clean()
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)):
		var names=DirAccess.get_files_at(folder)
		names.sort()
		names.reverse()
		for f in names:
			if f.begins_with("EW_") and f.ends_with(".png"):records.append(f.trim_suffix(".png"))
	g.menu("album")
	if not records.is_empty():load_page()

func load_metadata(name):
	var file=folder.path_join(name+".json")
	var fallback={"subject":"野外手记","area":"北岸","day":0,"time":"—","focal":0,"altitude":0,"x":0,"z":0,"weather":"","ev":0,"tint":"原色"}
	if FileAccess.file_exists(file):
		var data=JSON.parse_string(FileAccess.get_file_as_string(file))
		if data is Dictionary:
			for key in fallback:
				if data.has(key) and type_string(typeof(data[key])) in ["String","int","float"]:fallback[key]=data[key]
	return fallback

func texture(tag,thumbnail=false):
	var path=folder.path_join(tag)
	if thumbnail and FileAccess.file_exists(path+".jpg"):path+=".jpg"
	else:path+=".png"
	if not FileAccess.file_exists(path):return null
	var file=Image.load_from_file(path)
	if not file or file.is_empty():return null
	if thumbnail and file.get_width()>600:
		file.resize(472,maxi(1,roundi(472./file.get_size().aspect())),Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(file)

func load_page():
	thumbs.clear()
	for j in range(page*6,mini(page*6+6,records.size())):
		var tag=records[j]
		thumbs[j]=[texture(tag,true),load_metadata(tag)]

func view(index):
	if index<0 or index>=records.size():return
	if not thumbs.has(index):
		page=floori(index/6.)
		load_page()
	selected=index
	original=texture(records[index])

func browse(dir):
	if records.is_empty():return
	if selected!=-1:
		view(posmod(selected+dir,records.size()))
	else:
		page=posmod(page+dir,ceili(records.size()/6.))
		load_page()
	g.sound("click",-14,1.22)

func back():
	if selected>=0:
		selected=-1
		original=null
	elif at_frame:
		stop()
	else:
		clean()
		g.menu("")

func pinned_name():
	if guest< -1:return w.east.activities.civic.film.get(-2-guest,"")
	return mounted if guest<0 else w.stays.prints.get(guest,"")

func edition(dir):
	var index=posmod((2 if southern else (1 if second else 0))+dir,3)
	second=index==1
	southern=index==2

func action(s):
	if not active or g.page!="album":return
	if s.begins_with("film_shot_"):
		view(int(s.trim_prefix("film_shot_")))
		return
	match s:
		"film_mount":
			if selected<0:return
			var tag=records[selected]
			if guest< -1:
				if pinned_name()==tag:tag=""
				if w.east.activities.civic.mount(-2-guest,tag):
					g.sound("oak1",-14.,1.24)
					g.save()
					stop()
					g.notice("已挂上旅途照片" if tag!="" else "已恢复原来的画")
				else:g.notice("未找到这张相片。")
				return
			if guest>=0:
				if w.stays.prints.get(guest,"")==tag:tag=""
				if w.stays.set_print(guest,tag):
					g.sound("oak1",-14.,1.33)
					g.save()
					stop()
					g.notice("客房里多了一张旅途照片" if tag!="" else "已换回旧风景")
				else:g.notice("相片已移走，请换一张")
				return
			if mounted==tag:tag=""
			if set_print(tag):
				g.save()
				g.sound("oak1",-14.,1.33)
				if at_frame:
					stop()
					g.notice("已挂上新照片" if tag!="" else "已换回秋景")
		"film_back":back()
		"film_left":browse(-1)
		"film_right":browse(1)
		"film_places":reveal=not reveal
		"film_turn":edition(1)
		"film_files":
			if g.testing:return
			var path=ProjectSettings.globalize_path(folder)
			if DirAccess.make_dir_recursive_absolute(path)==OK:OS.shell_open(path)

func draw(u):
	if composing:return
	var white=u.WHITE
	var ink=Color("0a131abb")
	var accent=u.AMBER if locked else u.GREEN
	var corner=Color("fcfbf6b9")
	var inset=62
	if guide:
		for j in [1,2]:
			u.box(1600*j/3.,inset,1.1,900-2*inset,Color("effcf95c"))
			u.box(inset,900*j/3.,1600-inset*2,1.1,Color("effcf95c"))
	for s in [-1,1]:
		for t in [-1,1]:
			var pt=Vector2(800+(800-inset)*s,450+(450-inset)*t)
			u.draw_line(pt,pt-Vector2(s*32,0),corner,2.)
			u.draw_line(pt,pt-Vector2(0,t*32),corner,2.)
			var small=Vector2(800+31*s,450+24*t)
			u.draw_line(small,small-Vector2(s*11,0),accent,2.)
			u.draw_line(small,small-Vector2(0,t*11),accent,2.)
	u.draw_circle(Vector2(800,450),1.28,white)
	u.box(79,78,289,48,ink)
	u.box(79,78,3,48,accent)
	u.txt("野外相机",98,109,21,white)
	u.txt(subheading,351,109,18,accent,u.cn,2)
	u.box(1135,78,384,48,ink)
	u.txt("第 %02d 天    "%w.night_count+w.time_text()+"    ·    "+str(roundi(g.player.position.y+8.))+" m",1155,109,18,white)
	u.txt("TAB  相册",1502,109,17,accent,u.cn,2)
	var label=subject
	if label!="":
		label+="    ◇" if not keyname in stamps else "    ✓"
		u.txt(label,800,517,18,accent,u.cn,1,true)
	if snapped>.0:
		u.box(553,628,494,48,ink)
		u.txt(result,800,660,19,u.GREEN,u.cn,1)
	u.box(343,745,914,49,ink)
	u.txt("%03d mm"%roundi(lens),368,777,22,white,u.nums)
	u.txt(("锁焦" if locked else "自动")+"   "+("%.1f m"%focus if focus<500. else "∞"),522,777,18,accent)
	u.txt(["全景深","浅景深","人像"][depth],740,777,18,white)
	u.txt(THEMES[filter],881,777,18,white)
	u.txt("EV  %+.1f"%(compensation/3.),989,777,18,white,u.nums)
	u.txt("●   拍摄",1228,777,18,white,u.cn,2)
	u.txt("左键  快门     右键  锁焦     滚轮  变焦     ← →  曝光     F  景深     R  色调     G  构图线     T  收起",800,826,17,white,u.cn,1,true)
	if snapped>1.56:
		u.box(-u.origin.x,-u.origin.y,u.size.x,u.size.y,Color(1.,1.,1.,clampf((snapped-1.56)*1.44,.0,.22) if snapped<1.72 else .0))

func contained(u,tex,area):
	if not tex:
		u.txt("原图已移走",area.get_center().x,area.get_center().y,18,u.ASH,u.cn,1)
		return
	var size=tex.get_size()
	size*=minf(area.size.x/size.x,area.size.y/size.y)
	u.draw_texture_rect(tex,Rect2(area.get_center()-size*.5,size),false)

func draw_album(u):
	var dark=Color("091318fb")
	u.box(-u.origin.x,-u.origin.y,u.size.x,u.size.y,dark)
	if selected!=-1:
		var meta=thumbs[selected][1]
		contained(u,original,Rect2(37,27,1526,742))
		u.box(0,777,1600,123,Color("101e23"))
		u.txt(str(meta.subject),62,825,26)
		u.txt("%s   /   第 %d 天   %s    %s    ·    %d mm    %+.1f EV    %s"%[meta.area,int(meta.day),meta.time,meta.weather,int(meta.focal),float(meta.ev)/3.,meta.tint],63,862,17,u.ASH)
		u.txt("坐标   %d   %d     ·     海拔 %d m"%[int(meta.x),int(meta.z),int(meta.altitude)],539,825,17,u.ASH)
		u.txt("%02d   /   %02d"%[selected+1,records.size()],945,825,18,u.GREEN,u.nums,2)
		var pinned=pinned_name()==records[selected]
		var label=("换回旧景" if pinned else "挂在客房") if guest>=0 else ("换回秋景" if pinned else "挂在床头")
		if guest< -1:label="撤下展品" if pinned else "挂进展厅"
		u.btn("film_mount",label,968,812,174,52,not pinned,"V",17)
		u.btn("film_left","上张",1154,812,101,52,false,"←",17)
		u.btn("film_right","下张",1267,812,101,52,false,"→",17)
		u.btn("film_back","相册",1380,812,155,52,false,"ESC",17)
		return
	u.txt("山海影集",81,81,35)
	u.txt("FIELD NOTES     /     %03d"%records.size(),266,79,20,u.AMBER,u.latin)
	u.txt("本地相片   %d     ·     风景留影   %d / 24"%[records.size(),stamp_count("place_")+stamp_count("vista_")+stamp_count("coast_")],823,79,18,u.ASH,u.cn,2)
	u.btn("film_places","查看相册" if reveal else "寻景清单",858,44,186,55,false,"",18)
	u.btn("film_files","打开文件夹",1055,44,211,55,false,"O",18)
	u.btn("film_back","放回相框" if at_frame else "继续取景",1277,44,238,55,true,"TAB",18)
	u.box(83,119,1431,1,u.LINE)
	if reveal:
		u.txt("江风和海岸   /   拍完东岸八景可得 3 技能点。" if southern else "长路归来   /   对准地标按快门，拍完新八景可得 3 技能点。" if second else "山河长卷   /   对准地标按快门，拍完八景可得 2 技能点。",84,172,20,u.WHITE)
		u.btn("film_turn","北岸八景" if southern else "东岸和南海" if second else "南境与西境",1182,134,329,51,false,"← →",18)
		var clues=["站到南岸，从侧面看整座桥。","沿白鹿桥东侧的水声下到潭底。","沿河南岸向西北，走到雪线下方。","在海角的树篱边等风起。","从岩滩回望山岬上的塔灯。","站在雪松镇的院子里，拍下家的正门。","在冰原上回望极光塔。","越过麦穗，追踪木叶片的转动。"]
		for j in TITLES.size():
			var x=83+734*(j%2)
			var y=203+139*floori(j/2.)
			var entry=w.east.activities.civic.VIEWS[j] if southern else []
			var ok=(("coast_" if southern else "vista_" if second else "place_")+str(j)) in stamps
			u.box(x,y,697,122,Color("18312e") if ok else Color("17252c"))
			u.txt("0"+str(j+1),x+25,y+49,22,u.GREEN if ok else u.ASH,u.nums)
			u.txt(entry[0] if southern else HORIZONS[j] if second else TITLES[j],x+89,y+52,24,u.WHITE)
			u.txt("已留影" if ok else w.site_name(entry[1]) if southern else w.NAMES[REGIONS[j] if second else STOPOVERS[j]],x+668,y+48,17,u.GREEN if ok else u.AMBER,u.cn,2)
			u.txt(entry[2] if southern else TRAIL[j] if second else clues[j],x+90,y+92,18,u.ASH)
		u.txt("林中走兽    %d / 6"%stamp_count("wild_"),84,818,19,u.GREEN)
		u.txt("飞鸟    %d / 4"%stamp_count("bird_"),325,818,19,u.GREEN)
		var kinds=["苍鹭","绿头鸭","普通翠鸟","金雕"]
		for j in 2:
			var sp=["欧獾","水獭"][j]
			var found="trail_"+sp in stamps
			u.txt(("✓   " if found else "◇   ")+sp,1131+169*j,818,18,u.GREEN if found else u.ASH)
		for j in kinds.size():
			var got="bird_"+kinds[j] in stamps
			u.txt(("✓   " if got else "◇   ")+kinds[j],496+j*138,818,18,u.GREEN if got else u.ASH)
		u.txt("集齐四种飞鸟获得 2 技能点",1509,818,18,u.AMBER,u.cn,2)
		return
	if records.is_empty():
		u.txt("还没有照片",800,419,32,u.WHITE,u.cn,1)
		u.txt("按 Tab 回到取景器，按左键拍下第一张风景。",800,469,21,u.ASH,u.cn,1)
	else:
		for j in thumbs:
			var idx=j-page*6
			var x=83+485*(idx%3)
			var y=142+329*floori(idx/3.)
			var meta=thumbs[j][1]
			var rect=Rect2(x,y,462,309)
			u.active["film_shot_"+str(j)]=rect
			u.draw_rect(rect,Color("1a2b30"))
			contained(u,thumbs[j][0],Rect2(x,y,462,259))
			if records[j]==pinned_name():
				u.box(x+13,y+13,92,31,Color("0b1d1cf1"))
				u.txt("展厅照片" if guest< -1 else "松火小屋" if guest<0 else "当前客房",x+25,y+34,16,u.AMBER)
			u.txt(str(meta.subject),x+16,y+292,19)
			u.txt("%s    %d mm"%[meta.time,int(meta.focal)],x+446,y+291,17,u.ASH,u.nums,2)
			if rect.has_point(u.mouse):u.draw_rect(rect,u.AMBER,false,2.)
		u.txt("%02d   /   %02d"%[page+1,ceili(records.size()/6.)],1151,841,20,u.WHITE,u.nums,2)
		u.btn("film_left","上一页",1183,805,160,52,false,"←",17)
		u.btn("film_right","下一页",1354,805,162,52,false,"→",17)
	u.txt("相片保存在本机，切换或读取存档时仍可查看。",84,839,18,u.ASH)
