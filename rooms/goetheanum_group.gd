extends RefCounted
## The planned position of the elm sculpture by Rudolf Steiner and Edith
## Maryon. The surviving sculpture was never installed before the fire.
const GROUP=preload("res://art/goetheanum_group.res")
const ELM=preload("res://rooms/goetheanum_elm.gdshader")
const CENTRE_Z=-69.31
const RISE=.107
const SWITCH=18.5

func build(b,m,level):
	var g=b.group(Vector3(0,level,CENTRE_Z))
	var elm=ShaderMaterial.new()
	elm.shader=ELM
	elm.set_shader_parameter("elm",GROUP.get_meta("elm"))
	# Both levels share the same origin and material coordinates. One draw,
	# even at arm's length. A tiny hysteresis band keeps the switch stable.
	for near in [false,true]:
		var piece=MeshInstance3D.new()
		piece.mesh=GROUP.get_meta("close" if near else "distant")
		piece.position=Vector3(0,RISE,0)
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.material_override=elm
		piece.name="ElmStudy" if near else "ElmAuditorium"
		# The study camera alone can reveal the empty pre-fire recess.
		# See goetheanum_beam.gdshader for the corresponding cast shadow.
		piece.layers=1<<15
		if near:
			piece.visibility_range_end=SWITCH
			piece.visibility_range_end_margin=.45
		else:
			piece.visibility_range_begin=SWITCH
			piece.visibility_range_begin_margin=.45
		g.add_child(piece)
	# The small dark turntable in GA 288, plate 62. The rear corners of the
	# stock must be supported while leaving both eastern throne seats clear.
	g._place(_plinth(),m.dark,Basis.IDENTITY,Vector3.ZERO)

	g.collider(Vector3(.01,1.566,-.32),Vector3(4.643,3.14,3.186))
	g.collider(Vector3(.012,1.04,1.247),Vector3(3.944,2.121,.238))
	g.spot(Vector3(-4.38,10.74,5.714),Vector3(.18,5.161,.71),Color("ffe5cc"),6.87,14.56,24.)
	g.spot(Vector3(4.01,7.91,7.65),Vector3(-.53,3.33,.115),Color("f7f0ec"),3.12,15.68,24.4)

func _plinth():
	# Eased edge and short rebate, with normals broken on the underside.
	var steps=108
	var bands=[[.0,.952,.33],[.021,.952,.53],[.025,.996,.54],[.031,1.,.69],
		[.084,1.,.78],[.098,.996,.92],[.107,.987,.967],[.107,.86,.76],[.107,.51,.57],[.107,.0,.42]]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in bands.size():
		var row=bands[j]
		for i in steps:
			var a=TAU*float(i)/steps
			var x=cos(a)
			var z=sin(a)
			var p=Vector3(2.372*signf(x)*sqrt(absf(x))*row[1],row[0],1.819*signf(z)*sqrt(absf(z))*row[1])
			st.set_uv(Vector2(p.x,p.z+p.y))
			st.set_color(Color(row[2],row[2],row[2]))
			st.add_vertex(p)
			if j>0:
				var k=(j-1)*steps+i
				var d=(j-1)*steps+(i+1)%steps
				st.add_index(k)
				st.add_index(d)
				st.add_index(k+steps)
				if j<bands.size()-1:
					st.add_index(d)
					st.add_index(d+steps)
					st.add_index(k+steps)
	st.generate_normals()
	return st.commit()
