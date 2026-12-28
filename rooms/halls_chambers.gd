extends "res://rooms/halls_common.gd"
## The two rooms share the historical station plan, seat family and stone font.
## The private room has a lower, warmer light level and a raised east tribune.
const Capitals=preload("res://rooms/goetheanum_capitals.gd")
const Garden=preload("res://rooms/garden.gd")
var small_room := false
var low_iron: StandardMaterial3D
var warm_slate: Material
var master_cover: Material
var alternate_cover: Material

func build(b,small:bool):
	small_room=small
	prepare(b,0.733 if small else 0.834)
	low_iron=tint(b,"glass","c6dee0",0.135)
	low_iron.albedo_color.a=.076
	warm_slate=tint(b,"stone","d8cebf",0.47)
	master_cover=tint(b,"ivory","f4ead5",0.391)
	alternate_cover=tint(b,"ivory","d9cbb8",0.432)
	if small:
		b.box(Vector3(0,4.463,0),Vector3(15.699,0.251,15.886),PEARL)
		for s in [-1.0,1.0]:
			b.box(Vector3(s*6.451,0.009,0),Vector3(0.044,0.005,15.786),champagne)
	_chamber(b,small)
	finish(b)


func _checked_inlay(b, small: bool):
	var pitch := 0.299 if small else 0.49
	const COLUMNS := 12
	const ROWS := 21
	var w := COLUMNS * pitch
	var d := ROWS * pitch
	var basalt = b.mat("tile").duplicate()
	basalt.albedo_color = Color("595757" if small else "81858a")
	basalt.roughness = 0.237
	b.box(Vector3(0,0.003,0),Vector3(w+0.354,0.013,d+0.354),nickel,0,false,0.005)
	b.box(Vector3(0,0.011,0),Vector3(w+0.297,0.009,d+0.297),"stone")
	b.box(Vector3(0,0.017,0),Vector3(w+0.059,0.008,d+0.059),nickel)
	for i in COLUMNS:
		for j in ROWS:
			var x := pitch * (i - (COLUMNS-1)*0.5)
			var z := pitch * (j - (ROWS-1)*0.5)
			var stone: Material = basalt if (i+j)%2 else (limestone if small else b.mat("tile"))
			b.box(Vector3(x,0.023,z),Vector3(pitch-0.001,0.008,pitch-0.001),stone)
	for s in [-1.0,1.0]:
		b.box(Vector3(0,0.017,s*(d*0.5+0.079)),Vector3(w+0.071,0.008,0.016),honey)
		b.box(Vector3(s*(w*0.5+0.079),0.017,0),Vector3(0.016,0.008,d+0.071),honey)


func _station(b,p: Vector3,yaw: float,width: float,kind: int):
	# A suspended-looking solid core, shadow gap, luminous radial apron and glass lip.
	var g = b.group(p,yaw)
	g.shade(Vector3.ZERO,width+0.118,1.147)
	_race(g,Vector3(0,0.044,0),width-0.209,0.716,0.088,nickel)
	_race(g,Vector3(0,0.104,0),width-0.227,0.678,0.035,honey)
	_race(g,Vector3(0,0.469,0),width-0.123,0.756,0.695,limestone,true)
	_race(g,Vector3(0,0.783,0),width-0.101,0.774,0.056,nickel)
	_race(g,Vector3(0,0.848,0),width-0.101,0.773,0.071,pearl_light)
	_race(g,Vector3(0,0.897,0),width,0.879,0.043,"veneer")
	_race(g,Vector3(0,0.933,0),width+0.005,0.88,0.058,"tile")
	_race(g,Vector3(0,0.966,0),width-0.139,0.736,0.018,"glass")
	for s in [-1.0,1.0]:
		var side = g.group(Vector3(0,0,s*0.381),PI if s<0.0 else 0.0)
		_pane(side,Vector3(0,0.452,0.004),width-0.983,0.654,0,0.243 if small_room else 0.39,0.541 if small_room else 0.53)
		for q in [-1.0,1.0]:
			side.box(Vector3(q*(width-0.978)*0.5,0.452,0.007),Vector3(0.012,0.655,0.019),nickel)
	if kind == 0:
		g.cyl(Vector3(0,1.003,0),0.179,0.042,nickel,false,32,0.107)
		g.cyl(Vector3(0,1.104,0),0.089,0.174,"stone",false,32,0.266)
		_rim(g,Vector3(0,1.204,0),0.23,0.269,0.029,nickel)
		g.cyl(Vector3(0,1.186,0),0.232,0.016,honey)
	else:
		var control = g.group(Vector3(0,0.978,0.076),PI)
		control.box(Vector3(0,0.029,0),Vector3(0.412,0.058,0.214),nickel,0,false,0.024)
		control.block(Vector3(0,0.076,0),Vector3(0.452,0.044,0.247),nickel,Vector3(0.354,0,0))
		control.block(Vector3(0,0.102,0.011),Vector3(0.392,0.011,0.198),"#5c7b89",Vector3(0.354,0,0))
		_status(control,Vector3(0,0.109,0.014),0.393,0.198,0.354)


func _north_pair(b, small: bool):
	var x := -3.526 if small else -4.882
	var span := 1.32 if small else 2.042
	var height := 1.618 if small else 2.698
	var r := 0.213 if small else 0.278
	for s in [-1.0,1.0]:
		var g = b.group(Vector3(x,0,s*span))
		g.shade(Vector3.ZERO,r*3.96,r*3.96)
		g.cyl(Vector3(0,0.066,0),r*1.54,0.127,shadow,true,56,r*1.483)
		g.cyl(Vector3(0,0.144,0),r*1.476,0.041,champagne,false,56,r*1.373)
		g.cyl(Vector3(0,0.222,0),r*1.346,0.111,limestone,false,56,r)
		g.cyl(Vector3(0,0.292,0),r*1.016,0.042,honey,false,56,r*1.018)
		g.cyl(Vector3(0,height*0.5+0.182,0),r*0.844,height-0.256,warm_slate if s<0.0 else limestone,false,56,r*0.713)
		g.cyl(Vector3(0,height*0.5+0.163,0),r*1.028,height-0.287,low_iron,true,56,r*0.884)
		for i in 4:
			var a:=i*HALF+0.736
			g.beam(_circle(r*1.028,a,0.301),_circle(r*0.875,a,height+0.042),0.009,nickel)
		g.cyl(Vector3(0,height+0.028,0),r*0.938,0.066,nickel,false,56)
		g.cyl(Vector3(0,height+0.088,0),r*0.89,0.058,pearl_light,false,56)
		g.cyl(Vector3(0,height+0.123,0),r*0.864,0.026,champagne,false,56)
		Capitals.modern(g,Vector3(0,height+.136,0),r*.94,r*1.827,s<0.0,HALF,limestone,champagne)
	b.box(Vector3(x,0.006,0),Vector3(1.084,0.012,span*1.069),champagne)
	b.box(Vector3(x,0.013,0),Vector3(1.017,0.011,span*1.023),warm_slate)
	for i in range(12):
		b.box(Vector3(x,0.019,(i-5.5)*0.068),Vector3(0.643,0.005,0.015),nickel)


func _vessel(g, points: Array, material):
	# Revolve a section about the centreline so that the pedestal, basin and
	# lip meet tangentially. The profile specifies (radius, elevation).
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sections:=points.size()
	for i in range(sections):
		var r:float=points[i][0]
		var height:float=points[i][1]
		for j in 72:
			var a:=TAU*j/72.0
			tool.set_uv(Vector2(j/72.0,i/float(sections-1)))
			tool.add_vertex(_circle(r,a,height))
	for i in sections-1:
		for j in 72:
			var a:=i*72+j
			var c:=i*72+(j+1)%72
			for q in [a,a+72,c+72,c+72,c,a]:
				tool.add_index(q)
	tool.generate_normals()
	g._place(tool.commit(),material,Basis.IDENTITY,Vector3.ZERO)


func _living_water(b,p: Vector3):
	# A central water bell casts a continuous sheet out over the shallow bowl.
	var g=b.group(p)
	g.shade(Vector3.ZERO,1.523,1.523)
	g.cyl(Vector3.UP*0.048,0.551,0.091,shadow,false,72,0.539)
	g.cyl(Vector3.UP*0.108,0.536,0.032,champagne,false,72,0.515)
	g.cyl(Vector3.UP*0.137,0.489,0.026,honey,false,72,0.47)
	_vessel(g,[[0.479,0.148],[0.449,0.186],[0.394,0.209],[0.338,0.246],[0.278,0.306],[0.236,0.377],[0.218,0.438],[0.214,0.491],[0.221,0.548],[0.251,0.603],[0.312,0.655],[0.423,0.714],[0.562,0.761],[0.679,0.814],[0.759,0.866],[0.803,0.923],[0.819,0.964],[0.812,0.993],[0.766,1.004],[0.729,0.972],[0.712,0.913],[0.666,0.887],[0.024,0.844]],"tile")
	g.ring(Vector3.UP*0.992,0.786,0.023,champagne)
	g.ring(Vector3.UP*0.968,0.815,0.009,nickel)
	g.ring(Vector3.UP*0.479,0.216,0.014,champagne)
	g.collider(Vector3(0,0.605,0),Vector3(1.233,0.729,1.233))
	g.cyl(Vector3.UP*1.056,0.106,0.382,champagne,false,56,0.087)
	g.cyl(Vector3.UP*1.225,0.084,0.072,nickel,false,56,0.201)
	var pool:=ShaderMaterial.new()
	pool.shader=WATER
	g.cyl(Vector3.UP*0.946,0.737,0.021,pool,false,76)
	g.cyl(Vector3.UP*1.271,0.202,0.022,pool,false,72)
	var sheet:=ShaderMaterial.new()
	sheet.shader=STREAM
	var sections=[]
	for j in range(19):
		var u:=j/18.0
		sections.append([0.197+0.193*(1.0-exp(-3.541*u)),1.278-0.345*u*u])
	_vessel(g,sections,sheet)


func _tall_glass(g,w:float,h:float):
	g.box(Vector3(0,h*0.5,0),Vector3(w,h,0.121),limestone,0,true)
	g.box(Vector3(0,0.318,0.076),Vector3(w,0.637,0.132),limestone)
	g.box(Vector3(0,0.635,0.134),Vector3(w,0.041,0.076),nickel)
	g.box(Vector3(0,h*0.5-0.198,0.076),Vector3(w-0.068,h-1.686,.076),"stone")
	g.box(Vector3(0,h-1.109,.125),Vector3(w-.067,.044,.057),pearl_light)
	for s in [-1.0,1.0]:
		g.box(Vector3(s*(w*0.5-0.03),h*0.5-0.178,0.146),Vector3(0.058,h-1.611,0.111),nickel)
	g.box(Vector3(0,h-1.042,0.153),Vector3(w,0.055,0.117),champagne)
	_bend(g,Vector3(0,h-0.998,0.161),w,0.988,0.142,PEARL)
	g.box(Vector3(0,h-0.931,0.123),Vector3(w,0.037,0.067),honey)


func _oculus(b, radius: float, y: float, pendant: bool):
	# Lucent centre, canted reveal and a panelled white annulus. The fittings are
	# embedded into four independent depth planes like the rotunda reference.
	var r := radius
	var scale := minf(1.0,r/4.3)
	b.cyl(Vector3(0,y-0.049,0),r,0.081,nickel,false,120)
	b.cyl(Vector3(0,y-0.102,0),r*0.969,0.061,PEARL,false,120)
	b.cyl(Vector3(0,y-0.149,0),r*0.672,0.048,"#c4d2d6",false,96)
	b.cyl(Vector3(0,y-0.178,0),r*0.473,0.028,"#cfdee3",false,96)
	for j in range(2):
		_rim(b,Vector3(0,y-0.227,0),r*(0.475+j*0.123),r*(0.48+j*0.123),0.105,nickel)
	var n := 18 if r<4.0 else 28
	for i in n:
		var a := i*TAU/n
		var delta := TAU/n
		b.arc(Vector3(0,y-0.392*scale-0.118,0),r*0.691,r*0.963,0.643*scale,a+0.001,a+delta-0.001,"plaster")
		b.downlight(_circle(r*0.883,a+delta*0.5,y-0.719*scale-0.117),0.071*scale+0.017)
		b.box(_circle(r*0.542,a,y-0.193),Vector3(0.016,0.033,r*0.316),nickel,a)
	_rim(b,Vector3(0,y-0.487*scale-0.118,0),r*0.681,r*0.691,0.337*scale,PEARL)
	_rim(b,Vector3(0,y-0.678*scale-0.118,0),r*0.676,r*0.696,0.046,pearl_light)
	_rim(b,Vector3(0,y-0.716*scale-0.118,0),r*0.698,r*0.717,0.028,nickel)
	_rim(b,Vector3(0,y-0.716*scale-0.118,0),r*0.74,r*0.755,0.028,pearl_light)
	_rim(b,Vector3(0,y-0.663*scale-0.118,0),r*0.962,r*0.966,0.09,nickel)
	if pendant:
		var drop := 1.557 if r>4 else 0.868
		for i in 6:
			var a := i*TAU/6
			b.beam(_circle(r*0.453,a,y-0.134),_circle(r*0.453,a,y-drop),0.008,nickel)
		_rim(b,Vector3(0,y-drop,0),r*0.414,r*0.491,0.119,nickel)
		_rim(b,Vector3(0,y-drop-0.065,0),r*0.427,r*0.459,0.03,pearl_light)


func _tribune(b,small:bool):
	# Three seats preside over the east station. They sit high enough for the
	# westernmost place to see their backs over the altar and the reader's desk.
	var half:=3.421 if small else 5.286
	var front:=-5.141 if small else -8.014
	var length:=2.319 if small else 2.642
	var rise:=0.327 if small else 0.493
	var x:=2.837 if small else 4.299
	var stair:=1.091 if small else 1.664
	var depth:=0.822 if small else 1.239
	var centre:=Vector3(0,rise*0.5,front-length*0.5)
	b.box(centre,Vector3(2*half,rise,length),limestone,0,true)
	b.box(Vector3(0,rise-0.074,front+0.009),Vector3(half*2,0.046,0.041),champagne)
	b.box(Vector3(0,rise-0.128,front+0.007),Vector3(half*2-0.144,0.017,0.028),honey)
	b.box(Vector3(0,rise,front-length*0.5),Vector3(2*half-0.034,0.023,length-0.06),warm_slate)
	for s in [-1.0,1.0]:
		_ramp(b,Vector3(x*s,0,front+depth),stair,rise,depth,2 if small else 3,limestone,PI)
		var p:=Vector3(s*(1.677 if small else 2.214),rise+0.011,front-1.173)
		_president(b,p,-s*0.214,1.936 if small else 2.276,1.066 if small else 1.193,alternate_cover,nickel)
		var lamp:=Vector3(s*(1.667 if small else 2.226),3.901 if small else 6.619,front+0.214)
		b.spot(lamp,p+Vector3.UP*0.908,Color("ffdfac"),1.417 if small else 3.463,4.834 if small else 8.072,31.0)
		var plinth = b.group(Vector3(s*(0.879 if small else 1.108),rise+0.012,front-0.867))
		plinth.cyl(Vector3(0,0.041,0),0.182,0.08,champagne,false,32,0.143)
		plinth.cyl(Vector3(0,0.314,0),0.105,0.496,flint,false,32,0.094)
		plinth.cyl(Vector3(0,0.576,0),0.179,0.046,honey,false,32,0.198)
		plinth.cyl(Vector3(0,0.627,0),0.202,0.072,nickel,false,32)
	var centre_p:=Vector3(0,rise+0.026,front-1.431)
	b.cyl(centre_p-Vector3.UP*0.018,0.779,0.039,champagne,false,60)
	_president(b,centre_p,0.0,2.387 if small else 2.876,1.277 if small else 1.377,master_cover)
	b.spot(Vector3(0,4.167 if small else 7.512,front+0.482),centre_p+Vector3.UP*1.078,Color("fff2d3"),1.903 if small else 4.079,4.893 if small else 8.351,36)


class CourtSun extends DirectionalLight3D:
	# This garden looks east. Sun and bollards follow the campus clock, independent
	# of any internal scene or power setting selected for the hall.
	var path_lights: Array
	func _process(_delta: float):
		if not is_visible_in_tree(): return
		var campus = get_parent().get_parent().get_parent()
		var live := campus.has_method("update_environment")
		var day := float(campus.get("daylight")) if live else 1.0
		var time := float(campus.get("clock_hour")) if live else 10.0
		light_energy=day*1.451
		rotation_degrees=Vector3(-maxf(7,65*sin((time-6)*PI/12)),(time-12)*11,0)
		for light in path_lights:
			light.light_energy=light.get_meta("peak")*clampf(1.18-day*1.91,0.0,1.0)


func _east_court(b):
	# A shallow garden beyond the glazing, with a clipped hedge run, a water
	# terrace and a second, less formal belt of trees above the boundary wall.
	var court=b.get_script().new()
	b.add_child(court)
	court.name="East garden"
	court.init(60,40,18)
	var nursery=Garden.new()
	var lawn=nursery._material("lawn")
	var water=nursery._material("water")
	var sun=CourtSun.new()
	sun.light_color=Color("fff2de")
	sun.light_cull_mask=8
	sun.shadow_caster_mask=8
	sun.shadow_enabled=true
	sun.shadow_opacity=.826
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=59.0
	court.add_child(sun)
	court.box(Vector3(0,-0.151,-33),Vector3(64,0.264,40),lawn)
	court.box(Vector3(0,-0.178,-14.671),Vector3(42,0.362,3.355),"tile")
	court.box(Vector3(0,0.905,-31.417),Vector3(48,1.842,0.36),limestone)
	court.box(Vector3(0,1.857,-31.417),Vector3(48.16,0.095,0.469),"tile")
	court.box(Vector3(0,-0.086,-19.733),Vector3(33.34,0.255,3.826),"stone")
	court.box(Vector3(0,0.037,-19.733),Vector3(32.899,0.042,3.414),water)
	for s:float in [-1.0,1.0]:
		court.box(Vector3(s*20.2,0.905,-22.209),Vector3(0.36,1.842,18.427),limestone)
		court.box(Vector3(s*20.2,1.857,-22.209),Vector3(0.469,0.095,18.427),"tile")
		for j in 6:
			var h:=8.31+2.671*sin(4.533*j-s)
			nursery._foliage(court,"thicket",Vector3(s*23.106,0,-12.142-j*4.72),Vector3(10,h,10),1.49*j)
			nursery._foliage(court,"hedge",Vector3(s*19.54,0,-14.48-j*3.015),Vector3(1.011,1.30,3.038),0)
		nursery.tree(court,Vector3(s*12.514,0,-24.013),8.70+0.53*s,0)
		nursery.tree(court,Vector3(s*8.673,0,-22.662),4.241-0.17*s,2)
		nursery.tree(court,Vector3(s*3.714,0,-26.815),9.02-0.26*s,3)
		nursery.tree(court,Vector3(s*15.827,0,-17.078),7.59+0.41*s,3)
		for j in 4:
			var p:=Vector3(s*(2.265+4.486*j),0,-16.872)
			court.cyl(p+Vector3.UP*.304,.069,.625,"bronze",false,16)
			court.cyl(p+Vector3.UP*.677,.067,.121,"!ffebb1",false,16)
			court.cyl(p+Vector3.UP*.763,.079,.051,"bronze",false,16)
			var l=court.light(p+Vector3.UP*.716,Color("ffd89e"),0,4.9)
			l.light_cull_mask=8
			l.set_meta("peak",1.136)
			sun.path_lights.append(l)
		var lamp=court.spot(Vector3(s*9.963,.079,-21.85),Vector3(s*12.1,5.01,-25),Color("ffeab7"),0,14.0,53.0)
		lamp.light_cull_mask=8
		lamp.set_meta("peak",5.852)
		sun.path_lights.append(lamp)
	for j in range(-6,7):
		var p:=Vector3(j*3.783,0,-35.819+1.721*cos(5.921*j))
		nursery._foliage(court,"thicket",p,Vector3(8.276,9.864+3.105*sin(j*1.77),10.389),j*1.76)
		nursery._foliage(court,"hedge",Vector3(j*3.783,0,-30.11),Vector3(3.756,1.029,1.146),0)
	court.finish()
	for v in court.get_children():
		if v is GeometryInstance3D:
			v.layers=8
			if not (v.material_override is StandardMaterial3D and v.material_override.transparency):
				v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _daylight(g,w:float,h:float):
	# The low-iron panes are a single surface. The stone rails and the head
	# cover the full opening even when looking back from the upper gallery.
	var sill:=0.654
	var top:=h-1.294
	var rail:=5.061
	var mid:=(top+sill)*0.5
	g.box(Vector3(0,sill*.5,0),Vector3(w,sill,.237),limestone)
	g.box(Vector3(0,sill-.009,.031),Vector3(w,.081,.383),nickel)
	g.box(Vector3(0,sill-.072,.174),Vector3(w,.031,.084),pearl_light)
	g.box(Vector3(0,(h+top)*.5,0),Vector3(w,h-top,.269),limestone)
	_bend(g,Vector3(0,top+.111,.192),w,h-top-.111,.139,PEARL)
	g.box(Vector3(0,top+.026,.106),Vector3(w,.095,.227),champagne)
	g.box(Vector3(0,top+.087,.175),Vector3(w,.033,.073),pearl_light)
	g.quad(Vector3(0,mid,0),w-.036,top-sill,low_iron)
	g.collider(Vector3(0,h*.5,.033),Vector3(w,h,.245))
	for s:float in [-1.0,1.0]:
		var x:=s*(w*.5-.020)
		g.box(Vector3(x,mid,.023),Vector3(.04,top-sill,.182),nickel)
		g.box(Vector3(x,mid,.111),Vector3(.032,top-sill,.032),champagne)
	g.box(Vector3(0,rail,.017),Vector3(w-.078,.062,.143),nickel)


func _grand_east(b):
	var h:=float(b.h)
	var z:=-12.738
	_east_court(b)
	b.box(Vector3(0,h*0.5,z),Vector3(6.538,h,0.294),limestone,0,true)
	_stone_strip(b,5.198,6.361,5.789,z+0.098)
	_pane(b,Vector3(0,5.194,z+0.218),6.112,5.922,0,0.844,0.642)
	# Gold is reserved for the ceremonial mark, other satin work stays neutral.
	var gilt:=tint(b,"brass","f0bc5e",.257)
	gilt.metallic=.666
	gilt.emission_enabled=true
	gilt.emission=Color("f7b64b")
	gilt.emission_energy_multiplier=.228
	b._place(OAM,gilt,Basis.from_scale(Vector3.ONE*2.897),Vector3(0,5.488,z+.35))
	for side in [-1.0,1.0]:
		for i in 3:
			var bay:=(12.0-3.269)/3.0
			var g=b.group(Vector3(side*(3.269+(.5+i)*bay),0,z))
			_daylight(g,bay,h)
		b.box(Vector3(side*3.243,h*0.5,z+0.162),Vector3(0.132,h,0.286),champagne)
		b.box(Vector3(side*3.139,5.194,z+0.238),Vector3(0.039,5.985,0.082),pearl_light)
		b.box(Vector3(side*3.121,8.514,z+0.223),Vector3(0.074,0.546,0.069),nickel)
		b.plant(Vector3(side*6.311,0,-12.056),2.604)
		b.plant(Vector3(side*6.983,0,-11.942),1.711)
		b.spot(Vector3(side*2.138,8.955,-9.421),Vector3(side*1.882,4.632,-12.134),Color("ffe9c4"),2.451,8.315,32.0)
	_tribune(b,false)


func _private_east(b):
	# A curved, softly lit recess replaces the public room's daylight wall.
	var r:=10.611
	var p:=Vector3(0,2.192,r-7.82)
	var centre:=_opal(b,r-0.304,0.202,3.603,0.491,"efe3cc")
	b.arc(p,r,r+0.141,4.382,PI-0.638,PI+0.638,warm_slate,true)
	for i in range(-1,2):
		var a:=PI+i*0.215
		b.arc(p,r-0.284,r,3.812,a-0.105,a+0.105,shadow)
		b.arc(p,r-0.304,r-0.295,3.603,a-0.101,a+0.101,centre)
		for s in [-1.0,1.0]:
			b.box(p+_circle(r-0.322,a+s*0.103),Vector3(0.028,3.672,0.028),champagne,a+s*0.102)
	for side in [-1.0,1.0]:
		var arc:float=PI+side*0.424
		b.arc(p,r-0.272,r-0.114,4.112,arc-0.093,arc+0.093,limestone)
		b.box(p+_circle(r-0.266,arc),Vector3(0.172,3.768,0.159),champagne,arc)
		b.box(p+_circle(r-0.361,arc),Vector3(0.064,3.655,0.046),honey,arc)
		b.box(Vector3(side*6.69,2.146,-6.085),Vector3(2.164,4.291,0.222),limestone,side*0.61,true)
		b.box(Vector3(side*6.586,3.993,-5.893),Vector3(2.136,0.082,0.277),nickel,side*0.61)
	b.arc(p+Vector3.UP*1.927,r-0.499,r-0.019,0.229,PI-0.637,PI+0.637,champagne)
	b.arc(p+Vector3.UP*1.812,r-0.325,r-0.272,0.042,PI-0.611,PI+0.611,honey)
	_tribune(b,true)


func _private_envelope(b):
	# The centre pendant and concealed side coves leave room for the
	# sculpted capitals to read against the pale travertine wall.
	var e:=Vector3(0,4.286,0)
	b.cyl(e,3.921,0.084,limestone,false,112)
	_rim(b,e-Vector3.UP*0.099,3.361,3.661,0.132,nickel)
	_rim(b,e-Vector3.UP*0.178,3.543,3.606,0.023,pearl_light)
	_rim(b,e-Vector3.UP*0.092,2.843,2.871,0.088,nickel)
	b.cyl(e-Vector3.UP*0.079,2.77,0.111,PEARL,false,96)
	for j in 4:
		var a:=TAU*j/4+0.552
		b.beam(e+_circle(1.772,a),e+_circle(1.772,a,-0.511),0.008,shadow)
	_rim(b,e-Vector3.UP*0.498,1.691,1.857,0.128,nickel)
	_rim(b,e-Vector3.UP*0.571,1.744,1.798,0.043,pearl_light)
	for s in [-1.0,1.0]:
		var wall=b.group(Vector3(s*7.683,0,0),-s*HALF)
		for i in 4:
			var g=wall.group(Vector3((i-1.5)*3.881,0,0))
			g.box(Vector3(0,2.167,-0.094),Vector3(3.878,4.332,0.188),warm_slate,0,true)
			g.box(Vector3(0,0.413,0.073),Vector3(3.872,0.826,0.144),limestone)
			g.box(Vector3(0,0.791,0.147),Vector3(3.866,0.044,0.027),champagne)
			g.box(Vector3(0,2.036,0.022),Vector3(3.586,2.303,0.047),flint)
			_pane(g,Vector3(0,2.067,0.059),3.551,2.202,0,0.427,0.635)
			_bend(g,Vector3(0,3.257,0.041),3.876,0.942,0.134,limestone)
			g.box(Vector3(0,3.199,0.09),Vector3(3.513,0.042,0.074),champagne)
			g.box(Vector3(-1.887,2.064,0.093),Vector3(0.116,4.101,0.185),nickel)
		b.box(Vector3(6.051*s,4.233,0),Vector3(1.728,0.239,15.897),limestone)
		b.box(Vector3(s*5.181,4.159,0),Vector3(0.044,0.04,15.882),pearl_light)
		b.box(Vector3(s*6.911,4.109,0),Vector3(.044,.031,15.87),pearl_light)
		var rear=b.group(Vector3(s*4.89,0,7.823),PI)
		rear.box(Vector3(0,2.144,0),Vector3(5.838,4.288,0.127),warm_slate)
		rear.box(Vector3(0,2.147,0.126),Vector3(5.336,3.16,0.114),limestone)
		rear.box(Vector3(0,0.531,0.139),Vector3(5.334,0.038,0.06),champagne)
		for j in [-1.0,1.0]:
			var p:=Vector3(5.137*s,3.931,2.536*j)
			b.cyl(p,0.106,0.079,champagne,false,20)
			b.cyl(p-Vector3.UP*0.046,0.064,0.018,pearl_light,false,20)
			b.spot(p,Vector3(6.216*s,0.425,2.411*j),Color("ffdaaf"),1.467,5.389,38)
	b.light(Vector3(0,2.839,0),Color("ffe9c8"),1.161,6.381)


func _edge_glass(g,length: float,rise := 0.0,end_post:=true):
	var t:=Vector3(length,-rise,0)
	var shoe:=.192
	_rail_profile(g,-t*.5,t*.5,[[0.0,shoe,.149,nickel],[shoe,shoe+.023,.155,pearl_light],[shoe+.023,1.003,0.0,low_iron],[1.003,1.024,.052,pearl_light],[1.024,1.079,.084,nickel]])
	var n:=ceili(t.length()/1.46)
	var slope:=atan2(rise,length)
	g.collider(Vector3(0,.561,0),Vector3(t.length(),1.121*cos(slope),.149),Vector3(0,0,-slope))
	for j in range(0 if end_post else 1,n+int(end_post)):
		var centre:=t*(float(j)/n-.5)
		g.cyl(centre+Vector3.UP*.581,.014,.902,nickel,false,12)


func _gallery(b):
	const DECK := 4.11
	const START := -10.439
	const END := -1.889
	const REAR := 10.11
	const EDGE := 8.828
	const WIDTH := 2.916
	const RUN := END - START
	var grade := atan2(DECK,RUN)
	var length := REAR - END
	var mid := (REAR+END)*0.5
	var top := float(b.h)-DECK-0.611
	for s in [-1.0,1.0]:
		var x: float = s*(EDGE+WIDTH*0.5)
		b.box(Vector3(x,DECK-0.234,mid),Vector3(WIDTH,0.468,length),"plaster",0,true)
		b.box(Vector3(s*EDGE,DECK-0.298,mid),Vector3(0.041,0.059,length),nickel)
		b.box(Vector3(s*EDGE,DECK-0.194,mid),Vector3(0.051,0.048,length),pearl_light)
		_edge_glass(b.group(Vector3(s*EDGE,DECK,mid),HALF),length,0.0,false)
		_ramp(b,Vector3(x,0,START),WIDTH,DECK,RUN,24,"tile")
		for q in [-1.0,1.0]:
			var rail = b.group(Vector3(x+q*(WIDTH*0.5),DECK*0.5,START+RUN*0.5),HALF)
			_edge_glass(rail,RUN,DECK)
		var face := Vector3(s*(EDGE-0.057),DECK*0.5-0.056,START+RUN*0.5)
		var hyp := Vector2(DECK,RUN).length()
		b.block(face,Vector3(0.174,0.327,hyp-0.294),"plaster",Vector3(-grade,0,0))
		b.block(face+Vector3(-s*0.089,-0.073,0),Vector3(0.037,0.048,hyp-0.347),pearl_light,Vector3(-grade,0,0))
		for j in range(1,12):
			var h := DECK*j/12.0
			var z := START+(j+0.5)*RUN/12.0
			b.box(Vector3(x,h*0.5,z),Vector3(WIDTH-0.026,h*0.996,RUN/12.0-0.0014),"stone",0,true)
		for j in 3:
			var z := END+2.0+4.0*j
			var wall = b.group(Vector3(s*11.831,0,z),-s*HALF)
			_ribbon(wall,3.99,0,3.631,0)
			b.downlight(Vector3(x,DECK-0.472,z),0.111)
		for j in 4:
			var wall = b.group(Vector3(s*9.218,0,END+0.336+3.881*j),-s*HALF)
			_rib(wall,0.354,3.626)
		# Continuous fascia where the gallery ribs meet the soffit.
		b.box(Vector3(s*(7.64+EDGE)*.5,(3.623+DECK)*.5,mid),Vector3(EDGE-7.64,DECK-3.623,length),"plaster")
		b.box(Vector3(s*7.644,3.901,mid),Vector3(0.039,0.049,length),nickel)
		b.box(Vector3(s*7.639,3.831,mid),Vector3(0.02,0.04,length),pearl_light)
		for j in 3:
			b.downlight(Vector3(s*8.112,3.621,END+2.0+4.0*j),0.083)
		b.box(Vector3(s*10.928,9.492,0),Vector3(1.894,0.602,25.63),"plaster")
		b.box(Vector3(s*10.08,9.097,0),Vector3(0.376,0.195,25.211),"plaster")
		b.box(Vector3(s*9.891,9.151,0),Vector3(0.014,0.056,25.201),pearl_light)
		
		var upper = b.group(Vector3(s*11.831,DECK,0),-s*HALF)
		# The wall over both flights is one continuous glazed clerestory.
		# No returns or curved bases terminate part-way up the stairs.
		for k in 3:
			var bay:=(END+12.631)/3.0
			var section=b.group(Vector3(s*11.831,0,-12.631+(k+.5)*bay),-s*HALF)
			_tall_glass(section,bay-.002,9.189)
		for k in 3:
			var segment = upper.group(Vector3(s*(END+2.0+k*4.0),0,0))
			_ribbon(segment,3.991,0,top,0)
			var rib=segment.group(Vector3(-s*1.417,0,0))
			_rib(rib,0.377,top-0.191)
		var return_bay=upper.group(Vector3((REAR+12.53)*.5*s,0,0))
		_ribbon(return_bay,12.53-REAR-.003,0,top,0)
		for j in 10:
			_seat(b,Vector3(s*10.811,DECK,END+2.024+0.823*j),-s*HALF,"fabric")
	b.box(Vector3(0,DECK-0.234,11.432),Vector3(23.486,0.468,2.644),"plaster",0,true)
	b.box(Vector3(0,DECK-0.298,REAR),Vector3(17.657,0.059,0.041),nickel)
	b.box(Vector3(0,DECK-0.194,REAR),Vector3(17.661,0.048,0.051),pearl_light)
	_edge_glass(b.group(Vector3(0,DECK,REAR)),EDGE*2)
	for j in 5:
		var bay = b.group(Vector3((j-2)*4.517,DECK,12.814),PI)
		_ribbon(bay,4.507,0,top,0)
		b.downlight(Vector3((j-2)*4.511,DECK-0.47,11.399),0.104)
	for s in [-1.0,1.0]:
		for j in 8:
			_seat(b,Vector3(s*(1.076+0.833*j),DECK,11.805),PI,"fabric")




func _chamber(b, small: bool):
	var hw := float(b.w)*0.5
	var hd := float(b.d)*0.5
	var h := float(b.h)
	var reach := 4.127 if small else 6.387
	_checked_inlay(b,small)
	_station(b,Vector3(0,0,-reach),0,2.167 if small else 2.679,0)
	_station(b,Vector3(0,0,reach),PI,1.728,1)
	_station(b,Vector3(3.116 if small else 4.329,0,0),-HALF,1.831,2)
	_north_pair(b,small)
	_living_water(b,Vector3(3.629 if small else 4.676,0,3.211 if small else 5.143))
	# Auxiliary east stand with a raised, edge-lit glass reading surface.
	var desk = b.group(Vector3(3.977 if small else 2.837,0,-reach-0.36),-0.286)
	desk.shade(Vector3.ZERO,0.915,0.797)
	_race(desk,Vector3(0,0.043,0),0.794,0.569,0.086,nickel)
	_race(desk,Vector3(0,0.481,0),0.646,0.412,0.812,"stone",true)
	_race(desk,Vector3(0,0.901,0),0.784,0.566,0.047,honey)
	_race(desk,Vector3(0,0.936,0),0.881,0.614,0.055,"glass")
	desk.block(Vector3(0,1.033,0),Vector3(0.478,0.036,0.329),nickel,Vector3(0.292,0,0))
	_status(desk,Vector3(0,1.053,0.007),0.443,0.296,0.292)

	if small:
		_private_east(b)
		_private_envelope(b)
	else:
		_grand_east(b)
		_gallery(b)
		_oculus(b,7.543,h-0.065,true)
		for s in [-1.0,1.0]:
			var rear=b.group(Vector3(s*(hw*0.5+1.524),0,hd-0.179),PI)
			_ribbon(rear,hw-3.419,0,3.623,0)
			for j in [-1.0,1.0]:
				b.spot(Vector3(s*5.048,h-0.897,j*0.42*hd),Vector3(s*0.482*hw,0.41,j*0.28*hd),Color("ffefd7"),3.621,13.3,39)
			for i in 6:
				var z:float=(i-2.5)*3.746
				var x:float=s*hw*0.734
				b.box(Vector3(x,h-0.138,z),Vector3(0.964,0.221,1.659),PEARL,0,false,0.106)
				b.box(Vector3(x,h-0.248,z),Vector3(0.098,0.035,1.278),pearl_light,0,false,0.013)
			b.light(Vector3(s*0.42*hw,2.533,-reach-0.475),Color("ffe7c5"),1.311,6.661)
		b.light(Vector3(0,h*0.61,0),Color("ffefd7"),3.426,15.12)
		b.light(Vector3(0,2.277,reach+0.2),Color("fbe9d7"),0.919,5.736)
	for s in [-1.0,1.0]:
		for j in range(10 if small else 19):
			var z:float=(j-4.5)*1.041+0.238 if small else (j-9)*0.831
			if small:
				_seat(b,Vector3(s*5.972,0,z),-s*HALF,alternate_cover,true)
			else:
				_seat(b,Vector3(s*7.141,0,z),-s*HALF,cashmere)
