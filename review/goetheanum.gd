extends SceneTree
## Local visual review independent of the rest of the house.
## Pass output directory after -- followed by optional view names.
const Hall=preload("res://rooms/goetheanum.gd")
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
const VIEWS={
	"entry":[Vector3(.42,1.65,-.86),Vector3(-1.136,2.406,-10.85),62.],
	"model":[Vector3(-.48,1.976,-3.59),Vector3(-5.26,1.276,-6.62),44.],
	"study":[Vector3(1.11,1.676,-6.111),Vector3(7.744,2.167,-6.106),48.],
	"threshold":[Vector3(.88,1.65,-12.47),Vector3(-.2,3.169,-23.12),63.],
	"foyer":[Vector3(0,1.68,-17.18),Vector3(-.65,7.36,-37.24),69.],
	"overdoor":[Vector3(.13,1.71,-19.44),Vector3(.12,4.86,-23.91),65.],
	"hinge":[Vector3(.46,1.66,-21.637),Vector3(3.024,1.924,-23.543),68.],
	"inner":[Vector3(.295,1.6,-27.791),Vector3(.244,3.14,-17.856),72.],
	"west":[Vector3(1.117,1.65,-23.29),Vector3(0,4.719,-12.52),60.],
	"hall":[Vector3(0,1.539,-28.15),Vector3(0,5.82,-47.68),66.],
	"hall_side":[Vector3(-8.21,.921,-34.398),Vector3(1.73,4.527,-49.31),69.],
	"stage":[Vector3(-.25,-.222,-45.944),Vector3(0,4.433,-61.63),69.],
	"seats":[Vector3(-.4,.531,-36.297),Vector3(-3.17,-.445,-37.77),63.],
	"thrones":[Vector3(.82,.317,-65.341),Vector3(4.59,-.285,-68.197),65.],
	"east":[Vector3(.19,.32,-57.056),Vector3(.1,4.81,-70.77),66.],
	"organ":[Vector3(-1.49,.263,-42.007),Vector3(-.229,5.915,-27.11),62.],
	"green":[Vector3(-3.96,1.067,-33.021),Vector3(-6.261,4.73,-25.397),60.],
	"windows":[Vector3(-13.591,.728,-35.532),Vector3(-11.111,3.315,-28.417),67.],
	"cast":[Vector3(9.715,.935,-31.251),Vector3(13.246,-.78,-38.11),76.],
	"foot":[Vector3(7.147,.947,-35.957),Vector3(9.915,-.151,-33.511),62.],
	"arch":[Vector3(1.015,-.39,-51.775),Vector3(5.057,11.426,-53.206),73.],
	"backstage":[Vector3(.07,.34,-64.127),Vector3(-1.6,12.337,-52.67),66.],
	"aisle":[Vector3(14.117,.534,-40.431),Vector3(10.371,3.617,-30.11),65.],
	"column":[Vector3(3.741,1.127,-32.81),Vector3(7.164,8.73,-30.44),69.],
	"ceiling":[Vector3(-.19,.661,-39.87),Vector3(-.19,15.,-40.02),69.],
	"crossing":[Vector3(4.83,-.506,-49.377),Vector3(-6.8,4.22,-51.7),68.],
	"westwood":[Vector3(.15,.27,-40.84),Vector3(11.55,11.57,-38.22),58.],
	"eastwood":[Vector3(-.42,.34,-61.04),Vector3(-5.01,10.81,-68.13),63.],
	"curtain":[Vector3(-.32,.044,-43.039),Vector3(.04,11.927,-52.44),62.],
	"bay":[Vector3(.56,.39,-39.965),Vector3(10.658,12.25,-41.05),32.],
	"rise":[Vector3(-.064,1.091,-32.686),Vector3(.92,8.513,-49.87),69.],
	"niche":[Vector3(-.13,.354,-58.97),Vector3(-.045,8.03,-70.09),64.],
	"reverse":[Vector3(-1.72,.399,-60.44),Vector3(.43,5.11,-37.29),67.]
}

func _initialize():
	call_deferred("_test")

func _test():
	root.size=Vector2i(1112,656)
	var b=Build.new()
	root.add_child(b)
	current_scene=b
	b.init(58.,95.,33.)
	Interior.environment(b)
	var t=Time.get_ticks_msec()
	Hall.new().build(b)
	b.finish()
	print("Build ",Time.get_ticks_msec()-t," ms · ",b.seats.size()," seats · ",b.fixtures.size()," lights · ",b.shell.get_child_count()," bodies · ",b.get_child_count()," nodes")
	if not Hall.nav:
		quit(1)
		return
	for p in [Vector3(0,-1,-68),Vector3(11,0,-41),Vector3(-14,-2,-39),Vector3(-5,0,-19),Vector3(0,0,-6)]:
		print("Return path from ",p," ", Hall.egress(p))
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var cam=Camera3D.new()
	cam.far=100.
	cam.near=.045
	b.add_child(cam)
	var args=OS.get_cmdline_user_args()
	var dir=args[0] if args.size() else "user://"
	var views=VIEWS.duplicate()
	for zone in [0,1]:
		var bearings=[-13.55,13.55,35.2,56.95,78.5,100.2,122.95,144.9,215.1] if zone==0 else [52.3,73.2,93.7,115.,135.2,155.8,204.2]
		var prefix="plate_" if zone==0 else "minor_"
		var axis=Vector3(0,0,-40.5 if zone==0 else -61.5)
		for j in bearings.size()-1:
			var angle=deg_to_rad((bearings[j]+bearings[j+1])*.5)
			var v=Vector3(sin(angle),0,cos(angle))
			var position=axis+v*(4.68 if zone==0 else 2.431)+Vector3.UP*(8.985 if zone==0 else 8.568)
			var target=axis+v*(10.822 if zone==0 else 7.327)+Vector3.UP*(10.648+.166*j if zone==0 else 9.99)
			views[prefix+str(31+2*j if zone==0 else j+1)]=[position,target,61.8 if zone==0 else 65.2]
	views.plate_45=[Vector3(6.419,8.529,-44.196),Vector3(1.927,11.433,-54.738),69.]
	views.window_0=[Vector3(0,6.691,-20.031),Vector3(0,6.691,-12.264),46.2]
	for j in 8:
		var side=1. if (j%2) else -1.
		var a=deg_to_rad([23.325,46.075,67.725,89.35][j/2])*side
		var radius=16.75*cos(deg_to_rad(11.875 if j<2 else 10.875))
		var height=minf(0.,(radius*cos(a)-13.5)*.1)+2.43+(2.84 if j<2 else 2.64)
		var base=Vector3(0,height,-40.5)
		var v=Vector3(sin(a),0,cos(a))
		views["window_"+str(j+1)]=[base+v*10.645,base+v*radius,62.2]
	for j in 6:
		var a=deg_to_rad(Hall.TWELVE[j])
		var axis=Vector3(sin(a),0.,cos(a))
		var center=Vector3(0,.199,-61.5)
		views["throne_"+str(j+1)]=[center+axis*3.773,center+axis*7.654-Vector3.UP*.269,51.6]
	views.podium=[Vector3(0,.084,-51.134),Vector3(.12,.95,-29.21),74.]
	views.throne_group=[Vector3(-1.61,.335,-62.86),Vector3(6.461,.038,-61.121),47.7]
	views.throne_east=[Vector3(.063,.338,-62.331),Vector3(.122,.764,-71.259),62.]
	views.rostrum=[Vector3(0,-.23,-45.74),Vector3(0,-1.079,-50.26),42.1]
	views.speaker=[Vector3(-2.568,.274,-53.723),Vector3(.13,-.979,-50.043),55.9]
	views.lectern=[Vector3(3.15,-.468,-47.549),Vector3(0,-1.08,-50.22),62.1]
	for label in views:
		if args.size()>1 and not label in args:continue
		var shot=views[label]
		cam.position=shot[0]
		cam.look_at(shot[1])
		cam.fov=shot[2]
		for i in 7:await process_frame
		var im=root.get_texture().get_image()
		if im:
			im.save_png(dir.path_join("goetheanum_"+label+".png"))
			print("Captured ",label)
	quit()
