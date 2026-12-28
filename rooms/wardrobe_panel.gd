extends "res://interface/palette.gd"
## Fitting controls. Only the active camera changes. The feet and the
## player's physical position stay on the mirror room carpet.
const Fold=preload("res://rooms/wardrobe_fold.gd")
const FIRST=4
const NAMES=["Cascade","Mantle","Sash"]
const FIELDS=["Build","Crystal","Eyes","Cloth","Facing","Trousers","Finish"]
var studio
var ui
var camera
var saved=[]
var selection=4
var angle=0.
var shown_angle=0.
var close_up=false
var zoom=0.
var dragging=false
var previous_ui=false
var heading=0
var in_motion=false
var body_width=474.
var body_height=756.
var anchor=Vector2.ZERO
var turn_point=0.
var direction=0.
var track=0.
var target_row=-1

func begin(owner,interface):
	studio=owner
	ui=interface
	saved=studio.looks.duplicate(true)
	selection=studio.choice
	studio._try_on(maxi(FIRST,selection))
	if not camera:
		camera=Camera3D.new()
		camera.name="Fitting eye"
		camera.set_cull_mask_value(studio.SILVER,false)
		camera.set_cull_mask_value(20,false)
		studio.room.add_child(camera)
	age=0.
	nav=""
	hover=""
	heading=-1
	target_row=-1
	direction=0.
	in_motion=false
	weights.clear()
	controls.clear()
	choices.clear()
	angle=-.17
	shown_angle=angle
	zoom=0.
	close_up=false
	previous_ui=ui.clean
	ui.clean=true
	ui.welcome_time=0
	studio.visitor.velocity=Vector3.ZERO
	page="tailor"
	show()
	metrics()
	show_pose(0.)
	camera.current=true
	if not studio.automated:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func finish(apply:bool):
	if not visible:return
	studio.visitor.eye.current=true
	if apply:
		ui.alert(studio.label()+"   ·   Saved" if studio._remember() else "Could not save this look",1.35)
	else:
		studio.looks=saved
		studio._try_on(selection)
		studio._restore_previews()
	ui.clean=previous_ui
	dragging=false
	page=""
	hide()
	studio.tick(0.)
	game.cooldown=0.
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if not studio.automated and ui.page=="" and game.focused:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func metrics():
	anchor=Vector2(size.x-body_width-34.,(size.y-body_height)*.5)
	turn_point=anchor.x*.5

func show_pose(dt):
	metrics()
	var blend=1.-exp(-dt*11.297) if ui.motion else 1.
	angle+=direction*dt*2.32
	shown_angle=lerp_angle(shown_angle,angle,blend)
	zoom=lerpf(zoom,1. if close_up else 0.,blend)
	var room=studio.room
	var point=room.to_local(studio.visitor.global_position)
	studio.actor.pose(dt,room.to_global(point),room.global_rotation.y+shown_angle,-.015,Vector3.ZERO,false)
	var h=lerpf(2.353,1.051,zoom)
	# Leave a wedge of carpet in front of the glass even when standing
	# against it. The projection keeps the same scale as the lens moves.
	var range_z=clampf((point.z-studio.PLANE.z-.056)*2.92,1.022,3.741)
	var offset=h*(size.x*.5-turn_point)/maxf(size.y,1.)
	var height=lerpf(.845,1.425,zoom)
	# Off-axis framing keeps the lens out of the display stands. Moving
	# the physical camera through a stand could obscure the whole figure.
	var x=clampf(point.x-offset,-2.133,2.133)
	camera.position=Vector3(x,point.y+height,point.z-range_z)
	camera.rotation=Vector3(0,PI,0)
	var clip=maxf(.051,studio.PLANE.z-camera.position.z+.053)
	var projection=clip/range_z
	camera.set_frustum(h*projection,Vector2((offset+x-point.x)*projection,0.),clip,48.)

func handle(event):
	if event is InputEventMouseMotion:
		in_motion=true
		if dragging:
			angle-=event.relative.x*.012
			shown_angle=angle
		else:
			hover=hit(event.position)
			target_row=-2
		return true
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if not event.pressed:
				dragging=false
			else:
				var id=hit(event.position)
				if id!="":act(id)
				elif event.position.x<anchor.x:dragging=true
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			close_up=event.button_index==MOUSE_BUTTON_WHEEL_UP
		return true
	if not event is InputEventKey:return true
	var key=event.physical_keycode if event.physical_keycode else event.keycode
	if key==KEY_F11:return false
	if key in [KEY_A,KEY_D]:
		direction=(1. if key==KEY_A else -1.) if event.pressed else 0.
		return true
	if not event.pressed:return true
	if event.echo and key not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return true
	match key:
		KEY_ENTER,KEY_KP_ENTER,KEY_F:act("save")
		KEY_ESCAPE:act("back")
		KEY_R:act("reset")
		KEY_SPACE:act("zoom")
		KEY_Y:act("wave")
		KEY_Q,KEY_E:
			heading=-1
			adjust(1 if key==KEY_E else -1)
		KEY_TAB,KEY_DOWN,KEY_UP:
			var inc=-1 if key==KEY_UP or (key==KEY_TAB and event.shift_pressed) else 1
			heading=posmod(heading+1+inc,FIELDS.size()+1)-1
		KEY_LEFT,KEY_RIGHT:adjust(1 if key==KEY_RIGHT else -1)
	target_row=heading
	hover=""
	in_motion=false
	return true

func adjust(direction_key):
	if heading==-1:
		act("cut:"+str(posmod(studio.choice-FIRST+direction_key,3)))
	else:
		var next=posmod(studio.looks[studio.choice-FIRST][heading]+direction_key,Fold.OPTIONS[heading].size())
		act("set:%d:%d"%[heading,next])

func act(id):
	game.audio.play("click",.992,-13.)
	if id.begins_with("set:"):
		heading=int(id.get_slice(":",1))
		studio.looks[studio.choice-FIRST][heading]=int(id.get_slice(":",2))
		studio._try_on(studio.choice)
	elif id.begins_with("cut:"):
		heading=-1
		studio._try_on(FIRST+int(id.get_slice(":",1)))
	match id:
		"turn_l":angle+=PI*.33333
		"turn_r":angle-=PI*.33333
		"zoom":close_up=not close_up
		"wave":studio.actor.wave()
		"save":finish(true)
		"back":finish(false)
		"reset":
			studio.looks[studio.choice-FIRST]=Fold.DEFAULTS[studio.choice-FIRST].duplicate()
			studio._try_on(studio.choice)
			angle=-.17
			close_up=false
	queue_redraw()

func _process(dt):
	if not visible or not studio:return
	if ui.page!="" or not studio.can_change():
		finish(false)
		return
	age+=dt
	if not game.focused:
		direction=0.
		dragging=false
	elif not studio.automated:
		if Input.mouse_mode!=Input.MOUSE_MODE_VISIBLE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		if in_motion and not dragging:hover=hit(get_local_mouse_position())
		Input.set_default_cursor_shape(Input.CURSOR_DRAG if dragging else (Input.CURSOR_POINTING_HAND if hover!="" else Input.CURSOR_ARROW))
	for item in controls:
		var id=item[1]
		weights[id]=move_toward(weights.get(id,0.),1. if hover==id else 0.,dt*13.7 if ui.motion else 1.)
	queue_redraw()

func _draw():
	if not visible or not studio or not font:return
	var progress=1.-pow(1.-clampf(age/.24,0.,1.),3.) if ui.motion else 1.
	self_modulate.a=progress
	controls.clear()
	choices.clear()
	origin=(anchor+Vector2((1.-progress)*35.,0.)).round()
	for j in range(6,0,-1):
		var r=2*j
		box(-r,r*.12,body_width+r*2.,body_height+2*r,Color(.08,.055,.029,.029),12+r)
	box(0,0,body_width,body_height,PAPER,12)
	edge(1,1,body_width-2,body_height-2,WHITE,12)
	box(33,0,(body_width-66)*progress,2,GLINT)
	draw_texture_rect(logo,Rect2(origin+Vector2(34,22),Vector2(24,27)),false,GOLD)
	cap(73,41,"Mirror room")
	var cross_f=zone(394,16,50,44,"back",false)
	dot(419,38,17,MIST.lerp(LINE,cross_f))
	icon(419,38,"close")
	line(34,65,440,65)
	draw_text(34,114,"Your look",35,INK,light_face)
	var item=studio.choice-FIRST
	badge(408,102,["C1B","C1D","C1E"][item],GOLD,Color("f0e8d9"))
	for i in 3:
		button(34+i*138,135,130,46,"cut:"+str(i),NAMES[i],1 if i==item else 0,18)
	if target_row==-1:edge(31+item*138,132,136,52,GOLD,6)
	line(34,201,440,201)
	for j in 3:
		var y=219.+j*54.
		draw_text(34,y+26,FIELDS[j],18,INK,font)
		var labels=Fold.OPTIONS[j]
		var span=(440.-138.+6.)/labels.size()
		for i in labels.size():
			var on=studio.looks[item][j]==i
			var id="set:%d:%d"%[j,i]
			var x=138+i*span
			button(x,y,span-6,39,id,labels[i],2 if on else 0,16)
			if on:edge(x,y,span-6,39,GOLD if target_row==j else Color("81a09d"),5)
	line(34,382,440,382)
	for j in range(3,7):
		var y=424.+(j-3)*54.
		draw_text(34,y+6,FIELDS[j],18,INK,font)
		var options=Fold.OPTIONS[j]
		var picked=studio.looks[item][j]
		var caption=picked
		for i in options.size():
			var x=157.+i*39.
			var colour=Color(Fold.HUES[j][i])
			var id="set:%d:%d"%[j,i]
			var w=zone(x-19,y-22,38,44,id)
			if hover==id:caption=i
			dot(x,y,13.4+w,colour)
			circle(x,y,13.4+w,Color(0,0,0,.146),1.)
			if i==picked:
				circle(x,y,17.3,GOLD if target_row==j else DEEP,2.)
				icon(x,y,"tick",INK if colour.get_luminance()>.62 else WHITE)
		draw_text(440,y+5,options[caption],16,SOFT,font,1.)
	line(34,624,440,624)
	button(34,648,116,48,"reset","Reset",3)
	button(160,648,280,48,"save","Save look",1,19)
	draw_text(237,729,"Enter   Save      ·      Esc   Cancel      ·      R   Reset",15,SOFT,font,.5)
	origin=Vector2(roundf(turn_point-182.),size.y-83.)
	box(0,0,364,54,PANEL,8)
	for i in 2:
		var x=29.+i*59.
		var f=zone(x-25,3,50,48,"turn_l" if i==0 else "turn_r",false)
		dot(x,27,18,SLATE.lerp(TEAL,f))
		chev(x,27,WHITE,-1. if i==0 else 1.,5.5)
	var z=zone(117,3,142,48,"zoom",false)
	icon(143,27,"search",WHITE.lerp(IVY,z))
	draw_text(161,32,("Full view" if close_up else "Close-up"),17,WHITE.lerp(IVY,z),font)
	line(259,13,259,41,SLATE)
	var w=zone(260,3,103,48,"wave",false)
	draw_text(309,33,"Wave",17,WHITE.lerp(IVY,w),font,.5)
