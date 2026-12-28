extends SceneTree
## Capture two continuous, fixed-time views of the live wayfinding circuit.
## --windowed --audio-driver Dummy --fixed-fps 24 --script review/navigation_motion.gd -- <directory>
const Site=preload("res://campus.gd")
const Guide=preload("res://guidance.gd")
const Hall=preload("res://rooms/halls_routes.gd")
const FPS=24
const STEP=1./FPS
var site
var guide
var eye
var directory
var frame=0

func _initialize():call_deferred("record")

func _shot(points,steps:int,id:String,sky:float,look_distance:float=4.61):
	var path=Curve3D.new()
	for k in points.size():
		var p=points[k]
		var d=Vector3.ZERO
		if k>0 and k+1<points.size():
			var a=points[k-1]
			var b=points[k+1]
			d=(b-a).normalized()*minf(.63,minf(p.distance_to(a),p.distance_to(b))*.25)
		path.add_point(p,-d,d)
	site.clock_hour=sky
	guide.set_destination(id)
	var length=path.get_baked_length()
	var run=length-4.87
	var revision=-1
	for j in range(-16,steps):
		# Slow to a stop during the last second and hold to see the light
		# travelling through the threshold or the seat marker illuminate.
		var t=clampf(float(j)/(steps-1-FPS),0.,1.)
		var ease=1.-float(FPS)/(steps-1-FPS)
		if t>ease:t-=.5*pow(t-ease,2.)/(1.-ease)
		t/=lerpf(ease,1.,.5)
		var at=t*run
		var foot=path.sample_baked(at,true)
		eye.position=foot+Vector3.UP*1.661
		var ahead=path.sample_baked(at+look_distance,true)
		eye.look_at(ahead+Vector3.UP*.537)
		if j%2==0:site.cull(foot)
		for door in site.doors:
			if door.amount>0. or door.position.distance_squared_to(foot)<72.:
				door.update(STEP,foot,true)
		if j%2==0:site.update_environment(.242 if j<0 else STEP*2.,foot)
		guide.refresh(STEP,foot)
		guide.tick(STEP,foot)
		await process_frame
		if j<0:continue
		if revision<0:revision=guide.trail.changed
		if j%FPS==0:print(frame,"  ",site.plan.location(foot),"  ",guide.target,"  ",guide.trail.changed-revision," changes")
		var img=root.get_texture().get_image()
		if img.save_jpg(directory.path_join("%04d.jpg"%frame),.95)!=OK:
			quit(1)
			return
		frame+=1

func record():
	directory=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(directory)
	site=Site.new()
	root.add_child(site)
	current_scene=site
	site.assemble()
	site.paused_clock=true
	guide=Guide.new()
	root.add_child(guide)
	guide.attach(site)
	eye=Camera3D.new()
	root.add_child(eye)
	eye.near=.045
	eye.far=216.
	eye.fov=66.
	eye.current=true
	var gallery=[]
	for p in [[-11.57,-18.81],[-11.57,-13.18],[-10.68,-11.75],[-9.03,-11.56],[-3.53,-11.45],[-1.57,-11.44],[-.88,-10.017],[-.78,-3.43],[-.21,-1.41],[.11,2.38],[.21,7.21]]:
		gallery.append(Vector3(p[0],6.52,p[1]))
	await _shot(gallery,246,"lantern",13.15)
	var b=site.parts.keynote
	var deck=b.get_meta("theatre")
	deck.set_scene(0)
	deck.set_curtain(true)
	deck._curtain_frame(8.)
	deck._process(2.)
	var entrance=[]
	b.get_meta("seat_lights").mark(b.to_global(Hall.seat_position(28,11)))
	for p in [[9.71,52.28],[3.12,52.27],[1.25,51.84],[.481,50.24],[.16,43.82],[.1,40.58],[.24,34.23],[.304,29.087],[-.34,27.753],[-1.61,27.363],[-10.88,27.34],[-12.528,26.91],[-12.897,25.341],[-12.92,17.1],[-13.01,14.84],[-13.074,13.52],[-13.51,12.909],[-14.64,12.73],[-18.19,12.069]]:
		entrance.append(b.to_global(Vector3(p[0],Hall.floor_y(p[0],p[1]),p[1])))
	await _shot(entrance,462,"keynote/seat_28_11",17.46,4.33)
	print("Rendered ",frame," live inlay frames.")
	quit()
