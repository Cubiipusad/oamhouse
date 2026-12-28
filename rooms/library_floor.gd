extends RefCounted
## The reader bays are carpet islands set flush into Crema stone.
## Five contiguous surfaces share the same edges, including every radius.
## No overlaid guide rails, carpets or luminous bars cross the walking line.
const Y=Vector3.UP

static func _edge(x:float,z:float,r:float):
	var points=PackedVector3Array()
	for k in 4:
		var centre=Vector3(x if k in [0,3] else -x,0,z if k<2 else -z)
		for j in range(17):
			var a=(k+j/16.)*PI*.5
			points.append(centre+Vector3(cos(a),0,sin(a))*r)
	return points

static func _face(st,a,b,c):
	if a.is_equal_approx(b) or b.is_equal_approx(c) or c.is_equal_approx(a):return
	for p in ([a,b,c] if (b-a).cross(c-a).y<0. else [a,c,b]):
		st.set_normal(Y)
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)

static func lay(b):
	var stone=b.mat("tile").duplicate()
	stone.roughness=.244
	stone.metallic_specular=.56
	var pile=b.mat("carpet").duplicate()
	pile.albedo_color=Color(1.09,1.131,1.218)
	pile.uv1_scale=Vector3.ONE*.575
	var saddle=pile.duplicate()
	saddle.albedo_color=Color(.817,.833,.878)
	var metal=b.mat("brass").duplicate()
	metal.roughness=.312
	var half_width=3.36
	var rectangle=_edge(half_width,b.d*.5+.06,0.)
	for j in rectangle.size():
		if rectangle[j].x>0.:rectangle[j].x=(b.w+.12)*.5-half_width
	var edges=[rectangle]
	for radius in [.716,.694,.61,.598,.49]:
		edges.append(_edge(1.28,3.882,radius))
	var palette=[stone,metal,stone,metal,saddle,pile]
	for layer in palette.size():
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim=edges[layer]
		for j in rim.size():
			var k=(j+1)%rim.size()
			if layer==edges.size()-1:
				_face(st,rim[j],rim[k],Vector3.ZERO)
			else:
				var inner=edges[layer+1]
				_face(st,rim[j],rim[k],inner[k])
				_face(st,rim[j],inner[k],inner[j])
		st.index()
		var mesh=st.commit()
		for side in [-1,1]:b._place(mesh,palette[layer],Basis(Vector3.UP,0 if side>0 else PI),Vector3(side*half_width,0,0))
	b.collider(Vector3(0,-.11,0),Vector3(b.w+.12,.22,b.d+.12))
