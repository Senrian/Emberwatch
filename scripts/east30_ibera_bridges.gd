extends "res://scripts/east30_marches_bridges.gd"
# Three ages of crossings along the peninsula ring: a suspension bridge,
# an older arched lattice span and a masonry aqueduct on the western road.
const OXIDE="a64331"
const BOLT="642f24"
const CABLE="ce6648"
const COPPER="477873"
const PAINT="9bb7a5"
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

func _init(area):
	super(area)
	k.root.name="BayCrossings"

func _structure():
	match id:
		0:_strait()
		1:_lattice()
		2:_stone()

func _strait():
	# The navigation channel stays open beneath the uninterrupted 560 m
	# central span. Each tower rests on a broad concrete fender caisson.
	for s in [200.,760.]:
		_tower(s)
	for side in [-1.,1.]:
		for s in [0.,length]:
			var inner=14. if s==.0 else -14.
			var block=Vector3(side*8.947,_h(s)+1.72,s+inner)
			k.b(block,Vector3(4.16,8.661,19.33),"ada496","wall")
			k.b(block+Y*4.327,Vector3(4.47,.437,19.68),"d4ccbc","walk")
			k.b(block+Y*4.87,Vector3(2.831,1.611,6.05),BOLT,"steel")
			_solid(block-Vector3(2.08,4.32,9.665),block+Vector3(2.08,4.51,9.665))
		var last=Vector3.ZERO
		var low_last=Vector3.ZERO
		for j in 121:
			var s=8.*j
			var anchor=Vector3((half-.417)*side,_h(s)-.73,s)
			var floor=anchor-Y*5.384
			if j>0:
				k.beam(low_last,floor,.348,OXIDE,"steel","box")
				k.beam(last,anchor,.431,BOLT,"steel","box")
				k.beam(last if j%2==0 else low_last,floor if j%2==0 else anchor,.271,OXIDE,"steel","box")
			k.beam(anchor,floor,.253,OXIDE,"steel","box")
			if side>.0 and j%2==0:k.beam(floor,floor-X*(half-.417)*2.,.396,OXIDE,"steel","box")
			if j%7==0:k.b(anchor-X*side*.074,Vector3(.781,.229,.593),"ffd98f","lamp_east")
			last=anchor
			low_last=floor
		var lead=Vector3.ZERO
		for j in range(2,119):
			var s=j*8.
			var middle=absf(s-480.)/280.
			var y=55.81+83.53*middle*middle
			var mount=Vector3(8.947*side,0.,s)
			if middle>1.:
				var t=(minf(s,length-s)-16.)/184.
				y=38.54+100.8*t*(.587+.413*t)
			var cable=mount+Y*y
			if j>2:k.beam(lead,cable,.694,CABLE,"steel")
			lead=cable
			if j in [2,25,95,118]:continue
			var shoe=Vector3((half-.097)*side,_h(s)-.861,s)
			var p=Vector3((half+2.447)*side,shoe.y,s)
			k.beam(p,cable,.109,"bb7c63","steel")
			k.beam(shoe,p,.302,OXIDE,"steel","box")
			k.beam(shoe-Y*2.133,p,.228,OXIDE,"steel","box")
			k.b(cable,Vector3(.846,.874,.731),BOLT,"steel","pipe")
			k.b(p+Y*.41,Vector3(.256,1.481,.256),"a87962","steel","pipe")
	# Repeat smaller masonry shoulders at the two landfalls. The shafts
	# have closed collision walls only around the real piers.
	for s in [64.,132.,828.,896.]:
		if _floor(s)>_h(s)-6.05:continue
		_pier(s,9.367,3.857,_h(s)-5.79,"c1b9ad")

func _tower(s:float):
	var level=_h(s)
	var low=minf(_floor(s)-2.7,-15.)
	var stand=Vector3(.0,-4.69,s)
	var half_block=Vector3(15.61,(-4.69-low)*.5,8.36)
	k.b(stand-Y*half_block.y,2.*half_block,"ab9e8d","wall")
	k.b(stand+Y*.449,Vector3(32.69,.927,17.83),"cec2ad","walk")
	_solid(Vector3(-15.611,low,s-8.36),Vector3(15.61,-3.763,s+8.36))
	for side in [-1.,1.]:
		var toe=Vector3(8.947*side,-3.849,s)
		var post=Vector3(8.947*side,139.43,s)
		# The main box girder has flanged edges, inspection decks, bearing
		# shoes and bronze caps. Cap lights remain readable at dusk.
		k.b(toe+Y*71.611,Vector3(3.412,143.222,4.89),OXIDE,"steel")
		for edge in [-1.,1.]:
			for face in [-1.,1.]:
				var corner=toe+X*edge*1.68+Z*face*2.415
				k.b(corner+Y*71.69,Vector3(.316,143.39,.343),CABLE,"steel")
		_solid(toe-Vector3(1.84,1.,2.52),post+Vector3(1.84,.61,2.52))
		for n in 14:
			k.b(toe+Y*(n*10.017+2.637),Vector3(3.801,.27,5.103),BOLT,"steel")
		k.b(toe+Y*2.641,Vector3(5.686,5.884,7.79),"b9b2a5","wall")
		k.b(toe+Y*5.656,Vector3(6.039,.473,8.113),"e1dccc","walk")
		k.b(post,Vector3(4.49,1.673,6.33),BOLT,"steel")
		k.b(post+Y*1.181,Vector3(2.331,1.418,4.833),"c37e45","steel","pipe")
		k.b(post+Y*2.494,Vector3(.319,2.184,.319),"6c5e51","steel","pipe")
		k.b(post+Y*3.647,Vector3(.391,.541,.391),"fc4135","tail_east","pipe")
		for i in 5:
			var rubber=stand+X*((i-2.)*6.5)+Z*8.706*side-Y*2.69
			k.b(rubber,Vector3(1.111,6.538,1.111),"333c3b","base","pipe")
			k.b(rubber+Y*2.139,Vector3(1.13,.57,1.13),"d59243","base","pipe")
		k.b(stand+X*15.78*side-Y*1.148,Vector3(2.491,6.93,2.491),"453c31","base","pipe")
	for height_m in [2.38,level-7.64,level+11.31,85.1,111.7,137.08]:
		var bar=Vector3(.0,height_m,s)
		k.b(bar,Vector3(17.737,1.983,3.252),OXIDE,"steel")
		for upper in [-1.,1.]:
			k.b(bar+Y*.944*upper,Vector3(17.737,.23,3.662),CABLE,"steel")
		_solid(bar-Vector3(8.868,.993,1.676),bar+Vector3(8.868,.993,1.676))
	for pair in [[4.,level-8.73],[level+12.27,84.06],[86.09,110.71],[112.71,136.09]]:
		for side in [-1.,1.]:
			var p=Vector3(7.43*side,pair[0],s)
			var q=Vector3(-7.43*side,pair[1],s)
			k.beam(p,q,.811,OXIDE,"steel","box")
			for face in [-1.,1.]:
				var shift=Z*face*1.267
				k.beam(p+shift,q+shift,.528,CABLE,"steel","box")

func _lattice():
	for side in [-1.,1.]:
		var radius=half+.311
		var last=Vector3.ZERO
		var base_last=Vector3.ZERO
		for i in 33:
			var t=float(i)/32.
			var s=t*length
			var base=Vector3(radius*side,_h(s)-.929,s)
			var arch=base+Y*(.344+21.56*4.*t*(1.-t))
			if i>0:
				k.beam(last,arch,.724,COPPER,"steel","box")
				k.beam(last+Y*.417,arch+Y*.417,.147,PAINT,"steel","box")
				k.beam(base_last,base,.697,COPPER,"steel","box")
				k.beam(last-Y*1.091,arch-Y*1.091,.313,COPPER,"steel","box")
				k.beam(last if i%2 else last-Y*1.09,arch-Y*1.09 if i%2 else arch,.17,PAINT,"steel","box")
			if i>1 and i<31:
				k.beam(base,arch,.119,"706d5e","steel")
				k.b(base,Vector3(.702,.557,.59),"b5baa1","steel")
			if side>0. and i%2==0:
				k.beam(base,base-X*radius*2.,.634,COPPER,"steel","box")
				if i>=4 and i<=28:
					k.beam(arch,arch-X*radius*2.,.441,COPPER,"steel","box")
					if i>4:
						k.beam(last,arch-X*radius*2.,.159,PAINT,"steel","box")
			base_last=base
			last=arch
	for s in [7.,length-7.]:_pier(s,11.9,5.96,_h(s)-.917,"c4b09e")
