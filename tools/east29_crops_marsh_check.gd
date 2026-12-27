extends "res://tools/east29_fields_check.gd"
# Run on the same footprints as the county, with a flat mock survey.
# Record the world positions supplied to each wetland MultiMesh.
const PONDS=[
	[208,"water",5021.,1211.,94.,23.],[208,"lotus",4945.,1211.,48.,23.],
	[210,"lotus",5483.,2152.,62.,37.],[210,"water",5482.,2184.,62.,23.],
	[210,"lotus",5335.,2144.,53.,38.],[210,"water",5335.,2189.,53.,46.],
	[211,"lotus",6926.,344.,68.,34.],[211,"water",6926.,371.,68.,18.]
]
const BRIDGES=[Vector3(5002.,26.,1211.),Vector3(5047.,26.,1211.),Vector3(5484.,40.,2152.)]
const SPOTS=[Vector2(4998.,1232.),Vector2(5486.,2129.),Vector2(6926.,322.)]

class Recorder extends Wood:
	var borders
	var overlap=0
	var planted=0
	func draw_field(mesh,items,origin,start,stop,shadow,parent,tints):
		var result=super(mesh,items,origin,start,stop,shadow,parent,tints)
		if not borders:return result
		var layer=borders.mesh.find(mesh)
		if layer<=0:return result
		for item in items:
			var p=origin+item.origin
			var foot=Vector2(p.x,p.z)
			var h=item.basis.y.length()
			var radius=.74*item.basis.x.length() if layer==1 else .49*item.basis.x.length()
			for spot in SPOTS:
				verify(spot.distance_to(foot)>1.17+radius,"arrival "+str(foot))
			for bridge in BRIDGES:
				var z=clampf(p.z,bridge.z-bridge.y*.5,bridge.z+bridge.y*.5)
				var nearest=Vector2(clampf(p.x,bridge.x-1.441,bridge.x+1.441),z)
				if nearest.distance_to(foot)<radius*.831 and h>.48:
					overlap+=1
					verify(false,"bridge edge "+str(layer)+" at "+str(foot))
			planted+=1
		return result

func _initialize():
	marsh.call_deferred()

func marsh():
	var stage=Stage.new()
	stage.trees=Recorder.new()
	root.add_child(stage)
	stage.setup()
	var g=Fields.new(stage)
	var edges=g.water.margins
	stage.trees.borders=edges
	for bridge in BRIDGES:
		var stops=ceili(bridge.y/1.71)
		for s in [-1.,1.]:
			for j in stops+1:
				g.clearance(Vector3(bridge.x+s*1.3,.0,bridge.z+bridge.y*(j/float(stops)-.5)),2.45)
	for a in PONDS:
		var plan=g.plot(a[1],Transform3D(Basis.IDENTITY,Vector3(a[2],2.5,a[3])),Vector2(a[4],a[5]))
		plan.town=a[0]
		g.rng.seed=hash([plan.kind,plan.center.x,plan.center.z])
		g.water.plot(g,plan)
		g.emit("Test")
		stage.trees.verify(g.pool_at(plan.center)==plan,"wet surface "+str(a[0]))
		if plan.kind=="lotus":
			stage.trees.verify(plan.points.size()>0,"accessible lotus")
			for i in plan.points.size():
				stage.trees.verify(g.harvest(plan,i),"pick")
				stage.trees.verify(g.harvest(plan,i,false),"restore")
	var slots=0
	for j in edges.ROWS.size():
		var row=edges.ROWS[j]
		var p=Vector3(row[1],2.5,row[2]+26.)
		if row[0]==1:p=Vector3(row[2]+26.,2.5,row[1])
		edges.register_root(p,Vector3.ONE,"cedar" if j==5 else "willow")
		var sample=edges.traces.get_pixel(26,j)
		stage.trees.verify(sample.r==p.x and sample.g==p.z and sample.a==1.,"shore coordinates")
		for i in 256:
			if edges.traces.get_pixel(i,j).a>.0:slots+=1
	g.water.seal(g)
	stage.trees.verify(edges.ponds==8,"pond count")
	stage.trees.verify(stage.trees.planted>1000,"irregular bank")
	stage.trees.verify(edges.profile({"kind":"rice"})==0,"rice levees unaffected")
	stage.trees.verify(edges.profile({"kind":"water","town":209,"size":Vector2(55.8,65.2)})==0,"irrigated beds")
	print("Ponds ",edges.ponds,", pieces ",edges.totals,", ",stage.trees.planted," placements, ",stage.trees.overlap," bridge conflicts. ",slots," lookup samples.")
	print("checks ",stage.trees.passed," ok, ",stage.trees.failed," failed")
	var result=stage.trees.failed
	g.stop()
	stage.free()
	quit(1 if result else 0)
