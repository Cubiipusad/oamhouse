extends "res://review/experience.gd"
## Integrated regression for the two open sightlines, fading room circuits,
## recovery on foot and in moving vehicles, and all the new foyer controls.
func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	s=h.site
	p=h.player
	u=h.ui
	s.paused_clock=true
	s.clock_hour=22.
	# Start with a settled nighttime level, clear of the initial time change.
	s.update_environment(0.,p.position)
	h.watch=true
	await ticks(5)
	await _lighting()
	await _stalls()
	await _unstick()
	await _progress()
	await _outer_stairs()
	print("House polish   %d checks   %d failures"%[checks,errors])
	quit(1 if errors else 0)

func _exposure():
	var e=s.environment
	return [e.tonemap_exposure,e.tonemap_white,e.adjustment_enabled,e.adjustment_brightness,e.adjustment_saturation,e.adjustment_contrast,e.ambient_light_energy]

func _lighting():
	var hall=s.parts.lantern
	var outside=s.parts.atrium
	var stable=_exposure()
	var uninterrupted=true
	var walk=s.parts.lantern.to_global(Vector3.ZERO)
	for i in 150:
		var place=Vector3(0,P.LEVELS[2],lerpf(-19.,walk.z,i/149.))
		s.cull(place)
		uninterrupted=uninterrupted and hall.is_visible_in_tree() and outside.is_visible_in_tree() and s.parts.office2.is_visible_in_tree()
	check(uninterrupted,"Atrium and Lantern stay drawn across the whole upper walk")
	await put(Vector3(.15,P.LEVELS[2],-8.88),PI)
	var level=outside.get_meta("lights")
	var old=hall.get_meta("lights")
	s.power.lantern=0.
	s.update_environment(.016,p.position)
	check(hall.get_meta("lights")>0. and hall.get_meta("lights")<old,"Local circuit fades progressively")
	await ticks(89)
	check(hall.get_meta("lights")==0. and hall.fixtures.size()>0 and hall.fixtures[0][0].light_energy==0.,"Darkened actual lantern fixtures")
	check(outside.get_meta("lights")==level and _exposure()==stable,"Atrium intensity and camera stay fixed")
	await put(walk)
	check(_exposure()==stable,"No exposure change crossing threshold")
	s.power.lantern=1.
	h.choose("power-")
	await ticks(89)
	check(absf(hall.get_meta("lights")-.85*old)<.001 and absf(outside.get_meta("lights")-.85*level)<.001,"Whole building setting scales both circuits")
	h.choose("power+")
	await ticks(75)
	s.clock_hour=12.
	s.update_environment(0.,p.position)
	check(hall.get_meta("lights")<old,"Daylight operation reduces lamp output")

func _stalls():
	var foyer=s.parts.keynote
	for pos in [Vector3(19.023,0,47.169),Vector3(-26.451,0,36.002),Vector3(26.451,0,36.002)]:
		await put(foyer.to_global(pos),foyer.rotation.y)
		var kind="seats" if pos.z>40. else "tea"
		press(KEY_E)
		check(u.page==kind,"Foyer %s control at %s"%[kind,pos])
		u.open("")
		await ticks(10)

func _unstick():
	await put(Vector3(0,P.LEVELS[2],-.04),PI)
	await go(KEY_A,34)
	var now=p.position
	press(KEY_U)
	await ticks(8)
	check(now.x-p.position.x>.7 and p.is_on_floor(),"U backs up to a clear recent footstep")
	await ticks(45)
	var room=s.parts.office
	await put(room.to_global(Vector3(0,0,6.842)))
	var privacy=h.subject
	check(h.context=="door" and privacy.amount<.01,"Closed WEARD screen before recovery")
	h.recovery.trail.clear()
	h.recovery.trail.append(room.to_global(Vector3(0,0,4.73)))
	press(KEY_ESCAPE)
	check(u.page=="help","Escape opens recovery menu")
	h.choose("recover")
	await ticks(12)
	check(u.page=="" and room.to_local(p.position).z>5.48 and privacy.amount==0.,"Recovery cannot cross a closed private screen")
	await ticks(48)
	var tr=s.train
	await put(tr.car.to_global(Vector3(2.304,0,0)),-PI*.5)
	press(KEY_E)
	await ticks(37)
	tr.set_notch(1.)
	await ticks(116)
	check(tr.phase=="run" and tr.driver,"In charge of a moving carriage")
	press(KEY_U)
	await ticks(10)
	check(not tr.driver and tr.aboard and tr.inside(p.position) and tr.car.to_local(p.position).length()<.162,"Recovery aboard returns to the aisle with automatic driving")
	await standby(tr)
	check(tr.station==2 and tr.inside(p.position),"Arrived in the same carriage")

func _progress():
	var car=s.lifts[0]
	await put(car.cabin.to_global(Vector3(-.77,0,2.72)))
	car.request(0,true)
	await standby(car)
	car.request(3,true)
	await ticks(94)
	var initial=car.progress()
	var valid=initial>.01 and car.lanterns[3].emission_energy_multiplier>.5 and car.lanterns[0].emission_energy_multiplier<.2
	press(KEY_U)
	await ticks(4)
	check(car.inside(p.position) and car.cabin.to_local(p.position).distance_to(Vector3(0,0,2.08))<.105,"Recovery stays in a moving lift")
	var count=0
	for j in 673:
		if car.phase=="idle":break
		var delta=car.progress()
		valid=valid and delta>=initial-.0001
		for label in car.landing_labels:valid=valid and label.text==car.floor_letter.text
		valid=valid and absf(car.travel_marker.position.x-car.TILE_STEP*(delta-1.5))<.0002
		initial=delta
		count+=1
		await physics_frame
	check(count>180 and valid and car.progress()==3.,"Lift A call-panel and cabin displays agree through all floors")
	check(car.lanterns[3].emission_energy_multiplier>1.8 and car.lanterns[0].emission_energy_multiplier<.2 and car.landing_labels[0].text=="2","Only the arrival frame lights up while all call panels report the level")

func _outer_stairs():
	for station in [3,4]:
		var base=Vector3(P.STOPS[station],-10.8,2.02)
		await put(base)
		await go(KEY_W,519)
		check(p.is_on_floor() and absf(p.position.y)<.05 and p.position.z< -23.4,"Step off final flight at "+P.STATIONS[station])
		await go(KEY_S,534)
		check(p.is_on_floor() and absf(p.position.y+10.8)<.05 and p.position.z>1.65,"Return down all flights at "+P.STATIONS[station])
