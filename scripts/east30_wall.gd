extends RefCounted
# The same survey rectangles drive both refuge checks and the physical
# boundaries. +Z in gate space always points into the settlement.
const Parts=preload("res://scripts/east29_parts.gd")
var e
var k
var pine=false
var gates=[]
var ink
var face
var trim
var metres=.0

func _init(host):
	e=host
	k=Parts.new(e.props.root)

func precinct(id,pad):
	var row=e.w.land.east.pads[pad]
	var center=Vector3(row[0],row[4],row[1])
	var design=e.county.precinct[id]
	var rect=design[0]
	var a=rect.position
	var b=rect.end
	var entry=design[1]
	pine=id==227
	ink="34524e" if pine else "4e4642"
	face="b5b2a0" if pine else "e1c3ac"
	trim="d29347" if pine else "7c3632"
	k.region=id
	# Local wall X follows the perimeter clockwise. There are two drive-
	# through gates at the mountain pass and a single mill entrance.
	for far in [false,true]:
		if far and design.size()>3:entry=design[3]
		var p=center+Vector3(entry,0,b.y if far else a.y)
		var yaw=PI if far else .0
		if far and not pine:
			k.at(p,yaw)
			wall(entry-b.x,entry-a.x)
			continue
		var half=design[2]*.5 if pine else 9.54
		k.at(p,yaw)
		wall(entry-b.x if far else a.x-entry,-half)
		wall(half,entry-a.x if far else b.x-entry)
		gate(id,p,yaw,far)
	for right in [false,true]:
		k.at(center+Vector3(b.x if right else a.x,0.,rect.get_center().y),-.5*PI if right else .5*PI)
		wall(-rect.size.y*.5,rect.size.y*.5)
		for z in [a.y,b.y]:
			k.at(center+Vector3(b.x if right else a.x,.0,z))
			corner()
	k.finish(581.)

func wall(l,r):
	var length=r-l
	var x=(l+r)*.5
	metres+=length
	k.b(Vector3(x,.33,0),Vector3(length,1.08,.87),"9d9483","wall")
	k.b(Vector3(x,2.04,0),Vector3(length,2.54,.49),face,"wall" if pine else "brick")
	k.b(Vector3(x,.87,0),Vector3(length,.12,.91),"bbb3a1","stucco")
	k.b(Vector3(x,3.31,0),Vector3(length,.16,.72),"aaa692","wall")
	k.b(Vector3(x,3.435,0),Vector3(length+.01,.115,.84),ink,"steel")
	k.solid(Vector3(x,1.59,0),Vector3(length,3.7,.78))
	var count=ceili(length/6.48)
	var d=length/count
	for i in range(count+1):
		var p=Vector3(l+i*d,0,0)
		k.b(p+Vector3.UP*1.72,Vector3(.48,3.72,.88),"c1b6a5","wall")
		k.b(p+Vector3.UP*3.61,Vector3(.67,.13,1.05),ink,"steel")
		k.b(p+Vector3.UP*3.72,Vector3(.51,.108,.88),"8b8980","wall")
		if i==count:break
		p.x+=d*.5
		if pine:
			k.b(p+Vector3(0,1.21,-.262),Vector3(d-.48,.32,.075),ink,"steel")
			for j in 2:
				k.b(p+Vector3(0,2.78+.21*j,0),Vector3(d-.52,.165,.563),"ded6c3","board")
			if i%4==0:
				for j in 5:k.b(p+Vector3(-1.4+j*.7,1.21,-.31),Vector3(.27,.361,.019),"e4b450","base","box",Vector3(0,0,.64))
		else:
			k.b(p+Vector3.UP*2.85,Vector3(d-.46,.41,.543),"493934","base")
			for j in 13:
				k.b(p+Vector3((j-6)*(d-.46)/13.,2.85,.0),Vector3(.17,.417,.646),"dfa386","brick","box",Vector3(.0,.46,.0))
		if i%3==1:
			var c=p+Vector3(0,2.27,.27)
			k.b(c,Vector3(2.96,.783,.064),ink if pine else "f2e3c6","stucco")
			var labels=["林区防火","保持通道畅通","山口有兽群","夜间请结伴"] if pine else ["锦江织造","爱护花木","进出请慢行","平安到家","随手关灯"]
			k.row_label(labels[i%labels.size()],c+Vector3.BACK*.045,.35,"ffefbb" if pine else trim,.0,41.)

func corner():
	k.b(Vector3(0,1.792,0),Vector3(2.16,3.99,2.16),face,"wall" if pine else "brick")
	k.b(Vector3(0,3.89,0),Vector3(2.85,.3,2.85),ink,"steel")
	k.b(Vector3(0,4.56,0),Vector3(2.09,1.04,2.09),ink,"board")
	k.b(Vector3(0,5.52,0),Vector3(2.12,.9,2.12),"5b7476","glass")
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			k.b(Vector3(s*1.048,5.54,t*1.048),Vector3(.11,1.14,.11),ink,"steel")
		k.b(Vector3(.69*s,6.15,0),Vector3(1.74,.14,3.19),ink,"rust","box",Vector3(0,0,-.29*s))
	k.b(Vector3(0,6.40,0),Vector3(.22,.211,3.21),ink,"steel")
	k.b(Vector3(.54,7.13,0),Vector3(.058,2.1,.058),"353b36","steel","pipe")
	k.b(Vector3(.54,8.26,0),Vector3(.13,.21,.13),"e94e36","tail_east","pipe")
	k.solid(Vector3(0,3.,0),Vector3(2.21,6.25,2.21))

func gate(id,p,yaw,far):
	var f=k.frame
	var h=7.43 if pine else 3.19
	var label=("北岗" if not far else "南岗") if pine else "锦江织造"
	if pine:
		k.b(Vector3(0,7.39,0),Vector3(19.84,1.32,3.51),ink,"steel")
		k.b(Vector3(0,8.09,0),Vector3(20.21,.17,3.94),"475454","rust")
		for j in [-1.,1.]:
			k.b(Vector3(.0,6.82,j*1.76),Vector3(19.72,.131,.15),"e7bd7a","base")
			k.row_label("松 岭 林 场    /    "+label,Vector3(0,7.51,j*1.782),.74,"f4eaca",.0 if j>0 else PI,142.)
			for i in 6:
				k.b(Vector3(-7.1+2.84*i,6.72,j*1.224),Vector3(.78,.061,.32),"ffebbf","lamp_east")
			k.b(Vector3(j*8.17,3.37,0),Vector3(1.46,6.8,2.912),face,"wall")
			k.solid(Vector3(j*8.17,3.37,0),Vector3(1.46,6.8,2.912))
			for i in 4:k.b(Vector3(j*8.17,.34+i*.565,0),Vector3(1.481,.24,2.942),trim if i%2 else ink)
			k.beam(Vector3(j*7.94,4.88,-.92),Vector3(j*5.66,7.11,-.92),.27,ink,"steel","box")
	else:
		# The factory arch has a guard booth on its right. Close the two
		# unused lanes, leaving the full central vehicle opening clear.
		for s in [-1.,1.]:
			var a=-8.64 if s<0 else h
			var b=-h if s<0 else 8.64
			var d=b-a
			var x=(a+b)*.5
			k.b(Vector3(x,.583,0),Vector3(d,1.15,.48),face,"brick")
			for i in 15:k.b(Vector3(a+(i+.5)*d/15.,1.92,0),Vector3(.083,1.64,.084),ink,"steel","pipe")
			k.b(Vector3(x,2.694,0),Vector3(d,.107,.29),ink,"steel")
			k.solid(Vector3(x,1.37,0),Vector3(d,2.74,.49))
	var lamp=[]
	var posts=[]
	var x=12.82 if pine else 13.44
	for s in [-1.,1.]:
		var pos=Vector3(s*x,3.59,-.15)
		perch(s,x)
		var sentry=e.w.outpost.battery(e.props.root,f*pos,f.basis*Vector3.FORWARD,7)
		sentry.range=21.
		sentry.node.visible=false
		posts.append(sentry)
		var px=(8.17 if pine else 4.58)*s
		var dz=1.54 if pine else 2.16
		for out in [-1.,1.]:
			var box=Vector3(px,3.52,out*dz)
			k.b(box,Vector3(.877,.449,.239),"1a2625","steel")
			var led=e.g.k.part(k.root,f*(box+Vector3.BACK*(out*.138)),Vector3(.56,.184,.06),e.g.k.uniform("fc4e30",0,.3,2.4))
			led.rotation.y=yaw
			led.visibility_range_end=90.
			lamp.append(led)
			for j in 2:
				k.b(Vector3(px+s*j*.34,4.22,out*(dz-.08)),Vector3(.25,.192,.496),"c6c8ba","steel","box",Vector3(out*.27,-j*.4,0))
				k.b(Vector3(px+s*j*.34-j*.09*out,4.162,out*(dz+.165)),Vector3(.184,.138,.072),"1b292b","glass")
	var desk=Vector3(8.3 if pine else 6.84,0.,4.29)
	station(desk,label)
	k.finish(581.)
	k.at(p,yaw)
	var slider=Node3D.new()
	k.root.add_child(slider)
	slider.transform=f
	var leaves=[]
	for s in [-1.,1.]:leaves.append(leaf(slider,h,s))
	gates.append({"id":id,"mat":f,"inv":f.affine_inverse(),"desk":f*(desk+Vector3.BACK*.91),"title":label,"h":h,"lamp":lamp,"posts":posts,"slider":slider,"leaves":leaves,"hold":0.,"lift":.0,"green":false,"shown":false})

func perch(s,x):
	# Open firing terrace and an inclined collision plane for the stairs.
	var p=Vector3(s*x,0.,.0)
	k.b(p+Vector3(0,1.24,2.16),Vector3(5.93,2.76,3.465),face,"wall" if pine else "brick")
	k.b(p+Vector3(0,2.62,2.12),Vector3(6.08,.24,3.62),ink,"wall")
	k.solid(p+Vector3(0,1.31,2.12),Vector3(6.,2.86,3.62))
	k.b(p+Vector3(0,3.53,-.15),Vector3(1.108,.125,1.108),"5e6961","steel","round")
	for i in 23:
		k.b(p+Vector3(0,2.755,.456+i*.155),Vector3(6.1,.044,.149),"e0dace","board")
	for i in 16:
		var z=4.062+i*.334
		var h=(16-i)*.163
		k.b(p+Vector3(s*1.63,h*.5,z),Vector3(2.54,h,.336),"b0b4a7","wall")
		k.b(p+Vector3(s*1.63,h-.024,z+.155),Vector3(2.54,.048,.039),"e7c489" if i in [0,15] else "555954","steel")
	k.solid(p+Vector3(s*1.63,1.27,6.55),Vector3(2.52,.174,5.98),null,Vector3(.47,0,0))
	for a in [.34,2.895]:
		k.beam(p+Vector3(s*a,3.68,3.886),p+Vector3(s*a,1.,9.24),.078,ink,"steel")
		for j in 5:k.b(p+Vector3(s*a,3.193-j*.652,3.91+j*1.324),Vector3(.083,1.15,.083),ink,"steel","pipe")
	for h in [2.94,3.36,3.68]:
		for a in [-3.,3.]:k.beam(p+Vector3(a,h,.42),p+Vector3(a,h,3.88),.071,ink,"steel")
		k.beam(p+Vector3(-3.*s,h,3.88),p+Vector3(.34*s,h,3.88),.071,ink,"steel")
	for i in 3:
		for a in [-3.,3.]:k.b(p+Vector3(a,3.21,.42+i*1.73),Vector3(.064,1.034,.064),ink,"steel","pipe")
	k.b(p+Vector3(-s*1.39,2.11,3.908),Vector3(2.43,.62,.088),ink,"steel")
	k.row_label("守 卫 台",p+Vector3(-s*1.39,2.12,3.968),.283,"ffeed2",.0,46.)
	k.b(p+Vector3(-s*1.39,2.544,4.098),Vector3(1.018,.085,.329),ink,"steel")
	k.b(p+Vector3(-s*1.39,2.497,4.099),Vector3(.91,.022,.297),"ffe2b4","lamp_east")

func station(p,name):
	k.b(p+Vector3.UP*.15,Vector3(2.13,.28,1.22),"a09f8c","wall")
	k.b(p+Vector3.UP*.91,Vector3(1.9,1.343,.93),ink,"steel")
	k.b(p+Vector3.UP*1.741,Vector3(2.174,.106,1.313),ink,"steel","box",Vector3(.14,0,0))
	k.b(p+Vector3(.385,1.065,.491),Vector3(.847,.726,.082),"141e24")
	k.b(p+Vector3(.385,1.065,.546),Vector3(.751,.631,.027),"1b6357","glass")
	k.b(p+Vector3(-.422,.953,.468),Vector3(.761,1.126,.064),"6f8580","steel")
	for j in 5:k.b(p+Vector3(-.441,.576+j*.063,.503),Vector3(.493,.049,.045),ink,"steel","box",Vector3(.39,0,0))
	for j in 4:
		k.b(p+Vector3(-.62+.132*j,1.286,.522),Vector3(.071,.088,.036),"fff0b2" if j%2 else "74d9b9","lamp_east")
		k.b(p+Vector3(.124+.174*j,.576,.513),Vector3(.11,.09,.069),"bc5746" if j==3 else "dee3cc")
	k.row_label("E   门岗控制",p+Vector3(.385,1.125,.565),.117,"caffce",0.,29.)
	k.row_label(name,p+Vector3(.385,.91,.57),.081,"c9c5b2",0.,14.)
	k.solid(p+Vector3.UP*.821,Vector3(1.92,1.746,1.))
	k.b(p+Vector3(.0,2.08,-.41),Vector3(1.88,.533,.074),trim,"steel")
	k.row_label("门 岗 值 班",p+Vector3(0,2.096,-.36),.221,"f8efcc",0.,51.)
	k.b(p+Vector3(.0,1.735,-.43),Vector3(.078,.74,.079),ink,"steel")

func leaf(root,h,s):
	var body=StaticBody3D.new()
	root.add_child(body)
	var main=k.root
	var old=k.frame
	# Batch into the moving frame instead of pushing hundreds of moving
	# instances. World-aligned textures would slide across a moving leaf.
	k.root=body
	k.at()
	var th=3.68 if pine else 2.61
	for n in 2:
		var x=s*(n*(h-.1)+.05)
		k.b(Vector3(x,th*.5,0),Vector3(.126,th,.176),ink,"steel")
		k.b(Vector3(x,.267,.0),Vector3(.166,.318,.197),trim)
	for y in [.21,.96,th-.44,th-.062]:
		k.b(Vector3(s*h*.5,y,0),Vector3(h,.107,.148),ink,"steel")
	var count=ceili(h/.227)
	for n in count:
		var x=s*h*(n+.5)/count
		k.b(Vector3(x,th*.5,0),Vector3(.051,th-.088,.077),ink,"steel")
		k.b(Vector3(x,.582,0),Vector3(h/count-.012,.719,.076),"5b665e" if n%2 else "586059","steel")
	for j in 2:
		k.beam(Vector3(s*(j*h*.5+.1),1.02,0),Vector3(s*((j+1)*h*.5-.1),th-.49,0),.059,ink,"steel","box")
	for j in 3 if pine else 2:
		k.b(Vector3(s*h*(j+.5)/(3. if pine else 2.),.72,0),Vector3(.83,.092,.161),"f8ca64" if pine else "f4ece0","base")
	k.solid(Vector3(s*h*.5,th*.5,0),Vector3(h+.035,th,.181),body)
	k.finish(372.)
	k.root=main
	k.frame=old
	return body
