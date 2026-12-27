extends RefCounted
const W=preload("res://scripts/east29_traffic_piers.gd")
const BG=Color("091e26ed")
const SEA=Color("0d343e")
const LINE=Color("648f96bb")
const LOBE=Color("236055")
const WHITE=Color("e5f5f1")

func _text(u,s,p,size,col,font=null):
	u.txt(s,p.x,p.y,size,col,u.cn if not font else font,1,true)

func _diamond(u,p,r,tone):
	var points=PackedVector2Array()
	for d in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
		points.append(p+d*r)
	u.draw_polyline(points,tone,1.69,true)

func chart(w,b,u,m):
	for j in W.POSTS.size():
		if j>=6 and j-6 not in w.bearings:continue
		var at=m.proj(b.hydro.xy(W.POSTS[j]))
		if not m.map.grow(-12.).has_point(at):continue
		var available=w.available(j)
		var tone=[Color("f5ca75"),Color("9fedc8"),Color("8dcfe8")][w.kind(j)] if available else u.ASH
		var focus=at.distance_to(u.mouse)<14. or w.seeking==j
		if focus:u.draw_arc(at,12.31,.0,TAU,24,tone,1.68,true)
		u.draw_circle(at,9.17,m.dim)
		_text(u,w.OP[w.kind(j)],at+Vector2(.0,4.36),13,tone)
		if focus:
			var text=W.LABELS[j]+("   "+w.KIND[w.kind(j)] if available else "   已完成")
			var shift=-18. if at.y+35.>m.map.end.y else 28.
			_text(u,text,Vector2(clampf(at.x,m.map.position.x+109.,m.map.end.x-109.),at.y+shift),15,tone)

func tracking(w,b,u):
	if w.active or b.fishery.active:return
	if b.pos.x<9530. and w.seeking<0 and w.baskets<=0:return
	var title="亮灯 %d / 3    旧物 %d / 3"%[w.bearings.size(),w.archive.size()]
	var tone=u.GREEN
	if w.baskets>0:
		title="鲜蚝 %d 篮   /   回蚝湾养殖社交售"%w.baskets
		tone=u.AMBER
	elif w.seeking>=0:title=w.KIND[w.kind(w.seeking)]+"    /    "+W.LABELS[w.seeking]
	u.box(1203,146,362,66,BG)
	u.txt("7   "+title,1221,173,17,tone)
	var strong=w.flow.length()
	var along=b._forward(b.yaw)
	var right=Vector3(-along.z,.0,along.x)
	var screen=Vector2(w.flow.dot(right),-w.flow.dot(along))
	var at=Vector2(1231.,192.)
	if strong>.036:
		var f=screen.normalized()
		u.draw_line(at-f*8.,at+f*8.,tone,1.91,true)
		for s in [-1.,1.]:u.draw_line(at+f*8.,at+f*1.441+f.orthogonal()*s*4.82,tone,1.96,true)
	else:u.draw_circle(at,2.96,tone)
	var state="静潮" if strong<.084 else ("顺流" if w.flow.dot(along)>.169 else ("逆流" if w.flow.dot(along)<-.169 else "横流"))
	if b._assisted():state="自动修正"
	u.txt("潮流  %.1f 节    /    "%(strong*1.94384)+state,1255,199,16,u.ASH)
	if w.closer<0 or w.range2>136.*136. or w.seeking>=0 or w.range2<15.*15.:return
	var at_sea=W.POSTS[w.closer]+Vector3.UP*.861
	if b.g.cam.is_position_behind(at_sea):return
	var p=b.g.cam.unproject_position(at_sea)-u.origin
	if p.x<157 or p.x>1435 or p.y<221 or p.y>615:return
	_diamond(u,p,9.1,u.GREEN)
	_text(u,W.LABELS[w.closer]+"   %d m"%roundi(sqrt(w.range2)),p+Vector2(.0,-18.),16,u.GREEN)

func _gauge(w,u):
	var light=w.mode==0
	var edge=.143 if light else .274
	var center=Vector2(802.,695.)
	var delta=w.dial-w.ideal
	var inside=absf(delta)<edge
	var tone=u.GREEN if inside else u.AMBER
	u.box(488,606,629,182,BG)
	u.txt(W.LABELS[w.op],512,645,20,u.WHITE)
	var caption=""
	if light:
		caption="信号稳定" if inside else ("向左旋转" if delta>.0 else "向右旋转")
	else:caption="可绞收" if inside else ("抬高钩头" if delta>.0 else "降低钩头")
	u.txt(caption,1093,645,17,tone,u.cn,2)
	u.box(525,684,554,22,SEA)
	for k in 25:
		var x=center.x+(k-12)*22.804
		u.draw_line(Vector2(x,684),Vector2(x,674 if k%4==0 else 679),LINE,1.)
	var safe=center.x+274.*w.ideal
	u.box(safe-274.*edge,684,548.*edge,22,LOBE)
	u.box(safe-1.,682,2.,26.,u.GREEN)
	var needle=center.x+274.*w.dial
	u.box(needle-1.57,675,3.14,38.,tone)
	u.draw_circle(Vector2(needle,695.),5.,tone)
	u.txt("左" if light else "浅",498,701,16,u.ASH)
	u.txt("右" if light else "深",1089,701,16,u.ASH)
	u.txt("灯轴校准" if light else "起吊进度",519,756,17,u.WHITE)
	u.bar(614,744,368,7,w.progress,u.GREEN)
	u.txt("%d%%"%roundi(w.progress*100.),1089,756,17,tone,u.nums,2)

func _echo(w,u):
	var c=Vector2(1179.,608.)
	var r=118.
	var gap=(w.aim-w.cursor).length()
	u.box(1028,425,304,359,BG)
	u.txt(W.LABELS[w.op],1049,464,19,u.WHITE)
	u.draw_circle(c,r,SEA)
	for k in 4:u.draw_arc(c,r*.25*(k+1),.0,TAU,64,LINE,1.,true)
	for j in range(0,360,45):
		var d=Vector2.UP.rotated(deg_to_rad(float(j)))
		u.draw_line(c+d*r*.11,c+d*r,LINE,.88,true)
	# Time of return grows with distance. The patch lights up briefly after
	# the transmitted pulse crosses it. A new ping costs no resources.
	if w.signal_age>.0:
		var age=w.SCAN-w.signal_age
		var centre=c+w.sweep*r
		var travel=age*1.77*r
		var transit=w.aim.distance_to(w.sweep)/1.77
		if travel<2.*r:
			var alpha=.9*(1.-travel*.5/r)
			var p=Vector2.ZERO
			for i in 73:
				var q=centre+Vector2.UP.rotated(i*TAU/72.)*travel
				if i and q.distance_squared_to(c)<r*r and p.distance_squared_to(c)<r*r:u.draw_line(p,q,Color(.31,.91,.83,alpha),1.61,true)
				p=q
		if age>transit:
			var strength=1.-smoothstep(.23,2.211,age-transit)
			var hit=c+w.aim*r
			for i in range(4,0,-1):u.draw_circle(hit,i*3.71,Color(1.,.751,.363,strength*.197))
			u.draw_circle(hit,3.117,Color(1.,.921,.613,strength))
	var at=c+w.cursor*r
	var hue=u.GREEN if gap<.141 else u.WHITE
	u.draw_arc(at,r*.141,.0,TAU,24,hue,1.447,true)
	_diamond(u,at,5.,hue)
	var text="锁定    /    空格起吊" if gap<.141 else ("间距  %.1f m"%(.001+gap*9.6) if w.signal_age>.0 else "按空格再次探测")
	_text(u,text,c+Vector2(.0,150.),17,hue)

func action(w,u):
	u.box(424,800,752,46,BG)
	if w.progress>=1.:
		var label=["航灯已复位","鲜蚝正在装筐","旧物出水"][w.mode]
		if w.mode==2 and w.landing>1.71:label=w.ARTIFACT[w.op-6]
		_text(u,label+"    /    E 完成",Vector2(800.,830.),19,u.GREEN)
		return
	var key=["A / D 左右旋转，停在绿色刻度内","W 抬钩    S 放钩    在绿色刻度内按住空格收绞","W A S D 移动声呐    空格探测，圈住回声后再按一次"][w.mode]
	_text(u,key+"    /    E 收起工具",Vector2(800.,830.),18,u.WHITE)
	if w.mode<2:_gauge(w,u)
	else:_echo(w,u)
