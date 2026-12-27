extends "res://tools/east29_traffic_forms.gd"
# A section is in measured metres along the surveyed centreline.
# Local X points across the deck, local -Z points up the chainage.
const PAVE=100
const WALK=101
const LIMESTONE=102
const STAIN=103
const STEELPLATE=104
const SUNKEN=105
const BAKED=106
const DIFFUSE=107
const BEACON=108
const TENDON=109
const JOINT=110
const MARKER=111
const ZINC=112
const RUST=113
const DRAIN=114
const LED=115
const PAINTED=116
const BARRIER=117
const OCHRE="e79e36"
const WARM="f5dfaa"
const SILVER="acb5b8"
const ASH="959fa2"
const SOOT="333c45"
const BRIGHT="e6e9e5"
const FOG="46766d"
const PINE="27525a"
const FIRED="ad4c30"
const DEEP="313d4a"
const ROCK_FACE="adb0aa"
const OLD_STONE="908e82"
const WHITE_FOG="e5e2d6"
const BLUE="255595"
const JADE="187561"
const BLACK="212832"
var r
var west=false
var sign_data=[]
var supports=[]
var traffic_lights=[]
var multi={}
var pieces=[]
var base=Vector3.ZERO
var count=0
var total=0.

func bind(branch):
	r=branch
	west=r.id=="cedar"
	count=r.line.size()
	total=r.s[-1]

func grab(at):
	base=at
	push(-at)

func pack(name,reach,shadow):
	pop()
	var mesh=finish()
	if mesh==null:return
	assert(mesh.get_aabb().position.is_finite() and mesh.get_aabb().size.is_finite())
	pieces.append([name,base,mesh,reach,shadow])

func station(s):
	return clampf(s*(count-1)/total,.0,count-1.)

func tangent(i):
	return (r.line[mini(i+1,count-1)]-r.line[maxi(i-1,0)]).normalized()

func at(s,u=.0,h=.0):
	var index=station(s)
	var i=mini(int(index),count-2)
	var t=index-i
	var side=r.right[i].lerp(r.right[i+1],t)
	return r.line[i].lerp(r.line[i+1],t)+side*u+UP*h

func direction(s,level=false):
	var i=roundi(station(s))
	var f=tangent(i)
	if level:f=Vector3(f.x,.0,f.z).normalized()
	return f

func pose(s,u=.0,h=.0,angle=.0,level=true):
	var basis0=Basis.looking_at(direction(s,level))*Basis(UP,angle)
	return Transform3D(basis0,at(s,u,h))

func rim(s):
	var index=station(s)
	var i=mini(int(index),count-2)
	return lerpf(r.rim[i],r.rim[i+1],index-i)

func drop(s,u):
	var i=roundi(station(s))
	var j=clampi(roundi(u*.1875)+2,0,4)
	return at(s,u).y-r.base[i*5+j]

func instance(kind,tf):
	if not multi.has(kind):multi[kind]=[]
	multi[kind].append(tf)

func solid(tf,size):
	supports.append([tf,size])

func label(tf,text,height,tone,reach):
	sign_data.append([tf,text,height,tone,reach])

func taper(c,h,r0,r1,tone,material,facets=18):
	rod(c,c+UP*h,r0,tone,material,facets,r1)
