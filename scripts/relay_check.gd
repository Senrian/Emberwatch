extends "res://scripts/cedar_check.gd"
var relay

func approach(i,j):
	var tr=relay.desks[i]
	var x=-.12 if j==0 else (1.57 if i>=31 else 2.07)
	if i>=35:x=-.68 if not j else .954
	var from=tr*Vector3(x,.16,1.57)
	place(from)
	g.yaw=tr.basis.get_euler().y
	g.pitch=-.104
	g.update_cam()
	await frames(3)

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(2)
	relay=w.relay
	await frames(3)
	for i in relay.LOCAL:
		if i>=35:
			w.mail.read_mask=127
			w.mail.current=i-35
			w.travel(-3)
		else:w.travel(i)
		await frames(5)
		var p=g.player.position
		if i>=35:
			var desk=relay.desks[i]
			var marker=desk*Vector3(.0,.0,1.63)
			var waypoint=desk*Vector3(.0,.0,2.58)
			if i==40:
				await march(Vector3(-1073.14,37.51,406.63))
			if i==41:
				await march(Vector3(-1011.3,16.92,448.2))
			await march(waypoint)
			await march(marker)
			g.yaw=desk.basis.get_euler().y
			g.pitch=-.09
			g.update_cam()
			await frames(4)
			print("MAIL ACCESS ",i," ",g.player.position," gap ",g.player.position.distance_to(marker)," ",relay.prompt())
			ok(relay.speaker()>=0 and g.player.position.distance_to(marker)<1.43,"walk from letterbox to attendant "+str(i))
		if i>1 and i<23 and i!=12:
			var counter=relay.desks[i]
			await march(counter*Vector3(1.19,.0,2.632))
			await march(counter*Vector3(.0,.0,1.37))
			g.yaw=counter.basis.get_euler().y
			g.pitch=-.09
			g.update_cam()
			await frames(4)
			print("FROM LANDING ",i," ",counter.affine_inverse()*g.player.position)
			ok(relay.speaker()>=0 and g.player.position.distance_to(counter*Vector3(.0,.0,1.37))<1.04,"walk up to counter "+str(i))
		var normal_site=i!=12
		ok((relay.safe(p) or not normal_site) and (i==12 or relay.scene==i),"landing in ward "+str(i)+" "+str(p))
		await approach(i,0)
		var word=relay.prompt()
		ok(relay.speaker()==0 and relay.safe(g.player.position) and relay.residents.size()==2,"host "+str(i)+" "+word)
		key(KEY_E)
		ok(relay.day.get(i,-1)==w.night_count,"supplied "+str(i))
		await approach(i,1)
		ok(relay.speaker()==1,"courier "+str(i)+" "+relay.prompt())
		if relay.scene==i:
			for actor in relay.residents:
				var actor_pos=actor.node.position
				var base=w.height(actor_pos.x,actor_pos.z)
				if actor_pos.y-base<-.05:print("CHECK FLOOR ",i," ",actor_pos," ",base)
	w.travel(2)
	await approach(2,1)
	key(KEY_E)
	ok(relay.parcel==6 and w.selected==6,"job accepted")
	g.save()
	g.reset_game("range_load")
	await frames(3)
	ok(relay.parcel==6 and relay.courier==2,"parcel preserved")
	w.found.erase(6)
	key(KEY_M)
	ok(w.viewed==6 and w.fast_link(6),"courier pass for unseen station")
	key(KEY_ENTER)
	await frames(4)
	ok(g.page=="" and relay.scene==6,"follow letter directly from map")
	await approach(6,0)
	var before=g.scrap
	key(KEY_E)
	key(KEY_E)
	ok(g.scrap==before+37 and relay.delivered==1 and relay.parcel==-1,"pay only once")
	w.travel(2)
	await approach(2,1)
	key(KEY_E)
	ok(relay.parcel==-1,"one letter per settlement per day")
	g.scrap=120
	var book=relay.ledger
	g.camp.d.pack[4]=0
	w.bike.cargo[4]=1
	key(KEY_J)
	ok(g.page=="ledger" and book.anchor==2,"warden ledger")
	key(KEY_1)
	ok(book.lamps(2) and not book.armed(2) and g.scrap==91,"lights price")
	key(KEY_1)
	key(KEY_1)
	ok(book.armed(2) and book.extra.node.visible and g.scrap==23,"second gun charged only once")
	key(KEY_2)
	key(KEY_2)
	ok(w.bike.cargo[4]==0 and g.scrap==42,"deliver bandage from pannier only once")
	key(KEY_3)
	ok(g.page=="" and book.mark>=0 and w.stays.rooms[book.mark].site==2,"room directions")
	g.save()
	g.reset_game("range_load")
	await frames(5)
	ok(book.lamps(2) and book.armed(2) and book.extra.node.visible and book.visits.get(2,-1)==w.night_count,"neighborhood progress restored")
	w.travel(6)
	await frames(5)
	ok(not book.extra.node.visible and not book.lamps(6),"improvements independent")
	w.travel(2)
	await approach(2,0)
	var supply_before=w.bike.cargo[0]+g.camp.d.pack[0]
	relay.day.erase(2)
	key(KEY_E)
	ok(w.bike.cargo[0]+g.camp.d.pack[0]==supply_before+2,"double provisions after improvements")
	var safe=relay.centers[2]
	place(safe)
	await frames(3)
	w.spawn_pack(26,true)
	var outside=true
	for foe in g.swarm.live:
		if relay.safe(foe.pos,4.):outside=false
	ok(outside and not g.swarm.live.is_empty(),"forced horde gathers outside the mill perimeter")
	g.swarm.reset()
	g.swarm.spawn(0,0,10.,0.)
	var zombie=g.swarm.live.back()
	zombie.pos=safe
	w.walkers(.1)
	ok(g.swarm.live.is_empty(),"perimeter rejects infection")
	# Verify the visible battery itself can kill, separately from exclusion.
	var post=relay.defence[2]
	var radial=(post-safe).normalized()
	g.swarm.spawn(0,0,10.,0.)
	zombie=g.swarm.live.back()
	zombie.pos=post+radial*7.
	zombie.pos.y=post.y-.85
	zombie.hp=1.
	var count=relay.kills
	for n in 9:relay.step(.1)
	ok(relay.kills>count,"guard fires automatically")
	for i in [28,29,30]:
		w.travel(i)
		await frames(6)
		ok(w.nearest==i and w.alpine.towns[i-28]!=null and relay.safe(g.player.position),"alpine arrival "+str(i))
	if w.southtown:
		for i in [25,26,27]:
			w.travel(i)
			await frames(8)
			ok(w.nearest==i and relay.safe(g.player.position),"tram arrival "+str(i))
	print("RELAY_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func march(p):
	for j in 112:
		var delta=w.xy(p)-w.xy(g.player.position)
		if delta.length()<.296:break
		g.yaw=atan2(-delta.x,-delta.y)
		g.simulate_buttons=[KEY_W]
		g.move_player(.016667)
		if j%10==0:await frames(1)
	g.simulate_buttons=[]
