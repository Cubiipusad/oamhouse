extends RefCounted
## First Goetheanum. The garden line arrives at the west, looking east (-Z).
## All metre coordinates in this file are local to the landing.
const Carving=preload("res://rooms/goetheanum_capitals.gd")
const Seats=preload("res://rooms/goetheanum_seats.gd")
const Room=preload("res://rooms/goetheanum_shell.gd")
const Stage=preload("res://rooms/goetheanum_stage.gd")
const Sculpture=preload("res://rooms/goetheanum_group.gd")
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
const STAIR_END=Stage.DESK.z
const STAIR_START=STAIR_END+2.088
const EAST_FLOOR=Stage.DESK.y
const SIDES=[-1,1]
const TIMBER=["e4dcca","f3dfb6","d7b298","ad947c","caa790","e5d9bb","e8d8be"]
const SKY=preload("res://art/goetheanum_sky.res")
const TOOLMARKS=preload("res://rooms/goetheanum_timber.gdshader")
var drums:Array[ShaderMaterial]=[]
var shafts:Array[ShaderMaterial]=[]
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
	# First clear the lectern steps or the narrow radial chair rows.
	if not entering:
		var steps=Stage.leave_rostrum(local)
		if steps.is_empty():steps=Seats.passage(local)
		if not steps.is_empty():
			steps.append_array(egress(steps.back()))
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

func _sky(material:ShaderMaterial,b):
	material.set_shader_parameter("sky_room",SKY)
	material.set_shader_parameter("site",b.position)

func _materials(b):
	for col in TIMBER:
		var stock=_finish(b,col)
		wood.append(stock)
		var natural=ShaderMaterial.new()
		natural.shader=TOOLMARKS
		natural.set_shader_parameter("timber",stock.albedo_texture)
		natural.set_shader_parameter("tint",Color(col))
		natural.set_shader_parameter("seed",.713*float(drums.size())+.231)
		_sky(natural,b)
		drums.append(natural)
		var smoothed=natural.duplicate()
		smoothed.set_shader_parameter("dressed",true)
		shafts.append(smoothed)
	m.ash=_finish(b,"d9bf9f")
	m.light=_finish(b,"efdfca")
	m.dark=_finish(b,"774737")
	m.mid=_finish(b,"caa485")
	m.edge=_finish(b,"aa7962",Vector3(.51,.67,.51))
	m.beech=_finish(b,"b67c67")
	m.wall=ShaderMaterial.new()
	m.wall.shader=preload("res://rooms/goetheanum_panels.gdshader")
	m.wall.set_shader_parameter("timber",m.ash.albedo_texture)
	m.wall.set_shader_parameter("shelter",preload("res://art/goetheanum_panelling.res"))
	m.wall.set_shader_parameter("anchor",Vector2(b.position.x,b.position.z))
	m.seat=_finish(b,"b39077",Vector3(.83,.5,.83),.46)
	m.floor=_finish(b,"c0a185",Vector3(.392,.48,.49),.53)
	m.runner=b.textile("8b4344")
	m.drape=ShaderMaterial.new()
	m.drape.shader=Stage.CLOTH
	m.drape.set_shader_parameter("weave",b.mat("fabric").albedo_texture)
	m.shadow=StandardMaterial3D.new()
	m.shadow.albedo_texture=b.texture('res://art/contact.png')
	m.shadow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shadow.albedo_color=Color(1,1,1,.68)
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
	m.chairs=ShaderMaterial.new()
	m.chairs.shader=preload("res://rooms/goetheanum_seating.gdshader")
	m.chairs.set_shader_parameter("stock",m.relief.albedo_texture)
	for surface in [m.chairs,m.drape,m.fittings,m.wall,m.archwood]:
		_sky(surface,b)
	m.rostrum=m.fittings.duplicate()
	m.rostrum.set_shader_parameter("layers",1.)
	m.rostrum.set_shader_parameter("chisel",1.)
	Entry.new().build(b,m,wood)
	for side in SIDES:
		for j in 7:_pillar(b,side,j)
		for j in 6:_east_pillar(b,side,j)
	_seating(b)
	Stage.new().build(b,m,EAST_FLOOR)
	Sculpture.new().build(b,m,EAST_FLOOR)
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
	var deck=ShaderMaterial.new()
	deck.shader=preload("res://rooms/goetheanum_boards.gdshader")
	deck.set_shader_parameter("grain",m.floor.albedo_texture)
	deck.set_shader_parameter("anchor",Vector2(b.position.x,b.position.z))
	deck.set_shader_parameter("shelter",preload("res://art/goetheanum_deck.res"))
	_slab(b,-12.,-27.,38.,.26,deck,true)
	_slab(b,-27.,STAIR_START,38.,.26,deck,true)
	_slab(b,STAIR_START,STAIR_END,32.,.26,null,true)
	_slab(b,STAIR_END,-75.,32.,.26,deck,true)
	# A continuous walking slope under the sawn risers. The last tread
	# finishes flush with the stage that carries the lectern lift.
	var risers=6
	var step=(STAIR_START-STAIR_END)/risers
	for i in risers:
		var z=STAIR_START-(i+.5)*step
		var y=foot(z-step*.5)
		b.box(Vector3(0,y-.133,z),Vector3(30.,.266,step),deck)
		b.box(Vector3(0,y-.018,z+step*.5+.004),Vector3(30.,.037,.023),m.ash,0.,false,.005)
		b.box(Vector3(0,y-.049,z+step*.5+.001),Vector3(30.,.024,.009),m.edge)

func _pillar(b,side,i):
	var a=deg_to_rad(SEVEN[i])*side
	var p=AUDIENCE+Vector3(sin(a),0,cos(a))*12.37
	p.y=foot(p.z)
	var h=10.36+3.96*i/6.
	var r=h/14.
	var base=h*.151
	var crown=h*.187
	var g=b.group(p,PI+a)
	var material=drums[i]
	Carving.apply(g,Vector3.DOWN*.108,Vector3(r*1.031,base+.108,r*1.031),0.,i,"foot",material)
	Carving.apply(g,Vector3.UP*(h-crown),Vector3(r*1.039,crown,r*1.039),0.,i,"head",material)
	_shaft(g,r,base,h-crown,shafts[i])
	var solid=CollisionShape3D.new()
	var cylinder=CylinderShape3D.new()
	cylinder.radius=r*1.42
	cylinder.height=h
	solid.shape=cylinder
	solid.transform=g.xf*Transform3D(Basis.IDENTITY,Vector3.UP*h*.5)
	b.root.shell.add_child(solid)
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
			profile.append(p.lerp(q,.012))
	var s=Surface.new()
	for j in 10:
		var p=profile[j]*r
		var q=profile[(j+1)%10]*r
		# Contact shadow at both joints and a light easing of the arris.
		var levels=[lo-.006,lo+.039,lo+.173,hi-.24,hi-.053,hi+.005]
		var tones=[.71,.834,.975,.947,.779,.641]
		for k in levels.size():
			var point=Vector3.UP*levels[k]
			var i=s.vertex(point+p,tones[k])
			s.vertex(point+q,tones[k])
			if k:s.quad(i-2,i,i+1,i-1)
	g._place(s.mesh(),material,Basis.IDENTITY,Vector3.ZERO)

func _east_pillar(b,side,i):
	var a=deg_to_rad(TWELVE[i])*side
	var p=STAGE+Vector3(sin(a),0,cos(a))*8.60
	p.y=EAST_FLOOR
	var r=.67
	var h=10.7
	var g=b.group(p,PI+a)
	_shaft(g,r,Seats.SHAFT[i],h-1.83,shafts[6-i])
	Carving.apply(g,Vector3.UP*(h-1.83),Vector3(.827,1.83,.827),0.,i,"east",drums[6-i])
	g.collider(Vector3(0,1.58,0),Vector3(1.60,3.16,1.61))
	Seats.throne(g,i,m,side)
	if i%2==0:g.spot(Vector3(.754,2.715,2.214),Vector3(0,h-.58,.254),Color("ffe3c8"),3.93,h+2.,22.)

func _seating(b):
	Seats.populate(b,m)
