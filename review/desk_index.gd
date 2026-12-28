extends SceneTree
func _initialize():call_deferred("inspect")
func inspect():
	root.set_meta("review",true)
	var h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	await h.building_ready
	var summary={}
	var f=FileAccess.open(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else "user://desk-index.txt",FileAccess.WRITE)
	for id in h.information.screens:
		var a=h.information.screens[id]
		var key=id.rsplit("/",true,1)[0]
		summary[key]=summary.get(key,0)+1
		f.store_line("%s %s %s %s   %s"%[id,a.position.snapped(Vector3.ONE*.01),a.basis.z.snapped(Vector3.ONE*.01),a.get_meta("face_size").snapped(Vector2.ONE*.001),a.global_position.snapped(Vector3.ONE*.01)])
	f.close()
	print(summary)
	quit()
