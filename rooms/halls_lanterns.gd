extends RefCounted
## Four banks of individually aimed instruments in the architectural slots.
## Horizontal and vertical positions are taken from the actual sections
## that generated the arches. No lamp is suspended in open air.
const LENS=preload("res://rooms/halls_lens.gdshader")
const BEAM=preload("res://rooms/halls_beam.gdshader")
const WIDE:=0
const TASK:=1
const CENTRE:=2
const WINGS:=3

var mounts: Array=[]
var heads:MultiMesh
var shafts:MultiMesh
var lens:ShaderMaterial
var haze:ShaderMaterial
var look:=0
var lectern_pos:=Vector2(7.242,-32.96)
var moving:=true
var current_energy:=-1.
var tint:=Color.BLACK
var time:=1.
var shadow:Material
var collar:Material
var gold:Material

func _axes(direction:Vector3) -> Basis:
	var z:=direction.normalized()
	var x:=Vector3.RIGHT-z*z.x
	if x.length_squared()<.001:x=Vector3.UP.cross(z)
	x=x.normalized()
	return Basis(x,z.cross(x),z).orthonormalized()


func _mesh(profile:Array,material:ShaderMaterial,b,count:int,name:String) -> MultiMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N:=32
	for k in profile.size()-1:
		var a=profile[k]
		var c=profile[k+1]
		var tangent:=Vector2(c[0]-a[0],c[1]-a[1]).normalized()
		if tangent.length_squared()<.5:continue
		var band=Color(a[2],0.,0.,1.)
		for i in N:
			var low:=TAU*i/N
			var high:=TAU*(i+1)/N
			for pair in [[low,a],[low,c],[high,c],[low,a],[high,c],[high,a]]:
				var angle:float=pair[0]
				var radius:float=pair[1][0]
				var z:float=pair[1][1]
				var normal:=Vector3(tangent.y*cos(angle),tangent.y*sin(angle),-tangent.x)
				surface.set_normal(normal)
				surface.set_uv(Vector2(angle/TAU,z))
				surface.set_color(band)
				surface.add_vertex(Vector3(radius*cos(angle),radius*sin(angle),z))
	surface.index()
	var group:=MultiMeshInstance3D.new()
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=surface.commit()
	mesh.instance_count=count
	group.name=name
	group.multimesh=mesh
	group.material_override=material
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(group)
	return mesh


func _housing(b,p:Vector3,n:Vector3,r:float):
	# A recessed graphite aperture with a double metal reveal, a thin
	# retaining ring and a deep velour mask behind the moving carriage.
	var up:=n.normalized()
	var x:=_axes(up).x
	var basis:=Basis(x,up,x.cross(up))
	for part in [[1.,.936,.104,-.062,collar],[.944,.874,.077,.018,shadow],[.898,.884,.036,.061,gold],[.873,.836,.037,.077,collar],[.831,.819,.021,.102,shadow]]:
		var radius:float=r*part[0]
		b._place(b._tube(40,part[1]/part[0]),part[4],basis.scaled_local(Vector3(radius,part[2],radius)),p+up*part[3])


func _target(record:Dictionary,index:int) -> Vector3:
	var it:int=record.index
	var s:=signf(record.p.x)
	if is_zero_approx(s):s=1.
	var x:float=record.p.x
	var trim:=sin(it*2.39)
	var y:=1.401
	var z:float=-29.897
	match index:
		TASK:
			x=lectern_pos.x+trim*.296
			z=lectern_pos.y+trim*.21
			y=1.754
		CENTRE:
			x=trim*1.477
			z=-30.883+.527*cos(it*.433)
			y=1.45
		WINGS:
			x=s*(16.291+.968*trim)
			z=-30.934+.931*cos(it*.992)
			y=1.799
		_:
			x*=.801
			if record.kind==1:
				x*=.88
				z=-37.124+.88*pow(x/20.,2.)
				y=6.741+trim*3.4
			elif record.kind==2:
				z=-26.883+.584*trim
			elif record.kind==3:
				x=s*(10.12+trim*3.185)
				z=-27.841
	return Vector3(x,y,z)


func _add(b,p:Vector3,n:Vector3,kind:int,radius:float):
	_housing(b,p,n,radius)
	var record:={p=p+n*.136,n=n,kind=kind,index=mounts.size(),scale=radius/.538}
	var target:=_target(record,look)
	var a:float=[12.4,21.6,11.4,13.6][kind]
	var gain:float=[4.439,3.994,4.137,4.023][kind]
	var source:Color=[Color("ffefdb"),Color("ffe1be"),Color("fff3dd"),Color("ffdda2")][kind]
	var lamp=b.spot(record.p,target,source,gain,41.76,a)
	lamp.light_specular=.457
	lamp.spot_attenuation=.897
	lamp.spot_angle_attenuation=1.633
	record.light=lamp
	record.from=target
	record.last=target
	record.to=target
	record.width=a
	record.diameter=a
	record.previous=a
	mounts.append(record)


func install(b,frames:Array,dark:Material,trim:Material,champagne:Material):
	shadow=dark
	collar=trim
	gold=champagne
	for frame in frames:_add(b,frame[0],frame[1],frame[2],frame[3])
	lens=ShaderMaterial.new()
	lens.shader=LENS
	haze=ShaderMaterial.new()
	haze.shader=BEAM
	heads=_mesh([
		[.01,-.053,.0],[.318,-.04,.0],[.351,.0,.178],[.349,.067,.0],
		[.309,.106,.03],[.288,.124,.195],[.281,.163,.0],
		[.267,.224,.449],[.265,.237,.138],[.259,.281,.0],
		[.259,.319,.0],[.223,.319,.391],[.211,.302,.0],
		[.199,.292,1.],[.136,.314,1.],[.076,.325,1.],[.0001,.33,1.]
	],lens,b,mounts.size(),"Pan and tilt • inset projectors")
	shafts=_mesh([[.089,.0,1.],[1.,1.,1.]],haze,b,mounts.size(),"Aerial light")
	b.set_meta("lanterns",self)
	follow(0.,.88,Color("ffe7c8"))


func set_focus(index:int):
	look=clampi(index,0,3)
	for record in mounts:
		record.from=record.last
		record.previous=record.diameter
		record.to=_target(record,look)
	time=.0
	moving=true


func track_apron(at:Vector2):
	lectern_pos=at
	if look==TASK:
		for record in mounts:record.to=_target(record,TASK)
		moving=true

func follow(dt:float,energy:float,colour:Color):
	if not is_equal_approx(current_energy,energy) or colour!=tint:
		tint=colour
		current_energy=energy
		var linear:=colour.srgb_to_linear()
		for shader:ShaderMaterial in [haze,lens]:
			shader.set_shader_parameter("wattage",energy)
			shader.set_shader_parameter("colour",Vector3(linear.r,linear.g,linear.b))
	if not moving:return
	time=clampf(time+dt*.651,.0,1.)
	var t:=smoothstep(.0,1.,time)
	for i in mounts.size():
		var record:Dictionary=mounts[i]
		var p:Vector3=record.p
		var s:float=record.scale
		var point:Vector3=record.from.lerp(record.to,t)
		var cone=[record.width,8.46,9.041,9.623][look]
		var width:=lerpf(record.previous,cone,t)
		record.last=point
		record.diameter=width
		var dir:Vector3=(point-p).normalized()
		var basis:=_axes(dir)
		var lamp:SpotLight3D=record.light
		lamp.spot_angle=width
		lamp.basis=Basis.looking_at(dir,Vector3.RIGHT if absf(dir.y)>.972 else Vector3.UP)
		heads.set_instance_transform(i,Transform3D(basis.scaled_local(Vector3.ONE*s),p))
		var length:=p.distance_to(point)*.926
		var span:=tan(deg_to_rad(width*.836))*length
		shafts.set_instance_transform(i,Transform3D(basis.scaled_local(Vector3(span,span,length)),p+dir*.354*s))
		shafts.set_instance_custom_data(i,Color(.944 if record.kind in [0,2] else .419,.0,.0))
	moving=time<1.
