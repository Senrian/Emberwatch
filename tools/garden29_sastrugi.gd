extends "res://tools/garden29_woodfall.gd"
# Shallow wind tails shaped around exposed stones and a deciduous
# winterberry. No billboard surfaces. Snow ridge peaks sit under 30 cm.
var gust=FastNoiseLite.new()

func _initialize():
	rng.seed=981314
	gust.seed=81941
	gust.frequency=1.79
	gust.fractal_octaves=3
	for j in 3:
		v.clear()
		n.clear()
		uv.clear()
		shade.clear()
		bands=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
		if j<2:
			snow(j)
			save("sastrugi"+str(j))
		else:
			winterberry()
			save("winterberry")
	quit()

func powder(u:float,w:float,kind:int)->Vector3:
	var x=(u-.5)*(4.74 if kind==0 else 3.14)
	var z=(w-.5)*(2.17 if kind==0 else 2.71)
	var shape=gust.get_noise_2d(x,z)
	var r=(x*.51)*(x*.51)+(z*.89)*(z*.89)
	var hollow=1.-smoothstep(.24,1.14,r)
	var sweep=.038*sin(1.83*x+8.4*z)+.029*sin(.46*x+13.7*z)
	var bend=z+.071*x*x+.04*sin(2.3*x)
	var bank=.26*exp(-.961*(x+.394)*(x+.394)-2.6*bend*bend)
	var crest=.183*exp(-.58*(x-.638)*(x-.638)-16.1*bend*bend)
	var drift=bank if kind==0 else .87*bank+.61*crest
	if kind==0:drift+=.081*smoothstep(.34,.66,u)*exp(-3.72*z*z)
	var height=(drift+sweep*.49+.067*shape)*hollow-.32*smoothstep(.66,1.12,r)
	return Vector3(x,height,z+.104*shape)

func snow(kind:int):
	for j in 25:
		var u=j/24.
		for i in 17:
			var w=i/16.
			var p=powder(u,w,kind)
			var derivative=powder(u+.001,w,kind)-powder(u-.001,w,kind)
			var across=powder(u,w+.001,kind)-powder(u,w-.001,kind)
			add(p,across.cross(derivative),u,w,.243,.83+p.y*.36)
	grid(0,24,16)

func bloom(p:Vector3,radius:float,kind:float):
	var mark=v.size()
	var richness=roll(.47,.93)
	for j in 5:
		var t=j*.25
		for i in 7:
			var a=TAU*i/6.
			var outward=Vector3(cos(a)*sin(PI*t),cos(PI*t),sin(a)*sin(PI*t))
			var point=p+radius*outward
			point.y+=radius*.11*sin(4.*a)*sin(PI*t)
			add(point,outward,i/6.,t,kind,richness,smoothstep(.0,.32,t))
	grid(mark,4,6,2)

func winterberry():
	for stem in 9:
		var a=stem*2.39996
		var outward=Vector3(cos(a),.0,sin(a))
		var start=outward*roll(.014,.131)-UP*.114
		var height=roll(.72,1.49)
		var span=outward*roll(.19,.53)
		var body=[]
		for i in 9:
			var t=i*.125
			var branch=start+span*pow(t,1.617)+UP*(height*t)+Vector3(.0,.0,.026*sin(t*4.184+a))
			body.append(branch)
		sweep(body,roll(.014,.027),8,3)
		for j in 5:
			var u=3+j
			var dir=outward.rotated(UP,roll(.627,1.13)*signf(j%2-.5))
			var p=body[u]
			var q=p+dir*roll(.089,.18)+UP*roll(.06,.14)
			var end=q+UP*roll(.039,.136)+dir*roll(.03,.121)
			sweep([p,q,end,end+UP*.044],roll(.008,.012),6,2)
			if j==2:continue
			var clusters=3 if j==4 else 1
			for k in clusters:
				var node=q.lerp(end,k*.42)
				for i in 3:
					var offset=dir.rotated(UP,2.0944*i+.47)
					var berry=node+offset*roll(.012,.018)+UP*(.011*i)
					bloom(berry,roll(.0091,.016),.642)
					if i==2 and k==1:bloom(berry+UP*.009,.013,.918)