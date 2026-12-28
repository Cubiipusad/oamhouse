extends SceneTree
## Run after tools/letterforms.py, passing the JSON in -- <path>.
func _initialize():
	var face=preload("res://typeface.gd").new()
	var data=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	face.pairs=data["pairs"]
	for symbol in data["glyphs"]:
		var line=data["glyphs"][symbol]
		var coords=line[1]
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0,coords.size(),9):
			var a=Vector3(coords[i],coords[i+1],coords[i+2])
			var b=Vector3(coords[i+3],coords[i+4],coords[i+5])
			var c=Vector3(coords[i+6],coords[i+7],coords[i+8])
			var n=(c-a).cross(b-a).normalized()
			if n.length_squared()<.9:continue
			st.set_normal(n)
			st.add_vertex(a)
			st.add_vertex(b)
			st.add_vertex(c)
		st.index()
		var mesh=st.commit()
		face.glyphs[symbol]=[mesh,line[0]]
	var err=ResourceSaver.save(face,"res://art/cast_letters.res",ResourceSaver.FLAG_COMPRESS)
	print("Cast ",face.glyphs.size()," glyphs. Result ",err)
	quit(err)
