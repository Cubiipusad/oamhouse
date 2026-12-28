extends RefCounted
## Room entry point shared by the campus builder and the isolated review scenes.
const Chambers = preload("res://rooms/halls_chambers.gd")
const Keynote = preload("res://rooms/halls_keynote.gd")
const Rotunda = preload("res://rooms/halls_rotunda.gd")
const Court = preload("res://rooms/halls_court.gd")

func finishes(id: String) -> Array:
	return ["plaster", "carpet" if id == "keynote" else "tile", "plaster"]

func build(b,id: String):
	match id:
		"ceremony","sanctum": Chambers.new().build(b,id=="sanctum")
		"keynote": Keynote.new().build(b)
		"assembly": Rotunda.new().build(b)
		"council": Court.new().build(b)
