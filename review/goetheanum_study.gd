extends "res://review/experience.gd"
## End-to-end camera and input review in the actual house. Run headless for
## checks, or add -- PATH [WIDTH HEIGHT] [bare] [01_01 05_03 ...] to save
## selected views. Pass bare for photographs without the guide.
var hall
var lens
var args=OS.get_cmdline_user_args()
var bare=false

func capture(tag:String):
	if args.is_empty() or DisplayServer.get_name()=="headless":return
	if args.size()>1 and tag not in args:return
	var original=u.clean
	if bare:u.clean=true
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	u.clean=original
	var path=args[0].path_join("study_"+tag+".png")
	if frame==null or frame.save_png(path)!=OK:check(false,"Capture "+path)

func wheel(index:int):
	var action=InputEventMouseButton.new()
	action.button_index=index
	action.pressed=true
	action.factor=1.
	h._input(action)

func aim(spot:Vector3):
	aim_at(hall.to_global(spot))
	h._context(p.position)

func selected_view():
	var index=lens.showing
	var chapter=lens.views[index].chapter
	return "%02d_%02d"%[chapter+1,1+index-lens.first[chapter]]

func run():
	if args.size()>2 and args[1].is_valid_int() and args[2].is_valid_int():
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(int(args[1]),int(args[2]))
		args.remove_at(1)
		args.remove_at(1)
	if args.size()>1 and args[1]=="bare":
		bare=true
		args.remove_at(1)
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	p=h.player
	s=h.site
	u=h.ui
	lens=h.study
	hall=s.parts.goetheanum
	h.focused=true
	u.welcome_time=0
	u.motion=false
	s.clock_hour=13.
	s.paused_clock=true
	await put(hall.to_global(Vector3(-1.2,0,-5.277)))
	aim(Vector3(0,1.1,-10.81))
	check(h.context!="study","A walk past the model still works")
	aim(Vector3(-5,1.1,-6.33))
	check(h.context=="study" and h.subject=="model","Aim at the entrance model")
	await capture("entrance")
	var origin=p.global_transform
	var original=p.eye.global_transform
	var actor=h.identity.actor
	var body_layer=actor.figure.layers
	var foot_layer=actor.feet.layers
	var pieces=[hall.find_child("ElmStudy",true,false),hall.find_child("ElmAuditorium",true,false)]
	for piece in pieces:
		check(piece!=null and piece.layers==1<<(lens.ELM_LAYER-1),"Elm mesh on separate camera layer")
	check(p.eye.get_cull_mask_value(lens.ELM_LAYER),"Walking camera sees the group")
	press(KEY_E)
	check(lens.active and lens.current and lens.showing==0,"E opens the architectural views")
	if not lens.active:
		quit(1)
		return
	check(lens.cull_mask==p.eye.cull_mask and not lens.get_cull_mask_value(20),"Private workstation layer stays hidden")
	check(actor.figure.layers==1<<(h.identity.PERSONAL-1) and actor.feet.layers==actor.figure.layers and not lens.get_cull_mask_value(h.identity.PERSONAL),"Body and contact visible to other cameras only")
	var untouched=lens.global_transform
	var field=lens.fov
	wheel(MOUSE_BUTTON_WHEEL_UP)
	var motion=InputEventMouseMotion.new()
	motion.relative=Vector2(-85.,124.)
	h._input(motion)
	await ticks(3)
	check(lens.fov<field and lens.global_position==untouched.origin and not lens.global_basis.is_equal_approx(untouched.basis),"Zoom and look without changing position")
	for i in 14:press(KEY_UP)
	await ticks(3)
	check(is_equal_approx(lens._scale,4.),"Zoom limit")
	press(KEY_HOME)
	await ticks(3)
	check(lens.global_transform.is_equal_approx(untouched) and is_equal_approx(field,lens.fov),"Reset framing")
	press(KEY_LEFT)
	check(lens.showing==lens.views.size()-1,"Wrap backwards")
	press(KEY_RIGHT)
	check(lens.showing==0,"Wrap forwards")
	press(KEY_TAB)
	check(lens.showing==lens.first[1] and not u.page,"Chapter shortcut leaves the map closed")
	var back=InputEventKey.new()
	back.keycode=KEY_TAB
	back.shift_pressed=true
	back.pressed=true
	h._input(back)
	check(lens.showing==0,"Shift and Tab select the previous chapter")
	press(KEY_5)
	check(lens.showing==lens.first[-1],"Fifth chapter shortcut")
	press(KEY_1)
	var original_speed=p.speed
	await go(KEY_W,4)
	check(p.global_transform.is_equal_approx(origin) and is_equal_approx(original_speed,p.speed),"Walking input leaves the visitor in place")
	var caption_max=0.
	for i in lens.views.size():
		var tag=selected_view()
		var shot=lens.views[i]
		var good=lens.global_transform.is_finite() and lens.global_position.is_equal_approx(hall.to_global(shot.eye))
		check(good and lens.showing==i and lens.is_position_in_frustum(hall.to_global(shot.aim)),tag+"   "+shot.title)
		check(lens.get_cull_mask_value(lens.ELM_LAYER)==(i!=lens._before_fire) and p.eye.get_cull_mask_value(lens.ELM_LAYER),tag+"   Only the historical view omits the group")
		caption_max=maxf(caption_max,u.light_face.get_string_size(shot.note,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)
		await capture(tag)
		press(KEY_D)
	check(caption_max<=608.,"Widest note fits the guide (%.1f px)"%caption_max)
	press(KEY_H)
	check(u.clean and lens.current,"Hide guide")
	await capture("clean")
	press(KEY_H)
	press(KEY_LEFT)
	wheel(MOUSE_BUTTON_WHEEL_UP)
	h._input(motion)
	await ticks(3)
	var adjusted=lens.global_transform
	var zoom=lens.fov
	u.motion=true
	press(KEY_A)
	check(lens.showing==lens._before_fire and not lens.get_cull_mask_value(lens.ELM_LAYER),"A reveals the empty niche immediately")
	check(lens.global_transform.is_equal_approx(adjusted) and is_equal_approx(lens.fov,zoom) and lens._veil==0.,"Retain pan and zoom during comparison")
	press(KEY_D)
	check(lens.get_cull_mask_value(lens.ELM_LAYER) and lens.global_transform.is_equal_approx(adjusted) and is_equal_approx(lens.fov,zoom),"D restores the intended setting")
	press(KEY_A)
	press(KEY_ESCAPE)
	check(not lens.active and p.eye.current and original.is_equal_approx(p.eye.global_transform) and u.page=="","Escape returns to the same viewpoint without opening a menu")
	check(p.eye.get_cull_mask_value(lens.ELM_LAYER) and lens.get_cull_mask_value(lens.ELM_LAYER),"Leaving the empty scene restores the elm")
	check(actor.figure.layers==body_layer and actor.feet.layers==foot_layer,"Walking body layers restored")
	await put(hall.to_global(Vector3(9.727,-1.32,-64.107)))
	aim(Vector3(0,5.22,-69.31))
	check(h.where=="goetheanum" and p.is_on_floor() and lens.target()=="","A column blocks the approach from the perimeter aisle")
	await put(hall.to_global(Vector3(.15,-1.32,-61.86)))
	aim(Vector3(.52,5.22,-69.31))
	check(h.context=="study" and h.subject=="group","Aim at the sculpture from the stage")
	await capture("approach")
	press(KEY_E)
	check(lens.active and lens.showing==lens.first[-1] and lens.get_cull_mask_value(lens.ELM_LAYER),"Go straight to the elm group after the historical comparison")
	await capture("at_elm")
	h.focused=false
	click(true)
	click(false)
	check(h.focused and lens.active and lens.selected==lens.showing,"Resuming takes no extra step")
	press(KEY_RIGHT)
	press(KEY_D)
	await ticks(22)
	check(lens.showing==lens.first[-1]+2 and lens._veil==0.,"Repeated input settles on the requested view")
	press(KEY_H)
	press(KEY_A)
	check(u.clean and lens.showing==lens.first[-1]+1 and lens._veil==0.,"Clean view skips visual transitions")
	press(KEY_E)
	check(not lens.active and p.eye.current and u.page=="" and u.clean,"E returns directly to the stage with HUD preference")
	press(KEY_H)
	aim(Vector3(.21,1.58,-69.31))
	click(true)
	click(false)
	check(lens.active and lens.showing==lens.first[-1],"Mouse opens the study from the stage")
	press(KEY_M)
	check(u.page=="map" and p.eye.current and not lens.active,"Map shortcut restores walking camera")
	press(KEY_ESCAPE)
	await put(hall.to_global(Vector3(.11,-1.32,-65.84)))
	aim(Vector3(.61,5.17,-68.57))
	press(KEY_E)
	check(lens.active,"Close approach to the elm")
	p.position=Vector3(0,.04,5.41)
	await ticks(6)
	check(not lens.active and p.eye.current,"Return if the host withdraws access")
	var seat=hall.seats[9]
	await put(hall.to_global(Vector3(.15,-1.32,-63.29)))
	h.take_seat([hall.to_global(seat[0]),hall.basis*seat[1]])
	aim(Vector3(.21,5.22,-69.31))
	check(p.seated and h.context!="study","Seated input keeps priority")
	press(KEY_E)
	check(not p.seated and not lens.active,"E still stands up")
	print("Study checks ",checks,"  failures ",errors)
	h.queue_free()
	for i in 3:await process_frame
	quit(1 if errors else 0)
