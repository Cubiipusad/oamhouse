extends SceneTree
## An offline camera pass through the edition. The tour is excluded from the playable build.
const Campus=preload("res://campus.gd")
const Guide=preload("res://guidance.gd")
const Pilot=preload("res://player.gd")
const Build=preload("res://build.gd")
const CUTS=[
	# Location, title, room id, seconds, camera start/end, look-at start/end, field of view, hour.
	["G","Arrival court","",15.0,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,65.0,10.45],
	["G","Reception","",3.8,Vector3(-1.066,1.663,7.525),Vector3(-3.334,1.665,6.943),Vector3(-7.21,.11,1.754),Vector3(-12.2,.011,-.72),61,10.45],
	["G","Grand atrium","",4.0,Vector3(0,1.682,-14.06),Vector3(0,1.686,-21.018),Vector3(0,4.181,-34),Vector3(0,2.76,-32.4),65,10.45],
	["1","Upper gallery","",3.4,Vector3(5.434,8.151,-13.415),Vector3(1.445,8.151,-13.415),Vector3(.6,4.917,-29),Vector3(-1.3,3.673,-29),64,10.45],
	["G","East wing","",2.8,Vector3(8.993,1.675,.167),Vector3(15.427,1.676,.167),Vector3(28.01,2.107,.019),Vector3(34.4,2.22,.011),60,10.45],
	["G","Library","library",3.2,Vector3(.031,1.676,7.3),Vector3(.031,1.676,3.488),Vector3(.031,1.931,-5),Vector3(.031,1.799,-5),65,10.5],
	["G","Reading room","study",3.2,Vector3(-.56,1.667,7.587),Vector3(.664,1.667,4.475),Vector3(-1.114,1.252,-2.19),Vector3(.43,1.233,-2.47),63,10.5],
	["G","Ceremonial hall","ceremony",3.8,Vector3(0,1.713,11.136),Vector3(-1.81,1.713,8.323),Vector3(0,2.443,-7),Vector3(.337,2.733,-7),65,10.5],
	["G","Keynote hall","keynote",3.4,Vector3(0,3.569,15.493),Vector3(0,3.424,11.739),Vector3(0,3.96,-17),Vector3(0,3.512,-17),55,10.5],
	["G","612 seats","keynote",2.8,Vector3(-2.755,2.6,-14.899),Vector3(.407,2.614,-15.152),Vector3(1,3.767,9),Vector3(1.377,3.484,9),59,10.5],
	["1","Public Affairs","relations",3.0,Vector3(-.522,1.68,11.893),Vector3(-.09,1.68,9.65),Vector3(6.4,1.594,6.87),Vector3(.66,1.664,-2.4),61,10.5],
	["2","The Watch","",3.2,Vector3(13.592,13.6,1.12),Vector3(6.908,13.601,.368),Vector3(0,13.979,-1.11),Vector3(-7,13.99,-.49),63,10.5],
	["2","Principal’s office","office",5.4,Vector3(0,1.674,8.9),Vector3(0,1.675,1.689),Vector3(0,1.81,3.42),Vector3(0,2.392,-7),65,10.5],
	["2","Private residence","apartment",2.9,Vector3(-2.31,1.672,6.82),Vector3(-1.165,1.672,5.07),Vector3(.693,1.49,-1.0),Vector3(2.498,1.308,-1),63,10.5],
	["2","World Table","atlas",5.2,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,66,10.5],
	["2","Boardroom","board",2.8,Vector3(-3.411,1.679,5.321),Vector3(-2.91,1.682,3.18),Vector3(1.79,1.53,-4.09),Vector3(.42,1.847,-5.109),61,10.5],
	["2","Council chamber","council",2.8,Vector3(-1.444,1.726,3.366),Vector3(.285,1.743,3.116),Vector3(0,2.337,-7.7),Vector3(0,2.288,-7.457),68,10.5],
	["2","Private temple","sanctum",3.2,Vector3(0,1.692,7.44),Vector3(-1.474,1.692,5.557),Vector3(0,1.938,-5.592),Vector3(0,1.432,-5.592),64,10.5],
	["B","Circular assembly","assembly",3.5,Vector3(0,1.684,10.416),Vector3(0,1.684,5.483),Vector3(0,3.287,0),Vector3(0,1.512,0),69,10.84],
	["B","Data centre","data",2.6,Vector3(0,1.664,7.47),Vector3(0,1.664,3.967),Vector3(0,1.966,-5.086),Vector3(0,1.711,-5.086),61,10.84],
	["B","Garden Line","",2.6,Vector3(0,-9.124,3.968),Vector3(0,-9.124,8.743),Vector3(0,-8.998,12.74),Vector3(0,-9.283,12.74),62,10.84],
	["B","Eastbound desk","",6.6,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,65,10.84],
	["OUTSIDE","Sculpture gardens","gardens",3.5,Vector3(0,1.677,-2.949),Vector3(-.47,1.677,-10.17),Vector3(0,1.783,-23.76),Vector3(.13,1.701,-23.76),61,11.18],
	["OUTSIDE","Garden pavilion","gardens",3.6,Vector3(5.23,1.671,-20.7),Vector3(4.177,1.671,-23.069),Vector3(-1.18,1.608,-34.41),Vector3(.8,1.932,-34.41),59,15.03],
	["OUTSIDE","After dusk","gardens",3.2,Vector3(-2.021,1.665,-10.641),Vector3(.415,1.665,-12.348),Vector3(.788,1.735,-28.646),Vector3(.902,1.747,-25.42),60,21.24],
	["G","Grand atrium","",4.7,Vector3(3.786,1.676,-18.331),Vector3(.471,1.683,-24.633),Vector3(-1.41,3.009,-32.68),Vector3(0,2.525,-32.418),61,21.24]
]

class Caption:
	extends Control
	var main:Font
	var small:Font
	var tone:GradientTexture2D
	var phrase=""
	var category=""
	var alpha=0.0
	var fade=0.0
	func _ready():
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		main=SystemFont.new()
		main.font_names=PackedStringArray(["Segoe UI","Inter","Noto Sans"])
		main.font_weight=505
		small=Build.font()
		var shading=Gradient.new()
		shading.colors=PackedColorArray([Color(0,0,0,0),Color(.022,.046,.054,.255),Color(.009,.022,.028,.737)])
		shading.offsets=PackedFloat32Array([0,.409,1.0])
		tone=GradientTexture2D.new()
		tone.gradient=shading
		tone.fill_from=Vector2(.5,0)
		tone.fill_to=Vector2(.5,1)
	func _draw():
		var s=size.x/1440.
		var x=size.x*.045
		if alpha>.005:
			draw_texture_rect(tone,Rect2(0,size.y-183*s,size.x,183*s),false,Color(1,1,1,alpha))
			draw_string(small,Vector2(x,size.y-84*s),category,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(14*s),Color(1,.888,.703,alpha))
			draw_string(main,Vector2(x-1,size.y-43*s),phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(31*s),Color(1,1,1,alpha))
		if fade>.001:draw_rect(Rect2(Vector2.ZERO,size),Color(.035,.052,.066,fade))

var site
var cam
var card
var guide
var pilot
var readout=""
var total=0
var fps=30
var proof=false
var path
var wanted=PackedStringArray()
var office_door

func _initialize():
	call_deferred("run")

func _key(pressed:bool):
	var e=InputEventKey.new()
	e.physical_keycode=KEY_W
	e.keycode=KEY_W
	e.pressed=pressed
	Input.parse_input_event(e)

func _pose(i,shot,t,u):
	var p=shot[4].lerp(shot[5],u)
	var at=shot[6].lerp(shot[7],u)
	if i==0:
		var z=43.32-4.19*t
		if t>6.4:
			var slow=clampf(t-6.4,0,1.2)
			z=16.504-4.19*slow+1.675*slow*slow
			z-=.17*clampf(t-7.6,0,3.34)
		if t>10.94:z=13.32-6.267*smoothstep(10.94,14.78,t)
		p=Vector3(0,1.665,z)
		var rise=.149-.053*smoothstep(.1,3.702,t)+.113*smoothstep(4.62,7.86,t)-.111*smoothstep(10.78,14.069,t)
		at=p+Vector3(0,rise,-1.0)
	elif i==14:
		var a=lerpf(.222,-.799,u)
		var r=lerpf(6.611,5.27,u)
		p=Vector3(sin(a)*r,1.668+.362*u,cos(a)*r)
		at=Vector3(-.27,lerpf(2.292,.896,u),.075)
	elif i==21:
		p=pilot.position+Vector3(0,1.661,0)
		at=p+Vector3(2.084,lerpf(-.493,-.213,u),-.026)
	if shot[2]!="":
		var xf=site.parts[shot[2]].transform
		p=xf*p
		at=xf*at
	cam.fov=shot[8]
	cam.position=p
	cam.look_at(at)

func _caption(i,t,shot):
	var label=shot[1]
	var frac=t
	var end=shot[3]-t
	if i==0:
		if t<4.479:
			label="OAM House"
			end=4.479-t
		elif t<11.597:
			label="Security"
			frac=t-4.479
			end=11.597-t
		else:
			label="Reception"
			frac=t-11.597
	elif i==1:label="Floor guidance"
	card.phrase=label
	card.category="E D I T I O N     0 2" if i==0 and t<4.479 else ("O A M    /    G A R D E N S" if shot[0]=="OUTSIDE" else "O A M    /    L E V E L     "+shot[0])
	card.alpha=minf(smoothstep(.064,.391,frac),smoothstep(.025,.342,end))
	card.fade=0.
	if i==0:card.fade=1.-smoothstep(.033,.678,t)
	if i==CUTS.size()-1:card.fade=1.-smoothstep(.035,1.06,end)
	card.queue_redraw()

func _update(i,shot,t,u,first=false):
	var dt=1./fps if not first else .0
	if i==21 and not first:site.train.tick(dt,pilot,true)
	_pose(i,shot,t,u)
	var p=cam.position-Vector3.UP*1.664
	site.clock_hour=shot[9]
	site.cull(p)
	site.update_environment(1.0 if first else dt,p)
	if i==0:site.scan(dt,p)
	if i==1 and not first:guide.refresh(.3,p)
	if i==12 and t>.377 and not office_door.target:office_door.toggle(true)
	for door in site.doors:
		door.update(1.0 if first else dt,p,true)
	_caption(i,t,shot)

func run():
	var args=OS.get_cmdline_user_args()
	path=OS.get_user_data_dir().path_join("tour")
	if args.size()>0:path=args[0]
	if args.size()>1 and args[1]=="proof":
		proof=true
		fps=6
	if args.size()>2:wanted=args.slice(2)
	if DirAccess.make_dir_recursive_absolute(path)!=OK:
		push_error("Could not prepare output")
		quit(1)
		return
	site=Campus.new()
	root.add_child(site)
	current_scene=site
	site.assemble()
	site.paused_clock=true
	guide=Guide.new()
	root.add_child(guide)
	guide.attach(site)
	pilot=Pilot.new()
	root.add_child(pilot)
	cam=Camera3D.new()
	cam.near=.045
	cam.far=224.0
	root.add_child(cam)
	cam.current=true
	card=Caption.new()
	root.add_child(card)
	for door in site.doors:
		if door.title=="Private office":office_door=door
	for i in CUTS.size():
		var shot=CUTS[i]
		var count=roundi(shot[3]*fps)
		if wanted.size()>0 and not str(i) in wanted:
			total+=count
			continue
		if i==1:guide.set_destination("library")
		else:guide.set_destination("")
		if i==21:
			pilot.position=Vector3(2.413,-10.8,12.772)
			site.train.take_controls(pilot,1)
			_key(true)
		_update(i,shot,0.,0.,true)
		for k in (17 if i<=2 else 6):await process_frame
		print("Shot ",i,"   ",shot[1],"   ",total," - ",total+count-1)
		for frame in count:
			var t=float(frame)/fps
			var w=float(frame)/(count-1)
			var u=lerpf(w,smoothstep(.0,1.,w),.51)
			if i==21 and frame%10==0:_key(true)
			_update(i,shot,t,u)
			await process_frame
			if not proof or frame in [roundi(count*.16),roundi(count*.51),roundi(count*.87)] or (i==0 and frame%5==0):
				var index=("%02d_%03d"%[i,frame]) if proof else ("%06d"%total)
				var code=root.get_texture().get_image().save_jpg(path.path_join(index+".jpg"),.968 if not proof else .91)
				if code!=OK:
					push_error("Camera frame "+index+" did not save")
					quit(1)
					return
			total+=1
		if i==21:
			print("Car position ",site.train.car.position," pilot ",pilot.position," speed ",site.train.speed)
			_key(false)
	print("Tour frames ",total)
	quit()
