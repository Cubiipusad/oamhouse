extends SceneTree
## Check actual exterior foliage against furnished volumes in building coordinates.
## Use the same mesh and instance transform as rendering. The bounding box is
## just the broad phase so a high canopy can clear a low roof.
const P=preload("res://plan.gd")
const Nursery=preload("res://rooms/garden.gd")
const Campus=preload("res://campus.gd")
var volumes={}
var vertices={}
var count=0
var failed=0
var overlaps=0
func _initialize():call_deferred("test")

func check_tree(name_:String,mesh:Mesh,xf:Transform3D):
	count+=1
	var outer=xf*mesh.get_aabb()
	for id in volumes:
		var space=volumes[id]
		if not space.intersects(outer):continue
		overlaps+=1
		if not vertices.has(name_):
			var points=PackedVector3Array()
			for j in mesh.get_surface_count():
				points.append_array(mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
			vertices[name_]=points
		for point in vertices[name_]:
			var v=xf*point
			if space.has_point(v):
				print("Foliage inside ",id,"   ",name_,"  base ",xf.origin,"   vertex ",v)
				failed+=1
				break

func test():
	var blocks=Campus.new()
	root.add_child(blocks)
	for id in blocks.plan.rooms:
		var room=blocks.plan.rooms[id]
		var d=room.size
		volumes[id]=(room.xf*AABB(Vector3(-.5*d.x,0,-.5*d.z),d)).grow(-.084)
	volumes["entrance"]=AABB(Vector3(-7.0,.04,9.7),Vector3(14.,6.29,18.39))
	volumes["atrium"]=AABB(Vector3(-13.939,.04,-36.929),Vector3(27.878,11.24,26.833))
	volumes["stairs"]=AABB(Vector3(-87.3,-10.7,-3.137),Vector3(15.,27.1,6.273))
	volumes["museum"]=AABB(Vector3(213.05,.04,-69.643),Vector3(57.9,32.8,94.64))
	for n in 4:volumes["corridor "+str(n)]=AABB(Vector3(-71.991,P.LEVELS[n]+.04,-2.89),Vector3(157. if n==1 else 144.,4.51,5.78))
	var group=blocks._space("grounds",205,132,30.)
	preload("res://rooms/grounds.gd").new().build(group)
	var court=blocks._space("court",54.18,30.22,17.21)
	preload("res://rooms/court.gd").new().build(court)
	var garden=blocks._space("gardens",42,43,12,Transform3D(Basis.IDENTITY,Vector3(P.STOPS[3],0,-22.28)))
	Nursery.new().build(garden)
	for area in [group,court,garden]:
		for batch in area.batch.values():
			var key=Nursery.NURSERY.find_key(batch[0])
			if key==null:continue
			for t in batch[2]:check_tree(key,batch[0],area.global_transform*t)
	print(count," exterior instances   ",volumes.size()," occupied spaces   ",overlaps," box overlaps   ",failed," intrusions")
	quit(1 if failed or count<150 else 0)
