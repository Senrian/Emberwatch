extends "res://tools/east29_crops_plaza.gd"
# The wider public squares have a ring of hostas and lilies under the
# flowering trees. Depressed grouted joints avoid razor straight seams.
func _initialize():
	rng.seed=52133
	reset()
	ring()
	save("hostas",Vector3(.014,.037,.083))
	print("Planted beds ",mass/1048576.," MiB")
	quit()

func ring():
	var rim=[
		Vector2(1.127,-.164),Vector2(1.127,.079),Vector2(1.117,.086),Vector2(1.119,.184),
		Vector2(1.146,.191),Vector2(1.146,.233),Vector2(1.123,.251),
		Vector2(.962,.251),Vector2(.941,.232),Vector2(.941,.171),Vector2(.927,.114)]
	for i in 16:
		var shade=c("959895")*r(.617,1.081)
		revolve(rim,i*TAU/16.+.0021,(i+1)*TAU/16.-.0021,5,shade,.838)
	revolve([Vector2(.968,.131),Vector2(.92,.183),Vector2(.281,.191),Vector2(.01,.186)],.0,TAU,32,c("644733"),.284)
	for j in 35:
		var side=around(j*SPIN)
		var base=side*r(.552,.861)+Y*.179
		var tone=c("45702d").lerp(c("89a447"),r(.01,.897))
		var high=r(.051,.263)
		for i in 11:
			var dir=around(i*SPIN+j)
			var length=r(.133,.34)
			var stem_tip=base+Y*high*.45+dir*.057
			var tint=tone*r(.866,1.21)
			var tier=4 if i%3==0 else (2 if i%2 else 3)
			leaf(base,dir*length+Y*(high+.131),Y,r(.041,.082),r(.091,.267),tint,.439,tier,.111)
			if j%3:continue
			stem(base,stem_tip,.009,.004,tone,.327,3,1)
		if j%3:continue
		var bend=around(j+2.)
		var top=base+bend*.131+Y*(high+.237)
		var mid=base.lerp(top,.64)-bend*.057
		pipe([base,mid,top],[.012,.009,.005],5,c("689245"),.369,3)
		for i in 5:
			var dir=around(i*SPIN)
			var lip=top+dir*.081+Y*r(.014,.113)
			stem(top,lip,.006,.003,c("91a046"),.361,4,2)
			for k in 6:
				var direction=around(k*TAU/6.)
				var petal=direction*r(.051,.081)+Y*r(.003,.052)
				var shade=c("eabbb9").lerp(c("fff3f4"),r(.14,.931))
				leaf(lip,petal,Y,.024,.038,shade,.607,3 if k%2 else 4,.029)
			for k in 3:
				var tip=around(k*2.094)
				lamina(lip,lip+tip*.031+Y*.051,tip.cross(Y)*.006,c("faa235"),.673,2,.01)
