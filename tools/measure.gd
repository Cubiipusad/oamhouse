extends SceneTree
## Metric extents of the active layout, in horizontal X, Z and vertical Y.
## Run headless before tools/room_guide.cjs. Preserve the previous survey.
const Plan=preload("res://plan.gd")
func _initialize():
	var p=Plan.new()
	var built=[]
	for id in p.rooms:
		var room=p.rooms[id]
		var at=room.xf.origin
		var half=(room.xf.basis*room.size).abs()*.5
		var extent=[]
		for v in [at.x-half.x,at.z-half.z,at.x+half.x,at.z+half.z,at.y,at.y+room.size.y]:
			extent.append(snappedf(v,.01))
		built.append([id,p.title(id),room.level,extent,room.side,Plan.private(id)])
	var out={"levels":Plan.LEVELS,"names":Plan.NAMES,"lifts":Plan.LIFTS,"stations":Plan.YARDS,"rooms":built,"sites":Plan.Sites.ROOMS,"joined":Plan.Sites.JOINED}
	var dir="res://Edition 03/Space study"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var target=FileAccess.open(dir.path_join("current.json"),FileAccess.WRITE)
	target.store_string(JSON.stringify(out,"\t"))
	target.close()
	print("Measured ",built.size()," inhabited volumes, ",Plan.LIFTS.size()," lift shafts, ",Plan.YARDS.size()," platforms")
	quit()
