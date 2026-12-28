extends SceneTree
## For decoder checks, supply an original four-second local .ogv calibration clip.
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
const Projector=preload("res://rooms/projection.gd")
var failures:=0
var gallery
var graphic:=false
var where="cinema"
var site={"parts":{},"power":{}}
var services={"broadcast":null}
var audio
var lights_tick=1.

class SilentBus:
	func gain():return 0.

func _initialize():
	graphic=DisplayServer.get_name()!="headless"
	if graphic:
		root.mode=Window.MODE_WINDOWED
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		root.content_scale_size=Vector2i(1120,675)
	call_deferred("_run")


func _process(dt):
	if gallery:gallery.tick(dt)
	return false


func check(value,title):
	if value:print("✓ ",title)
	else:
		failures+=1
		print("FAIL ",title)


func _frames(n):
	for i in n:await process_frame


func _view(label):
	if not graphic:return
	await _frames(7)
	root.get_texture().get_image().save_png(OS.get_user_data_dir().path_join("members_projection_"+label+".png"))


func _run():
	var scene=Node3D.new()
	root.add_child(scene)
	current_scene=scene
	Interior.environment(scene)
	var cinema=Build.new()
	scene.add_child(cinema)
	cinema.init(12.,15.76,4.6)
	preload("res://rooms/members.gd").new().build(cinema,"cinema")
	cinema.finish()
	site.parts.cinema=cinema
	audio=SilentBus.new()
	var relay=preload("res://rooms/broadcast.gd").new()
	scene.add_child(relay)
	services.broadcast=relay
	var camera=Camera3D.new()
	scene.add_child(camera)
	camera.position=Vector3(-1.24,1.648,-1.822)
	camera.look_at(Vector3(0,2.193,-7.24))
	camera.fov=52.
	gallery=Projector.new()
	scene.add_child(gallery)
	gallery.attach(self)
	await _frames(24)
	check(gallery.source=="slides" and gallery.index==0,"orientation deck")
	await _view("cover")
	for j in 5:
		gallery.action("next")
		check(gallery.index==posmod(j+1,5),"page "+str(j+1))
		await _frames(2)
		if j==2:await _view("lesson")
	gallery.action("prev")
	check(gallery.index==4,"previous wraps")
	gallery.action("dim")
	check(site.power.cinema<.25,"dim local room")
	gallery.action("dim")
	check(is_equal_approx(site.power.cinema,1.),"restore light")
	gallery.action("cinema/bright+")
	gallery.action("cinema/volume-")
	check(gallery.brightness>1. and gallery.volume<.32,"picture / audio")
	gallery.action("blank")
	check(gallery.screen.get_shader_parameter("house_cue")==4,"blackout")
	gallery.action("blank")
	check(gallery.source=="slides","restore page")
	gallery.action("live")
	check(gallery.wants_live(),"request relay")
	relay.output=SubViewport.new()
	relay.add_child(relay.output)
	relay.output.size=Vector2i(32,18)
	relay.enabled=true
	await _frames(3)
	check(gallery._feed==relay.output.get_texture(),"live texture")
	where="reception"
	check(not gallery.wants_live(),"release live relay on exit")
	where="cinema"
	gallery.action("slides")
	check(not gallery.load_file("res://project.godot") and gallery.source=="slides","unrelated file ignored")
	var args=OS.get_cmdline_user_args()
	if args.size()>0:
		check(gallery.load_file(args[0]),"Theora open")
		await _frames(46)
		check(gallery.playing and gallery._feed!=null and gallery._feed.get_width()>0,"decoded movie texture")
		await _view("film")
		var t=float(gallery.player.stream_position)
		gallery.action("pause")
		await _frames(32)
		check(gallery.paused and absf(gallery.player.stream_position-t)<.11,"transport pause")
		gallery.action("play")
		await _frames(32)
		check(gallery.playing and gallery.player.stream_position>t,"resume")
		gallery.action("slides")
		check(gallery.player.paused,"film silent behind deck")
		gallery.action("play")
		gallery.action("stop")
		check(not gallery.player.is_playing() and gallery.timecode=="00:00","stop")
		gallery.action("play")
		await _frames(271)
		check(not gallery.playing and gallery.status=="Finished","end cue")
	print("Projection failures ",failures)
	gallery=null
	quit(failures)
