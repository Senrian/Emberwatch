extends "res://tools/craft29_forms.gd"
# Vehicle shells are authored in metres. Wheel centres are measured at
# axle height, the ground is y=0, and the front of every vehicle is -Z.
const BODY=70
const GLASS_AUTO=71
const TYRE=72
const PAINT=73
const REFLECTOR=74
const STOP=75
const DRL=76
const FLASH=77
const SEAT=78
const GREY=79
const DUCT=80
const LENS=81
const INTERIOR=82
const SIREN=83
const HUB=84
const DISPLAY=85
const GREEN="2e8862"
const PALE="d9e1db"
const MINT="8dbb82"
const DARK="1b232d"
const CARBON="262b32"
const SEAL="1a1d22"
const ATRIM="4e565e"
const STEEL="949ca1"
const CHROME="c9cfd1"
const VELVET="465365"
const COOL="e1f2fb"
const CRIMSON="c2291d"
const YELLOW="efad27"
const AMBER="fb761f"
const FWD=Vector3.FORWARD
var data={}

func piece(key):
	assert(not data.has(key))
	var mesh=finish()
	assert(mesh!=null,key)
	data[key]=mesh

func strut(a,b,r,tone=ATRIM,mat=METAL,n=7,cap=false):
	rod(a,b,r,tone,mat,n,-1.,cap)

func bolt(c,d,r=.012,tone=CHROME):
	lathe(c,d,[[.0,r],[r*.32,r],[r*.46,r*.67],[r*.46,.0]],tone,METAL,7)

func slat(a,b,w,tone=ATRIM,mat=METAL,h=.0):
	var delta=b-a
	var up=delta.normalized()
	var side=perpendicular(up)
	var face=up.cross(side)
	push((a+b)*.5,Basis(side,face,up))
	plate(O,Vector3(w,h if h>0 else w,delta.length()),.128*w,tone,mat,1)
	pop()

func frame(c,u,v,dims,thickness,rounding,tone,mat,facets=3):
	# Local horizontal and vertical spans. The extruded face follows
	# the mounting angle, including the rake of the windscreen.
	var x=u.normalized()
	var z=-v.normalized().slide(x).normalized()
	push(c,Basis(x,z.cross(x),z))
	plate(O,Vector3(dims.x,thickness,dims.y),rounding,tone,mat,facets)
	pop()

func outline(c,u,v,r,n=4):
	var points=[]
	var h=u.length()
	var w=v.length()
	var x=u.normalized()
	var y=v.normalized()
	r=minf(r,minf(h,w)*.982)
	for j in 4:
		var q=(x*(h-r)*(1. if j in [0,3] else -1.)+y*(w-r)*(1. if j in [0,1] else -1.))
		for i in n+1:
			var angle=PI*.5*(j+i/float(n))
			points.append(c+q+r*(x*cos(angle)+y*sin(angle)))
	return points

func bezel(c,u,v,r,tone,mat=METAL,gauge=.008,n=3):
	cord(outline(c,u,v,r,n),gauge,tone,mat,5,true)

func pane(c,u,v,r,tone="66848d",mat=GLASS_AUTO,n=4):
	var outside=outline(c,u,v,r,n)
	var inside=[]
	for p in outside:inside.append(c.lerp(p,.0002))
	skin([inside,outside],tone,mat)

func profile(rows,value):
	# Shape-preserving cubic interpolation along longitudinal control lines.
	if value<=rows.front()[0]:return rows.front()[1]
	for j in range(1,rows.size()):
		var b=rows[j]
		if value>b[0]:continue
		var a=rows[j-1]
		var h=b[0]-a[0]
		var u=(value-a[0])/h
		var slope=b[1]-a[1]
		var m=slope
		var n=slope
		if j>1:
			var prev=rows[j-2]
			m=(b[1]-prev[1])/(b[0]-prev[0])*h
			if (a[1]-prev[1])*slope<=.0:m=.0
		if j+1<rows.size():
			var next=rows[j+1]
			n=(next[1]-a[1])/(next[0]-a[0])*h
			if (next[1]-b[1])*slope<=.0:n=.0
		return lerpf(a[1],b[1],u*u*(3.-2.*u))+u*(1.-u)*(m*(1.-u)-n*u)
	return rows[-1][1]

func strips(lines,tone,mat):
	for j in lines.size()-1:
		var group=[lines[j],lines[j+1]]
		skin(group,tone,mat,false)

func wheel(r,w,role=1,low=false):
	# In local wheel space the outside face is +X. The far model has
	# the same rolling diameter as the animated tyre and brake assembly.
	var n=12 if low else 36
	var edge=w*.5
	var bore=r*(.681 if role==0 else (.71 if role==1 else .583))
	if low:
		lathe(O,X,[[-edge,.0],[-edge,.931*r],[-.73*edge,r],[.79*edge,r],[edge,.947*r],[edge,bore]],"242424",TYRE,n)
		lathe(O,X,[[edge,bore],[edge+.006,.0]],STEEL,HUB,n)
		return
	lathe(O,X,[[-edge,bore],[-edge,.85*r],[-.92*edge,.942*r],[-.715*edge,r],[.715*edge,r],[.917*edge,.96*r],[edge,.884*r],[edge,bore*1.066],[.956*edge,bore]],"26252a",TYRE,n)
	for x in [-.625,.0,.625]:
		ring(X*(edge*x),X,r,.0022,"121315",TYRE,34,5)
	for rr in [.962,.873,.789]:
		ring(X*edge*.981,X,r*rr,.0028,"2d2d32",TYRE,33,5)
	lathe(O,X,[[-edge,bore],[-edge,bore*.886],[.832*edge,bore*.916],[edge,bore*.935],[edge,bore]],"888e91",METAL,n,.0,true)
	ring(X*edge,X,bore*.966,.011,CHROME,METAL,31,5)
	if role==0:
		lathe(O,X,[[.231*edge,.0],[.491*edge,bore*.692],[.853*edge,bore*.821],[.941*edge,bore*.914]],"87938f",METAL,29)
		lathe(O,X,[[.52*edge,.119],[edge,.134],[edge+.036,.117],[edge+.041,.0]],STEEL,METAL,19)
		for j in 10:
			var axis=Vector3(.0,cos(j*TAU/10.),sin(j*TAU/10.))
			var p=X*(edge*.796)+axis*bore*.742
			lathe(p,X,[[.0,.043],[.006,.041],[.006,.0]],CARBON,METAL,10)
			bolt(X*(edge+.036)+axis*.102,X,.017)
	else:
		# Ventilated brake disc behind a split spoke cast alloy wheel.
		lathe(O,X,[[-.017,.0],[-.017,bore*.779],[.018,bore*.776],[.022,.0]],"737572",HUB,29)
		plate(Vector3(.041,.03,-bore*.613),Vector3(.051,.171, .052),.01,"773332",PAINT,2)
		var hub=bore*.211
		lathe(O,X,[[-.021,hub],[(edge+.005),hub*1.15],[edge+.019,.82*hub],[edge+.021,.0]],"848c92",METAL,16)
		for j in 5:
			var d=Vector3(.0,cos(j*TAU/5.),sin(j*TAU/5.))
			for sign0 in [-1.,1.]:
				var axis=d.rotated(X,.207*sign0)
				var outer=axis*bore*.936+X*(edge-.008)
				var inner=d*hub*.89+X*(edge-.006)
				slat(inner,outer,.036 if role==1 else .024,CHROME,METAL,.022)
			bolt(d*.754*hub+X*(edge+.019),X,.007,DARK)
		ring(X*(edge+.021),X,hub*.481,.0031,CHROME,METAL,14,5)
		rod(X*(edge+.018),X*(edge+.022),hub*.418,SEAL,METAL,11,-1.,true)
	var valve=X*(edge+.002)+Vector3(.0,r*.353,bore*.747)
	rod(valve,valve+X*.021,.006,SEAL,TYRE,7)

func fork_wheel(r,axis_width,compact=false,low=false):
	# Double-sided tubeless wheels. Both sides are exposed at the fork.
	var n=11 if low else 29
	var edge=.5*axis_width
	var hub=r*(.62 if compact else .654)
	lathe(O,X,[[-edge,hub],[-edge,.78*r],[-.89*edge,.938*r],[-.526*edge,r],[.542*edge,r],[.928*edge,.938*r],[edge,.798*r],[edge,hub]],"26272a",TYRE,n)
	if low:
		lathe(O,X,[[-edge,.0],[-edge,hub],[edge,hub],[edge,.0]],STEEL,HUB,n)
		return
	for side in [-1.,1.]:
		var d=X*side
		ring(d*edge,X,hub*.995,.007,CHROME,METAL,n,5)
		ring(d*edge*.971,X,r*.879,.0022,"3b3c3f",TYRE,n,5)
		lathe(O,d,[[.0,hub*.937],[edge*.806,hub*.918],[edge,hub*.962],[edge,hub*1.03]],ATRIM,METAL,n)
		lathe(O,d,[[.0,hub*.281],[edge,hub*.272],[edge+.007,hub*.191],[edge+.017,.0]],STEEL,METAL,13)
		bolt(d*(edge+.015),d,.012,DARK)
	lathe(O,X,[[-.009,.0],[-.009,hub*.698],[.009,hub*.698],[.009,.0]],STEEL,HUB,21)
	for j in 7:
		var radial=Vector3(.0,sin(j*TAU/7.),cos(j*TAU/7.))
		var stem=radial*hub*.237
		var end=radial.rotated(X,.158)*hub*.942
		slat(stem+X*.015,end+X*.022,.021,ATRIM,METAL,.012)
		slat(stem-X*.015,end-X*.022,.021,STEEL,METAL,.012)
		bolt(radial*hub*.54+X*.011,X,.009,DARK)

func fork_arch(c,r,w,tone,mat,low=false):
	var rows=[]
	var segments=7 if low else 19
	for j in segments+1:
		var angle=lerpf(-1.223,1.699,j/float(segments))
		var d=Vector3(.0,cos(angle),sin(angle))
		var row=[]
		for offset in [[-1.,-.044],[-.951,-.024],[-.826,-.011],[-.311,.0],[.316,.0],[.823,-.011],[.951,-.024],[1.,-.044]]:
			row.append(c+d*(r+offset[1])+X*(w*offset[0]))
		rows.append(row)
	skin(rows,tone,mat,false,false,true)
	if low:return
	for edge in [0,-1]:
		var line=[]
		for row in rows:line.append(row[edge])
		cord(line,.006,STEEL,METAL,5)

func fork_controls(c,reach,low=false):
	# Chromed pair of mirrors, cast brake levers, ribbed grips and
	# looping brake cables. All move on the steering column.
	for side in [-1.,1.]:
		var end=c+X*(reach*side)+Z*.072
		var bend=end-X*(side*.129)
		cord([c,c+X*side*reach*.429,bend-Z*.046,end],.016,STEEL,METAL,7)
		rod(bend,end+X*side*.018,.024,SEAL,TYRE,9,-1.,not low)
		var upright=end+Vector3(-.068*side,.216,-.071)
		cord([bend,bend+Vector3(.014*side,.089,-.038),upright-X*.021*side,upright],.0098,STEEL,METAL,5)
		frame(upright,X+Z*.236*side,UP,Vector2(.138,.088),.038,.041,ATRIM,GREY,3)
		if low:continue
		frame(upright+Z*.019,X+Z*.236*side,UP,Vector2(.123,.074),.008,.034,"899aa7",LENS,3)
		for i in range(1,8):
			var p=bend.lerp(end,i/8.)
			ring(p,X,.024,.0018,CARBON,TYRE,8,4)
		var brake=[bend,bend-Z*.058,bend+X*side*.069-Z*.082,end-Z*.077]
		cord(brake,.006,CHROME,METAL,6)
		ball(brake[-1],Vector3.ONE*.011,STEEL,METAL,7)
		plate(bend-X*side*.018,Vector3(.049,.068,.067),.022,DARK,GREY,2)
		rod(bend+Z*.033,bend+Z*.041,.011,CRIMSON,PAINT,7)
		cord([bend-Z*.042,bend-X*side*.069-Z*.106,c-UP*.106+X*side*.086-Z*.107,c-UP*.251+X*side*.047],.0057,DARK,TYRE,5)
