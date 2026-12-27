extends RefCounted
# A drafting table in the museum. A movable half-profile is revolved
# about the centreline; the ink stays attached to the turning surface.
const NAMES=["缠枝莲瓶","白帆梅瓶","海水玉壶"]
const AREA=["瓶口","颈部","肩部","腹部","胫部","圈足"]
const DESIGN=[[67.,45.,69.,139.,117.,71.],[46.,39.,138.,126.,78.,76.],[65.,54.,59.,85.,153.,91.]]
const ALTS=[[84.,69.,99.,102.,94.,93.],[72.,65.,108.,99.,106.,61.],[91.,31.,83.,117.,114.,69.]]
const LINES=["花枝绕腹一周，钴蓝映在白釉里。","瓶肩舒展，向下收得利落。","壶腹宽而低，水纹绕着圈足。"]
const PAPER=Color("f2ecde")
const INK=Color("1a3547")
const BLUE=Color("17508a")
const RED=Color("a8372d")
const CENTER=544.
const TOP=232.
const GAP=87.
var v
var g
var prints=[]
var drafts=[]
var design=0
var choice=2
var active=false
var saved=false
var spin=.0
var coefficient=0.
var line=""
var hold=.0
var missing=0

func _init(parent):
	v=parent
	g=v.g
	restore({})

func restore(data):
	if not data is Dictionary:data={}
	drafts=ALTS.duplicate(true)
	prints=[]
	var list=data.get("prints",[])
	if list is Array:
		for j in list:
			if j in [0,1,2] and j not in prints:prints.append(int(j))
	var rows=data.get("drafts")
	if rows is Array and rows.size()==3:
		for j in 3:
			if rows[j] is Array and rows[j].size()==6:
				for i in 6:
					var x=rows[j][i]
					if (x is float or x is int) and is_finite(float(x)):drafts[j][i]=clampf(float(x),26.,169.)
	design=clampi(int(data.get("shape",0)),0,2)

func state():
	return {"prints":prints.duplicate(),"drafts":drafts.duplicate(true),"shape":design}

func open():
	choice=0
	hold=.0
	active=false
	saved=false
	spin=.0
	line=LINES[design]
	if design in prints and prints.size()<3:
		for id in 3:
			if id not in prints:
				change(id)
				break
	measure()

func stop():
	active=false

func measure():
	var gap=.0
	missing=0
	for i in 6:
		var off=absf(drafts[design][i]-DESIGN[design][i])
		if off>6.:missing+=1
		gap+=off
	coefficient=clampf(100.-gap/3.,.0,100.)

func change(which):
	design=posmod(which,3)
	choice=0
	line=LINES[design]
	saved=false
	measure()
	g.sound("click",-12,1.28)

func radius(x):
	var target=DESIGN[design][choice]
	var amount=clampf(x,26.,169.)
	var was_ok=absf(drafts[design][choice]-target)<=6.
	drafts[design][choice]=amount
	saved=false
	var matched=absf(target-amount)<=6.
	if not was_ok and matched:g.sound("place",-17.,1.22)
	line=AREA[choice]+(" 已吻合。" if matched else (" 再向外舒展一点。" if amount<target else " 稍微收窄些。"))
	measure()

func key(code):
	match code:
		KEY_W,KEY_UP:choice=posmod(choice-1,6)
		KEY_S,KEY_DOWN:choice=posmod(choice+1,6)
		KEY_A,KEY_LEFT:radius(drafts[design][choice]-2.)
		KEY_D,KEY_RIGHT:radius(drafts[design][choice]+2.)
		KEY_1,KEY_2,KEY_3:change(code-KEY_1)
		KEY_Q:change(design-1)
		KEY_R:action("profile_reset")
		KEY_TAB:change(design+1)
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:action("profile_done")
	hold=.0

func pointer(ev):
	var p=ev.position-g.hud.origin
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT:
		active=ev.pressed and Rect2(321.,185.,448.,532.).has_point(p)
		if not active:return false
		choice=clampi(roundi((p.y-TOP)/GAP),0,5)
	elif not (ev is InputEventMouseMotion and active):return false
	radius(absf(p.x-CENTER))
	return true

func action(id):
	match id:
		"profile_0","profile_1","profile_2":change(int(id[-1]))
		"profile_reset":
			drafts[design]=ALTS[design].duplicate()
			line="已换上新的一张摹纸。"
			saved=false
			measure()
		"profile_done":
			if missing>0:
				for j in 6:
					if absf(drafts[design][j]-DESIGN[design][j])>6.:
						choice=j
						break
				line="还有 %d 处需要调整。先看%s。"%[missing,AREA[choice]]
				g.sound("click",-11,.84)
				return
			if design not in prints:
				prints.append(design)
				g.points(42)
				g.sound("ping",-8,1.04)
			line="摹图已盖印，南窑可按这张图烧制。"
			saved=true
			g.save()
		"profile_pin":
			v.e.atlas.destination=230
			g.menu("")
			g.notice("已标出南窑工场    /    带图纸去龙窑，靠近窑口按 E。",5.3)
			g.save()

func step(dt):
	spin=fposmod(spin+dt*.233,TAU)
	var sign_x=int(g.down(KEY_D) or g.down(KEY_RIGHT))-int(g.down(KEY_A) or g.down(KEY_LEFT))
	if sign_x!=0 and not active:
		hold+=dt
		if hold>.24:radius(drafts[design][choice]+sign_x*dt*48.)
	else:hold=.0

func width(row,t):
	var a=clampf(t,.0,5.)
	var i=mini(floori(a),4)
	return cubic_interpolate(row[i],row[i+1],row[maxi(0,i-1)],row[mini(i+2,5)],a-i)

func tip(row,h,x):
	return Vector2(CENTER+sin(x)*width(row,h),TOP+GAP*h+.067*width(row,h)*cos(x))

func band(u,row,h,col,size):
	var pts=PackedVector2Array()
	for j in 31:pts.append(tip(row,h,PI*(j/30.-.5)))
	u.draw_polyline(pts,col,size,true)

func ornament(u,row,t):
	# Lotus leaves and scrolling stems turn with the vessel.
	var stem=PackedVector2Array()
	for i in 89:
		var a=PI*(i/88.-.5)
		var y=t+.224*sin((a+spin)*7.)
		stem.append(tip(row,y,a))
	u.draw_polyline(stem,BLUE,2.4,true)
	for j in 7:
		var a=wrapf(j*TAU/7.-spin,-PI,PI)
		if absf(a)>1.53:continue
		var base=tip(row,t,a)
		var d=Vector2(1.42*cos(a),1.13)
		for n in range(-2,3):
			var petal=PackedVector2Array()
			for i in 17:
				var p=i*TAU/16.
				var point=Vector2(5.1*sin(p),-13.4*(1.-cos(p))).rotated(n*.557)
				petal.append(base+point*d)
			u.draw_colored_polygon(petal,Color("4875a9aa"))
			u.draw_polyline(petal,BLUE,1.7,true)
		u.draw_circle(base,3.7,BLUE)
		for n in [-1,1]:
			var f=base+Vector2(11.*d.x*n,13.)
			u.draw_line(base,f,BLUE,1.27,true)
			u.draw_circle(f,3.4,BLUE)

func vessel(u,row,draw_guide=true):
	var shell=PackedVector2Array()
	for s in [-1.,1.]:
		for i in 106:
			var t=5.*(i/105. if s<0. else (1.-i/105.))
			shell.append(Vector2(CENTER+s*width(row,t),TOP+GAP*t))
	u.draw_colored_polygon(shell,Color("fdfbf1"))
	for j in 24:
		var x=(j+.5)/12.-1.
		var pts=PackedVector2Array()
		for i in 48:
			var t=i*5./47.
			var l=CENTER+width(row,t)*(x-1./24.)
			pts.append(Vector2(l,TOP+GAP*t))
		for i in 48:
			var t=(47-i)*5./47.
			var r=CENTER+width(row,t)*(x+1./24.)
			pts.append(Vector2(r,TOP+GAP*t))
		u.draw_colored_polygon(pts,Color(.21,.41,.52,.069+.34*pow(absf(x),3.)+.088*x))
	u.draw_polyline(shell,Color("456b7a"),2.2,true)
	for t in [.057,.189,1.49,1.555,2.135,2.205,4.475,4.54,4.838,4.973]:
		band(u,row,t,BLUE,2.18 if t<4.7 else 4.1)
	ornament(u,row,3.21 if design!=2 else 3.671)
	for i in 22:
		var a=wrapf(i*TAU/22.-spin,-PI,PI)
		if absf(a)>1.502:continue
		u.draw_polyline(PackedVector2Array([tip(row,1.65,a-.13),tip(row,2.06,a),tip(row,1.65,a+.13)]),BLUE,2.27,true)
		u.draw_arc(tip(row,1.843,a),3.6,.0,TAU,13,BLUE,1.64,true)
	if not draw_guide:return
	for s in [-1.,1.]:
		for j in 42:
			var a=j/8.4
			u.draw_line(Vector2(CENTER+s*width(DESIGN[design],a),TOP+a*GAP),Vector2(CENTER+s*width(DESIGN[design],a+.061),TOP+(a+.061)*GAP),RED,2.6,true)

func draw(u):
	u.box(0,0,1600,900,Color("041319aa"))
	u.box(206,72,1188,752,PAPER)
	u.box(206,72,1188,6,BLUE)
	u.txt("锦江陶瓷博物馆     /     器形摹本",251,139,28,INK)
	u.txt("釉 下 青    ·    %d / 3"%prints.size(),1344,139,19,BLUE,u.cn,2)
	u.box(252,161,1091,1,Color("b6b5a5"))
	for i in 12:u.box(325+i*40,189,1,524,Color("2a59901a"))
	for i in 13:u.box(312,191+i*43.5,472,1,Color("2a59901a"))
	u.draw_dashed_line(Vector2(CENTER,184),Vector2(CENTER,711),Color("2d55788c"),1.8,6.)
	vessel(u,drafts[design])
	for i in 6:
		var y=TOP+GAP*i
		var x=CENTER+drafts[design][i]
		var good=absf(drafts[design][i]-DESIGN[design][i])<=6.
		var c=BLUE if good else RED
		u.txt(AREA[i],262,y+7,18,c if choice==i else INK)
		u.draw_line(Vector2(x,y),Vector2(752,y),Color(c,.52),1.13,true)
		u.draw_circle(Vector2(x,y),8.61 if i==choice else 5.41,c)
		u.draw_circle(Vector2(x,y),3.14,PAPER)
		u.draw_circle(Vector2(766,y),6.42,c,good,-1. if good else 1.87,true)
	u.txt("红色虚线为摹本     ·     拖动瓶身改变各段宽度",534,756,17,INK,u.cn,1)
	u.box(812,194,1,583,Color("b0b9b1"))
	u.txt("01     选择器形",858,221,20,BLUE)
	for j in 3:u.btn("profile_"+str(j),NAMES[j],858.+j*165.,245.,155.,52.,design==j,str(j+1),18)
	u.txt("02     临摹形制",858,353,20,BLUE)
	u.txt("W S 换部位    /    A D 调整粗细",858,391,20,INK)
	u.txt(line,858,438,19,INK)
	u.box(858,466,484,8,Color("ddd0bc"))
	u.box(858,466,484*coefficient*.01,8,BLUE)
	u.txt("吻合度    %d %%        ·        %d / 6 处完成"%[roundi(coefficient),6-missing],858,510,19,INK)
	if design in prints:
		u.border(1241,528,99,46,RED,2.)
		u.txt("已 盖 印",1291,558,19,RED,u.cn,1)
	u.txt("03     带着摹图去南窑烧制",858,568,20,BLUE)
	u.btn("profile_done","盖印收录",858,604,315,62,true,"SPACE",20)
	u.btn("profile_reset","重画",1186,604,157,62,false,"R",20)
	u.btn("profile_pin","标记南窑工场",858,692,295,61,false,"",20)
	u.btn("visit_back","离开",1166,692,177,61,false,"ESC",20)
