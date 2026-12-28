extends SceneTree
const Build = preload("res://build.gd")
const Interior = preload("res://interior.gd")
const Garden = preload("res://rooms/garden.gd")

func _initialize():
	call_deferred("preview")


func preview():
	var base = Node3D.new()
	root.add_child(base)
	current_scene = base
	var environment = Interior.environment(base)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-47, -36, 0)
	sun.light_energy = 1.2
	sun.light_color = Color("fff1de")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	base.add_child(sun)
	var cam = Camera3D.new()
	cam.fov = 71
	cam.near = 0.044
	base.add_child(cam)
	var b = Build.new()
	base.add_child(b)
	b.init(42, 43, 12)
	var kit = Garden.new()
	var args = OS.get_cmdline_user_args()
	if "trees" in args:
		b.box(Vector3(0,-0.15,-10),Vector3(60,0.3,50),"stone")
		for j in 5:
			var x = (j-2) * 6.25
			if j < 4:
				kit.tree(b, Vector3(x,0,-6.7), 6.4 if j != 2 else 4.6, j)
			else:
				kit._foliage(b, "thicket",Vector3(x,0,-6.7),Vector3.ONE*6.4,0)
			for k in 5:
				kit._foliage(b, ["azalea","grass","hedge","snowbell","grass"][k], Vector3(x+k-2,0,-2.2), Vector3.ONE,0)
	else:
		kit.build(b)
	b.finish()
	for inst in b.get_children():
		if inst is GeometryInstance3D:
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for spec in args:
		if spec == "trees":
			continue
		var pieces=spec.split(":")
		environment.ssil_enabled = not "nossil" in pieces[0]
		environment.ssr_enabled = not "nossr" in pieces[0]
		environment.ssao_enabled = not "noao" in pieces[0]
		sun.shadow_enabled = not "noshadow" in pieces[0]
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		root.msaa_3d = Viewport.MSAA_DISABLED if "noms" in pieces[0] else Viewport.MSAA_4X
		environment.glow_enabled = not "noglow" in pieces[0]
		var afterdark = pieces[0].begins_with("night")
		sun.light_energy = 0.026 if afterdark else 1.2
		environment.ambient_light_energy = 0.11 if afterdark else 0.34
		environment.sky.sky_material.sky_horizon_color = Color("102439") if afterdark else Color("e9eef2")
		environment.sky.sky_material.sky_top_color = Color("0b1428") if afterdark else Color("8cbee2")
		for fixture in b.fixtures:
			fixture[0].light_energy = fixture[1] * (1.0 if afterdark else 0.08)
		cam.position=Vector3(float(pieces[1]),float(pieces[2]),float(pieces[3]))
		cam.look_at(Vector3(float(pieces[4]),float(pieces[5]),float(pieces[6])))
		for j in 14: await process_frame
		var path = "res://review/collection_" + pieces[0] + ".png"
		root.get_texture().get_image().save_png(path)
		print(path, "  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " draws  ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," tris  ", Performance.get_monitor(Performance.TIME_FPS)," fps")
	quit()
