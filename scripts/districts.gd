extends RefCounted
const NAMES=["军械所","医务所","发电站","炮兵营"]
const REWARDS=["每 15 秒补充一批弹药","未受伤时每秒恢复 2 生命","战斗中持续维修未失守的城门","解锁 C 键呼叫迫击炮支援"]
const CENTERS=[Vector3(-20,0,-20),Vector3(20,0,20),Vector3(60,0,-60),Vector3(-60,0,60)]
const COLORS=["867447","3a6858","7c5933","465d66"]
var active=[false,false,false,false]
var k
var g
var signs=[]
var lights=[]
var cooldown=0.0
var timer=0.0
var salvos=[]
var epoch=0

func _init(game):
	g=game
	k=g.k
	for i in 4:outpost(i)
	k.flush()

func outpost(index):
	var center=CENTERS[index]
	k.at(center)
	k.b(Vector3(0,.055,0),Vector3(7,.06,6),"9aa2a1","wall")
	k.b(Vector3(0,3.36,0),Vector3(7.46,.21,5.91),COLORS[index],"rust")
	for s in [-1,1]:
		k.b(Vector3(0,3.81,1.46*s),Vector3(7.56,.14,3.12),COLORS[index],"steel","box",Vector3(.252*s,0,0))
		k.b(Vector3(0,2.91,s*2.93),Vector3(6.81,.76,.139),"19262b")
		k.label3(NAMES[index]+"   /   0%d"%(index+1),Vector3(0,2.92,s*3.012),.47,"ffdda4",PI if s<0 else 0.0)
		k.b(Vector3(0,2.51,s*2.87),Vector3(3.29,.05,.067),"ffe6a3","glow")
		for a in [-1,1]:
			k.b(Vector3(3.28*a,1.71,2.46*s),Vector3(.18,3.38,.18),"404749","steel")
			k.solid(Vector3(3.28*a,1.71,2.46*s),Vector3(.18,3.38,.18))
			k.b(Vector3(3.28*a,.39,2.46*s),Vector3(.38,.72,.38),"a68c67","wall")
		for j in 3:
			k.b(Vector3(2.55*s,.47,j*1.42-1.51),Vector3(.88,.88,1.26),COLORS[index],"rust")
			k.b(Vector3(2.55*s,.95,j*1.42-1.51),Vector3(.91,.12,1.31),"373a39","steel")
		k.solid(Vector3(2.55*s,.51,-.08),Vector3(.96,1.02,4.22))
		k.b(Vector3(s*3.23,1.26,0),Vector3(.13,2.48,4.88),COLORS[index],"rust")
		k.solid(Vector3(s*3.23,1.26,0),Vector3(.13,2.48,4.88))
	k.b(Vector3(0,.64,0),Vector3(1.81,1.19,.89),"454b49","rust")
	k.solid(Vector3(0,.64,0),Vector3(1.81,1.19,.89))
	k.b(Vector3(0,1.48,0),Vector3(1.03,.66,.24),"222b2d","steel")
	signs.append(k.part(g,center+Vector3(0,1.48,0),Vector3(.88,.53,.27),k.uniform("ffa634",.2,.37,1.3)))
	lights.append(k.lamp(Vector3(0,2.3,0),"f39c41",2.9,6.0))
	for j in 4:
		k.b(Vector3(2.65,4.69+j*.6,-1.6),Vector3(1.15-j*.17,.083,.086),"4a5353","steel")
	k.b(Vector3(2.65,5.2,-1.6),Vector3(.07,3.7,.07),"323939","steel")
	k.b(Vector3(2.65,7.1,-1.6),Vector3(.14,.21,.14),"ff4d25","glow")

func reset(flags):
	active=flags.duplicate()
	cooldown=0
	timer=0
	salvos.clear()
	epoch+=1
	for i in 4:
		var color="5fffb3" if active[i] else "ffa634"
		signs[i].material_override=k.uniform(color,.2,.37,1.3)
		lights[i].light_color=Color(color)

func interact():
	for i in 4:
		if g.player.position.distance_to(CENTERS[i])<3.8:
			if not active[i]:
				active[i]=true
				signs[i].material_override=k.uniform("5fffb3",.2,.37,1.3)
				lights[i].light_color=Color("5fffb3")
				g.sound("rank")
				g.points(80)
				g.scrap+=55
				g.rescued+=3
				g.warning(NAMES[i]+"已恢复   /   +55 零件    +80 XP")
				g.notice(REWARDS[i],4)
			else:g.notice(NAMES[i]+"已运行   ·   "+REWARDS[i])
			return true
	return false

func fire():
	if not (active[3] or g.cheats[1]):
		g.notice("前往西南城区炮兵营，靠近终端按 E 恢复通讯")
		return
	if cooldown>0:
		g.notice("正在重新装填   %d 秒"%ceili(cooldown))
		return
	var from=g.cam.global_position
	var aim=-g.cam.global_basis.z
	var mark=g.ray(from,aim,72).get("position",from+aim*52)
	mark.y=g.frontier.height(mark.x,mark.z)+.1 if g.frontier and g.frontier.enabled else .1
	for i in 7:
		var p=mark+Vector3(randf_range(-6.8,6.8),0,randf_range(-6.8,6.8)) if i>0 else mark
		salvos.append({"t":.68+.17*i,"p":p})
	cooldown=3.2 if g.cheats[1] else 36.0
	g.sound("ping",-2,.74)
	g.notice("火力支援已确认",1.45)

func tick(d):
	cooldown=maxf(0,cooldown-d)
	if active[1] and g.hurt<=0:g.health=minf(g.maxhp(),g.health+d*2.0)
	if g.fighting and active[2]:
		for i in 4:
			if g.gate_hp[i]>0:g.gate_hp[i]=minf(g.maxgate(),g.gate_hp[i]+d*4.0)
	if active[0]:
		timer+=d
		if timer>=15:
			timer=0
			for i in 4:g.ammo[i]+=[40,8,10,30][i]
	for a in salvos.duplicate():
		a.t-=d
		if a.t<=0:
			salvos.erase(a)
			g.tracer(a.p+Vector3(4,32,6),a.p,"ffb154")
			g.explode(a.p,6.85,370)

func markers(ui,center,zoom):
	for i in 4:
		var pt=center+Vector2(CENTERS[i].x,CENTERS[i].z)*zoom
		var text=NAMES[i]+(" ✓" if active[i] else "")
		ui.txt(text,pt.x,pt.y+4,16,ui.GREEN if active[i] else ui.AMBER,ui.cn,1,true)

func hint(ui):
	for i in 4:
		if active[i]:continue
		var pos=CENTERS[i]+Vector3.UP*2.12
		if g.cam.is_position_behind(pos):continue
		var dist=CENTERS[i].distance_to(g.player.position)
		if dist>53:continue
		var pos2=g.cam.unproject_position(pos)-ui.origin
		if pos2.x<138 or pos2.x>1430 or pos2.y<158 or pos2.y>748:continue
		var t="E   恢复"+NAMES[i] if dist<3.8 else "◇ "+NAMES[i]+"   %d m"%int(dist)
		ui.txt(t,pos2.x,pos2.y,19,ui.AMBER,ui.cn,1,true)
	if active[3] or g.cheats[1]:
		ui.box(1342,334,223,40,ui.BG)
		ui.txt("C   火力支援",1358,361,17)
		ui.txt("%ds"%ceili(cooldown) if cooldown>0 else "就绪",1545,361,17,ui.GREEN if cooldown<=0 else ui.ASH,ui.cn,2)
