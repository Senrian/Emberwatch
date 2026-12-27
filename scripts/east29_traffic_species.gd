extends "res://scripts/fish_art.gd"
# Grey mullet in a brackish estuary, black porgy at a rocky pier, golden
# pompano on open sand. Dimensions are at the angler's reference mass.
const COAST=[
	[.425,.092,.071,"334c49","adb9b2","faf5e5","4c5c54"],
	[.395,.178,.081,"283331","879697","ebe4d1","39464b"],
	[.378,.159,.058,"506355","cecdc2","f5d27c","dda331"]]
const WIDTHS=[
	[.198,.453,.68,.82,.96,1.,.998,.926,.82,.663,.497,.268,.204],
	[.065,.27,.45,.59,.786,.903,1.,.988,.766,.518,.345,.213,.162],
	[.072,.284,.54,.67,.874,.962,1.,.922,.822,.59,.312,.16,.11]]
const HEIGHTS=[
	[.069,.265,.519,.744,.901,.984,1.,.961,.843,.628,.481,.368,.37],
	[.112,.275,.488,.742,.874,.982,1.,.949,.779,.533,.364,.21,.232],
	[.083,.362,.659,.836,.914,.987,.982,.91,.741,.52,.301,.117,.131]]

func _init(g):
	super(g)
	for n in COAST.size():
		var desc=COAST[n]
		kind=n+SPECIES.size()
		width=desc[2]
		height=desc[1]
		length_m=desc[0]
		builder=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		count=0
		var skin=ShaderMaterial.new()
		skin.shader=preload("res://scripts/east29_traffic_scales.gdshader")
		for j in 4:
			skin.set_shader_parameter(["dorsum","flank","belly","fins"][j],Color(desc[3+j]))
		skin.set_shader_parameter("length_m",length_m)
		skin.set_shader_parameter("pattern",n)
		builder.set_material(skin)
		body()
		appendages()
		builder.generate_normals()
		var mesh=builder.commit()
		var animal=MeshInstance3D.new()
		animal.mesh=mesh
		animal.extra_cull_margin=.24
		model.append(animal)
		eyes(animal)
		tint.append(skin)
		templates.append(mesh)

func reference_length(i):
	return SPECIES[i][0] if i<SPECIES.size() else COAST[i-SPECIES.size()][0]

func profile(x,theta):
	if kind<SPECIES.size():return super(x,theta)
	var n=kind-SPECIES.size()
	var vertical=cos(theta)
	var dy=vertical*sample(HEIGHTS[n],x)*.5
	var jaw=exp(-pow(x/.158,2))
	if n==0:dy+=.043*jaw
	if n==1:dy+=.071*sin(x*TAU)-.151*jaw
	if n==2:dy+=.036*sin(x*TAU)-.046*jaw
	return Vector3(sin(theta)*width*.5*sample(WIDTHS[n],x),height*dy,length_m*(x-.5))

func appendages():
	if kind<SPECIES.size():
		super()
		return
	var n=kind-SPECIES.size()
	for j in 29:
		var u=j/28.
		var s=u*2.-1.
		var root=Vector3(0.,s*height*[.13,.073,.052][n],.305*length_m)
		var h=s*[.119,.143,.183][n]
		var fork=pow(absf(s),1.36)*[.071,.064,.157][n]+(.49-[.071,.064,.157][n])
		blade(j,u,root,Vector3(0.,h*length_m,fork*length_m),.002)
	if n==0:
		fan(.384,.467,.408,height*.44,.0)
		fan(.589,.681,.611,height*.374,.0)
		fan(.567,.659,.58,-height*.351,.0)
	if n==1:
		for j in 64:
			var u=j/63.
			var x=.257+u*.462
			var root=profile(x,0.)*Vector3(1.,.89,1.)
			var tip=profile(x,.0)
			var ray=1.-pow(absf(sin(PI*u*14.)),.49)
			tip.z+=.036+.021*u
			tip.y+=height*(.137+.084*ray+.055*sin(u*TAU))*(.52+.525*sqrt(sin(u*3.14154)))
			blade(j,u,root,tip,.002)
		fan(.52,.679,.586,-height*.249,.0)
	if n==2:
		for sign_y in [-1.,1.]:
			for j in 26:
				var u=j/25.
				var root=profile(.374+u*.389,0. if sign_y>0 else PI)
				var rise=pow(1.-u,5.)*.288+.12*(1.-u)+.025
				var tip=root+Vector3(0.,sign_y*height*rise,length_m*(.053+.119*pow(1.-u,1.77)))
				blade(j,u,root*Vector3(1.,.84,1.),tip,.003)
	for side in [-1,1]:
		fan(.228,.302,.449 if n!=2 else .55,-height*.148,side*1.69)
		fan(.313,.392,.483,-height*.17,side*2.61)
