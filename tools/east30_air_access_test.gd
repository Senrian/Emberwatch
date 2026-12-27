extends "res://tools/east30_air_test.gd"

const Sedan=preload("res://scripts/east29_traffic_car.gd")
const Shuttle=preload("res://scripts/east29_traffic_stops.gd")
const RIGHT=Vector3.RIGHT
const SOUTH=Vector3.BACK

func ground(q):
	var level=w.height(q.x,q.z)
	var base=level
	if q.x>9700. and q.x<9750. and q.z> -1958.:base=Field.PIER.y
	var at=Vector3(q.x,base+1.38,q.z)
	var hit=w.ray(at,-UP,3.16)
	if hit:return maxf(level,hit.position.y)
	return level

func walk(a,b,width=.345):
	var dir=a.direction_to(b)
	var n=ceili(a.distance_to(b)*7.1)
	var side=dir.cross(UP)
	for s in [-1.,.0,1.]:
		var offset=side*width*s
		var point=a+offset
		var last=ground(point)
		for i in range(1,n+1):
			var q=a.lerp(b,i/float(n))+offset
			var y=ground(q)
			check(y>=-7.89 and absf(last-y)<.124,"walk surface at %s, y %.3f → %.3f"%[q,last,y])
			for h in [.488,1.384,1.811]:
				var body=w.ray(Vector3(q.x,y+h,q.z),dir,.276)
				check(body.is_empty(),"walk obstruction at %s y %.2f"%[q,y+h])
			last=y

func path(points):
	for j in range(1,points.size()):
		var a=points[j-1]
		var b=points[j]
		walk(Vector3(a[0],.0,a[1]),Vector3(b[0],.0,b[1]))

func arrivals():
	path([[5563.78,2002.82],[5567.,1982.],[5625.88,1982.]])
	path([[-986.25,6493.71],[-982.73,6514.1],[-982.73,6534.],[-994.,6536.],[-994.,6603.8]])
	path([[9728.73,-2088.],[9728.,-2084.],[9728.,-1848.]])
	path([[9728.,-1919.],[9723.62,-1919.],[9723.62,-1921.68]])
	path([[9723.62,-1919.],[9723.62,-1916.319]])
	path([[-994.,6535.96],[-1014.,6535.96]])
	for at in [[5592.,1982.],[-994.,6556.]]:
		if at[0]>0.:path([[at[0]+3.,at[1]-4.871],[at[0]+3.,at[1]+4.871]])
		else:path([[at[0]-4.871,at[1]+3.],[at[0]+4.871,at[1]+3.]])

func gentle(car,a,b,v):
	var dir=a.direction_to(b)
	var desired=atan2(-dir.x,-dir.z)
	var n=ceili(a.distance_to(b)/.36)
	car.speed=v
	for j in n:
		var passed=car.move(a.distance_to(b)/n/v,angle_difference(car.yaw,desired),null,[car])
		check(passed,"car passage "+str(car.pos))
		if not passed:return false
		car.suspension(.028)
		check(absf(car.slope)<.16 and absf(car.bank)<.16,"level stance")
	return true

func drive():
	var car=Sedan.new(w,2)
	check(car.dismount(null)!=null,"driver door")
	var q=car.pos
	gentle(car,q,q+RIGHT*20.,7.)
	q=car.pos
	gentle(car,q,q-SOUTH*93.,7.)
	check(car.pos.z<6455.,"reach island road")
	var road=Shuttle.airport_road()
	for s in [1.,-1.]:
		var previous=Vector3.ZERO
		for j in road.size():
			var idx=j if s>0. else road.size()-1-j
			var fwd=(road[mini(road.size()-1,idx+1)]-road[maxi(0,idx-1)]).normalized()*s
			var side=Vector2(-fwd.y,fwd.x)
			var p=road[idx]+side*2.454
			var target=Vector3(p.x,2.5,p.y)
			if j==0:car.parked(target,atan2(-fwd.x,-fwd.y))
			elif not gentle(car,previous,target,7.):break
			previous=target

func run():
	root.add_child(w)
	w.begin()
	f=w.flight
	await physics_frame
	arrivals()
	drive()
	print("Airport walk and driving ",checks," checks ",errors," failures")
	f=null
	w.dispose()
	w.free()
	quit(0 if errors==0 else 1)
