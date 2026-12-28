extends RefCounted
## Distant wooded ridges. Vertices are in metres and stay fixed as the visitor
## crosses between window bays. The colour of the haze follows the actual sun.
static func plant(b,z0:float,sign_z:float):
	var noise=FastNoiseLite.new()
	noise.seed=4273 if sign_z<0 else 11607
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=.026
	noise.fractal_octaves=5
	noise.fractal_gain=.473
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous=[]
	for iz in range(87):
		var z=z0+sign_z*iz*1.45
		var row=[]
		for ix in range(177):
			var x=(ix-88)*1.829
			var depth=iz/86.
			var rise=smoothstep(.024,.326,depth)
			var foothill=sin(x*.083+z*.117)+.54*sin(z*.214-x*.027)
			var h=-6.+rise*(14.41+depth*27.1+5.12*foothill+17.57*noise.get_noise_2d(x,z))
			h+=noise.get_noise_2d(x*3.21,z*3.21)*2.167
			mesh.set_color(Color(depth,clampf(noise.get_noise_2d(x*.83,z*.92)*.68+.5,0.,1.),rise))
			row.append(iz*177+ix)
			mesh.add_vertex(Vector3(x,h,z))
			if ix>0 and iz>0:
				var q=[previous[ix-1],row[ix-1],row[ix],previous[ix-1],row[ix],previous[ix]]
				if sign_z>0:q.reverse()
				for k in q:mesh.add_index(k)
		previous=row
	mesh.generate_normals()
	var distant=ShaderMaterial.new()
	distant.shader=preload("res://rooms/range.gdshader")
	b._place(mesh.commit(),distant,Basis.IDENTITY,Vector3.ZERO)
	b.set_meta("haze",distant)
