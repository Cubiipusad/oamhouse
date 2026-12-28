extends SceneTree
var h
var p
func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func frame(n=12):
	for j in n:await process_frame

func shot(id):
	await frame()
	root.get_texture().get_image().save_png("res://review/"+id+".png")
	var publish={"floor_path":"77 Inlay guide","map1":"78 Directory","device":"79 House controls"}
	if publish.has(id) and OS.get_cmdline_user_args().has("album"):
		root.get_texture().get_image().save_png("res://Current views/"+publish[id]+".png")
	print("capture ",id)

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	p=h.player
	await shot("game_start")
	for i in 4:
		h.ui.open("map")
		h.ui.plane=i
		await shot("map"+str(i))
	h.ui.open("phone")
	await shot("device")
	h.ui.open("help")
	await shot("guide")
	h.ui.open("lift",h.site.lifts[1])
	await shot("lift_panel")
	h.ui.open("")
	h.ui.welcome_time=0
	p.position=Vector3(-1.05,.02,7.47)
	p.rotation.y=.88
	p.pitch=-.39
	h.route.set_destination("library")
	await shot("floor_path")
	p.position=Vector3(-16.45,.02,.1)
	p.rotation.y=PI*.5
	p.pitch=-.19
	await shot("floor_path2")
	p.position=Vector3(0,.025,3.68)
	p.rotation.y=1.35
	p.pitch=-.218
	await shot("floor_path3")
	h.ui.department="treasury"
	h.ui.open("department")
	await shot("departments")
	h.ui.open("")
	h.route.set_destination("")
	h.ui.clean=true
	p.position=Vector3(1.34,.024,7.32)
	p.rotation.y=.18
	p.pitch=.045
	await shot("reception_day")
	p.position=Vector3(-.82,0,-13.95)
	p.rotation.y=-.106
	p.pitch=.114
	await shot("atrium_day")
	h.site.clock_hour=21.29
	await frame(90)
	await shot("atrium_night")
	p.position=Vector3(106,.068,-27.49)
	p.rotation.y=0
	p.pitch=0
	await frame(48)
	await shot("garden_night")
	h.site.clock_hour=14.2
	await frame(75)
	await shot("garden_day")
	h.ui.clean=false
	h.site.clock_hour=12.43
	p.position=Vector3(3.26,.04,-32.581)
	p.rotation.y=PI
	p.pitch=-.343
	h.route.set_destination("class")
	await shot("pool_path")
	p.position=Vector3(0,.023,12.824)
	p.rotation.y=PI
	p.pitch=.062
	h.route.set_destination("court")
	await shot("reverse_security")
	quit()
