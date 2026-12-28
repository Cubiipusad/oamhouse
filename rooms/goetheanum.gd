extends RefCounted
## First Goetheanum. The garden line arrives at the west, looking east (-Z).
## All metre coordinates in this file are local to the landing.
const Carving=preload("res://rooms/goetheanum_capitals.gd")
const Seats=preload("res://rooms/goetheanum_seats.gd")
const Room=preload("res://rooms/goetheanum_shell.gd")
const Stage=preload("res://rooms/goetheanum_stage.gd")
const Entry=preload("res://rooms/goetheanum_entry.gd")
const Surface=preload("res://rooms/goetheanum_surface.gd")
const Fittings=preload("res://rooms/goetheanum_fittings.gdshader")
const AUDIENCE=Vector3(0,0,-40.5)
const STAGE=Vector3(0,0,-61.5)
const LARGE=16.75
const SMALL=11.32
const CROSS=14.1303
const SEVEN=[13.55,35.20,56.95,78.5,100.2,122.95,144.90]
const TWELVE=[52.3,73.2,93.7,115.0,135.2,155.8]
const STAIR_START=-51.40
const STAIR_END=-53.92
const EAST_FLOOR=-1.32
const SIDES=[-1,1]
const TIMBER=["e1dfd4","f2dbb2","dbaf91","9e8877","bf957d","e3d6c1","edddc8"]
const GROUND=Vector3(0,0,-27)
const LANDING=Vector3(0,0,-2)
const GRID=.175
static var nav:AStarGrid2D
var wood=[]
var m={}

static func foot(z:float)->float:
	if z>=-27.:return 0.
	if z>=STAIR_START:return (z+27.)*.1
	if z>STAIR_END:return lerpf((STAIR_START+27.)*.1,EAST_FLOOR,inverse_lerp(STAIR_START,STAIR_END,z))
	return EAST_FLOOR

static func _id(x,z):
	return Vector2i(roundi(x/GRID),roundi(z/GRID))

static func _free(v):
	if not nav.is_point_solid(v):return v
	for r in range(1,14):
		for i in range(-r,r+1):
			for j in SIDES:
				for q in [v+Vector2i(r*j,i),v+Vector2i(i,r*j)]:
					if nav.is_in_boundsv(q) and not nav.is_point_solid(q):return q
	return v

static func _clear(a:Vector2i,d:Vector2i):
	var n=ceili(a.distance_to(d)*1.8)
	for j in range(1,n):
		var k=Vector2i(Vector2(a).lerp(d,j/float(n)).round())
		if nav.is_point_solid(k):return false
	return true

## Use the same voxelised clearances as the walking visitor, including rows of
## chairs, the side corridor behind the columns, and the two ways past the desk.
static func egress(local:Vector3,entering:bool=false)->Array:
	# The speaking platform is above the ordinary aisle grid. Descend its
	# nearer side before planning the rest of the route across the house.
	if not entering and absf(local.x)<1.91 and local.z< -50.441 and local.z> -51.43:
		var side=1. if local.x>=0. else -1.
		var steps=[]
		var z=-50.982
		if absf(local.x)<.621:steps.append(Vector3(side*.621,-1.577,z))
		if absf(local.x)<1.74:steps.append(Vector3(side*1.74,foot(z),z))
		var floor_point=Vector3(side*2.248,foot(z),z)
		steps.append(floor_point)
		steps.append_array(egress(floor_point))
		return steps
	var goal=GROUND if entering or local.z<-27. else LANDING
	var start=_id(local.x,local.z)
	if nav==null or not nav.is_in_boundsv(start):return [goal]
	var path=nav.get_id_path(_free(start),_id(goal.x,goal.z))
	var result=[]
	var i=0
	while i<path.size()-1:
		var j=path.size()-1
		while j>i+1 and not _clear(path[i],path[j]):j-=1
		var point=Vector2(path[j])*GRID
		var prev=local if result.is_empty() else result[-1]
		if j==path.size()-1:point=Vector2(goal.x,goal.z)
		for z in [STAIR_END,STAIR_START,-27.]:
			if prev.z<z and point.y>z:
				var x=lerpf(prev.x,point.x,inverse_lerp(prev.z,point.y,z))
				result.append(Vector3(x,foot(z),z))
		result.append(Vector3(point.x,foot(point.y),point.y))
		i=j
	if result.is_empty():return [goal]
	return result

func _prepare_nav(b):
	nav=AStarGrid2D.new()
	nav.region=Rect2i(-102,-425,205,427)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.cell_size=Vector2.ONE*GRID
	nav.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for collider in b.root.shell.get_children():
		if not collider is CollisionShape3D:continue
		var t=b.xf.affine_inverse()*collider.transform
		var p=t.origin
		var geo=collider.shape
		var circle=geo is CylinderShape3D
		if not (circle or geo is BoxShape3D):continue
		var size=Vector3(2*geo.radius,geo.height,2*geo.radius) if circle else geo.size
		if size.y*.5+p.y<foot(p.z)+.30 or p.y-size.y*.5>foot(p.z)+1.84:continue
		var half=Vector2(size.x,size.z)*.5
		var margin=.337
		var r=half.length()+margin
		var bottom=_id(p.x-r,p.z-r).max(nav.region.position)
		var top=_id(p.x+r,p.z+r).min(nav.region.end-Vector2i.ONE)
		var axis=Vector2(t.basis.x.x,t.basis.x.z)
		var across=Vector2(-axis.y,axis.x)
		for x in range(bottom.x,top.x+1):
			for z in range(bottom.y,top.y+1):
				var v=Vector2(x*GRID-p.x,z*GRID-p.z)
				var delta=Vector2(v.dot(axis),v.dot(across)).abs()-half
				var gap=v.length()-half.x if circle else delta.max(Vector2.ZERO).length()
				if gap<margin:nav.set_point_solid(Vector2i(x,z))

func _finish(b,tint:String,stretch:=Vector3(.93,.19,.93),gloss:=.58):
	var timber=b.mat("oak").duplicate()
	timber.albedo_color=Color(tint)
	timber.roughness=gloss
	timber.metallic_specular=.28
	timber.uv1_scale=stretch
	timber.vertex_color_use_as_albedo=true
	timber.vertex_color_is_srgb=true
	return timber

func _materials(b):
	for col in TIMBER:
		wood.append(_finish(b,col))
	m.ash=_finish(b,"d9bf9f")
	m.light=_finish(b,"efdfca")
	m.dark=_finish(b,"774737")
	m.mid=_finish(b,"caa485")
	m.edge=_finish(b,"aa7962",Vector3(.51,.67,.51))
	m.beech=_finish(b,"b67c67")
	m.wall=_finish(b,"d1b294",Vector3(.91,.35,.91))
	m.seat=_finish(b,"b39077",Vector3(.83,.5,.83),.46)
	m.floor=_finish(b,"c0a185",Vector3(.392,.48,.49),.53)
	m.runner=b.textile("8b4344")
	m.drape=b.mat("fabric").duplicate()
	m.drape.albedo_color=Color('eadfce')
	m.shadow=StandardMaterial3D.new()
	m.shadow.albedo_texture=b.texture('res://art/contact.png')
	m.shadow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shadow.albedo_color=Color(1,1,1,.68)
	m.drape.vertex_color_use_as_albedo=true
	m.drape.vertex_color_is_srgb=true
	m.drape.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.keys=b.mat("chrome").duplicate()
	m.keys.roughness=.384
	m.keys.metallic=.67
	m.keys.albedo_color=Color("cdc1a8")

func build(b):
	_materials(b)
	_floor(b)
	var shell=Room.new()
	shell.build(b,m,wood,AUDIENCE,STAGE,LARGE,SMALL,CROSS,SEVEN,TWELVE)
	m.fittings=ShaderMaterial.new()
	m.fittings.shader=Fittings
	m.fittings.set_shader_parameter("stock",m.relief.albedo_texture)
	m.rostrum=m.fittings.duplicate()
	m.rostrum.set_shader_parameter("layers",1.)
	m.rostrum.set_shader_parameter("chisel",1.)
	Entry.new().build(b,m,wood)
	for side in SIDES:
		for j in 7:_pillar(b,side,j)
		for j in 6:_east_pillar(b,side,j)
	_seating(b)
	Stage.new().build(b,m,EAST_FLOOR)
	_prepare_nav(b)

func _slab(b,z1:float,z2:float,w:float,thick:float,finish,collision:bool):
	var rise=foot(z2)-foot(z1)
	var run=z1-z2
	var a=atan2(rise,run)
	var y=(foot(z1)+foot(z2))*.5
	var center=Vector3(0,y,(z1+z2)*.5)-Vector3(0,cos(a),sin(a))*thick*.5
	var size=Vector3(w,thick,Vector2(run,rise).length())
	if finish:b.block(center,size,finish,Vector3(a,0,0),collision)
	else:b.collider(center,size,Vector3(a,0,0))

func _floor(b):
	_slab(b,0,-12.,19.,.26,"tile",true)
	_slab(b,-12.,-27.,38.,.26,m.floor,true)
	_slab(b,-27.,STAIR_START,38.,.26,m.floor,true)
	_slab(b,STAIR_START,STAIR_END,32.,.26,null,true)
	_slab(b,STAIR_END,-75.,32.,.26,m.floor,true)
	# Seven visibly articulated risers over a continuous walkable collision ramp.
	var step=(STAIR_START-STAIR_END)/7
	for i in 7:
		var z=STAIR_START-(i+.5)*step
		var y=foot(z)
		b.box(Vector3(0,y-.171,z),Vector3(30,.342,step+.006),m.ash)
		b.box(Vector3(0,y-.037,z+step*.5),Vector3(30,.059,.061),m.light,0.,false,.015)
		b.box(Vector3(0,y-.082,z+step*.5),Vector3(30,.021,.027),m.dark)
		for side in SIDES:
			b.box(Vector3(side*5.7,y-.091,z+step*.5+.016),Vector3(.405,.039,.017),"goldlight")
	var pitch=-atan(.10)
	var z0=-28.72
	var z1=-48.52
	var run=(z0-z1)/cos(pitch)
	var center=Vector3(0,foot((z0+z1)*.5)+.007,(z0+z1)*.5)
	b.block(center,Vector3(1.96,.012,run),m.runner,Vector3(pitch,0,0))
	for side in SIDES:
		for x in [.844,.904]:
			b.block(center+Vector3(x*side,.007,0),Vector3(.017,.003,run),m.ash,Vector3(pitch,0,0))
	# Seams follow the timber strips under the chairs and across the stage.
	for i in range(-37,38):
		if abs(i)>2:
			b.block(center+Vector3(i*.392,-.0061,0),Vector3(.005,.0025,run),m.edge,Vector3(pitch,0,0))
		b.box(Vector3(i*.327,EAST_FLOOR+.0006,-64.26),Vector3(.006,.0018,20.58),m.edge)

func _pillar(b,side,i):
	var a=deg_to_rad(SEVEN[i])*side
	var p=AUDIENCE+Vector3(sin(a),0,cos(a))*12.37
	p.y=foot(p.z)
	var h=10.36+3.96*i/6.
	var r=h/14.
	var base=h*.151
	var crown=h*.196
	var g=b.group(p,PI+a)
	var material=wood[i]
	Carving.apply(g,Vector3.DOWN*.108,Vector3(r*1.11,base+.108,r*1.11),0.,i,"foot",material)
	Carving.apply(g,Vector3.UP*(h-crown),Vector3(r*1.124,crown,r*1.124),0.,i,"head",material)
	_shaft(g,r,base,h-crown,material)
	var solid=CollisionShape3D.new()
	var cylinder=CylinderShape3D.new()
	cylinder.radius=r*1.37
	cylinder.height=h
	solid.shape=cylinder
	solid.transform=g.xf*Transform3D(Basis.IDENTITY,Vector3.UP*h*.5)
	b.root.shell.add_child(solid)
	_pool(b,p,r*3.63,-atan(.1))
	var inside=Vector3(-sin(a),0,-cos(a))
	var t=Vector3(cos(a),0,-sin(a))
	var pos=p+inside*(r+1.07)
	b.spot(pos+Vector3.UP*.94,p+inside*(r*.71)+Vector3.UP*(h-.57)+t*.38,Color("fff0d8"),3.7,h+3.,19.2)
	b.spot(p+inside*2.37+Vector3.UP*(h+2.56),p+inside*r+Vector3.UP*2.16,Color("fbe9d2"),3.32,h+4.,23.0)

func _shaft(g,r,lo,hi,material):
	# Five broad faces and a small arris at each corner.
	var profile=[]
	for i in 5:
		var a=TAU*i/5.
		var p=Vector3(sin(a),0,cos(a))
		for j in [-1,1]:
			var q=Vector3(sin(a+TAU*j/5.),0,cos(a+TAU*j/5.))
			profile.append(p.lerp(q,.038))
	var s=Surface.new()
	for j in 10:
		var p=profile[j]*r
		var q=profile[(j+1)%10]*r
		var index=s.vertex(Vector3.UP*lo+p,.89)
		s.vertex(Vector3.UP*lo+q,.89)
		s.vertex(Vector3.UP*hi+q,.982)
		s.vertex(Vector3.UP*hi+p,.982)
		s.quad(index,index+3,index+2,index+1)
	g._place(s.mesh(),material,Basis.IDENTITY,Vector3.ZERO)

func _east_pillar(b,side,i):
	var a=deg_to_rad(TWELVE[i])*side
	var p=STAGE+Vector3(sin(a),0,cos(a))*8.60
	p.y=EAST_FLOOR
	var r=.67
	var h=10.7
	var g=b.group(p,PI+a)
	_shaft(g,r,[2.095,1.923,1.49,2.,1.867,1.671][i],h-1.83,wood[6-i])
	Carving.apply(g,Vector3.UP*(h-1.83),Vector3(.827,1.83,.827),0.,i,"east",m.mid)
	g.collider(Vector3(0,1.58,0),Vector3(1.60,3.16,1.61))
	Seats.throne(g,i,m)
	_pool(b,p,2.71,0.)
	if i%2==0:g.spot(Vector3(.754,2.715,2.214),Vector3(0,h-.58,.254),Color("ffe3c8"),3.93,h+2.,22.)

func _pool(b,p,width,pitch):
	var mat=m.shadow
	b.quad(p+Vector3.UP*.016,width,width,mat,Vector3(-PI*.5+pitch,0,0))

func _seating(b):
	var seats=0
	var pitch=-atan(.10)
	for i in 17:
		var z0=-30.2-1.101*i
		for side in SIDES:
			for j in 17:
				var x=(1.374+j*.555)*side
				var z=z0-.0207*x*x
				if Vector2(x,z-AUDIENCE.z).length()>9.84:continue
				var y=foot(z)
				var pos=Vector3(x,y,z)
				var yaw=PI+atan(.0414*x)
				b.seat(pos,yaw)
				b.collider(pos+Vector3(0,.456,0),Vector3(.542,.912,.413),Vector3(0,yaw,0))
				Seats.audience(b,pos,yaw,m)
				seats+=1
			var span=sqrt(maxf(0.,pow(9.84,2.)-(z0-AUDIENCE.z)*(z0-AUDIENCE.z)))
			if span>1.72:
				var x=(span+1.2)*.5*side
				var z=z0-.0207*x*x
				var yaw=atan(.0414*x)
				b.quad(Vector3(x,foot(z)+.034,z),span-.63,1.204,m.shadow,Vector3(-PI*.5+pitch,yaw,0))
	b.root.set_meta("auditorium_chairs",seats)
