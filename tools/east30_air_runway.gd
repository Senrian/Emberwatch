extends "res://tools/east30_air_mesh.gd"
# The east apron meets the west side of the runway. The island apron meets
# the north side. Both use local -Z for takeoff, including all stencilling.
const BARS=[[0,1,2,3,4,5],[1,2],[0,1,6,4,3],[0,1,2,3,6],[1,2,5,6],[0,5,6,2,3],[0,5,6,2,3,4],[0,1,2],[0,1,2,3,4,5,6],[0,1,2,3,5,6]]
const GLYPH=[Vector4(0,-2.92,1.04,.28),Vector4(1.08,-1.44,.26,1.42),Vector4(1.08,1.44,.26,1.42),Vector4(0,2.92,1.04,.28),Vector4(-1.08,1.44,.26,1.42),Vector4(-1.08,-1.44,.26,1.42),Vector4(0,0,1.,.293)]

func glyph(value,c):
	for bar in BARS[value]:
		var rect=GLYPH[bar]
		var center=c+Vector3(rect.x,.0182,rect.y)
		var dx=X*rect.z
		var dz=Z*rect.w
		if value==1:
			center.x-=1.08
		panel(center,dx,-dz,OFFWHITE,MARK)

func edge_lights(side,width,length,park,spur):
	var n=roundi(length/13.)
	for i in range(-n,n+1):
		var z=length*i/n
		if side==spur and absf(z-park)<17.:continue
		var color="ffe9ac" if absf(z)<length*.69 else "ff9635"
		beacon(Vector3(side*(width+.34),-.121,z),color,.26)
	for j in range(-4,5):
		var lamp=Vector3(j*(width-.73)/4.,-.066,side*(length-1.86))
		beacon(lamp,"71f9bf" if side>0 else WARNING,.151)
	for j in 3:
		for k in [-1,0,1]:
			var p=Vector3(k*2.11,-.082,side*(length+4.66+j*5.64))
			strut(p-UP*1.35,p,.04,DRY,METAL)
			beacon(p,"ffefcf",.362)
	var board=Vector3(side*(width+.79),.412,park-23.9)
	for x in [-1.,1.]:
		rod(board+X*.479*x-UP*.546,board+X*.479*x,.042,STEEL,METAL,8)
	frame(board,X,UP,Vector2(1.61,.55),.093,.045,HAZARD,METAL)
	for s in [-1.,1.]:
		frame(board+Z*s*.056,X,UP,Vector2(1.52,.456),.021,.023,"282921",GLOW)

func strip(island):
	var width=16. if island else 10.8
	var length=213. if island else 233.
	var park=118. if island else 170.
	var spur=1. if island else -1.
	# Runway overlay slightly proud of the DEM. The skirt only receives
	# shadows where the asphalt is exposed at the shoulder.
	panel(O,X*width,-Z*length,"a1a3aa",ASPHALT)
	for s in [-1.,1.]:
		panel(X*width*s-UP*.154,Z*length,UP*.154,"656660",ROCK)
		panel(Z*length*s-UP*.154,X*width,UP*.154,"656660",ROCK)
		panel(X*(width-.602)*s+UP*.013,X*.094,-Z*(length-4.),OFFWHITE,MARK)
		for j in range(-2,3):
			var stop=Vector3(j*2.01,.016,s*(length-9.2))
			panel(stop,X*.53,-Z*5.,OFFWHITE,MARK)
		panel(Z*(length-3.12)*s+UP*.016,X*(width-1.),-Z*.309,OFFWHITE,MARK)
		push(Z*(length-23.)*s,Vector3(.0,PI if s<.0 else .0,.0))
		var digits=([2,7] if island else [3,6]) if s>0 else ([0,9] if island else [1,8])
		glyph(digits[0],-X*1.833)
		glyph(digits[1],X*1.833)
		for t in [-1.,1.]:
			var offset=(7.12 if island else 5.51)*t
			for r in range(-1,2):
				panel(Vector3(offset+r*.951,.016,-23.),X*.236,Z*5.5,OFFWHITE,MARK)
			panel(Vector3(offset,.016,-62.),X*1.171,Z*8.4,OFFWHITE,MARK)
		pop()
		edge_lights(s,width,length,park,spur)
	var count=floori((length-40.)/18.)
	for j in range(-count,count+1):
		panel(Vector3(.0,.015,j*18.),X*.146,Z*5.76,OFFWHITE,MARK)
	var front=Vector3(spur*width,.015,park)
	var reach=13.2 if island else 7.27
	panel(front+X*spur*reach*.5-UP*.017,X*reach*.5,-Z*8.892,"acadad",ASPHALT)
	for s in [-1.,1.]:
		var end=front+Z*s*8.2
		panel(end+X*spur*reach*.5,X*reach*.5,Z*.108,HAZARD,MARK)
		for j in 4:beacon(end+X*spur*(j+.11)*reach*.25-UP*.079,BLUE,.176)
	var bend=[]
	for j in 24:
		var a=j/23.*PI*.5
		bend.append(Vector3(spur*width*(1.-cos(a)),.036,park-width+width*sin(a)))
	cord(bend,.061,HAZARD,MARK,5)
	panel(front+X*spur*reach*.5+UP*.013,X*reach*.5,Z*.076,HAZARD,MARK)
	for j in 8:
		for v in [0.,.42]:
			panel(front+Z*(j-3.5)*1.58+X*spur*(.86+v)+UP*.014,X*.096,Z*.481,HAZARD,MARK)
	var apron_center=(52. if island else 38.)
	var x=apron_center*spur
	var across=23. if island else 20.
	var breadth=40. if island else 20.
	var h=.034 if island else .084
	var mid=Vector3(x,h,park)
	panel(mid,X*across,-Z*breadth,"b4b3aa",ROCK)
	for s in [-1.,1.]:
		panel(mid+X*s*across-UP*.37,UP*.372,-Z*breadth,CONCRETE,ROCK)
		panel(mid+Z*s*breadth-UP*.37,UP*.372,X*across,CONCRETE,ROCK)
		var stripe=mid+Z*9.32*s+UP*.012-X*spur*12.
		panel(stripe,X*7.,Z*.068,HAZARD,MARK)
		for i in 8:
			var start=stripe+X*(2.*i-6.)
			metal_bar(start,start+Z*2.6*s+X*1.93*spur,.088,.014,HAZARD,MARK)
	for j in range(-floori(across/4.5),floori(across/4.5)+1):
		panel(mid+X*4.5*j+UP*.006,X*.013,Z*(breadth-.022),"4c514d",MARK)
	for j in range(-floori(breadth/5.),floori(breadth/5.)+1):
		panel(mid+Z*5.*j+UP*.007,Z*.013,X*(across-.022),"555955",MARK)
	panel(mid-X*spur*(across*.5+3.92)+UP*.016,X*(across*.5-3.92),Z*.079,HAZARD,MARK)
	panel(mid-X*spur*7.8+UP*.017,X*.094,Z*2.121,HAZARD,MARK)
	# Shoe marks near the stop bar, conduit hatches, tie-down loops.
	for j in range(-2,3):
		var at=mid+X*spur*(13.1-j*2.22)+Z*(breadth-1.271)
		rod(at,at+UP*.031,.477,"616464",METAL,16)
		ring(at+UP*.033,UP,.399,.011,STEEL,METAL,17,4)
		for i in range(-2,3):
			strut(at+X*i*.113+UP*.032-Z*.261,at+X*i*.113+UP*.032+Z*.261,.014,CARBON,METAL,4)
	piece("isle" if island else "strip")

func build():
	strip(false)
	strip(true)
	return data
