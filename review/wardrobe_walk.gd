extends "res://review/walkthrough.gd"
## Real threshold, keyboard, mouse wheel and seat checks in the assembled House.
func press(k):
	var e=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=k
	e.keycode=k
	h._input(e)
	e.pressed=false
	h._input(e)

func wheel(button):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=true
	h._input(e)

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	p=h.player
	s=h.site
	await ticks(8)
	var room=s.parts.wardrobe
	var studio=h.identity
	await put(room.to_global(Vector3(0,0,6.715)),room.rotation.y)
	h.route.set_destination("wardrobe")
	h.route.refresh(1.,p.position)
	check(not h.route.points.is_empty(),"Mirror room reachable from the East Wing")
	check(not studio.can_change(),"Room controls disabled outside")
	wheel(MOUSE_BUTTON_WHEEL_UP)
	check(studio.choice==4,"Wheel ignored in hallway")
	press(KEY_F)
	check(not studio.tailoring(),"F ignored in hallway")
	await go(KEY_W,99)
	check(h.where=="wardrobe" and h.context=="identity","Cross the automatic entrance into the fitting area")
	check(studio.can_change() and h.ui.hint.contains("Cascade") and h.ui.hint.contains("Tailor"),"Prompt and live selection")
	press(KEY_E)
	check(studio.choice==5 and studio.label()=="Mantle","E advances the look")
	press(KEY_Q)
	check(studio.choice==4,"Q goes backwards")
	press(KEY_BRACKETLEFT)
	check(studio.choice==3,"Bracket wraps backwards")
	press(KEY_BRACKETRIGHT)
	check(studio.choice==4,"Bracket wraps forwards")
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check(studio.choice==5,"Wheel selects next")
	h.ui.open("phone")
	wheel(MOUSE_BUTTON_WHEEL_UP)
	check(studio.choice==5,"An open panel owns the mouse wheel")
	h.ui.open("")
	var before=p.position
	press(KEY_F)
	await ticks(8)
	check(studio.tailoring() and studio.fitting.camera.current,"F opens the fitting camera")
	await go(KEY_W,43)
	check(p.position.distance_to(before)<.1,"Tailoring keeps feet in place")
	var old=studio.looks[1].duplicate()
	press(KEY_DOWN)
	press(KEY_RIGHT)
	press(KEY_Y)
	await ticks(7)
	check(studio.looks[1][0]!=old[0] and studio.actor.wave_left>0,"Preview a broader suit and greeting")
	press(KEY_E)
	check(studio.choice==6,"Try on Sash")
	press(KEY_ESCAPE)
	await ticks(6)
	check(not studio.tailoring() and studio.choice==5 and p.eye.current and studio.looks[1]==old,"Escape restores look and player's eye")
	press(KEY_F)
	press(KEY_E)
	for i in 4:press(KEY_DOWN)
	press(KEY_RIGHT)
	press(KEY_ENTER)
	await ticks(7)
	check(not studio.tailoring() and studio.choice==6 and studio.looks[2][3]==1,"Save choice and colour")
	press(KEY_Q)
	press(KEY_E)
	check(studio.actor.folded.settings[3]==1,"Keep colours when changing between models")
	await go(KEY_W,74)
	check(room.to_local(p.position).z> -3.05,"Glass has a solid backing")
	await put(room.to_global(Vector3(2.56,0,1.978)),room.rotation.y+PI)
	check(h.context=="seat","Bench stays available even beside the fitting area")
	h.interact()
	await ticks(16)
	check(p.seated and studio.actor.sit>.835,"Sitting poses the body")
	var seat_yaw=studio.actor.global_rotation.y
	p.mouse(Vector2(432,0))
	await ticks(17)
	check(absf(angle_difference(seat_yaw,studio.actor.global_rotation.y))<.01 and absf(studio.actor.glance)>.7,"Seated gaze turns without swivelling knees through the bench")
	press(KEY_F)
	check(not studio.tailoring(),"No fittings while seated")
	h.interact()
	await ticks(22)
	check(not p.seated and studio.actor.sit<.055,"Standing resets the pose")
	await put(room.to_global(Vector3(0,0,.758)),room.rotation.y+PI)
	await go(KEY_W,91)
	check(not studio.can_change() and h.where!="wardrobe","Walk back to the concourse")
	print("WARDROBE WALK  ",checks-errors,"/",checks)
	quit(1 if errors else 0)
