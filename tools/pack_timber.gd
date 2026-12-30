extends SceneTree
## Convert offline woodworking meshes, including their split normals, to a
## compact native resource. No tools or external data needed when playing.
func read_surface(path:String) -> ArrayMesh:
	var file=FileAccess.open(path,FileAccess.READ)
	assert(file!=null,path)
	var count=file.get_32()
	var index_count=file.get_32()
	assert(count>0 and index_count%3==0 and file.get_length()==8+count*48+index_count*4,path)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=file.get_buffer(count*12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL]=file.get_buffer(count*12).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV]=file.get_buffer(count*8).to_vector2_array()
	arrays[Mesh.ARRAY_COLOR]=file.get_buffer(count*16).to_color_array()
	arrays[Mesh.ARRAY_INDEX]=file.get_buffer(index_count*4).to_int32_array()
	var mesh=ArrayMesh.new()
	mesh.resource_name=path.get_file().get_basename()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()<2 or not args[1] in ["drums","group","beams","maquette","shields"]:
		printerr("Pass a source directory and drums, group, beams, maquette or shields")
		quit(1)
		return
	var folder=args[0]
	var kind=args[1]
	var parts=Resource.new()
	var total=0
	for filename in DirAccess.get_files_at(folder):
		if filename.get_extension()!="meshbin":continue
		var part=read_surface(folder.path_join(filename))
		parts.set_meta(filename.get_basename(),part)
		total+=part.surface_get_array_index_len(0)/3
	if total==0 or (kind=="drums" and parts.get_meta_list().size()!=20):
		printerr("Incomplete source geometry")
		quit(1)
		return
	if kind=="group":
		var image=Image.load_from_file(folder.path_join("elm.png"))
		if not parts.has_meta("close") or not parts.has_meta("distant") or image==null or image.is_empty():
			printerr("Missing elm or sculpture level of detail")
			quit(1)
			return
		image.convert(Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		# These are four independent scalar fields. Keep all four channels
		# at high precision so the fine grain doesn't turn into square blocks.
		var cut=ImageTexture.create_from_image(image)
		cut.resource_name="Elm · fibre and gouge"
		parts.set_meta("elm",cut)
	parts.resource_name="Goetheanum · "+kind
	var path="res://art/goetheanum_"+kind+".res"
	var err=ResourceSaver.save(parts,path,ResourceSaver.FLAG_COMPRESS)
	var check=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	if check==null or check.get_meta_list().size()!=parts.get_meta_list().size():err=FAILED
	print(path,"   ",parts.get_meta_list().size()," shapes   ",total," triangles   ",error_string(err))
	quit(err)
