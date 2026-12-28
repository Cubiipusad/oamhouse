extends SceneTree
const B=preload("res://build.gd")
func _initialize():
	var b=B.new()
	root.add_child(b)
	b.init(7,5,4)
	for face in ["West waiting salon","The Watch","PUBLIC AFFAIRS","WEARD’s office","Keynote hall"]:
		b.letters(Vector3.ZERO,face,.155,3)
		print(face," ",b.batch.size())
	b.finish()
	print("Valid letterforms ",B.cache.cast_sign_type.glyphs.size())
	quit()
