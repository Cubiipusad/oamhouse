extends "res://tools/wardrobe_pack.gd"
## Reuse the house packer, normal conversion and joint schema.

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Pass the temporary directory from wardrobe_folds.cjs")
		quit(2)
		return
	var folder="res://art/identity" if args.size()<2 else args[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for cut in ["fold", "gem"]:
		for i in 3:
			var id="%s_%d"%[cut,i]
			if not pack_one(args[0].path_join(id+".json"),folder.path_join(id+".res")):
				quit(1)
				return
	quit()
