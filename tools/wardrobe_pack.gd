extends SceneTree
## Pack the authored surfaces and joint table into portable, compressed ArrayMeshes.
## godot --headless --script tools/wardrobe_pack.gd -- <temporary directory>

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Pass the temporary directory from wardrobe_cut.cjs")
		quit(2)
		return
	var root_dir="res://art/identity" if args.size()<2 else args[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	for i in 4:
		if not pack_one(args[0].path_join("device_%d.json"%i),root_dir.path_join("look_%d.res"%i)):
			quit(1)
			return
	quit()

func pack_one(file_name:String,to:String):
	var reader=JSON.new()
	if reader.parse(FileAccess.get_file_as_string(file_name))!=OK:
		push_error(reader.get_error_message())
		return false
	var data=reader.data
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var c=PackedColorArray()
	var surface=PackedVector2Array()
	var fibres=PackedVector2Array()
	var joints=PackedInt32Array()
	var influences=PackedFloat32Array()
	var points=PackedFloat32Array(data.p)
	var normals=PackedFloat32Array(data.n)
	var paint=PackedFloat32Array(data.cols)
	var opt=PackedFloat32Array(data.uv)
	var bind=PackedFloat32Array(data.weights)
	for i in int(points.size()/3):
		var j=i*3
		v.append(Vector3(points[j],points[j+1],-points[j+2])*.01)
		var normal=Vector3(normals[j],normals[j+1],-normals[j+2])
		n.append(normal.normalized() if normal.length_squared()>.0001 else Vector3.UP)
		c.append(Color(paint[j],paint[j+1],paint[j+2]))
		surface.append(Vector2(opt[i*2],opt[i*2+1]))
		fibres.append(Vector2(points[j]+points[j+2]*.43,points[j+1]+points[j+2]*.659))
		for h in 4:
			joints.append(int(bind[i*8+h*2]))
			influences.append(bind[i*8+h*2+1])
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_TEX_UV]=surface
	a[Mesh.ARRAY_TEX_UV2]=fibres
	a[Mesh.ARRAY_BONES]=joints
	a[Mesh.ARRAY_WEIGHTS]=influences
	a[Mesh.ARRAY_INDEX]=PackedInt32Array(data.indices)
	var mesh=ArrayMesh.new()
	mesh.resource_name=data.label
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_name(0,data.label)
	var rest=[]
	for row in data.bones:
		rest.append([row[0],int(row[1]),Vector3(row[2],row[3],-row[4])*.01])
	mesh.set_meta("rig",rest)
	print(data.label,"  ",v.size()," vertices, ",rest.size()," joints")
	return ResourceSaver.save(mesh,to,ResourceSaver.FLAG_COMPRESS)==OK
