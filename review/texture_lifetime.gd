extends SceneTree
## Reproduce the shutdown Texture RID count independently of character or
## display resources. Run with a graphical device, one case per process:
##   godot --script review/texture_lifetime.gd -- empty
##   godot --script review/texture_lifetime.gd -- probe
##   godot --script review/texture_lifetime.gd -- cycle
##   godot --script review/texture_lifetime.gd -- full [no_probes]
## Compare console output *after* the final line. The renderer finalizes
## after a normal quit, so an exit status alone cannot detect this warning.

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func frames(count):
	for i in count:await process_frame

func run():
	if DisplayServer.get_name()=="headless":
		print("Texture lifetime skipped. A rendering device is required.")
		quit()
		return
	var args=OS.get_cmdline_user_args()
	var scene=Node3D.new()
	root.add_child(scene)
	current_scene=scene
	if "full" in args:
		var site=load("res://campus.gd").new()
		scene.add_child(site)
		site.assemble()
		if "no_probes" in args:
			for node in site.find_children("*","ReflectionProbe",true,false):node.free()
	else:
		var box=MeshInstance3D.new()
		box.mesh=BoxMesh.new()
		scene.add_child(box)
	var camera=Camera3D.new()
	camera.position=Vector3(0,1.71,5)
	scene.add_child(camera)
	camera.look_at(Vector3.ZERO)
	await frames(30)
	print("Baseline texture bytes ",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	if "cycle" in args or "probe" in args:
		var rounds=10 if "cycle" in args else 1
		for n in rounds:
			var probe=ReflectionProbe.new()
			probe.enable_shadows=false
			scene.add_child(probe)
			await frames(24)
			probe.queue_free()
			await frames(8)
			print("After probe ",n+1," texture bytes ",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	scene.queue_free()
	await frames(10)
	print("Finished texture diagnostics for ",args)
	quit()
