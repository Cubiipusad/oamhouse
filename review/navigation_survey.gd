extends SceneTree
## This test checks every permanent route branch independently of the chosen destination.
const Network=preload("res://inlay_network.gd")
const Campus=preload("res://campus.gd")
var blockers={}
var checks=0
var s
var owners={}
func _initialize():
	root.set_meta("review",true)
	call_deferred("start")
func start():
	s=Campus.new()
	root.add_child(s)
	s.assemble()
	var floor=Network.new()
	floor.install(s.plan)
	print("Floor plan: %d segments, %d platform approaches, %d destinations"%[floor.edges.size(),floor.docking_spans.size(),floor.destinations.size()])
	for id in s.parts:owners[s.parts[id].shell]=id
	for i in s.train.platform.size():owners[s.train.platform[i].shell]="platform%d"%i
	for i in 3:await physics_frame
	var query=PhysicsShapeQueryParameters3D.new()
	var body=CapsuleShape3D.new()
	body.radius=.318
	body.height=1.765
	query.shape=body
	var space=s.get_world_3d().direct_space_state
	var segments=floor.edges.duplicate()
	for edge in floor.docking_spans:
		if not edge.has("a"):segments.append(edge)
	for edge in segments:
		if edge.zone in ["lift","train"]:continue
		var line=edge.line
		for i in range(1,line.size()):
			var a=line[i-1]
			var b=line[i]
			var count=maxi(1,ceili(a.distance_to(b)/.097))
			for j in range(count+1):
				var p=a.lerp(b,float(j)/count)
				query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(1.054 if edge.steps else .958))
				checks+=1
				for item in space.intersect_shape(query,10):
					if item.collider not in owners:continue
					var room=owners[item.collider]
					var key=room+"/"+str(item.shape)
					if key in blockers:continue
					var block=item.collider.get_child(item.shape)
					blockers[key]=1
					var section=floor.labels[edge.a]+" to "+floor.labels[edge.b] if edge.has("a") else edge.zone+" boarding"
					print("BLOCKED ",key," (",section,") at ",item.collider.to_local(p)," by ",block.position)
	print("Navigation surveyed ",checks," places, ",blockers.size()," affected shapes.")
	quit(0 if blockers.is_empty() else 1)
