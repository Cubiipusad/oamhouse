extends "res://rooms/halls_common.gd"
## A decastyle rotunda. A clear ambulatory connects all ten places, with a
## second route around the outside of the colonnade. The floor is level.
const PLACES := 10
const BAY := TAU / PLACES
const STONE_R := 8.173
const OVAL := 3.517
const STRATA=preload("res://rooms/halls_panels.gdshader")
var basalt: Material
var travertine: Material
var mat: Material
var suede: Material
var marble: Material

func build(b):
	prepare(b,0.507)
	basalt=tint(b,"tile","544d46",0.25)
	travertine=tint(b,"stone","cac1b1",0.397)
	mat=tint(b,"carpet","766759",0.827)
	suede=tint(b,"ivory","ccbaa1",0.5)
	marble=tint(b,"tile","c6bdaf",0.296)
	_ground(b)
	_drum(b)
	_vault(b)
	_conversation(b)
	_console(b)
	finish(b)


func _ground(b):
	# Stone bands alternate with woven material for a quieter central floor.
	b.cyl(Vector3(0,0.004,0),11.439,0.009,marble,false,160)
	b.cyl(Vector3(0,0.011,0),5.387,0.009,mat,false,160)
	for p in [[1.39,1.412,champagne],[1.478,1.504,champagne],[4.85,4.87,champagne],[5.297,5.315,nickel],[5.34,5.613,basalt],[5.623,5.685,champagne],[6.762,6.785,champagne],[7.333,7.586,basalt],[7.599,7.639,champagne],[8.769,8.815,champagne],[10.694,10.815,basalt]]:
		_rim(b,Vector3(0,0.021,0),p[0],p[1],0.009,p[2])
	for j in PLACES:
		var a:=BAY*(j+0.5)
		b.box(_circle(6.508,a,0.022),Vector3(0.025,0.008,1.668),champagne,a)
		b.box(_circle(9.703,a,0.022),Vector3(0.018,0.008,1.711),nickel,a)
		b.arc(Vector3(0,0.016,0),5.761,7.268,0.011,a-BAY*0.5+0.001,a+BAY*0.5-0.001,limestone)


func _drum(b):
	var gap:=0.259
	b.arc(Vector3(0,4.732,0),11.415,11.771,9.463,gap,TAU-gap,travertine,true)
	b.arc(Vector3(0,0.391,0),11.145,11.444,0.78,gap,TAU-gap,basalt)
	b.arc(Vector3(0,0.797,0),11.133,11.441,0.042,gap,TAU-gap,champagne)
	b.arc(Vector3(0,0.84,0),11.293,11.449,0.039,gap,TAU-gap,honey)
	b.arc(Vector3(0,9.038,0),10.904,11.631,1.511,0,TAU,travertine)
	for i in PLACES:
		var a:=BAY*i
		var pillar:=a+BAY*0.5
		_pier(b,pillar)
		for q in [-1.0,1.0]:
			var edge:float=pillar+q*0.018
			b.box(_circle(11.224,edge,4.312),Vector3(0.124,8.623,0.318),nickel,edge)
		b.box(_circle(11.132,pillar,4.313),Vector3(0.339,8.628,0.542),limestone,pillar)
		if i==0: continue
		_display(b,i,a)
	for s in [-1.0,1.0]:
		b.box(Vector3(s*3.105,4.124,11.951),Vector3(0.465,8.233,1.944),travertine,0,true)
		b.box(Vector3(2.891*s,1.637,11.029),Vector3(0.06,3.274,0.077),champagne)
	b.box(Vector3(0,5.728,12.266),Vector3(5.809,4.671,1.219),travertine)
	b.box(Vector3(0,3.594,11.523),Vector3(6.272,0.356,0.465),nickel)
	b.box(Vector3(0,3.521,11.286),Vector3(5.683,0.028,0.023),honey)


func _display(b, number:int, a:float):
	const SIZE=Vector2(3.294,5.856)
	var frame=b.group(_circle(10.936,a,4.221),PI+a)
	var wallpaper:=ShaderMaterial.new()
	wallpaper.shader=STRATA
	wallpaper.set_shader_parameter("panel",float(9-number))
	glazings[wallpaper.get_instance_id()]=wallpaper
	frame.box(Vector3(0,0,-.215),Vector3(3.781,6.389,.165),basalt,0,false,.052)
	frame.box(Vector3(0,0,-.135),Vector3(3.646,6.227,.051),honey,0,false,.025)
	frame.box(Vector3(0,0,-.081),Vector3(3.605,6.181,.136),travertine,0,false,.041)
	frame.box(Vector3(0,0,.004),Vector3(3.455,6.018,.095),nickel,0,false,.031)
	frame.box(Vector3(0,0,.042),Vector3(3.402,5.968,.046),shadow,0,false,.018)
	frame.collider(Vector3(0,0,-.112),Vector3(3.71,6.387,.356))
	var origin:=Vector3(0,0,.071)
	frame.quad(origin,SIZE.x,SIZE.y,wallpaper)
	b.root.terminals.append([frame.xf*Transform3D(Basis.IDENTITY,origin),4,"wall",SIZE])
	frame.box(Vector3(0,-3.293,-.071),Vector3(.484,.181,.236),basalt,0,false,.051)
	frame.letters(Vector3(0,-3.29,.048),"%02d"%number,.085,.301,pearl_light)
	for side in [-1.0,1.0]:
		frame.box(Vector3(1.988*side,0,-.209),Vector3(.089,6.451,.185),travertine)
		frame.box(Vector3(1.988*side,0,-.11),Vector3(.019,6.411,.021),champagne)


func _console(b):
	# On the right on arrival, outside the long central sight line.
	b.set_meta("console",Vector3(1.906,0,10.27))
	var g=b.group(Vector3(2.426,0,10.198),-.89)
	g.shade(Vector3(0,.02,0),.989,.773)
	_race(g,Vector3(0,.078,0),.859,.416,.108,nickel)
	_race(g,Vector3(0,.161,0),.796,.391,.053,honey)
	_race(g,Vector3(0,.527,0),.705,.32,.722,limestone,true)
	_race(g,Vector3(0,.94,0),.774,.386,.096,champagne)
	g.block(Vector3(0,1.004,0),Vector3(.734,.081,.434),shadow,Vector3(.468,0,0))
	_status(g,Vector3(0,1.05,.023),.691,.396,.468)
	g.letters(Vector3(0,.729,.161),"Displays",.053,.432,shadow)


func _pier(b, angle: float):
	# Each member turns inward through the same radius as its soffit. Both the
	# shaft and the inlaid metal line run without a break into the ceiling.
	var g=b.group(_circle(STONE_R,angle),PI+angle)
	g.shade(Vector3.ZERO,1.863,1.734)
	g.cyl(Vector3(0,0.086,0),0.882,0.164,basalt,false,56,0.845)
	g.cyl(Vector3(0,0.194,0),0.829,0.052,champagne,false,56,0.784)
	g.cyl(Vector3(0,0.286,0),0.775,0.135,travertine,false,56,0.691)
	g.cyl(Vector3(0,0.372,0),0.664,0.038,honey,false,56,0.643)
	g.box(Vector3(0,2.646,0),Vector3(1.049,4.585,0.882),limestone,0,true,0.073)
	g.box(Vector3(0,2.639,-0.451),Vector3(0.514,4.565,0.067),champagne,0,false,0.032)
	g.box(Vector3(0,2.617,-0.495),Vector3(0.403,4.458,0.026),travertine)
	var spring:=4.926
	var radius:=2.719
	_bend(g,Vector3(0,spring,0.442),1.049,radius,0.884,limestone)
	for s in [-1.0,1.0]:
		var x:float=0.426*s
		g.box(Vector3(x,2.634,0.445),Vector3(0.035,4.585,0.017),champagne)
		_bend(g,Vector3(x,spring,0.454),0.035,radius-0.012,0.02,champagne)
		g.box(Vector3(s*0.535,2.635,0.027),Vector3(0.044,4.568,0.065),champagne)
		g.box(Vector3(s*0.541,2.63,0.033),Vector3(0.041,4.494,0.031),honey)
	g.spot(Vector3(0,0.457,0.612),Vector3(0.02,4.56,0.257),Color("ffce91"),2.136,6.28,16.5)
	g.cyl(Vector3(0,0.397,0.571),0.077,0.064,champagne,false,24)
	g.cyl(Vector3(0,0.438,0.571),0.061,0.013,honey,false,24)


func _vault(b):
	# A coffered annulus over the walk, with a deeper central well above the
	# conversation circle. The floating rings have real suspension rods.
	for i in PLACES:
		var a:=BAY*i
		var gap:=BAY*0.5-0.012
		b.arc(Vector3.UP*8.394,5.026,11.298,0.253,a-gap,a+gap,PEARL)
		b.box(_circle(8.143,a+BAY*0.5,8.277),Vector3(0.078,0.22,6.112),champagne,a+BAY*0.5)
		for j in [-1,0,1]:
			b.downlight(_circle(9.302,a+j*0.113,8.257),0.071)
		for radius in [5.498,7.806,10.882]:
			b.arc(Vector3.UP*8.217,radius,radius+0.031,0.114,a-BAY*0.5,a+BAY*0.5,nickel)
		b.arc(Vector3.UP*7.986,4.346,5.082,1.041,a-BAY*0.5+0.001,a+BAY*0.5-0.001,travertine)
		b.arc(Vector3.UP*7.498,4.335,4.835,0.08,a-BAY*0.5,a+BAY*0.5,champagne)
		b.arc(Vector3.UP*7.437,4.527,4.627,0.053,a-BAY*0.5,a+BAY*0.5,honey)
		b.downlight(_circle(4.91,a,7.454),0.083)
	for j in range(6):
		var r:=4.331-0.369*j
		var y:=7.648+j*0.246
		_rim(b,Vector3.UP*y,r-0.365,r+0.015,0.385,limestone if j%2==0 else PEARL)
		_rim(b,Vector3.UP*(y-0.2),r-0.377,r-0.335,0.033,champagne)
		_rim(b,Vector3.UP*(y-0.109),r-0.382,r-0.359,0.044,honey)
	b.cyl(Vector3.UP*9.027,2.316,0.18,pearl_light,false,120)
	_rim(b,Vector3.UP*8.891,2.112,2.162,0.122,champagne)
	var crown=KineticOculus.new()
	crown.name="Assembly • suspended oculus"
	b.add_child(crown)
	crown.mount(b,nickel,champagne,pearl_light)


class KineticOculus extends Node3D:
	var rings: Array[Node3D]
	var cables: Array[MeshInstance3D]
	var current:float=-1.0
	func _part(g,geom,finish,p):
		var body:=MeshInstance3D.new()
		body.mesh=geom
		body.material_override=finish
		body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(body)
		body.position=p
		return body

	func mount(b,metal,trim,lit):
		for i in 3:
			var r:=3.396-i*0.545
			var channel:=Node3D.new()
			add_child(channel)
			rings.append(channel)
			for s in [0,1,2]:
				var offset:float=[0,-0.063,0.063][s]
				var tube:float=[0.091,0.046,0.052][s]
				var geo:=TorusMesh.new()
				geo.inner_radius=r-tube
				geo.outer_radius=r+tube
				geo.rings=144
				geo.ring_segments=10
				var finish=[metal,lit,trim][s]
				_part(channel,geo,finish,Vector3.UP*offset)
			for n in 5:
				var a:float=(n+i/3.0)*TAU/5
				var cable:=CylinderMesh.new()
				cable.top_radius=0.007
				cable.bottom_radius=0.007
				cable.height=1.0
				cable.radial_segments=8
				cables.append(_part(self,cable,trim,Vector3(r*sin(a),0,r*cos(a))))
		_set_drop(0.261)

	func _set_drop(t:float):
		current=t
		for i in 3:
			var length:=2.371+0.304*i+t*(0.627+i*0.334)
			rings[i].position.y=8.891-length
			for j in 5:
				var cable=cables[i*5+j]
				cable.position.y=8.891-length*0.5
				cable.scale.y=length

	func _process(delta):
		if not is_visible_in_tree(): return
		var level:=float(get_parent().get_meta("lights",1.0))
		var target:=clampf((1.3-level)/1.15,0.0,1.0)
		if current!=target:
			_set_drop(move_toward(current,target,delta*0.714))


func _conversation(b):
	# No rows, per-seat consoles or barrier between speakers.
	for j in PLACES:
		var a:float=BAY*(j+0.5)
		_president(b,_circle(OVAL,a,0.022),PI+a,1.675,1.142,suede)
	# Low central focus in dark marble, edged with a thin line of light.
	b.cyl(Vector3.UP*0.084,1.126,0.131,basalt,true,84,1.074)
	b.cyl(Vector3.UP*0.172,1.036,0.052,champagne,false,84,0.958)
	b.cyl(Vector3.UP*0.269,0.959,0.158,basalt,false,84,0.872)
	b.cyl(Vector3.UP*0.36,0.887,0.033,honey,false,84,1.008)
	b.cyl(Vector3.UP*0.411,1.144,0.091,champagne,false,84,1.233)
	b.cyl(Vector3.UP*0.492,1.234,0.074,flint,true,96)
	_rim(b,Vector3.UP*0.534,1.061,1.081,0.009,nickel)
	b.cyl(Vector3.UP*0.537,0.993,0.015,basalt,false,84)
	for s in [-1.0,1.0]:
		b.light(Vector3(2.214*s,3.216,0),Color("ffeed4"),1.425,7.496)
		b.spot(Vector3(0,6.779,s*3.774),Vector3(0,0.216,s*1.368),Color("ffe4b4"),4.182,8.923,37.0)
