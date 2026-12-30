extends Camera3D
## A local visitor's lens, never a teleport. All positions are measured from
## the station landing, except the poses in _sculpture, measured from the elm.
const Hall=preload("res://rooms/goetheanum.gd")
const ELM=Vector3(0,Hall.EAST_FLOOR+Hall.Sculpture.RISE,Hall.Sculpture.CENTRE_Z)
const MODEL=AABB(Vector3(-6.76,.06,-8.46),Vector3(3.52,2.07,4.26))
const GROUP=AABB(ELM+Vector3(-2.35,0,-1.92),Vector3(4.99,9.70,3.31))
const CHAPTERS=["Architecture","Timber carving","Engraved glass","Painted cupolas","The elm group"]
const ELM_LAYER=16
var game
var hall:Node3D
var active=false
var views=[]
var first=[]
var selected=0
var showing=0
var _rest=Basis.IDENTITY
var _pan=Vector2.ZERO
var _aim=Vector2.ZERO
var _stops=0.
var _scale=1.
var _veil=0.
var _start=Vector3.ZERO
var _body_layers=Vector2i(-1,-1)
var _before_fire=-1

func attach(house):
	game=house
	hall=game.site.parts.goetheanum
	name="Goetheanum study"
	near=.035
	far=96.
	set_process(false)

func target()->String:
	if not game.player.is_on_floor() or not hall.visible:return ""
	var eye=game.player.eye
	var at=hall.to_local(eye.global_position)
	var sight=hall.global_basis.inverse()*(-eye.global_basis.z)
	if at.z> -12. and MODEL.intersects_segment(at,at+sight*3.87)!=null:return "model"
	if at.z< -54.16 and at.z> -68.19 and sight.z<-.09:
		var point=GROUP.intersects_segment(at,at+sight*19.)
		if point==null:return ""
		# A visitor on the perimeter walk may be looking through a pillar.
		# Stop just short of the group’s own collision surface.
		var line=PhysicsRayQueryParameters3D.create(eye.global_position,hall.to_global(point-sight*.02),1,[game.player.get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(line).is_empty():return "group"
	return ""

func begin(exhibit:String):
	if active or not game.focused or game.ui.page!="" or game.work.active:return
	if game.player.seated or not game.player.eye.current or exhibit=="" or target()!=exhibit:return
	if views.is_empty():_prepare()
	_start=game.player.global_position
	# Show the local visitor to other cameras but never in this view.
	# Leave private screens masked just as they are on foot.
	cull_mask=game.player.eye.cull_mask
	if game.identity and game.identity.actor and game.identity.actor.figure:
		var actor=game.identity.actor
		_body_layers=Vector2i(actor.figure.layers,actor.feet.layers)
		actor.figure.layers=1<<(game.identity.PERSONAL-1)
		actor.feet.layers=actor.figure.layers
	game.pending_jump=false
	game.player.jump_queued=0.
	game.player.velocity.x=0.
	game.player.velocity.z=0.
	game.ui.welcome_time=0.
	game.ui.closing=""
	_veil=0.
	active=true
	_select(first[-1] if exhibit=="group" else 0)
	make_current()
	set_process(true)
	game.cooldown=0.

func finish():
	set_cull_mask_value(ELM_LAYER,true)
	active=false
	set_process(false)
	if _body_layers.x>=0:
		var actor=game.identity.actor
		actor.figure.layers=_body_layers.x
		actor.feet.layers=_body_layers.y
		_body_layers=Vector2i(-1,-1)
	if current:game.player.eye.make_current()
	game.cooldown=0.

func _select(slot:int):
	selected=posmod(slot,views.size())
	# A and D compare the very same viewpoint, retaining the visitor’s
	# exact pan and zoom. Don't fade through black between this pair.
	if mini(selected,showing)==_before_fire and abs(selected-showing)==1:
		showing=selected
		set_cull_mask_value(ELM_LAYER,showing!=_before_fire)
		return
	if not current or not game.ui.motion or game.ui.clean:_cut()

func _cut():
	showing=selected
	# Both elm detail levels and the baked shadow read this bit. The
	# turntable, physical barriers and every other camera stay unchanged.
	set_cull_mask_value(ELM_LAYER,showing!=_before_fire)
	var shot=views[showing]
	global_transform=hall.global_transform*Transform3D(Basis.looking_at(shot.eye.direction_to(shot.aim)),shot.eye)
	_rest=global_basis
	_stops=0.
	_scale=1.
	_pan=Vector2.ZERO
	_aim=Vector2.ZERO
	fov=_angle()
	reset_physics_interpolation()

func _angle()->float:
	# Keep the double dome and wide proscenium in frame on narrower displays.
	var shape=get_viewport().get_visible_rect().size
	var field=tan(deg_to_rad(views[showing].fov*.5))/_scale
	return rad_to_deg(2.*atan(field*maxf(1.,views[showing].aspect*shape.y/maxf(1.,shape.x))))

func _zoom(delta):
	_stops=clampf(_stops+delta*.25,0.,2.)

func handle(event)->bool:
	if not game.focused:return false
	if event is InputEventMouseMotion:
		# Pan in the plane of this view, including when looking straight up
		# into a cupola. Never move the lens through a surface.
		var extent=tan(deg_to_rad(views[showing].fov*.5))
		_aim-=event.relative*(game.player.sensitivity*extent*1.45/_scale)
		var limit=Vector2(minf(.76,extent*1.45),minf(.64,extent))
		_aim=_aim.clamp(-limit,limit)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:_zoom(event.factor)
			MOUSE_BUTTON_WHEEL_DOWN:_zoom(-event.factor)
			MOUSE_BUTTON_LEFT:_select(selected+1)
			MOUSE_BUTTON_RIGHT:_select(selected-1)
			MOUSE_BUTTON_MIDDLE:
				_stops=0.
				_aim=Vector2.ZERO
	elif event is InputEventKey and event.pressed:
		var k=event.physical_keycode if event.physical_keycode else event.keycode
		if k==KEY_F11:return false
		if event.echo:return true
		if k>=KEY_1 and k<KEY_1+CHAPTERS.size():
			_select(first[k-KEY_1])
		match k:
			KEY_TAB:
				var direction=-1 if event.shift_pressed else 1
				_select(first[posmod(views[selected].chapter+direction,CHAPTERS.size())])
			KEY_RIGHT,KEY_D,KEY_SPACE:_select(selected+1)
			KEY_LEFT,KEY_A:_select(selected-1)
			KEY_UP,KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:_zoom(1)
			KEY_DOWN,KEY_MINUS,KEY_KP_SUBTRACT:_zoom(-1)
			KEY_HOME,KEY_0:
				_stops=0.
				_aim=Vector2.ZERO
			KEY_H:game.ui.clean=not game.ui.clean
			KEY_ESCAPE,KEY_E:finish()
			KEY_M,KEY_N,KEY_P,KEY_U:
				finish()
				return false
	return true

func _process(dt):
	if game.ui.page!="" or game.work.active or not current or game.player.seated or not hall.visible or game.player.global_position.distance_squared_to(_start)>.25:
		finish()
		return
	var animate=game.ui.motion
	# Distant viewpoints cut under a short dip. Flying a camera between
	# them would run straight through columns, cloth or the organ case.
	if not animate or game.ui.clean:
		_veil=0.
		if selected!=showing:_cut()
	elif selected!=showing:
		_veil=move_toward(_veil,1.,dt*10.)
		if _veil>=1.:_cut()
	else:_veil=move_toward(_veil,0.,dt*7.)
	var ease=1.-exp(-dt*21.) if animate else 1.
	_scale=lerpf(_scale,pow(2.,_stops),ease)
	_pan=_pan.lerp(_aim,ease)
	global_basis=_rest*Basis(Vector3.UP,_pan.x)*Basis(Vector3.RIGHT,_pan.y)
	fov=_angle()

func draw_guide(ui):
	var shot=views[showing]
	var index:int=shot.chapter
	var end:int=first[index+1] if index+1<first.size() else views.size()
	var part="%s    ·    %02d / %02d"%[CHAPTERS[index],showing-first[index]+1,end-first[index]]
	var y=ui.size.y-126.
	var width=maxf(350.,ui.light_face.get_string_size(shot.note,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+44.)
	width=maxf(width,ui.font.get_string_size(shot.title,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+44.)
	ui.box(28,y,width,98,ui.PANEL,6)
	ui.cap(49,y+23,part,ui.GLINT)
	ui.draw_text(49,y+53,shot.title,25,ui.WHITE,ui.font)
	ui.draw_text(49,y+80,shot.note,17,ui.STONE,ui.light_face)
	if _scale>1.01:ui.draw_text(width+6,y+24,"%.1f ×"%_scale,15,ui.WHITE,ui.number,1.)
	var x=ui.size.x-629.
	ui.box(x,y+52,601,46,ui.PANEL,6)
	ui.keycap(x+14,y+75,"A")
	ui.keycap(x+48,y+75,"D")
	ui.draw_text(x+87,y+81,"View",16,ui.WHITE,ui.font)
	ui.keycap(x+145,y+75,"Tab",43)
	ui.draw_text(x+198,y+81,"Chapter",16,ui.WHITE,ui.font)
	ui.keycap(x+278,y+75,"Wheel",60)
	ui.draw_text(x+348,y+81,"Zoom",16,ui.WHITE,ui.font)
	ui.keycap(x+409,y+75,"H")
	ui.draw_text(x+448,y+81,"Hide",16,ui.WHITE,ui.font)
	ui.keycap(x+501,y+75,"Esc",42)
	ui.draw_text(x+553,y+81,"Exit",16,ui.WHITE,ui.font)
	if _veil>0.:ui.box(0,0,ui.size.x,ui.size.y,Color(.067,.056,.045,smoothstep(0.,1.,_veil)))

func _add(title:String,note:String,eye:Vector3,aim:Vector3,degrees:float,min_aspect:float=1.46):
	views.append({"chapter":first.size()-1,"title":title,"note":note,"eye":eye,"aim":aim,"fov":degrees,"aspect":min_aspect})

func _prepare():
	for chapter in [_architecture,_capitals,_glass,_paintings,_sculpture]:
		first.append(views.size())
		chapter.call()

func _architecture():
	_add("The First Goetheanum","Dornach, Switzerland. The domes meet above the rostrum.",
		Vector3(-1.54,2.36,-2.84),Vector3(-4.997,.969,-6.331),34.)
	_add("The west entrance","Carved doors lead from the vestibule into the hall.",
		Vector3(0,3.414,-13.95),Vector3(0,3.14,-23.47),55.)
	_add("The central aisle","Seven pairs of columns lead the eye towards the stage.",
		Vector3(0,1.591,-28.99),Vector3(0,6.12,-50.48),55.)
	_add("The organ gallery","The organ projects over the doors at the west end.",
		Vector3(.113,2.712,-36.981),Vector3(0,6.452,-26.784),45.)
	_add("Auditorium seats","The floor slopes down towards the stage.",
		Vector3(.17,-.024,-45.99),Vector3(2.347,-1.194,-44.92),52.)
	_add("The outer rows","The ends of the rows curve around the column bases.",
		Vector3(-.014,3.164,-50.089),Vector3(8.12,-1.74,-47.782),32.)
	_add("The stage opening","The arch rises over the parting in the curtains.",
		Vector3(0,5.947,-35.976),Vector3(0,11.463,-53.011),47.)
	_add("Curtain tieback","The cloth gathers behind the last auditorium column.",
		Vector3(-3.46,5.51,-49.79),Vector3(-6.91,3.33,-52.32),52.)
	_add("The rostrum","The speaker stood beneath the meeting of the domes.",
		Vector3(0,.308,-47.39),Vector3(0,-.55,-52.86),45.2)
	_add("The speaker’s steps","Two short flights rise to the speaking platform.",
		Vector3(-2.568,.584,-56.413),Vector3(.13,-.462,-52.733),59.)
	_add("The column seats","A carved seat forms the base of each stage column.",
		Vector3(-1.61,.335,-62.86),Vector3(6.461,-.247,-61.121),50.)
	_add("Beneath the shaft","A pointed opening passes into a shallow arch.",
		Vector3(.632,.816,-56.918),Vector3(-6.734,-.727,-57.288),30.)
	_add("From the stage","The organ faces the stage across two blocks of seats.",
		Vector3(0,1.097,-53.64),Vector3(0,1.84,-29.21),68.)

# https://rsarchive.org/Lectures/GA288/English/SOL/19200404.html
func _capitals():
	var details=[
		"A rounded swelling rises between two deep hollows.",
		"The centre divides into two angular branches.",
		"Two ridges pinch together beneath a narrow hood.",
		"A pointed tongue descends into a broad curve.",
		"Two slender stems cross in front of the shaft.",
		"The arms of the bowl reach nearly to the top.",
		"The upper point dips into the open cup."
	]
	for i in Hall.SEVEN.size():
		var theta=deg_to_rad(Hall.SEVEN[i])
		var axis=Vector3(sin(theta),0,cos(theta))
		var at=Hall.AUDIENCE+axis*12.37
		var height=10.36+3.96*i/6.
		at.y=Hall.foot(at.z)+height*.918
		var focus=at-axis*height*.068
		var title=Hall.Carving.NAMES[i]+"   ·   "+Hall.Carving.WOODS[i]
		_add(title,details[i],focus-axis*height*.36-Vector3.UP*.78,focus,43.)
	_add("Mars   ·   Base","A low wave mirrors the arc on the oak capital.",
		Vector3(14.216,-.211,-42.229),Vector3(12.111,-.351,-38.028),44.)
	_add("Venus   ·   Base","The lobes of the base hang over the step at the stage.",
		Vector3(.21,1.063,-50.937),Vector3(7.154,-.829,-50.31),39.)
	_add("Auditorium architrave","One continuous carving joins the capitals.",
		Vector3(.211,8.16,-40.914),Vector3(-10.34,11.54,-38.018),37.)
	_add("Stage architrave","The carving takes sharper turns above the stage.",
		Vector3(0,10.25,-61.44),Vector3(-7.15,10.388,-61.652),36.)
	var stage_details=[
		"The folded ridges give way to a pointed bud.",
		"The bud drops into a cup that opens at the top.",
		"The ridges join in a continuous wave."
	]
	for i in 3:
		var theta=deg_to_rad((Hall.TWELVE[i*2]+Hall.TWELVE[i*2+1])*.5)
		var axis=Vector3(-sin(theta),0.,cos(theta))
		var eye=Hall.STAGE+axis*2.15+Vector3.UP*8.027
		var target_point=Hall.STAGE+axis*8.15+Vector3.UP*8.765
		_add("Stage capitals   ·   %d and %d"%[i*2+1,i*2+2],stage_details[i],eye,target_point,39.)
	_add("The eastern keystone","Look for the five-sided centre above the sculpture.",
		Vector3(0,10.523,-61.244),Vector3(0,11.31,-69.44),39.)

# The triptychs follow the prints. See art/goetheanum_windows/README.md.
func _glass():
	_add("Red   ·   West","All nine windows follow etchings of Steiner’s designs.",
		Vector3(0,6.52,-20.031),Vector3(0,6.52,-12.264),48.)
	var captions=[
		"Look for the staff in the left panel.",
		"The centre panel stops above the arched door.",
		"Crescents follow the arch of the centre panel.",
		"A row of figures descends towards a planet.",
		"A long winding form rises towards the tablets.",
		"Two small figures join hands low in the centre panel.",
		"Rays fan out from the upper right towards a crescent.",
		"A gateway on the left faces a head on the right."
	]
	for i in 8:
		var bay=i/2
		var side=-1. if i%2==0 else 1.
		var theta=deg_to_rad([23.325,46.075,67.725,89.35][bay])*side
		var radius=Hall.LARGE*cos(deg_to_rad([11.875,10.875,10.775,10.85][bay]))
		var axis=Vector3(sin(theta),0,cos(theta))
		var at=Hall.AUDIENCE+axis*radius+Vector3.UP*(3.67 if bay==0 else 3.83)
		var colour=["Green","Blue","Violet","Peach blossom"][bay]
		_add(colour+"   ·   "+("North" if side<0 else "South"),captions[i],at-axis*5.22,at,51. if bay==0 else 52.4)

func _paintings():
	_add("The two cupolas","Both murals were lost in the fire of 1922–23.",
		Vector3(0,.35,-50.74),Vector3(.01,14,-50.74),87.,1.698)
	_add("The large cupola","Twelve scenes circle the auditorium in reconstructed colour.",
		Vector3(0,.39,-40.5),Vector3(0,15.,-40.51),82.)
	_add("The eye and the ear","The western group rises above the organ.",
		Vector3(0,1.1,-40.5),Vector3(0,12.8,-35.02),45.)
	_add("North   ·   Lemuria","The Indian figure appears to the right in a red halo.",
		Vector3(0,2.01,-40.5),Vector3(-5.24,13.,-40.5),43.)
	_add("South   ·   Atlantis","The figure at the left belongs to the Persian scene.",
		Vector3(0,2.01,-40.5),Vector3(5.24,13.,-40.5),43.)
	_add("I   A   O","The three motifs lead down to the arch above the stage.",
		Vector3(0,1.1,-40.5),Vector3(0,12.5,-46.57),54.)
	_add("The small cupola","Six scenes repeat on either side of the stage.",
		Vector3(0,.421,-61.5),Vector3(0,15.,-62.991),68.)
	_add("The reader   ·   South","Red and gold surround an open book.",
		Vector3(0,4.17,-61.5),Vector3(4.31,13.,-63.21),37.)
	_add("The reader   ·   North","The same scene returns in violet and green.",
		Vector3(0,4.17,-61.5),Vector3(-4.31,13.,-63.21),37.)
	_add("Above the eastern niche","The raised hand echoes the sculpture below.",
		Vector3(.03,6.3,-60.5),Vector3(.05,13.86,-65.51),40.)

func _elm(title:String,note:String,eye:Vector3,aim:Vector3,span:float):
	_add(title,note,ELM+eye,ELM+aim,rad_to_deg(2.*atan(.5*span/eye.distance_to(aim))))

# https://goetheanum.ch/en/campus/permanent-exhibitions
# https://goetheanum.ch/en/news/menschheitsreprasentant
func _sculpture():
	_elm("The Representative of Humanity","Intended for this stage, never installed before the fire.",
		Vector3(.38,5.09,14.95),Vector3(.085,4.47,0),12.34)
	_elm("The central gesture","Edith Maryon and Rudolf Steiner began work in 1915.",
		Vector3(2.54,5.91,10.75),Vector3(.683,5.595,.673),5.85)
	_elm("The face","The two brows sit at different heights.",
		Vector3(-.217,6.419,3.344),Vector3(.533,6.498,.714),.891)
	_elm("In profile","The brow projects over the deeply set eye.",
		Vector3(-1.774,6.521,1.129),Vector3(.543,6.522,.788),.81)
	_elm("The raised left hand","Four fingers curl over the hollow of the palm.",
		Vector3(1.593,7.618,2.621),Vector3(1.302,7.283,.837),.535)
	_elm("The lowered right hand","The fingertips bend down beside the robe.",
		Vector3(.476,6.613,2.547),Vector3(.087,5.195,1.024),.539)
	_elm("The Spirit of World Humour","A face and two hands lean out over the figures at left.",
		Vector3(-2.551,7.612,6.321),Vector3(-1.335,8.374,.253),1.187)
	_elm("Lucifer and Ahriman","The two figures share a single sweeping curve.",
		Vector3(-2.54,5.426,8.281),Vector3(-.791,6.39,.232),4.16)
	_elm("Lucifer   ·   The rising figure","The ridges over the eyes meet the folds of the wings.",
		Vector3(-.397,7.861,3.73),Vector3(-.65,7.51,.084),.784)
	_elm("Ahriman   ·   The upturned face","A claw reaches past the cheek towards the wing.",
		Vector3(-.524,5.776,1.862),Vector3(-.958,5.637,.018),.903)
	_elm("The broken wing","A second Lucifer appears on the opposite side.",
		Vector3(5.431,5.721,7.305),Vector3(1.072,7.287,.18),4.18)
	_elm("The falling Lucifer","The inverted face hangs beside a clenched hand.",
		Vector3(1.738,6.592,3.819),Vector3(1.94,6.18,-.293),1.21)
	_elm("Ahriman in the rock","The lower figure crouches beneath a ledge.",
		Vector3(-.193,1.391,8.561),Vector3(-.041,1.722,.275),3.81)
	_elm("Under the ledge","The face tilts back above the raised shoulder.",
		Vector3(.153,2.781,2.13),Vector3(-.364,2.479,.103),.934)
	_elm("The lower recess","Look through the gaps between the fingers and the ribs.",
		Vector3(.163,1.345,3.371),Vector3(.076,1.456,.529),1.872)
	_elm("From below","The hand reaches up towards the painted cupola.",
		Vector3(1.334,1.211,3.301),Vector3(.564,6.052,.842),3.102)
	# Empty niche in GA 288, plate 62. The two views must stay registered.
	_before_fire=views.size()
	var position_on_stage=Vector3(-.81,2.979,17.57)
	var setting=Vector3(.076,5.94,0)
	_elm("Before the fire","The niche stood empty. Press D to compare.",
		position_on_stage,setting,17.11)
	_elm("The intended setting","The unfinished original survives at the second Goetheanum.",
		position_on_stage,setting,17.11)
