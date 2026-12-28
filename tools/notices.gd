extends SceneTree
func _initialize():
	var f=FileAccess.open("res://Windows/Notices.txt",FileAccess.WRITE)
	f.store_line("OAM HOUSE")
	f.store_line("OAM mark supplied by the project owner.")
	f.store_line("Marble 01 from Poly Haven   https://polyhaven.com/a/marble_01   CC0")
	f.store_line("World map data from Natural Earth   https://www.naturalearthdata.com   Public domain")
	f.store_line("\nFIRST GOETHEANUM   /   WINDOW PLATES")
	f.store_line(FileAccess.get_file_as_string("res://art/goetheanum_windows/README.md"))
	f.store_line("\nJOST   /   SIL OPEN FONT LICENSE")
	f.store_line(FileAccess.get_file_as_string("res://art/Jost-OFL.txt"))
	f.store_line("\nGODOT ENGINE")
	f.store_line(Engine.get_license_text())
	f.store_line("\nThird-party software in Godot")
	for c in Engine.get_copyright_info():
		f.store_line("\n"+c.name)
		for p in c.parts:
			for r in p.copyright:f.store_line("    "+r)
			f.store_line("    "+p.license)
	var licenses=Engine.get_license_info()
	for key in licenses:f.store_line("\n"+key+"\n"+licenses[key])
	f.close()
	quit()
