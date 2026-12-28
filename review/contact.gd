extends SceneTree
## Three positions per cut for the motion review. Pass the proof directory as the first user argument.
func _initialize():
	var args=OS.get_cmdline_user_args()
	var path=args[0]
	var shots={}
	var files=DirAccess.get_files_at(path)
	files.sort()
	for n in files:
		if not n.ends_with(".jpg") or n.count("_")!=1:continue
		var key=n.left(2)
		if not key.is_valid_int():continue
		if not shots.has(key):shots[key]=[]
		shots[key].append(n)
	var count=0
	var page=Image.create(1116,5*211,false,Image.FORMAT_RGB8)
	for key in shots:
		var seq=shots[key]
		var versions = seq if key!="00" else [seq[2],seq[seq.size()/2],seq[-2]]
		for j in mini(3,versions.size()):
			var shot=Image.load_from_file(path.path_join(versions[j]))
			shot.convert(Image.FORMAT_RGB8)
			shot.resize(370,208,Image.INTERPOLATE_BILINEAR)
			page.blit_rect(shot,Rect2i(0,0,370,208),Vector2i(j*372,count%5*211))
		count+=1
		if count%5==0:
			page.save_jpg(path.path_join("contact-%02d.jpg"%int(count/5)),.89)
			page.fill(Color.BLACK)
	if count%5!=0:page.save_jpg(path.path_join("contact-%02d.jpg"%int(1+count/5)),.89)
	print("Reviewed ",count," camera cuts")
	quit()
