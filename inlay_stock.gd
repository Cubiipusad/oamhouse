extends MeshInstance3D
## A flush optical insert, including its metal edges. The idle material and the
## travelling pulse share the same surface. UV.y is the metre mark on the run.
const PROFILE=preload("res://rooms/guide_trim.gdshader")
const UP=Vector3.UP
const NAME="oam_inlay"
var begin:Vector3
var axis:Vector3
var bounds:AABB
var length:float
var radius:float
var ranges:Array[Vector4]=[]
var cues:Array[Vector2]=[]
var owned=0
var lens:ShaderMaterial
var source:StandardMaterial3D
var old_intensity=-1.

static func run(b,a:Vector3,c:Vector3,metal="bronze",glass="ivory",height=.004,width=.097,opening=.048,rise=0.):
	if a.distance_squared_to(c)<.00001:return
	var strip=load("res://inlay_stock.gd").new()
	strip._build(b,a,c,0.,metal,glass,height,width,opening,rise)

static func circle(b,p:Vector3,r:float,metal="brass",glass="ivory",height=.005,width=.098,opening=.048):
	var strip=load("res://inlay_stock.gd").new()
	strip._build(b,p,p,r,metal,glass,height,width,opening)

static func connect_thresholds(parts):
	# The gallery and the auditorium are continuations of the public aisles.
	# Each splice finishes against the edge of the long transverse extrusion.
	# Keep these in the building when there is no selected route.
	var network=load("res://inlay_network.gd")
	var lane=network.L+.0485
	var landing=network.F
	var turn=network.GALLERY_TURN
	var edge=network.GALLERY_X-turn
	var z=network.GALLERY_Z
	var bridge=parts.atrium
	run(bridge,Vector3(-edge,landing,z),Vector3(edge,landing,z))
	for side in [-1.,1.]:
		# Roll the two approaches into the transverse gallery without a
		# butt joint at the corner. No metalwork or light crosses a tread.
		var centre=Vector3(side*edge,landing,z-turn)
		var start=Vector3(side*network.GALLERY_X,landing,network.GALLERY_HEAD)
		run(bridge,start,Vector3(start.x,landing,z-turn))
		var bend=load("res://inlay_stock.gd").new()
		bend._build(bridge,centre,centre,turn,"bronze","ivory",.004,.097,.048,0.,-PI*.5 if side<0 else 0.,PI*.5)
		var x=side*network.L
		run(bridge,Vector3(x,landing,z+.0485),Vector3(x,landing,-10.635))
		run(bridge,Vector3(x,landing,-3.12),Vector3(x,landing,-lane),"chrome")
	var aisle=parts.keynote
	var start=aisle.d*.5
	var stop=aisle.to_local(Vector3(aisle.global_position.x,0.,lane))
	stop.x=0.
	# The carpet casting in the foyer stands 13 mm above the tile insert.
	# Bring it down to the promenade datum before the moving glass leaves.
	run(aisle,Vector3(0,0,49.723),Vector3(0,0,start),"brass","ivory",.017,.084,.042,-.013)
	run(aisle,Vector3(0,0,start),stop,"brass","ivory",.004,.084,.042)

func _build(space,a,b,r,metal,glass,height,width,opening,rise=0.,start_angle=0.,sweep=TAU):
	space.add_child(self)
	name="Inlaid lighting"
	add_to_group(NAME)
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var metal_mat=space.mat(metal)
	var centre=space.mat(glass)
	lens=ShaderMaterial.new()
	lens.shader=PROFILE
	lens.set_shader_parameter("rail",metal_mat.albedo_color)
	lens.set_shader_parameter("finish",metal_mat.roughness)
	lens.set_shader_parameter("centre_color",centre.albedo_color)
	lens.set_shader_parameter("half_width",opening*.5)
	material_override=lens
	if centre.emission_enabled:
		source=centre
		lens.set_shader_parameter("lit_color",source.emission)
		_sync()
		set_process(true)
	else:set_process(false)
	radius=r
	length=sweep*r if r>0 else a.distance_to(b)
	var n=ceili(length/.094) if r>0. else 1
	var normal=UP if r>0. else (b-a+UP*rise).cross(UP.cross(b-a)).normalized()
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A continuous cross-section with two fine eased edges on the metal.
	# No second surface sits over the light well.
	var h=width*.5
	var slot=opening*.5
	var profile=[
		Vector3(-h,-.00175,-.8),Vector3(-h+.00241,0.,-.087),
		Vector3(-slot-.00173,0.,.064),Vector3(-slot,-.00084,.48),
		Vector3(-slot+.0011,-.00084,0.),Vector3(slot-.0011,-.00084,0.),
		Vector3(slot,-.00084,-.48),Vector3(slot+.00173,0.,-.064),
		Vector3(h-.00241,0.,.087),Vector3(h,-.00175,.8)
	]
	var count=profile.size()
	var order=[0,count,1,1,count,count+1] if r>0 else [0,1,count,1,count+1,count]
	for i in range(n+1):
		var x=float(i)/n
		var angle=start_angle+x*sweep
		var side=Vector3(sin(angle),0.,cos(angle)) if r>0 else UP.cross(b-a).normalized()
		var p=(a+side*r if r>0 else a.lerp(b,x))+UP*(height+rise*x)
		for v in profile:
			st.set_normal((normal+side*v.z).normalized())
			st.set_uv(Vector2(v.x,length*x))
			st.add_vertex(p+side*v.x+UP*v.y)
		if i==0:continue
		for section in count-1:
			for j in order:st.add_index((i-1)*count+section+j)
	mesh=st.commit()
	# Use the same reference as the navigation graph even in rotated rooms.
	var basis_at_build=space.global_transform if space.is_inside_tree() else space.transform
	begin=basis_at_build*a
	axis=(basis_at_build.basis*(b-a)).normalized() if r==0. else Vector3.ZERO
	if r>0.:
		axis=(basis_at_build.basis*Vector3.BACK.rotated(UP,start_angle)).normalized()
		bounds=AABB(begin,Vector3.ZERO).grow(r+.031)
	else:bounds=AABB(begin,Vector3.ZERO).expand(basis_at_build*b).grow(.031)

func _process(_dt):
	if source and not is_equal_approx(old_intensity,source.emission_energy_multiplier):_sync()

func _sync():
	old_intensity=source.emission_energy_multiplier
	lens.set_shader_parameter("lit_energy",old_intensity)

func activate(s:float,t:float,remaining:float,amount:float,cue:Vector2):
	var slope=-amount/(t-s)
	var span=Vector4(minf(s,t),maxf(s,t),slope,remaining-s*slope)
	if ranges.size()>owned and cues[-1]==cue:
		var previous=ranges[-1]
		if absf(previous.z-span.z)<.01 and absf(previous.w-span.w)<.061 and maxf(previous.x,span.x)<minf(previous.y,span.y)+.04:
			previous.x=minf(previous.x,span.x)
			previous.y=maxf(previous.y,span.y)
			ranges[-1]=previous
			return true
	if ranges.size()>=32:return false
	ranges.append(span)
	cues.append(cue)
	return true

func measure(a:Vector3,b:Vector3,d:float):
	# Mapping only. A visitor claiming the path must not overwrite a previous
	# visitor's channel before the shared coverage is resolved.
	var pa=a-begin
	var pb=b-begin
	if radius>0:
		if absf(pa.y)>.026 or absf(pb.y)>.026 or absf(pa.length()-radius)>.012 or absf(pb.length()-radius)>.012:return null
		var angle=axis.signed_angle_to(pa,UP)
		var s=fposmod(angle,TAU)*radius
		var arc=pa.signed_angle_to(pb,UP)*radius
		if absf(arc)<.0001 or absf(arc)>d*1.02:return null
		if length<TAU*radius-.001:
			s=angle*radius
			if minf(s,s+arc)<-.001 or maxf(s,s+arc)>length+.001:return null
			return Vector4(0.,d,clampf(s,0.,length),clampf(s+arc,0.,length))
		return Vector4(0.,d,s,s+arc)
	var p=pa.dot(axis)
	var q=pb.dot(axis)
	if minf(p,q)>=length or maxf(p,q)<=0 or absf(p-q)<d*.9998:return null
	if (pa-axis*p).length_squared()>.000474 or (pb-axis*q).length_squared()>.000474:return null
	var x=clampf(p,0.,length)
	var y=clampf(q,0.,length)
	if absf(x-y)<.002:return null
	var from=d*(x-p)/(q-p)
	var to=d*(y-p)/(q-p)
	return Vector4(from,to,x,y)

func apply():
	lens.set_shader_parameter("owned",owned)
	lens.set_shader_parameter("span0",ranges[0] if ranges else Vector4(1,0,0,0))
	lens.set_shader_parameter("cue0",cues[0] if cues else Vector2.ZERO)
	lens.set_shader_parameter("extra_count",maxi(0,ranges.size()-1))
	if ranges.size()>1:
		var extra=PackedVector4Array(ranges.slice(1,32))
		extra.resize(31)
		lens.set_shader_parameter("extra",extra)
		var times=PackedVector2Array(cues.slice(1,32))
		times.resize(31)
		lens.set_shader_parameter("cues",times)

func power(phase,age,traveller=-1.):
	lens.set_shader_parameter("phase",phase)
	lens.set_shader_parameter("clock",age)
	lens.set_shader_parameter("traveller",traveller)
