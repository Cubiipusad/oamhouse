extends SceneTree
## Pack the measured reliefs as native, indexed ArrayMesh resources.
## Generate the hall in tools/woodwork/architraves.py, the entrance in
## tools/goetheanum_carve.cjs or the platform in tools/goetheanum_fittings.cjs.
## Pass that tool’s output directory after --.
func _initialize():
	var root_dir=OS.get_cmdline_user_args()[0]
	var status=0
	for title in ["audience","stage","opening","niche","foyer","panel","rostrum","seat1","seat2","seat3","seat4","seat5","seat6"]:
		var path=root_dir.path_join("goetheanum_"+title+".meshbin")
		if not FileAccess.file_exists(path):continue
		var file=FileAccess.open(path,FileAccess.READ)
		var count=file.get_32()
		var index_count=file.get_32()
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=file.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL]=file.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV]=file.get_buffer(count*8).to_vector2_array()
		arrays[Mesh.ARRAY_COLOR]=file.get_buffer(count*16).to_color_array()
		arrays[Mesh.ARRAY_INDEX]=file.get_buffer(index_count*4).to_int32_array()
		assert(file.get_position()==file.get_length())
		for a in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
			for v in arrays[a]:assert(v.is_finite())
		assert(index_count%3==0)
		for i in arrays[Mesh.ARRAY_INDEX]:assert(i>=0 and i<count)
		var mesh=ArrayMesh.new()
		mesh.resource_name="Carved wood · "+title.capitalize()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var err=ResourceSaver.save(mesh,"res://art/goetheanum_"+title+".res",ResourceSaver.FLAG_COMPRESS)
		print(title,"  ",count," vertices  ",int(index_count/3)," faces  ",error_string(err))
		status+=err
	quit(status)
