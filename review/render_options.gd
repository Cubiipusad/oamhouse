extends SceneTree
func _initialize():
	for p in ProjectSettings.get_property_list():
		var k=p.name
		if "reflection_atlas" in k or "reflection_probe" in k or "ssr/" in k:
			print(k,"=",ProjectSettings.get_setting(k))
	var l=DirectionalLight3D.new()
	for p in l.get_property_list():
		if "mask" in p.name:print(p.name,"=",l.get(p.name))
	l.free()
	quit()
