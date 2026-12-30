extends SceneTree
## Optical receivers in the actual curved recess, for tools/woodwork/sidelight.py
func _initialize():
	var a=preload("res://art/goetheanum_niche.res").surface_get_arrays(0)
	var file=FileAccess.open(OS.get_cmdline_user_args()[0].path_join("niche.bin"),FileAccess.WRITE)
	file.store_32(a[Mesh.ARRAY_VERTEX].size())
	file.store_buffer(a[Mesh.ARRAY_VERTEX].to_byte_array())
	file.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array())
	file.close()
	quit()
