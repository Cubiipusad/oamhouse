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
	check(studio.choice==0,"Wheel ignored in hallway")
	await go(KEY_W,99)
	check(h.where=="wardrobe" and h.context=="identity","Cross the automatic entrance into the fitting area")
	check(studio.can_change() and h.ui.hint.contains("Pearl"),"Prompt and live selection")
	press(KEY_E)
	check(studio.choice==1 and studio.label()=="Graphite","E advances the look")
	press(KEY_Q)
	check(studio.choice==0,"Q goes backwards")
	press(KEY_BRACKETLEFT)
	check(studio.choice==3,"Bracket wraps backwards")
	press(KEY_BRACKETRIGHT)
	check(studio.choice==0,"Bracket wraps forwards")
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check(studio.choice==1,"Wheel selects next")
	h.ui.open("phone")
	wheel(MOUSE_BUTTON_WHEEL_UP)
	check(studio.choice==1,"An open panel owns the mouse wheel")
	h.ui.open("")
	await go(KEY_W,74)
	check(room.to_local(p.position).z> -3.05,"Glass has a solid backing")
	await put(room.to_global(Vector3(2.56,0,1.978)),room.rotation.y+PI)
	check(h.context=="seat","Bench stays available even beside the fitting area")
	h.interact()
	await ticks(16)
	check(p.seated and studio.actor.sit>.835,"Sitting poses the body")
	h.interact()
	await ticks(22)
	check(not p.seated and studio.actor.sit<.055,"Standing resets the pose")
	await put(room.to_global(Vector3(0,0,.758)),room.rotation.y+PI)
	await go(KEY_W,91)
	check(not studio.can_change() and h.where!="wardrobe","Walk back to the concourse")
	print("WARDROBE WALK  ",checks-errors,"/",checks)
	quit(1 if errors else 0)
