extends "res://tools/east30_viaduct_form.gd"

# Each profile vertex holds its lateral offset, vertical offset and
# coefficient of the local half width (for tapering shoulders).
func _strip(begin,end,path,tone,material,flip=false):
	var rows=[]
	for i in range(begin,end+1):
		var row=[]
		for node in path:
			var d=node.x+node.z*r.rim[i]
			row.append(r.line[i]+r.right[i]*d+UP*node.y)
		rows.append(row)
	var first=positions.size()
	skin(rows,tone,material,false,false,flip)
	if material in [PAVE,WALK,BARRIER]:
		for i in range(begin,end+1):
			for j in path.size():
				var u=path[j].x+path[j].z*r.rim[i]
				coords[first+(i-begin)*path.size()+j]=Vector2(u,r.s[i])

func _road(a,b):
	_strip(a,b,[Vector3(.0,.0,-1.),Vector3(.0,.0,1.)],"e6e9e8",PAVE)
	_strip(a,b,[Vector3(.0,-.423,1.),Vector3(.0,-.423,-1.)],"878a86",STAIN)
	var col="b7c4c0" if west else "b3b1ac"
	var accent=FOG if west else FIRED
	for sign0 in [-1.,1.]:
		var flip=sign0<.0
		var v=Vector3(.0,.0,sign0)
		var inside=Vector3(4.591*sign0,.0,.0)
		var ramp=Vector3(-.108*sign0,.0,sign0)
		_strip(a,b,[v,v-UP*.313,v-X*.16*sign0-UP*.477],col,LIMESTONE,flip)
		_strip(a,b,[v-UP*.147+X*.013*sign0,v-UP*.263+X*.013*sign0],accent,PAINTED,flip)
		# The leading 32 m are an open turning apron. The broad shoulder
		# then tapers into a pavement with a crash rail at the carriageway.
		var lo=maxi(a,16)
		var hi=mini(b,count-9)
		if hi>lo:
			_strip(lo,hi,[inside,inside+UP*.076,inside+UP*.104+X*.031*sign0,ramp+UP*.104,ramp],WHITE_FOG,WALK,flip)
			_strip(lo,hi,[ramp-X*.32*sign0+UP*.105,ramp-X*.298*sign0+UP*.19,ramp+UP*.19,v+UP*.112],ROCK_FACE,LIMESTONE,flip)
		# Grouted PT box beam with a deeper centre and chamfered ledges.
		_strip(a,b,[Vector3(4.641*sign0,-.42,.0),Vector3(3.271*sign0,-.711,.0),
			Vector3(2.888*sign0,-2.029,.0),Vector3(2.711*sign0,-2.19,.0),Vector3(.0,-2.19,.0)],"a7aaa4",STAIN,flip)
		_strip(a,b,[Vector3(3.147*sign0,-1.288,.0),Vector3(3.117*sign0,-1.42,.0)],"757e81",SUNKEN,flip)
		# Double exterior galvanized parapet. Uprights are shared lower-LOD
		# instances so every bolt does not have to be stored a thousand times.
		lo=maxi(a,5)
		hi=mini(b,count-4)
		if hi>lo:
			var p=v-X*.213*sign0
			_strip(lo,hi,[p+UP*1.266-X*.054,p+UP*1.328-X*.037,p+UP*1.344+X*.036,p+UP*1.278+X*.049],SILVER,ZINC)
			_strip(lo,hi,[p+UP*.736-X*.023,p+UP*.791+X*.017],PINE,PAINTED)
			_strip(lo,hi,[p+UP*.411-X*.02,p+UP*.467+X*.019],PINE,PAINTED)
		lo=maxi(a,41)
		hi=mini(b,count-13)
		if hi>lo:
			var rail=[]
			for t in [[-.086,.491],[-.139,.563],[-.138,.604],[-.062,.661],[-.139,.728],[-.14,.791],[-.089,.846]]:
				rail.append(inside+Vector3((t[0]+.068)*sign0,t[1],.0))
			_strip(lo,hi,rail,"b4babb",BARRIER,not flip)
			_strip(lo,hi,[inside+UP*.198,inside+UP*.305+X*.096*sign0],ROCK_FACE,LIMESTONE,flip)

func _accessories():
	for s in range(12,int(total)-6,4):
		for side in [-1.,1.]:
			var edge=rim(s)
			var yaw=.0 if side>.0 else PI
			instance("post",pose(s,(edge-.213)*side,.0,yaw))
			if s>81. and s<total-25.:
				instance("support",pose(s,4.697*side,.0,yaw))
			if s%12==0 and s>62 and s<total-29.:
				instance("drain",pose(s,4.302*side,.0,yaw,false))
				instance("scupper",pose(s,side*(edge+.019),.0,yaw))
	for s in range(76,int(total)-31,33):
		var side=1. if s%2==0 else -1.
		if not west and s>675. and s<773.:continue
		if west and s>613. and s<1039.:continue
		var tf=pose(s,(rim(s)-.234)*side,.0,.0 if side>.0 else PI)
		instance("lamp",tf)
		traffic_lights.append(tf*Vector3(-1.732,7.731,.0))
	for s in range(107,int(total)-24,42):
		if s>=total-28.:break
		for side in [-1.,1.]:
			instance("joint",pose(s,side*2.236,.0,.0 if side>.0 else PI,false))
	# Arrow boards on the outside of bends.
	for s in range(123,int(total)-31,25):
		var prev=direction(s-8.)
		var turn=prev.cross(direction(s+8.)).y
		if absf(turn)<(.037 if west else .067):continue
		var side=signf(turn)
		if not west and s>671. and s<776.:continue
		instance("arrow",pose(s,(rim(s)-.364)*side,.14,.0 if side>.0 else PI))
	for s in [92.,total-101.]:
		var tf=pose(s,.0,.0,.0 if s<total*.5 else PI)
		instance("gantry",tf)
		var arriving=s<total*.5
		var caption=("杉谷口岸" if west else "松林门关") if arriving else ("巨杉林场" if west else "雾岭天文台")
		var english=("SHANGU PASS" if west else "SONGLIN PASS") if arriving else ("CEDAR FOREST" if west else "WULING OBSERVATORY")
		label(tf*Transform3D(Basis.IDENTITY,Vector3(.21,6.957,.239)),caption,.553,"fcffe8",147.)
		label(tf*Transform3D(Basis.IDENTITY,Vector3(.206,6.391,.24)),english,.178,"dcf8e8",127.)
		label(tf*Transform3D(Basis.IDENTITY,Vector3(-2.462,6.665,.261)),"↑",.813,"fcffe8",138.)
		label(tf*Transform3D(Basis.IDENTITY,Vector3(2.512,6.681,.247)),"40",.46,"244363",116.)

func build(branch):
	bind(branch)
	for a in range(2,count-1,52):
		var last=mini(count-1,a+52)
		grab(r.line[a])
		_road(a,last)
		pack("Road",845.,true)
	_accessories()
	return self
