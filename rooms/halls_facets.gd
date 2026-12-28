extends "res://rooms/halls_common.gd"
## Swept shells and castings for the auditorium. Geometry is grouped by finish,
## from continuous surface strips, so an arris is shared by both adjoining faces.
const Plan=preload("res://rooms/halls_routes.gd")
var casting:Dictionary={}
var actual_circuit: Array=[]
var finish_set:Array[ShaderMaterial]=[]
var optics:Array[ShaderMaterial]=[]
var apron:ShaderMaterial
var frosted:Material
var bowl_floor:ShaderMaterial
var porcelain:StandardMaterial3D
var pearl:StandardMaterial3D
var pewter:StandardMaterial3D
var bronze:StandardMaterial3D
var acoustic:StandardMaterial3D
var lumens:StandardMaterial3D
var louver:StandardMaterial3D
var diffuser:StandardMaterial3D

func _optics(b):
	# Shader controls are per hall. Screen changes, the curtain and house
	# dimmer animate the fittings and the corresponding indirect light.
	var grain=b.texture("res://art/travertine.jpg")
	var wool=b.texture("res://art/weave.jpg")
	for j in 16:
		var m:=ShaderMaterial.new()
		m.shader=preload("res://rooms/halls_lining.gdshader")
		m.set_shader_parameter("cut_stone",grain)
		m.set_shader_parameter("weave",wool)
		m.set_shader_parameter("finish",j)
		m.set_shader_parameter("from_world",b.global_transform.affine_inverse())
		finish_set.append(m)
		optics.append(m)
	apron=ShaderMaterial.new()
	apron.shader=preload("res://rooms/halls_apron.gdshader")
	apron.set_shader_parameter("ash",b.texture("res://art/ash.jpg"))
	apron.set_shader_parameter("from_world",b.global_transform.affine_inverse())
	optics.append(apron)
	bowl_floor=ShaderMaterial.new()
	bowl_floor.shader=preload("res://rooms/halls_tuft.gdshader")
	bowl_floor.set_shader_parameter("yarn",b.texture("res://art/carpet.jpg"))
	bowl_floor.set_shader_parameter("from_world",b.global_transform.affine_inverse())
	optics.append(bowl_floor)
	b.set_meta("hall_optics",optics)
	b.set_meta("stage_finish",apron)

func _satin(b):
	_optics(b)
	porcelain=tint(b,"plaster","f6f2eb",.332)
	pearl=tint(b,"tile","f5efe5",.351)
	pewter=tint(b,"chrome","aaa494",.359)
	bronze=tint(b,"bronze","78644c",.323)
	acoustic=tint(b,"fabric","bcae99",.779)
	lumens=_lamp(b,"ffeed7",2.433)
	louver=tint(b,"bronze","4c4944",.486)
	diffuser=_lamp(b,"fff5e0",4.168)

func _face(mat,a:Vector3,c:Vector3,d:Vector3,e:Vector3,hint:Vector3):
	if not casting.has(mat):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		casting[mat]=st
	var n:=(d-a).cross(e-c).normalized()
	if n.length_squared()<.13:return
	if n.dot(hint)<0:n=-n
	_quad(casting[mat],a,c,d,e,n,n)

func _cast(b):
	for m in casting:
		var tool:SurfaceTool=casting[m]
		tool.index()
		b._place(tool.commit(),m,Basis.IDENTITY,Vector3.ZERO)
	casting.clear()

# The cross-section throughout a gallery, ceiling well or proscenium is
# a list of [offset, height, finish of the edge to the next station].
enum { STONE, SATIN, BONE, LINER, FINS, DARK_GOLD, MASK, GRAZE, TAPE, FASCIA, RIM, WELL, FRET, CANOPY, COVE, CHANNEL }

func _profile(frames:Array,parts:Array):
	var profile:=[]
	var finishes:=[]
	for p in parts:
		profile.append(Vector2(p[0],p[1]))
		finishes.append(finish_set[p[2]])
	_loft(frames,profile,finishes)


func _loft(frames:Array,profile:Array,edge_materials:Array):
	assert(profile.size()==edge_materials.size())
	var hand:=1. if not Geometry2D.is_polygon_clockwise(PackedVector2Array(profile)) else -1.
	for j in profile.size():
		var a:Vector2=profile[j]
		var c:Vector2=profile[(j+1)%profile.size()]
		var h:Vector3=Vector3(c.y-a.y,a.x-c.x,0)*hand
		for i in frames.size()-1:
			var u:Transform3D=frames[i]
			var v:Transform3D=frames[i+1]
			var lo:=Vector3(a.x,a.y,0)
			var hi:=Vector3(c.x,c.y,0)
			_face(edge_materials[j],u*lo,u*hi,v*hi,v*lo,u.basis*h)

func _collision(b, surface: Mesh):
	var collider:=CollisionShape3D.new()
	collider.shape=surface.create_trimesh_shape()
	b.shell.add_child(collider)

func _bezel(g,p:Vector3,r:float):
	g.cyl(p-Vector3.UP*.009,r*1.16,.025,shadow,false,20)
	g.cyl(p-Vector3.UP*.024,r*.85,.01,diffuser,false,20)

func _bar(b,a:Vector3,c:Vector3,w:float,h:float,m,solid:=false):
	# Rectangular section between two joint centres. Local Y stays in the
	# vertical plane of the run, including on the sloping stair rails.
	var z:=(c-a).normalized()
	var x:=Vector3.UP.cross(z)
	if x.length_squared()<.00005:x=Vector3.RIGHT
	else:x=x.normalized()
	var basis:=Basis(x,z.cross(x).normalized(),z)
	var size:=Vector3(w,h,(c-a).length()+.001)
	b._place(b._cube(),m,basis.scaled_local(size),(a+c)*.5)
	if solid:b.collider((a+c)*.5,size,basis.get_euler())

func _railing(b,from:Vector3,to:Vector3,lit:=true):
	var d:=to-from
	var height:=Vector2(d.x,d.z).length()/d.length()
	var steel:=Vector3.UP
	_rail_profile(b,from,to,[[0.0,.118,.116,nickel],[.118,.161,.076,pearl_light if lit else limestone],[.161,.952,.0,frosted],[.952,.979,.049,honey if lit else shadow],[.979,1.053,.075,nickel]])
	var z:=d.normalized()
	var x:=Vector3.UP.cross(z).normalized()
	b.collider((from+to)*.5+steel*.549,Vector3(.107,1.09*height,d.length()),Basis(x,z.cross(x),z).get_euler())
	if d.length()<.4 or (absf(d.y)<.001 and d.length()<1.831):return
	var count:=maxi(1,ceili(d.length()/1.831))
	for i in range(count+1):
		b.cyl(from.lerp(to,float(i)/count)+steel*.565,.014,.878,nickel,false,10)
