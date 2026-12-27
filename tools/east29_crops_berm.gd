extends "res://tools/east29_crops_writer.gd"
# A raised bank, with a crowned footpath, eroded cheeks and buried sides.
func _initialize():
	reset()
	var heights=[-.74,-.17,.47,.78,.91,.966,1.,.98,.936,.81,.36,.06,-.72]
	var cuts=[-.5,-.471,-.384,-.292,-.24,-.154,.0,.154,.239,.29,.391,.47,.5]
	for i in 17:
		var u=i/16.
		for j in 13:
			var t=j/12.
			var muck=.041*cos(u*TAU*3.+t*17.)+.027*sin(t*41.-u*TAU*4.)
			var x=u-.5
			var z=cuts[j]+muck*.31
			var p=Vector3(x,heights[j]+muck,z)
			var d=heights[maxi(j-1,0)]-heights[mini(j+1,12)]
			var normal=Vector3(muck*.18,1.,d*.96).normalized()
			add(p,normal,Vector2(u,t),Color(.8+.093*muck,.5+.4*t,.713+.17*heights[j],1.),1.)
	grid(0,16,12)
	save("embankment",Vector3(.016,.059,.17))
	quit()