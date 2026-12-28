extends SceneTree
## Matching low-level and walk-height views of the guide with and without power.
## Run with --script review/navigation_views.gd -- <output_directory> <label> [pose name ...]
const Site=preload("res://campus.gd")
const Nav=preload("res://guidance.gd")
const P=preload("res://plan.gd")

func _initialize():call_deferred("run")

func run():
	var a=OS.get_cmdline_user_args()
	if a.size()<2:
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(a[0])
	var s=Site.new()
	root.add_child(s)
	s.assemble()
	var guide=Nav.new()
	root.add_child(guide)
	guide.attach(s)
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.fov=68.
	camera.near=.032
	camera.current=true
	s.clock_hour=13
	s.paused_clock=true
	var poses=[
		["reception","",Vector3(-1.07,0,8.02),1.68,Vector3(-4.,.48,1.6),"library"],
		["circle","",Vector3(-4.,0,7.45),.195,Vector3(-7.57,.119,2.04),"library"],
		["hall","",Vector3(-27.,0,.04),1.663,Vector3(-35.,.235,-1.98),"library"],
		["hallLow","",Vector3(-31.,0,-1.07),.184,Vector3(-35.,.126,-1.37),"library"],
		["lift","",Vector3(-19.75,0,-.53),1.672,Vector3(-14.91,.186,1.56),"office"],
		["office","office",Vector3(.166,0,10.157),1.646,Vector3(-.417,.29,4.),"atlas"],
		["officeLow","office",Vector3(-.41,0,6.097),.38,Vector3(-.31,.08,2.9),"atlas"],
		["treasury","treasury",Vector3(.17,0,12.4),1.633,Vector3(-.26,.25,4.04),"treasury/3"],
		["relations","relations",Vector3(-.17,0,14.41),1.644,Vector3(.103,.251,5.802),"relations/2"],
		["prLow","relations",Vector3(.51,0,10.51),.19,Vector3(.27,.083,6.04),"relations/4"],
		["west","",Vector3(-73.35,0,-1.46),1.691,Vector3(-81.56,2.1,-1.62),"stairs/2"],
		["atrium","",Vector3(-10.8,0,-34.92),1.667,Vector3(-10.24,2.72,-25.61),"gallery"],
		["garden","",Vector3(P.STOPS[3]-1.1,-10.8,2.63),1.684,Vector3(P.STOPS[3]-.5,-5.43,-12.),"gardens"],
		["museum","",Vector3(P.STOPS[4]-.62,-10.8,3.042),.313,Vector3(P.STOPS[4]-.84,-7.31,-8.),"goetheanum"],
		["audience","keynote",Vector3(.78,0,43.448),1.626,Vector3(-.122,1.955,34.18),"keynote/seat_28_33"],
		["stage","keynote",Vector3(2.31,3.72,31.1),1.66,Vector3(13.06,7.6,31.5),"keynote/2"],
		["station","",Vector3(.18,-10.8,4.902),1.65,Vector3(0,-10.08,10.72),"goetheanum"],
		["cafe","",Vector3(-2.11,0,-15.2),1.66,Vector3(1.96,.31,-22.7),"tea"],
		["officeRing","office",Vector3(-.11,0,5),1.67,Vector3(2.,.06,1.5),"atlas"],
		["officeNear","office",Vector3(-.23,0,4.42),.37,Vector3(1.5,.06,1.9),"atlas"],
		["aisle","keynote",Vector3(.31,3.75,27),1.64,Vector3(0,2.1,20),"keynote/seat_12_35"],
		["booth","keynote",Vector3(-3.68,14.1,25.98),1.63,Vector3(-2.29,15.11,29.798),"keynote/2"]
	]
	for row in poses:
		if a.size()>2 and row[0] not in a.slice(2):continue
		var xf=s.parts[row[1]].global_transform if row[1]!="" else Transform3D.IDENTITY
		var p=xf*row[2]
		camera.position=p+Vector3.UP*row[3]
		camera.look_at(xf*row[4])
		s.cull(p)
		for door in s.doors:door.update(.87,p,true)
		for dim in [true,false]:
			guide.set_destination("" if dim else row[5])
			guide.refresh(.5,p)
			if not dim and guide.trail.visible:guide.trail._tick(.47)
			for i in 6:
				s.update_environment(.25,p)
				await process_frame
			var file=a[1]+"-"+row[0]+("-idle" if dim else "-on")+".png"
			if root.get_texture().get_image().save_png(a[0].path_join(file))!=OK:
				quit(1)
				return
		print("Captured ",row[0]," in ",s.plan.location(p))
	quit()
