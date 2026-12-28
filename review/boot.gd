extends SceneTree
## Exercise the interactive loading path including the physical exterior and house controls.
func _initialize():
	call_deferred("run")
func run():
	var h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	var folder=OS.get_environment("TEMP").path_join("oam-03-work")
	DirAccess.make_dir_recursive_absolute(folder)
	var recording=true
	while not h.loaded:
		await process_frame
		if h.ui.loading_fraction>.48 and recording:
			root.get_texture().get_image().save_png(folder.path_join("loading.png"))
			recording=false
	if not h.site or h.site.parts.gardens.shell.get_child_count()<100 or h.site.parts.keynote.seats.size()!=4536:
		push_error("Incomplete building")
		quit(1)
		return
	for k in 22:await process_frame
	root.get_texture().get_image().save_png(folder.path_join("arrival_ui.png"))
	print("Interactive start, room registration, exterior loaded")
	quit()
