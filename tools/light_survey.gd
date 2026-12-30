extends SceneTree
## Measure the same finished geometry as the visitor sees, in station coordinates.
## The survey contains one copy of each mesh and all associated placements.
const Hall=preload("res://rooms/goetheanum.gd")
const Build=preload("res://build.gd")
var file:FileAccess
var count=0
var batches=0
var empty_niche=false

func _initialize():
	call_deferred("_measure")

func _measure():
	var b=Build.new()
	root.add_child(b)
	current_scene=b
	b.init(58.,95.,33.)
	Hall.new().build(b)
	var path=OS.get_cmdline_user_args()[0]
	empty_niche=OS.get_cmdline_user_args().has("empty_niche")
	file=FileAccess.open(path.path_join("survey.bin"),FileAccess.WRITE)
	assert(file)
	file.store_buffer(PackedFloat32Array([Hall.STAIR_START,Hall.STAIR_END,Hall.EAST_FLOOR,Hall.CROSS]).to_byte_array())
	for entry in b.batch.values():
		_write(entry[0],entry[1],entry[2])
	_individual(b,Transform3D.IDENTITY)
	file.store_32(0)
	file.close()
	print("Surveyed ",count," faces in ",batches," batches")
	quit()

func _individual(section,t):
	for child in section.get_children():
		if not child is Node3D:continue
		if empty_niche and child.name=="ElmStudy":continue
		if child is MeshInstance3D and child.mesh and child.name!="ElmAuditorium":
			_write(child.mesh,child.material_override,[t*child.transform])
		elif child.get_child_count()>0:
			_individual(child,t*child.transform)

func _write(mesh,material,instances):
	if material is BaseMaterial3D and material.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:return
	if material is ShaderMaterial:
		if material.shader.resource_path.get_file() in ["goetheanum_cast.gdshader","goetheanum_drape.gdshader"]:return
	var transforms=PackedVector3Array()
	for t in instances:
		transforms.append(t.basis.x)
		transforms.append(t.basis.y)
		transforms.append(t.basis.z)
		transforms.append(t.origin)
	for j in mesh.get_surface_count():
		var data=mesh.surface_get_arrays(j)
		if not data.size():continue
		var pts=data[Mesh.ARRAY_VERTEX]
		if not pts or pts.size()<3:continue
		var index=data[Mesh.ARRAY_INDEX]
		if not index:index=PackedInt32Array(range(pts.size()))
		file.store_32(instances.size())
		file.store_32(pts.size())
		file.store_32(index.size()/3)
		file.store_buffer(transforms.to_byte_array())
		file.store_buffer(pts.to_byte_array())
		file.store_buffer(index.to_byte_array())
		count+=instances.size()*index.size()/3
		batches+=1
