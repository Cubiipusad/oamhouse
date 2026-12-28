extends SceneTree
## Check exterior instance envelopes before batching. Godot's headless
## renderer discards the final MultiMesh transforms. Check the builder
## inputs instead so this catches decorative intrusions without colliders.
const District=preload("res://district.gd")
const Build=preload("res://build.gd")
const Campus=preload("res://campus.gd")
var site
var count=0
var intrusions=0
var affected={}

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func _room_envelopes():
	# Inset past the jamb and sill returns. Atrium includes the upper
	# gallery. The entrance, scanner and rotunda share the public axis.
	var boxes={
		"atrium":AABB(Vector3(-13.74,.392,-36.126),Vector3(27.48,10.662,25.956)),
		"entrance":AABB(Vector3(-6.74,.392,18.26),Vector3(13.48,5.977,9.588)),
		"security":AABB(Vector3(-3.74,.392,9.918),Vector3(7.48,5.571,7.802)),
		"reception":AABB(Vector3(-9.74,.392,-9.74),Vector3(19.48,5.557,19.48))
	}
	for id in site.plan.rooms:
		var r=site.plan.rooms[id]
		var extent=r.size-Vector3(.52,.683,.52)
		var local=AABB(Vector3(-extent.x*.5,.392,-extent.z*.5),extent)
		boxes[id]=r.xf*local
	return boxes

func _occupies(id,p):
	if id=="reception":return Vector2(p.x,p.z).length()<9.74
	if id=="oio":
		if p.z<=17.5:return District.contains(id,p)
		if absf(p.x)>=7.:return absf(p.x)<16.24
		return p.z>=18.578 and p.z<=28.26
	return District.contains(id,p)

func _check(group,label):
	var boxes=_room_envelopes()
	for chunk in group.batch.values():
		var box=chunk[0].get_aabb()
		for tf in chunk[2]:
			var a:AABB=tf*box
			count+=1
			for id in boxes:
				if not a.intersects(boxes[id]):continue
				var cut=a.intersection(boxes[id])
				if not _occupies(id,cut.get_center()):continue
				var key=label+"  "+id
				affected[key]=affected.get(key,0)+1
				if affected[key]<10:print(key,"  ",a.get_center().snapped(Vector3.ONE*.001),"   ",a.size.snapped(Vector3.ONE*.001))
				intrusions+=1

func run():
	site=Campus.new()
	root.add_child(site)
	var south=Build.new().init(231.,181.,22.21)
	var wrap=Build.new().init(230.,180.,35.622)
	site.add_child(south)
	site.add_child(wrap)
	preload("res://rooms/court.gd").new().build(south)
	preload("res://rooms/perimeter.gd").new().build(wrap)
	_check(south,"Court")
	_check(wrap,"Perimeter")
	print("Exterior parts   ",count,"   overlaps   ",intrusions,"   affected rooms   ",affected)
	quit(1 if intrusions else 0)
