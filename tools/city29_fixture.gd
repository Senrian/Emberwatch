extends Node3D
# A CPU-only rig using the real procedural city coordinates. Skip external
# textures, lights, audio, particles and GLB models. No save files involved.
class City extends "res://scripts/city.gd":
	func light():day=.86
	func dust():pass
	func wet_road():k.mat("puddle")

class Kit extends "res://scripts/kit.gd":
	var proxy=Node3D.new()
	var fronts={}
	var panels=0
	func mat(key,_tex="",tile=1.0,metal=0.0,rough=0.82):
		return super.mat(key,"",tile,metal,rough)
	func front_mats():
		for i in [1,2,4,7,10]:mat("front"+str(i))
	func side():
		return posmod(roundi(atan2(frame.basis.z.x,frame.basis.z.z)*2./PI),4)
	func model(n,p,_ang=0.0,_sz=Vector3.ONE,_limit=76.0,_parent=null):
		if n in ["modular_fire_escape","exterior_aircon_unit","rollershutter_door"] and frame.origin in fronts:
			fronts[frame.origin].objects.append([side(),n,p.x,p.y,p.z])
		return proxy
	func b(pos,size,col,material="base",kind="box",rot=Vector3.ZERO):
		super.b(pos,size,col,material,kind,rot)
		if is_equal_approx(size.y,1.96) and is_equal_approx(size.z,.043):
			panels+=1
			if frame.origin in fronts:
				fronts[frame.origin].glass.append([side(),pos.x,pos.y,pos.z,size.x,material=="lit"])
		if size.x>=17. and size.z>=17. and absf(size.y-2.*pos.y)<.01 and size.y>10.:
			var c=frame.origin
			if absf(c.x)<68. and absf(c.z)<68.:
				fronts[c]={"x":int(c.x),"z":int(c.z),"mat":material,"w":size.x,"d":size.z,"floors":roundi((size.y-1.1)/3.45),"glass":[],"objects":[],"labels":{}}

const DIR=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
var sanctuary={"alert":false,"doors":[]}
var gate_hp=[900.,900.,900.,900.]
var gates=[]
var core_hp=1200.
var city
var k
var player=Node3D.new()
var crates=[]
func fire_at(_p):pass
func supply(p,_n):crates.append(p)
func maxgate():return 900.
func build():
	add_child(player)
	k=Kit.new(self)
	add_child(k.proxy)
	city=City.new(self,k)
	for i in 2:
		k.at()
		var leaf=AnimatableBody3D.new()
		add_child(leaf)
		k.solid(Vector3(0,2.2,0),Vector3(6.,4.42,.34),leaf)
		sanctuary.doors.append({"node":leaf,"t":.0})

func layout():
	for item in get_children():
		if not item is Label3D or item.text not in city.STORES:continue
		for c in k.fronts:
			var dn=item.position-c
			if dn.length_squared()>144.:continue
			k.fronts[c].labels["0" if dn.z>0. else "2"]=city.STORES.find(item.text)
			break
	return k.fronts.values()
