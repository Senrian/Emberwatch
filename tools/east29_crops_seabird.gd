extends "res://tools/east29_crops_writer.gd"
# Common tern. A forked fan, black cap, separate sickle-shaped primaries
# and an aerodynamic wing section. Local -Z is the bill direction.
var snow=c("e8e7df")
var sea=c("9cabb4")
var black=c("23272d")
var orange=c("db5433")

func _initialize():
	rng.seed=5785
	reset()
	var spine=[Z*.142,Y*.014+Z*.067,Vector3.ZERO,-Z*.074+Y*.011,-Z*.123+Y*.044]
	pipe(spine,[.006,.028,.049,.041,.021],10,snow,.081,4,.94)
	ball(-Z*.119+Y*.039,Vector3(.029,.026,.041),snow,.091,4,9,6)
	ball(-Z*.119+Y*.051,Vector3(.03,.019,.041),black,.131,4,10,7)
	for sign_dir in [-1.,1.]:
		var eye=-Z*.131+Y*.046+X*sign_dir*.027
		ball(eye,Vector3(.0047,.0041,.0047),c("090f16"),.23,2,6,4)
		ball(eye-Z*.001+Y*.001+X*sign_dir*.0038,Vector3.ONE*.00076,snow,.327,1,5,3)
		var foot=Z*.064-Y*.013+X*sign_dir*.014
		stem(foot,foot+Z*.039-Y*.004,.004,.002,orange,.191,4,2)
		for i in 6:
			var q=Z*.067+Y*.011+X*sign_dir*.011
			var end=Z*(.149+.005*i+.0028*i*i)+X*sign_dir*(.002+.014*i)+Y*.023
			lamina(q,end,X*.0167,snow.lerp(sea,.071*i),.411,4,.006)
		wing(sign_dir)
	stem(-Z*.141+Y*.034,-Z*.191+Y*.032,.01,.0031,orange,.22,6,4)
	stem(-Z*.19+Y*.032,-Z*.198+Y*.031,.0031,.0001,black,.21,6,3)
	save("common_tern",Vector3(.007,.025,.068))
	quit()

func wing(s:float):
	var first=v.size()
	var sections=[
		[.021,-.059,.074,.023],[.073,-.071,.084,.024],[.119,-.064,.091,.021],
		[.161,-.079,.087,.022],[.208,-.091,.073,.019],[.254,-.116,.04,.011],
		[.316,-.094,.026,.009],[.371,-.063,.014,.007],[.437,-.03,.017,.004],
		[.487,.001,.031,.001],[.519,.036,.036,-.006]]
	for i in sections.size():
		var p=sections[i]
		for j in 4:
			var t=j/3.
			var q=Vector3(s*p[0],p[3]+sin(t*PI)*.012,lerpf(p[1],p[2],t))
			var tone=sea.lerp(snow,t*.61)
			if i>=7:tone=tone.lerp(black,minf(.76,(i-7)*.296))
			add(q,Y+Z*(t-.47)*.61,Vector2(i*.1,t),tone,.643)
	for lod in 4:
		var step=1 if lod==0 else 3
		for i in 10:
			for j in range(0,3,step):
				var a=first+i*4+j
				panel(lod,a,a+step,a+4,a+4+step)
	for i in 15:
		var t=i/14.
		var x=.049+.271*t
		var q=Vector3(s*x,.031-.013*t,-.051-.011*t)
		var extent=.134-.054*t*t
		var point=q+Vector3(s*(.016+.184*t*t),-.016,extent)
		var width=(point-q).cross(Y).normalized()*(.017+.007*t)
		lamina(q,point,width,snow.lerp(black,.11+.49*t*t),.836,3,.005)
