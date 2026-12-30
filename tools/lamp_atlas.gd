extends SceneTree
## Store linear attenuation, including long-view mip levels, without a second import.
func _initialize():
	var directory=OS.get_cmdline_user_args()[0]
	for field in OS.get_cmdline_user_args().slice(1):
		var volume=field=="sky"
		var format=Image.FORMAT_RGBA8 if volume else Image.FORMAT_L8
		var file=FileAccess.open(directory.path_join(field+(".rgba" if volume else ".l8")),FileAccess.READ)
		assert(file,"Missing lighting table")
		var w=file.get_32()
		var h=file.get_32()
		var image=Image.create_from_data(w,h,false,format,file.get_buffer(w*h*(4 if volume else 1)))
		file.close()
		assert(not image.is_empty())
		if not volume:assert(image.generate_mipmaps()==OK)
		var out="res://art/goetheanum_"+field+".res"
		var code=ResourceSaver.save(ImageTexture.create_from_image(image),out,ResourceSaver.FLAG_COMPRESS)
		print(out,"  ",image.get_size(),"  ",error_string(code))
		if code!=OK:
			quit(1)
			return
	quit()
