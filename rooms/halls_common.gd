extends RefCounted
## Architectural systems for the two assembly floors.
## Local -Z is ceremonial east. The historical references only govern the plan.

const HALF := PI / 2.0
const ICE := "!efe6d2"
const PEARL := "#e8e2d9"
const CHALK := "#dbd6ce"
const REVEAL := "#889594"
const FRIT := preload("res://rooms/halls_frit.gdshader")
const STREAM := preload("res://rooms/halls_stream.gdshader")
const WATER := preload("res://rooms/halls_water.gdshader")
const PRESENT := preload("res://rooms/halls_present.gdshader")
const CONSOLE := preload("res://rooms/halls_console.gdshader")
const OAM := preload("res://art/suites_oam.obj")
var console_face: ShaderMaterial
var handrails:Dictionary={}
var glazings := {}
static var profiles := {}
static var insignia: StandardMaterial3D


var nickel: StandardMaterial3D
var champagne: StandardMaterial3D
var limestone: StandardMaterial3D
var flint: StandardMaterial3D
var biscuit: StandardMaterial3D
var mink: StandardMaterial3D
var cashmere: StandardMaterial3D
var shadow: StandardMaterial3D
var honey: StandardMaterial3D
var pearl_light: StandardMaterial3D
var linen: StandardMaterial3D
var lignum: StandardMaterial3D

func finish(b):
	for material in handrails:
		var tool:SurfaceTool=handrails[material]
		tool.index()
		b._place(tool.commit(),material,Basis.IDENTITY,Vector3.ZERO)
	handrails.clear()
	if not glazings.is_empty():
		var driver := Aperture.new()
		driver.name = "Daylight • glazing"
		driver.finishes=glazings.values()
		b.add_child(driver)

func tint(b, source: String, colour: String, rough: float = -1.0) -> StandardMaterial3D:
	var paint = b.mat(source).duplicate()
	paint.albedo_color=Color(colour)
	if rough>0.0: paint.roughness=rough
	return paint

func _lamp(b, colour: String, output: float) -> StandardMaterial3D:
	var m = tint(b,"white",colour,0.41)
	m.emission_enabled=true
	m.emission=Color(colour)
	m.emission_energy_multiplier=output
	if not b.has_meta("hall_lamps"):
		b.set_meta("hall_lamps",[])
	b.get_meta("hall_lamps").append([m,output])
	return m

func prepare(b, factor := 1.0):
	# The shell comes with four general room lights. Give the stage and private
	# chambers a much lower base level, including when controlled from the phone.
	for pair in b.fixtures:
		pair[1]*=factor
		pair[0].light_energy=pair[1]
	nickel=tint(b,"chrome","d9cdb8",0.314)
	champagne=tint(b,"brass","b79c75",0.327)
	limestone=tint(b,"stone","e9e2d7",0.431)
	flint=tint(b,"tile","747579",0.299)
	biscuit=tint(b,"ivory","c5b49e",0.477)
	mink=tint(b,"fabric","756d68",0.733)
	cashmere=tint(b,"fabric","e4d6c1",0.74)
	linen=tint(b,"ivory","ede0c6",0.461)
	shadow=tint(b,"bronze","4d4540",0.386)
	lignum=tint(b,"walnut","a38b76",0.42)
	honey=_lamp(b,"ffca8a",0.861)
	pearl_light=_lamp(b,"fff2d9",0.603)
	var dimmer=WarmLight.new()
	dimmer.name="Coves • ballast"
	b.add_child(dimmer)

class WarmLight extends Node:
	var last: float = -1.0
	func _process(_delta: float):
		var parent = get_parent()
		if not parent.is_visible_in_tree(): return
		var power := float(parent.get_meta("lights",1.0))
		if absf(last-power)<0.003:return
		last=power
		for pair in parent.get_meta("hall_lamps"):
			pair[0].emission_energy_multiplier=pair[1]*power

class Aperture extends Node:
	var finishes: Array
	var day := -1.0
	var light := -1.0

	func _process(_delta: float):
		var room := get_parent() as Node3D
		if not room.is_visible_in_tree(): return
		var wing := room.get_parent()
		var sky := float(wing.get("daylight")) if wing.has_method("update_environment") else 1.0
		var energy := clampf(float(room.get_meta("lights",1.0)),0.04,1.36)
		if absf(sky-day)<0.002 and absf(energy-light)<0.002: return
		day=sky
		light=energy
		for m in finishes:
			m.set_shader_parameter("daylight",day)
			m.set_shader_parameter("room_power",light)


func _circle(rad: float, a: float, height := 0.0) -> Vector3:
	return Vector3(sin(a)*rad, height, cos(a)*rad)


func _satin_mark(b, p: Vector3, height: float):
	if not insignia:
		insignia = b.mat("chrome").duplicate()
		insignia.albedo_color = Color("f4f4ed")
		insignia.metallic = 0.566
		insignia.emission_enabled = true
		insignia.emission = Color("9bb9c2")
		insignia.emission_energy_multiplier = 0.141
	b._place(OAM,insignia,Basis.from_scale(Vector3.ONE*height),p)


func _pane(b,p: Vector3,w: float,h: float,pattern := 0, cool := 1.0, level := 0.87):
	var key := str(snappedf(w/h,0.02),":",pattern,":",cool,":",level)
	if not glazings.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = FRIT
		mat.set_shader_parameter("design",pattern)
		mat.set_shader_parameter("cool",cool)
		mat.set_shader_parameter("aspect",w/h)
		mat.set_shader_parameter("level",level)
		glazings[key]=mat
	b.quad(p,w,h,glazings[key])


func _status(b,p: Vector3,w: float,h: float,pitch: float,yaw := 0.0):
	if not console_face:
		console_face=ShaderMaterial.new()
		console_face.shader=CONSOLE
	b.quad(p,w,h,console_face,Vector3(pitch-HALF,yaw,0))
	var frame := Transform3D(Basis.from_euler(Vector3(pitch-HALF,yaw,0)),p)
	b.root.terminals.append([b.xf*frame,3,"tablet",Vector2(w,h)])


func _quad(st: SurfaceTool, a: Vector3, c: Vector3, d: Vector3, e: Vector3, na: Vector3, nb: Vector3):
	var corners := [a,c,d,e]
	var order := [0,1,2,0,2,3] if (c-a).cross(d-a).dot(na)<0.0 else [0,2,1,0,3,2]
	for i in order:
		st.set_normal(na if i<2 else nb)
		st.set_uv(Vector2(1.0 if i>=2 else 0.0,1.0 if i==0 or i==3 else 0.0))
		st.add_vertex(corners[i])


func _rail_profile(g,from:Vector3,to:Vector3,profile:Array):
	# Exposed ends stay vertical even when the flight changes pitch. The
	# clear infill has one face, avoiding double reflections along the seams.
	var start:Vector3=g.xf*from
	var t:Vector3=g.xf*to-start
	var horizontal:=Vector3(t.x,0,t.z).normalized()
	var side:=Vector3.UP.cross(horizontal)
	var up:=t.cross(side).normalized()
	for row in profile:
		var material:Material=g.mat(row[3])
		if not handrails.has(material):
			var surface:=SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			handrails[material]=surface
		var tool:SurfaceTool=handrails[material]
		var a:Vector3=start+Vector3.UP*row[0]
		var d:Vector3=start+Vector3.UP*row[1]
		var w:Vector3=side*row[2]*.5
		if w.length_squared()<0.00001:
			_quad(tool,a,d,d+t,a+t,side,side)
		else:
			for signum:float in [-1.0,1.0]:
				var off:=signum*w
				var normal:=signum*side
				_quad(tool,a+off,d+off,d+t+off,a+t+off,normal,normal)
				var dx:=(signum+1)*.5*t
				_quad(tool,a+dx-w,a+dx+w,d+dx+w,d+dx-w,horizontal*signum,horizontal*signum)
			_quad(tool,a+w,a-w,a+t-w,a+t+w,-up,-up)
			_quad(tool,d+w,d-w,d+t-w,d+t+w,up,up)


func _bend(b, p: Vector3, w: float, r: float, t: float, mat, bottom := false):
	# An extruded, precisely tangent return from an upright wall to a ceiling or floor.
	# Both grooves and casing use this profile so every strip follows the same radius.
	var f := snappedf(t/r,0.0001)
	if not profiles.has(f):
		var mesh := SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mid := Vector3.BACK
		var off := Vector3.RIGHT*0.5
		for j in 24:
			var a := j*HALF/24
			var c := (j+1)*HALF/24
			var v := Vector3(0,sin(a),-cos(a))
			var u := Vector3(0,sin(c),-cos(c))
			var outside := mid+v*(1.0+f)
			var beyond := mid+u*(1.0+f)
			var inside := mid+v
			var start := mid+u
			_quad(mesh,inside-off,inside+off,start+off,start-off,-v,-u)
			_quad(mesh,outside-off,outside+off,beyond+off,beyond-off,v,u)
			for s: float in [-1.0,1.0]:
				_quad(mesh,outside+s*off,inside+s*off,start+s*off,beyond+s*off,2*s*off,2*s*off)
			if j==0: _quad(mesh,outside-off,outside+off,inside+off,inside-off,Vector3.DOWN,Vector3.DOWN)
			if j==23: _quad(mesh,beyond-off,beyond+off,start+off,start-off,Vector3.BACK,Vector3.BACK)
		mesh.index()
		profiles[f]=mesh.commit()
	var orientation := Basis(Vector3.BACK,PI if bottom else 0.0)
	b._place(profiles[f],mat,orientation.scaled_local(Vector3(w,r,r)),p)


func _stone_strip(g, y: float, w: float, h: float, z: float):
	g.box(Vector3(0,y,z),Vector3(w,h,0.104),"stone")
	var n := maxi(1,roundi(h/0.073))
	for k in n:
		g.box(Vector3(0,y+h*((k+0.5)/n-0.5),z+0.069),Vector3(w,0.046,0.058),"plaster")


func _ribbon(g, width: float, floor_y: float, height: float, _pattern: int):
	# The gallery motif. Light escapes between the pale fins, milky infill and glass.
	var y := floor_y
	var cove := minf(height*0.219,1.12)
	var panel_y := y+0.968
	var panel_h := height-cove-panel_y-0.131
	var top := y+height-cove
	var above := top-(panel_y+panel_h)
	g.box(Vector3(0,y+height*0.5,0),Vector3(width,height,0.132),CHALK,0,true)
	_bend(g,Vector3(0,y+0.288,0.152),width,0.28,0.078,limestone,true)
	_stone_strip(g,y+0.601,width,0.631,0.12)
	g.box(Vector3(0,y+0.947,0.193),Vector3(width,0.026,0.139),nickel)
	_pane(g,Vector3(0,panel_y+panel_h*0.5,0.173),width-0.017,panel_h,0,0.391,0.481)
	g.box(Vector3(0,panel_y+panel_h+0.026,0.178),Vector3(width,0.043,0.142),champagne)
	if above > 0.055:
		g.box(Vector3(0,top-above*0.5+0.026,0.102),Vector3(width,above-0.05,0.192),PEARL)
	_bend(g,Vector3(0,top,0.199),width,cove,0.127,PEARL)
	for side in [-1.0,1.0]:
		var offset := Vector3(side*(width*0.5-0.039),0,0)
		g.box(offset+Vector3(0,panel_y+panel_h*0.5,0.195),Vector3(0.016,panel_h,0.032),"chrome")


func _rib(g,width: float,h: float):
	# A continuous curved white spine, wrapped with a fine metal reveal.
	var r := minf(1.391,h*0.27)
	var low := minf(0.423,h*0.109)
	var spring := h-r
	g.box(Vector3(0,(spring+low)*0.5,0.348),Vector3(width,spring-low,0.473),PEARL,0,true)
	_bend(g,Vector3(0,spring,0.584),width,r,0.473,PEARL)
	_bend(g,Vector3(0,low,0.584),width,low-0.011,0.421,PEARL,true)
	for side in [-1.0,1.0]:
		var x: float = side*(width*0.5-0.047)
		g.box(Vector3(x,(spring+low)*0.5,0.588),Vector3(0.019,spring-low,0.013),"chrome")
		_bend(g,Vector3(x,spring,0.594),0.019,r-0.007,0.014,"chrome")
		_bend(g,Vector3(x,low,0.594),0.019,low-0.022,0.014,"chrome",true)


func _rim(b,p: Vector3,ri: float,ro: float,h: float,m):
	b.arc(p,ri,ro,h,0.0,TAU,m)


func _race(b,p: Vector3,w: float,d: float,h: float,mat,solid := false):
	# A slab with a truly semicircular end profile.
	var r := d*0.5
	var span := maxf(w-d,0.012)
	b.box(p,Vector3(span,h,d),mat)
	for side in [-1.0,1.0]:
		var a: float = side*HALF
		b.arc(p+Vector3(side*span*0.5,0,0),0.001,r,h,a-HALF,a+HALF,mat)
	if solid:
		b.collider(p,Vector3(w-d*0.2,h,d*0.93))


func _ramp(b, p: Vector3, width: float, rise: float, run: float, n: int, mat, yaw := 0.0, markers := true):
	# Bottom at p, climbing along +Z. The thin collision surface spans the treads.
	var stairs = b.group(p, yaw)
	var pitch := atan2(rise,run)
	var step := rise / n
	var depth := run / n
	for i in range(n):
		var y := step * (i+1)
		var z := depth * (i+0.5)
		stairs.box(Vector3(0,y*0.5-0.041,z),Vector3(width-0.054,y-0.063,depth),CHALK)
		stairs.box(Vector3(0,y-0.035,z),Vector3(width,0.07,depth),mat)
		stairs.box(Vector3(0,y-0.019,z-depth*0.5-0.008),Vector3(width,0.038,0.032),"chrome")
		if markers and (n <= 5 or i%2 == 0):
			for s in [-1.0,1.0]:
				stairs.box(Vector3(s*(width*0.5-0.18),y-0.058,z-depth*0.5-0.009),Vector3(0.165,0.019,0.016),ICE)
	stairs.collider(Vector3(0,rise*0.5-cos(pitch)*0.085,run*0.5+sin(pitch)*0.085),Vector3(width,0.17,Vector2(run,rise).length()),Vector3(-pitch,0,0))



func _microphone(b, p: Vector3, yaw := 0.0, tall := false):
	var g = b.group(p, yaw)
	var h := 0.325 if tall else 0.198
	g.cyl(Vector3(0,0.013,0),0.061,0.026,"chrome",false,16,0.051)
	g.beam(Vector3(0,0.023,0),Vector3(0,h,-0.018),0.008,"ink")
	g.beam(Vector3(0,h,-0.018),Vector3(0,h+0.073,0.124),0.008,"ink")
	g.beam(Vector3(0,h+0.073,0.124),Vector3(0,h+0.085,0.148),0.013,ICE)
	g.beam(Vector3(0,h+0.076,0.13),Vector3(0,h+0.11,0.198),0.019,"ink")


func _folio(b, p: Vector3, yaw: float):
	var pad = b.group(p,yaw)
	pad.box(Vector3(0,0.009,0),Vector3(0.342,0.018,0.399),"#455c65",0,false,0.008)
	pad.box(Vector3(0.006,0.022,0),Vector3(0.245,0.008,0.331),"white")
	pad.box(Vector3(0.011,0.028,-0.122),Vector3(0.168,0.003,0.014),"#89a2aa")
	for z in range(5):
		pad.box(Vector3(0.011,0.028,z*0.019-0.082),Vector3(0.165,0.002,0.003),REVEAL)
	pad.beam(Vector3(0.151,0.028,0.1),Vector3(0.151,0.028,-0.067),0.006,"ink")
	pad.beam(Vector3(0.151,0.028,-0.031),Vector3(0.151,0.028,-0.017),0.007,"chrome")


func _tablet(b,p: Vector3, yaw: float):
	var pad = b.group(p,yaw)
	pad.box(Vector3(0,0.022,-0.048),Vector3(0.36,0.044,0.129),"chrome",0,false,0.014)
	pad.block(Vector3(0,0.077,-0.022),Vector3(0.416,0.026,0.264),"chrome",Vector3(0.482,0,0))
	_status(pad,Vector3(0,0.091,-0.014),0.389,0.236,0.482)



# Formed furniture. A series of gently rolled superellipses gives a continuous
# shoulder, a concave front and a rounded, tapering seat back in a single mesh.
func _signed(value: float, power: float) -> float:
	return signf(value)*pow(absf(value),power)

func _formed(b,p: Vector3,widths: Vector2,h: float,depth: float,arc: float,lean: float,m,roundness := 0.259,steps := 22):
	var key=str("form",widths,"/",h,"/",depth,"/",arc,"/",lean,"/",roundness,"/",steps)
	if not profiles.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := 10 if steps<20 else 14
		for j in rows+1:
			var phase := lerpf(-HALF,HALF,float(j)/rows)
			var v := 0.5+0.5*_signed(sin(phase),roundness)
			var size := pow(maxf(cos(phase),0.00000001),roundness)
			var width := lerpf(widths.x,widths.y,v)
			for i in steps:
				var a := float(i)*TAU/steps
				var x := _signed(sin(a),roundness)*size
				var z := _signed(cos(a),roundness)*size
				tool.set_uv(Vector2(float(i)/steps,1.0-v))
				tool.add_vertex(Vector3(x*width*0.5,h*v,z*depth*0.5+x*x*arc-v*lean))
		for j in rows:
			for i in steps:
				var a := j*steps+i
				var c := j*steps+(i+1)%steps
				for n in [a,a+steps,c+steps,a,c+steps,c]:
					tool.add_index(n)
		tool.generate_normals()
		profiles[key]=tool.commit()
	b._place(profiles[key],m,Basis.IDENTITY,p)


func _seat(b,p: Vector3,yaw: float,tone = null,high := false):
	var g = b.group(p,yaw)
	var cover = tone if tone!=null else cashmere
	var h := 0.772 if high else 0.631
	g.shade(Vector3.ZERO,0.791,0.775)
	g.seat(Vector3.ZERO)
	g.collider(Vector3(0,0.432,0),Vector3(0.611,0.336,0.531))
	g.box(Vector3(0,0.378,0.009),Vector3(0.581,0.052,0.502),nickel,0,false,0.025)
	g.box(Vector3(0,0.449,0.051),Vector3(0.604,0.127,0.507),cover,0,false,0.062)
	_formed(g,Vector3(0,0.354,-0.294),Vector2(0.56,0.618),h+0.054,0.057,0.103,0.084,nickel)
	_formed(g,Vector3(0,0.391,-0.321),Vector2(0.509,0.566),h-0.008,0.041,0.091,0.079,cover,0.315)
	g.beam(Vector3(-0.181,0.523,-0.329),Vector3(0,0.523,-0.361),0.009,nickel)
	g.beam(Vector3(0,0.523,-0.361),Vector3(0.181,0.523,-0.329),0.009,nickel)
	_formed(g,Vector3(0,0.367,-0.268),Vector2(0.547,0.594),h+0.029,0.094,0.098,0.078,shadow)
	_formed(g,Vector3(0,0.386,-0.209),Vector2(0.564,0.616),h,0.125,0.091,0.083,cover,0.327)
	for side in [-1.0,1.0]:
		var x: float = side*0.31
		g.beam(Vector3(x,0.02,-0.256),Vector3(x,0.02,0.208),0.021,nickel)
		g.beam(Vector3(x,0.02,0.208),Vector3(x,0.121,0.238),0.021,nickel)
		g.beam(Vector3(x,0.12,0.238),Vector3(x,0.629,0.12),0.021,nickel)
		g.beam(Vector3(x,0.628,0.12),Vector3(x,0.628,-0.218),0.021,nickel)
		g.beam(Vector3(x,0.623,-0.216),Vector3(x,0.369,-0.161),0.021,nickel)
		g.box(Vector3(x,0.659,-0.012),Vector3(0.079,0.053,0.424),cover,0,false,0.026)
		g.box(Vector3(x,0.644,-0.012),Vector3(0.076,0.012,0.436),champagne)


func _president(b,p: Vector3,yaw: float,h: float,span: float,m,welt=null):
	# A pedestal seat with an upholstered, winged back. Fine metal reveals run
	# around the rolled perimeter, under the arms and along the floor shoe.
	var g = b.group(p,yaw)
	var edging = welt if welt else champagne
	var d := 0.66
	var rise := h-0.28
	g.shade(Vector3.ZERO,span*1.163,1.032)
	g.seat(Vector3.ZERO)
	g.collider(Vector3(0,0.382,0),Vector3(span*0.967,0.511,d*1.181))
	g.collider(Vector3(0,0.5*h+0.128,-0.379),Vector3(span*0.841,h-0.294,0.164))
	g.cyl(Vector3(0,0.034,0),span*0.403,0.068,shadow,false,48,span*0.389)
	g.cyl(Vector3(0,0.073,0),span*0.388,0.021,edging,false,48,span*0.352)
	g.cyl(Vector3(0,0.202,0),span*0.351,0.245,shadow,false,48,span*0.265)
	g.cyl(Vector3(0,0.314,0),span*0.352,0.041,edging,false,48)
	g.box(Vector3(0,0.359,0),Vector3(span*0.88,0.115,0.698),shadow,0,false,0.056)
	g.box(Vector3(0,0.407,0),Vector3(span*0.896,0.042,0.708),edging,0,false,0.021)
	g.box(Vector3(0,0.462,0.049),Vector3(span*0.78,0.157,0.627),m,0,false,0.074)
	var back=Vector3(0,0.284,-0.424)
	_formed(g,back,Vector2(span*0.971,span*1.013),rise,0.117,0.231,0.086,edging,0.217,44)
	_formed(g,back+Vector3(0,0.026,-0.038),Vector2(span*0.931,span*0.967),rise-0.051,0.126,0.226,0.086,biscuit,0.223,44)
	_formed(g,back+Vector3(0,0.103,-0.102),Vector2(span*0.586,span*0.61),rise-0.224,0.045,0.093,0.085,edging,0.261,36)
	_formed(g,back+Vector3(0,0.133,-0.12),Vector2(span*0.558,span*0.581),rise-0.283,0.044,0.085,0.079,cashmere,0.267,36)
	_formed(g,back+Vector3(0,0.021,0.054),Vector2(span*0.94,span*0.964),rise-0.04,0.134,0.189,0.081,m,0.224,44)
	_formed(g,back+Vector3(0,0.119,0.126),Vector2(span*0.692,span*0.685),rise-0.247,0.148,0.096,0.087,m,0.341,34)
	var h_rest := minf(0.313,rise*0.208)
	_formed(g,back+Vector3(0,rise-h_rest-0.096,0.088),Vector2(span*0.627,span*0.631),h_rest,0.146,0.079,0.009,m,0.439,34)
	_formed(g,Vector3(0,0.477,-0.224),Vector2(span*0.615,span*0.652),0.217,0.119,0.052,0.041,m,0.477)
	for s in [-1.0,1.0]:
		var x:float=s*span*0.421
		_formed(g,Vector3(x,0.255,0.008),Vector2(0.109,0.116),0.446,0.658,0.01,0.012,edging,0.228)
		_formed(g,Vector3(x,0.263,0.011),Vector2(0.116,0.142),0.424,0.596,0.014,0.006,m,0.24)
		g.box(Vector3(x,0.708,0.027),Vector3(0.168,0.048,0.677),edging,0,false,0.023)
		g.box(Vector3(x,0.756,0.031),Vector3(0.174,0.083,0.643),m,0,false,0.04)


func _lectern(b,p: Vector3,yaw := 0.0):
	var g=b.group(p,yaw)
	g.shade(Vector3.ZERO,1.586,1.02)
	_race(g,Vector3(0,0.031,0),1.383,0.771,0.062,shadow)
	_race(g,Vector3(0,0.082,0),1.292,0.697,0.041,champagne)
	_race(g,Vector3(0,0.116,0),1.186,0.602,0.028,honey)
	g.collider(Vector3(0,0.621,0),Vector3(1.17,1.045,0.506))
	_formed(g,Vector3(0,0.09,-0.06),Vector2(1.063,1.239),0.98,0.446,0.087,-0.1,limestone,0.209,46)
	_formed(g,Vector3(0,0.136,0.144),Vector2(0.81,0.998),0.872,0.074,0.068,-0.109,champagne,0.22,36)
	_formed(g,Vector3(0,0.143,0.177),Vector2(0.776,0.957),0.853,0.053,0.072,-0.108,flint,0.229,36)
	for s in [-1.0,1.0]:
		g.beam(Vector3(s*0.423,0.184,0.245),Vector3(s*0.509,0.97,0.357),0.009,honey)
	# From the reader's side, a low book rest and a recessed writing shelf sit
	# beneath the angled display. A narrow band of brass protects the edge.
	_formed(g,Vector3(0,0.164,-0.264),Vector2(0.782,0.957),0.771,0.086,0.047,-0.078,nickel,0.201,36)
	_formed(g,Vector3(0,0.191,-0.294),Vector2(0.739,0.907),0.713,0.051,0.046,-0.071,flint,0.219,36)
	g.box(Vector3(0,0.613,-0.341),Vector3(0.803,0.052,0.264),champagne,0,false,0.023)
	g.box(Vector3(0,0.641,-0.337),Vector3(0.766,0.026,0.247),lignum,0,false,0.011)
	g.box(Vector3(0,0.87,-0.232),Vector3(0.764,0.016,0.042),honey,0,false,0.007)
	for side in [-1.0,1.0]:
		g.beam(Vector3(side*0.42,0.193,-0.232),Vector3(side*0.491,0.911,-0.169),0.014,champagne)
	_race(g,Vector3(0,1.005,0.025),1.413,0.791,0.048,champagne)
	_race(g,Vector3(0,1.043,0.032),1.529,0.868,0.064,"tile")
	_race(g,Vector3(0,1.084,0.031),1.57,0.886,0.028,"glass")
	g.block(Vector3(0,1.149,-0.076),Vector3(0.627,0.045,0.388),shadow,Vector3(-0.241,0,0))
	_status(g,Vector3(0,1.173,-0.082),0.579,0.341,0.241,PI)
	for s in [-1,1]:
		_microphone(g,Vector3(s*0.327,1.101,0.152),PI,false)

const OPAL := preload("res://rooms/halls_opal.gdshader")
func _opal(_b,r: float,span: float,h: float,level: float,colour := "ffdfbb") -> Material:
	var sheet:=ShaderMaterial.new()
	sheet.shader=OPAL
	sheet.set_shader_parameter("radius",r)
	sheet.set_shader_parameter("span",span)
	sheet.set_shader_parameter("height",h)
	sheet.set_shader_parameter("level",level)
	sheet.set_shader_parameter("pigment",Color(colour))
	glazings[sheet.get_instance_id()]=sheet
	return sheet
