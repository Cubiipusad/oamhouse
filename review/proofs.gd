extends SceneTree
func _initialize():
	var names=DirAccess.get_files_at("res://Current views")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Current views/thumbs"))
	var n=0
	var page=Image.create(3*476,4*300,false,Image.FORMAT_RGB8)
	for f in names:
		if not f.ends_with(".png"):continue
		var shot=Image.load_from_file("res://Current views/"+f)
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(768,480,Image.INTERPOLATE_LANCZOS)
		shot.save_webp("res://Current views/thumbs/"+f.left(2)+".webp",true,.86)
		shot.resize(474,296,Image.INTERPOLATE_BILINEAR)
		page.blit_rect(shot,Rect2i(0,0,474,296),Vector2i(n%3*476,n%12/3*300))
		n+=1
		if n%12==0:
			page.save_jpg("res://review/sheet%d.jpg"%int(n/12),.87)
			page.fill(Color.BLACK)
	if n%12!=0:page.save_jpg("res://review/sheet%d.jpg"%int(1+n/12),.87)
	print("Read ",n," photographs")
	quit()
