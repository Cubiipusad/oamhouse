extends "res://rooms/halls_common.gd"
## Court in the round. A broad apse focuses the bench and the public gallery
## wraps around the lectern without hiding either side aisle.
var chief: Material
var bench_leather: Material
var gallery_leather: Material
var rug: Material
var bronze: Material
var opal: ShaderMaterial

func build(b):
	prepare(b,0.722)
	opal=ShaderMaterial.new()
	opal.shader=preload("res://rooms/halls_court_lining.gdshader")
	glazings.clerestory=opal
	chief=tint(b,"ivory","877567",0.392)
	bench_leather=tint(b,"ivory","b8aba1",0.386)
	gallery_leather=tint(b,"ivory","cfc2b1",0.491)
	rug=tint(b,"carpet","c5bfb9",0.877)
	bronze=tint(b,"bronze","937b61",0.281)
	_apse(b)
	_chair_mark(b)
	_sides(b)
	_returns(b)
	_vault(b)
	_bench(b)
	_jury(b)
	_floor(b)
	_rostrum(b)
	finish(b)


func _panelled_rail(b,p: Vector3,length: float,yaw: float, height := 0.913):
	var g = b.group(p,yaw)
	g.shade(Vector3.ZERO,length,0.329)
	g.box(Vector3(0,0.054,0),Vector3(length,0.108,0.185),nickel,0,false,0.026)
	g.box(Vector3(0,height*0.5,0),Vector3(length-0.058,height-0.125,0.084),"glass")
	g.collider(Vector3(0,height*0.5,0),Vector3(length,height,0.172))
	var count := ceili(length/1.6)
	for j in count+1:
		var x := (length-0.109)*(float(j)/count-0.5)
		g.box(Vector3(x,height*0.5,0),Vector3(0.091,height,0.153),limestone,0,false,0.021)
	for j in 4:
		g.box(Vector3(0,height*(0.33+0.054*j),0),Vector3(length-0.107,0.012,0.106),nickel)
	g.box(Vector3(0,height-0.086,0),Vector3(length,0.016,0.132),honey)
	g.box(Vector3(0,height-0.037,0),Vector3(length,0.076,0.187),"veneer",0,false,0.035)


func _bench(b):
	const Y := 0.648
	const Z := 4.47
	const R := 12.612
	const ARC := 0.393
	b.box(Vector3(0,Y*0.5,-9.568),Vector3(13.407,Y,6.338),"stone",0,true)
	b.box(Vector3(0,Y-0.114,-6.385),Vector3(13.394,0.042,0.042),nickel)
	b.box(Vector3(0,Y-0.166,-6.385),Vector3(13.393,0.023,0.041),honey)
	b.box(Vector3(0,Y,-9.567),Vector3(13.199,0.018,6.277),"carpet")
	for s in [-1.0,1.0]:
		_ramp(b,Vector3(s*5.735,0,-4.898),1.593,Y,1.502,4,"tile",PI)
		_panelled_rail(b,Vector3(s*6.646,Y,-9.551),6.111,HALF)
	var mid := Vector3(0,Y+0.008,Z)
	b.arc(mid+Vector3(0,0.064,0),R-0.33,R+0.38,0.128,PI-ARC,PI+ARC,nickel)
	b.arc(mid+Vector3(0,0.462,0),R-0.369,R+0.351,0.721,PI-ARC,PI+ARC,"stone",true)
	b.arc(mid+Vector3(0,0.453,0),R-0.388,R-0.344,0.475,PI-ARC,PI+ARC,limestone)
	for j in range(-3,4):
		var a:=PI+j*0.109
		b.arc(mid+Vector3(0,0.437,0),R-0.433,R-0.378,0.379,a-0.049,a+0.049,champagne)
		b.arc(mid+Vector3(0,0.436,0),R-0.445,R-0.414,0.337,a-0.047,a+0.047,flint)
	b.arc(mid+Vector3(0,0.734,0),R-0.395,R+0.371,0.039,PI-ARC,PI+ARC,pearl_light)
	b.arc(mid+Vector3(0,0.79,0),R-0.44,R+0.506,0.069,PI-ARC,PI+ARC,"veneer")
	b.arc(mid+Vector3(0,0.849,0),R-0.47,R+0.524,0.071,PI-ARC,PI+ARC,"tile")
	b.arc(mid+Vector3(0,0.984,0),R-0.427,R-0.367,0.193,PI-ARC,PI+ARC,"glass")
	b.arc(mid+Vector3(0,1.079,0),R-0.436,R-0.359,0.017,PI-ARC,PI+ARC,nickel)
	for j in range(-3,4):
		var a := 0.109*j
		var label_pos:=mid+_circle(R-.449,PI+a,.438)
		var title:String=["I","II","III","Chair","IV","V","VI"][3-j]
		b.letters(label_pos,title,.081,.994,champagne,a,.218)
		var place = b.group(mid+_circle(R,PI+a),a)
		_president(place,Vector3(0,0,-0.976),0,1.743 if j==0 else 1.429,0.973 if j==0 else 0.881,chief if j==0 else bench_leather)
		_microphone(place,Vector3(0.501,0.886,0.056),PI)
		_tablet(place,Vector3(-0.26,0.886,-0.179),PI)
		_folio(place,Vector3(0.188,0.886,-0.117),PI+0.045)
		if j==0:
			place.cyl(Vector3(0.46,0.9,-0.19),0.082,0.025,nickel,false,28)
			place.beam(Vector3(0.378,0.957,-0.189),Vector3(0.535,0.957,-0.189),0.047,"#60564d")
			place.beam(Vector3(0.457,0.951,-0.196),Vector3(0.457,0.927,-0.387),0.016,nickel)
	# Two clerks sit below the bench with an open approach from either side.
	for s in [-1.0,1.0]:
		var clerk = b.group(Vector3(2.496*s,0,-4.915),-s*0.091)
		_counsel_desk(clerk,2.579)
		_seat(clerk,Vector3(0,0,-0.871),0,bench_leather,true)
		clerk.monitor(Vector3(0.364,0.801,0.15),PI,2)
		_folio(clerk,Vector3(-0.412,0.801,-0.085),PI-0.043)


func _counsel_desk(g, width: float):
	# Twin cantilevered ends carry an inset writing pad and glass guard.
	g.shade(Vector3.ZERO,width,1.128)
	_race(g,Vector3(0,0.052,0),width-0.279,0.641,0.101,shadow)
	_race(g,Vector3(0,0.116,0),width-0.304,0.618,0.033,champagne)
	for s in [-1.0,1.0]:
		var p:=Vector3(s*(width*0.5-0.453),0.097,0.014)
		_formed(g,p,Vector2(0.482,0.672),0.622,0.633,0.028,-0.019,limestone,0.218,32)
		_formed(g,p+Vector3(0.102*s,0.018,0),Vector2(0.181,0.389),0.62,0.672,0.02,-0.016,champagne,0.222,32)
	g.box(Vector3(0,0.471,0.284),Vector3(width-0.772,0.426,0.123),flint,0,false,0.058)
	g.box(Vector3(0,0.464,0.352),Vector3(width-1.183,0.361,0.026),bronze,0,false,0.011)
	g.box(Vector3(0,0.465,0.369),Vector3(width-1.222,0.315,0.021),limestone,0,false,0.009)
	g.box(Vector3(0,0.624,0.377),Vector3(width-1.361,0.015,0.018),honey)
	_race(g,Vector3(0,0.687,0),width-0.193,0.838,0.073,bronze)
	_race(g,Vector3(0,0.724,0),width-0.091,0.912,0.036,"veneer")
	_race(g,Vector3(0,0.77,0),width,0.981,0.06,"tile",true)
	_race(g,Vector3(0,0.801,-0.061),width-0.551,0.633,0.005,bench_leather)
	g.box(Vector3(0,0.872,0.392),Vector3(width-0.741,0.154,0.017),"glass")
	g.box(Vector3(0,0.955,0.392),Vector3(width-0.745,0.019,0.034),nickel)


func _floor(b):
	# A generous stone border leads from the public gallery to the bench.
	b.box(Vector3(0,0.006,-0.997),Vector3(11.467,0.013,7.634),rug)
	for s in [-1.0,1.0]:
		b.box(Vector3(s*5.581,0.018,-0.997),Vector3(0.031,0.008,7.393),champagne)
		b.box(Vector3(0,0.018,-0.997+s*3.681),Vector3(11.154,0.007,0.029),champagne)
		var table=b.group(Vector3(s*3.367,0.014,0.499),PI+s*0.121)
		_counsel_desk(table,4.082)
		for j in range(-1,2):
			_seat(table,Vector3(j*1.167,0,-0.916),0,bench_leather,true)
			_folio(table,Vector3(j*1.15,0.808,-0.079),PI-j*0.031)
			_microphone(table,Vector3(j*1.153+0.361,0.809,0.089),PI)
			_tablet(table,Vector3(j*1.153-0.358,0.808,0.162),PI)
		_panelled_rail(b,Vector3(s*5.264,0,4.129),8.127,0)
		for row in 4:
			var centre:=Vector3(s*4.987,0,5.593+row*1.544)
			for j in 10:
				var x:float=s*(j-4.5)*0.791
				var sag:=x*x*0.027
				var p:=centre+Vector3(x,0,-sag-s*0.059*x)
				_seat(b,p,PI+0.061*x+s*0.064,gallery_leather)
		b.box(Vector3(s*0.86,0.008,8.431),Vector3(0.017,0.012,8.655),champagne)
		b.box(Vector3(s*0.818,0.008,8.431),Vector3(0.023,0.012,8.655),nickel)


func _rostrum(b):
	var p:=Vector3(0,0,-2.292)
	b.cyl(p+Vector3.UP*0.036,1.619,0.049,shadow,false,84,1.589)
	b.cyl(p+Vector3.UP*0.072,1.593,0.031,champagne,false,84,1.568)
	b.cyl(p+Vector3.UP*0.1,1.528,0.029,honey,false,84,1.528)
	b.cyl(p+Vector3.UP*0.143,1.543,0.067,limestone,false,84,1.491)
	b.cyl(p+Vector3.UP*0.181,1.297,0.019,flint,false,84)
	_rim(b,p+Vector3.UP*0.181,1.362,1.394,0.012,nickel)
	# A soft nosing on the low circular step lets the capsule approach freely.
	var points=PackedVector3Array()
	for j in 48:
		points.append(_circle(1.718,j*TAU/48,0))
		points.append(_circle(1.421,j*TAU/48,0.184))
	var shape:=ConvexPolygonShape3D.new()
	shape.points=points
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	collider.position=p
	b.shell.add_child(collider)
	_lectern(b,p+Vector3(0,0.194,-0.342),PI)


func _jury(b):
	# Two rows of six jurors, oriented across the axis. Open access at the rear.
	b.box(Vector3(8.889,0.168,-1.677),Vector3(3.489,0.336,7.426),"stone",0,true)
	b.box(Vector3(8.889,0.339,-1.677),Vector3(3.448,0.016,7.391),"carpet")
	_ramp(b,Vector3(9.143,0,2.897),1.723,0.338,0.865,2,"tile",PI)
	_panelled_rail(b,Vector3(7.283,0.346,-1.674),7.405,HALF,0.814)
	_panelled_rail(b,Vector3(8.844,0.346,-5.31),3.178,0,0.814)
	for j in 6:
		for x in [8.193,9.683]:
			_seat(b,Vector3(x,0.347,-4.361+j*0.992),-HALF,bench_leather,true)
	# A separate witness position and a transcription desk opposite the jury.
	var witness = b.group(Vector3(-8.569,0,-6.097),0.631)
	_race(witness,Vector3(0,0.501,0.527),2.486,0.523,1.002,"stone",true)
	_race(witness,Vector3(0,1.027,0.527),2.544,0.586,0.074,nickel)
	_race(witness,Vector3(0,1.076,0.527),2.587,0.599,0.038,"tile")
	_microphone(witness,Vector3(0.257,1.096,0.544),PI)
	_president(witness,Vector3(0,0,-0.293),0,1.304,0.844,bench_leather,nickel)
	_panelled_rail(witness,Vector3(-1.196,0,-0.348),1.572,HALF)
	var side = b.group(Vector3(-8.235,0,-1.324),HALF)
	_counsel_desk(side,4.924)
	for j in [-1.0,1.0]:
		_seat(side,Vector3(j*1.126,0,-0.906),0,bench_leather,true)
		side.monitor(Vector3(j*1.126,0.801,0.154),PI,3)
		_folio(side,Vector3(j*1.69,0.801,-0.092),PI+0.046)
	b.plant(Vector3(-9.876,0,1.674),2.152)
	b.plant(Vector3(-9.193,0,1.973),1.19)



func _apse(b):
	# A concave wall in real plan, with the seven places following its arc.
	# Broad sheets of backlit alabaster are recessed between travertine reveals.
	const R:=12.861
	const A:=0.937
	var centre:=Vector3(0,0,0.421)
	var stone=_opal(b,12.621,0.294,5.926,0.292,"f7ecd9")
	var glass=_opal(b,12.557,0.194,5.946,0.166,"d2d6cd")
	b.arc(centre+Vector3.UP*4.689,R,R+0.327,9.379,PI-A,PI+A,limestone,true)
	b.arc(centre+Vector3.UP*0.777,R-0.144,R+0.147,1.552,PI-A,PI+A,flint)
	b.arc(centre+Vector3.UP*1.517,R-0.168,R-0.108,0.073,PI-A,PI+A,champagne)
	b.arc(centre+Vector3.UP*4.892,R-0.048,R+0.04,6.632,PI-A,PI+A,shadow)
	b.arc(centre+Vector3.UP*4.925,R-0.24,R-0.11,5.926,PI-0.147,PI+0.147,stone)
	for s in [-1.0,1.0]:
		var a:float=PI+s*0.271
		b.arc(centre+Vector3.UP*4.925,R-0.304,R-0.11,5.946,a-0.097,a+0.097,glass)
		for seam in [0.151,0.168,0.372]:
			var needle:float=PI+s*seam
			b.box(centre+_circle(R-0.29,needle,4.831),Vector3(0.065,6.428,0.159),champagne,needle)
		var outer:float=PI+s*0.6616
		b.arc(centre+Vector3.UP*4.703,R-0.23,R-0.069,6.636,outer-0.272,outer+0.272,limestone)
		for j in 4:
			var angle:float=PI+s*(0.394+j*0.169)
			b.box(centre+_circle(R-0.247,angle,4.728),Vector3(0.047,6.438,0.076),champagne,angle)
		b.arc(centre+Vector3.UP*4.631,R-0.432,R-0.128,6.884,outer-0.07,outer+0.07,lignum)
		b.box(centre+_circle(R-0.461,outer,4.735),Vector3(0.079,5.214,0.066),honey,outer)
		b.plant(Vector3(s*7.404,0,-8.767),2.467)
		b.plant(Vector3(s*8.221,0,-8.366),1.711)
		b.spot(Vector3(s*4.723,7.618,-6.172),Vector3(s*2.686,1.418,-8.818),Color("ffe7bf"),4.367,9.423,32)
	for r in [12.428,12.031,11.639]:
		var rise:float=7.996+(12.428-r)*0.949
		b.arc(centre+Vector3.UP*rise,r,r+0.451,0.551,PI-A,PI+A,limestone)
		b.arc(centre+Vector3.UP*(rise-0.271),r-0.04,r+0.146,0.063,PI-A,PI+A,champagne)
		b.arc(centre+Vector3.UP*(rise-0.288),r+0.212,r+0.292,0.038,PI-A,PI+A,honey)


func _sides(b):
	for s in [-1.0,1.0]:
		# Upper acoustic reliefs share a continuous reveal with the vault.
		for j in 4:
			var z:float=-5.883+j*4.314
			var g=b.group(Vector3(s*11.866,0,z),-s*HALF)
			g.box(Vector3(0,3.841,0.016),Vector3(4.307,7.681,0.128),limestone,0,true)
			g.box(Vector3(0,0.52,0.104),Vector3(4.303,1.041,0.136),lignum)
			g.box(Vector3(0,1.068,0.154),Vector3(4.302,0.068,0.088),champagne)
			g.box(Vector3(0,1.74,0.098),Vector3(4.308,1.233,0.105),limestone)
			g.box(Vector3(0,2.391,0.133),Vector3(4.303,0.074,0.191),nickel)
			_acoustic_bay(g,Vector3(0,4.564,0.126),4.157,4.227)
			g.box(Vector3(0,6.731,0.148),Vector3(4.293,0.1,0.189),champagne)
			_bend(g,Vector3(0,6.81,0.152),4.309,1.842,0.243,PEARL)
			_bend(g,Vector3(0,6.863,0.187),4.304,0.043,0.039,honey)
			g.box(Vector3(-2.089,3.412,0.22),Vector3(0.152,6.816,0.328),limestone)
			g.box(Vector3(-2.09,3.411,0.403),Vector3(0.038,6.789,0.047),champagne)
			_bend(g,Vector3(-2.089,6.807,0.38),0.152,1.739,0.287,limestone)
			if j%2==0:
				g.spot(Vector3(0,7.421,2.015),Vector3(0.4,1.228,0.867),Color("ffe5c0"),3.064,8.048,31)
		# Quarter-circle stone bays turn the back of the public gallery into
		# the vestibule. The room has no square rear corners.
		var centre:=Vector3(s*8.413,0,9.308)
		var a:float=s*PI/4
		b.arc(centre+Vector3.UP*4.216,3.228,3.487,8.431,a-PI/4,a+PI/4,limestone,true)
		b.arc(centre+Vector3.UP*0.481,3.142,3.282,0.962,a-PI/4,a+PI/4,lignum)
		b.arc(centre+Vector3.UP*0.998,3.14,3.241,0.073,a-PI/4,a+PI/4,champagne)
		b.arc(centre+Vector3.UP*7.643,3.023,3.258,0.148,a-PI/4,a+PI/4,nickel)
		b.arc(centre+Vector3.UP*7.77,3.133,3.241,0.064,a-PI/4,a+PI/4,honey)
		var back=b.group(Vector3(s*5.731,0,12.641),PI)
		back.box(Vector3(0,4.221,0.025),Vector3(5.378,8.438,0.219),limestone,0,true)
		back.box(Vector3(0,0.544,0.143),Vector3(5.363,1.086,0.144),lignum)
		back.box(Vector3(0,1.11,0.196),Vector3(5.373,0.044,0.087),champagne)
		back.box(Vector3(0,4.017,0.16),Vector3(5.374,0.085,0.207),nickel)
		back.box(Vector3(0,7.705,0.213),Vector3(5.372,0.13,0.311),limestone)
		back.box(Vector3(0,7.784,0.224),Vector3(5.373,0.051,0.129),honey)
		_acoustic_bay(back,Vector3(0,5.838,0.173),5.317,3.568)
		b.plant(Vector3(s*7.919,0,11.967),1.946)
		b.light(Vector3(s*3.333,4.416,-7.024),Color("ffefce"),1.398,8.397)
		b.light(Vector3(s*5.191,5.611,3.791),Color("ffe9d5"),1.371,8.925)


	var entrance=b.group(Vector3(0,0,12.644),PI)
	entrance.box(Vector3(0,5.946,0),Vector3(6.097,5.003,0.229),limestone)
	entrance.box(Vector3(0,3.686,0.232),Vector3(6.183,0.316,0.45),lignum,0,false,0.111)
	entrance.box(Vector3(0,3.512,0.283),Vector3(5.985,0.042,0.119),honey)
	entrance.box(Vector3(0,4.018,0.173),Vector3(6.102,0.089,0.213),nickel)
	entrance.box(Vector3(0,7.705,0.215),Vector3(6.145,0.131,0.313),limestone)
	entrance.box(Vector3(0,7.784,0.227),Vector3(6.108,0.054,0.131),honey)
	_acoustic_bay(entrance,Vector3(0,5.838,0.148),6.024,3.568)


func _oval(b,p:Vector3,radius:Vector2,w:float,h:float,m):
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 144:
		var a:=TAU*j/144.0
		var c:=TAU*(j+1)/144.0
		var start:=Vector3(radius.x*sin(a),0,radius.y*cos(a))
		var end:=Vector3(radius.x*sin(c),0,radius.y*cos(c))
		var na:=Vector3(sin(a)/radius.x,0,cos(a)/radius.y).normalized()
		var nb:=Vector3(sin(c)/radius.x,0,cos(c)/radius.y).normalized()
		var height:=Vector3.UP*h*0.5
		var outer_a:=start+na*w*0.5
		var outer_b:=end+nb*w*0.5
		var inner_a:=start-na*w*0.5
		var inner_b:=end-nb*w*0.5
		_quad(t,outer_a-height,outer_a+height,outer_b+height,outer_b-height,na,nb)
		_quad(t,inner_a-height,inner_a+height,inner_b+height,inner_b-height,-na,-nb)
		_quad(t,inner_a-height,outer_a-height,outer_b-height,inner_b-height,Vector3.DOWN,Vector3.DOWN)
		_quad(t,inner_a+height,outer_a+height,outer_b+height,inner_b+height,Vector3.UP,Vector3.UP)
	t.index()
	b._place(t.commit(),m,Basis.IDENTITY,p)


func _vault(b):
	# A single elongated ceiling lantern runs the length of the public space.
	# Its two edges are swept around a common ellipse rather than scaled circles.
	var p:=Vector3(0,9.181,1.619)
	var r:=Vector2(7.451,10.419)
	b.box(Vector3(0,9.341,0),Vector3(23.791,0.69,25.921),PEARL)
	_oval(b,p-Vector3.UP*0.371,r,2.499,0.706,limestone)
	_oval(b,p-Vector3.UP*0.659,r-Vector2.ONE*1.17,0.246,0.286,champagne)
	_oval(b,p-Vector3.UP*0.811,r-Vector2.ONE*1.179,0.064,0.033,pearl_light)
	_oval(b,p-Vector3.UP*0.684,r+Vector2.ONE*0.997,0.094,0.143,champagne)
	for j in range(32):
		var a:=TAU*j/32.0
		b.downlight(p+Vector3(r.x*sin(a),-0.738,r.y*cos(a)),0.112)
	for j in range(-4,5):
		var z:=j*1.893
		var width:=2.0*sqrt(1.0-pow(z/(r.y-0.955),2.0))*(r.x-0.75)
		b.box(p+Vector3(0,-0.343,z),Vector3(width,0.274,0.143),nickel)
		b.box(p+Vector3(0,-0.486,z),Vector3(width-0.549,0.027,0.029),honey)
	# A separate, lower reflector frames the judges above their bench.
	var c:=Vector3(0,6.478,-7.321)
	for j in 8:
		var a:=TAU*j/8.0
		b.cyl(c+Vector3(6.978*sin(a),1.317,2.438*cos(a)),0.013,2.738,champagne,false,12)
	_oval(b,c,Vector2(7.014,2.488),0.443,0.227,champagne)
	_oval(b,c-Vector3.UP*0.12,Vector2(7.014,2.488),0.237,0.031,pearl_light)
	_oval(b,c+Vector3.UP*0.221,Vector2(7.064,2.574),0.159,0.093,nickel)
	for s in [-1.0,1.0]:
		var direction:=Vector3(s*3.628,7.901,-1.682)
		b.spot(direction,Vector3(0,1.024,-2.338),Color("fff0da"),4.581,9.244,25)

func _acoustic_bay(g,p:Vector3,width:float,height:float):
	# Shallow fluted porcelain is acoustically backed. The clerestory is a
	# continuous solid wall, so it admits no sightline into adjoining rooms.
	var moulding := SurfaceTool.new()
	moulding.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half:=Vector3.UP*height*.5
	var ribs:=roundi(width/.241)
	var count:=ribs*12
	var f:=TAU*ribs
	for j in count:
		var x0:=float(j)/count
		var x1:=float(j+1)/count
		var start:=Vector3(width*(x0-.5),0,.037-.037*cos(f*x0))
		var stop:=Vector3(width*(x1-.5),0,.037-.037*cos(f*x1))
		var n0:=Vector3(-.037*f*sin(f*x0)/width,0,1).normalized()
		var n1:=Vector3(-.037*f*sin(f*x1)/width,0,1).normalized()
		var u:=[x0,x0,x1,x1]
		var pts:=[start-half,start+half,stop+half,stop-half]
		for k in [0,1,2,0,2,3]:
			moulding.set_normal(n0 if k<2 else n1)
			moulding.set_uv(Vector2(u[k],1. if k==0 or k==3 else 0.))
			moulding.add_vertex(pts[k])
	moulding.index()
	g._place(moulding.commit(),opal,Basis.IDENTITY,p)
	for s in [-1.,1.]:
		var edge:Vector3=p+Vector3(s*(width*.5-.028),0,.072)
		g.box(edge,Vector3(.056,height,.139),nickel)
		var rail:Vector3=p+Vector3(0,s*(height*.5-.038),.073)
		g.box(rail,Vector3(width,.092,.163),champagne,0.,false,.021)
		g.box(rail+Vector3(0,-s*.041,.016),Vector3(width-.12,.024,.042),pearl_light)


func _chair_mark(b):
	# Project the supplied relief only as far as is needed to stand proud
	# of the concave wall. A concealed light warms the central stone.
	var base:=Vector3(0,4.418,-12.024)
	var gilding=tint(b,"brass","edb15e",.263)
	gilding.metallic=.727
	gilding.emission_enabled=true
	gilding.emission=Color("f6b14b")
	gilding.emission_energy_multiplier=.151
	b._place(OAM,gilding,Basis.from_scale(Vector3.ONE*2.207),base)
	for s in [-1.,1.]:
		b.spot(Vector3(s*.814,6.981,-10.03),base+Vector3(s*.425,-.226,0),Color("ffdf9b"),2.123,5.317,27.6)
		var bay:float=PI+s*.264
		for j in 5:
			var t:float=bay+s*(j-2)*.017
			var size:=Vector3(.026,3.103+1.364*cos((j-2)*.814),.043)
			b.box(_circle(12.504,t,4.654)+Vector3(0,0,.421),size,champagne,t)

func _returns(b):
	# Close the service void behind the curved bench without covering either
	# existing route to the gallery. The lowered ceiling marks the transition.
	for s in [-1.,1.]:
		var c:=Vector3(11.12*s,0,-10.079)
		b.box(c+Vector3(-.806*s,2.061,0),Vector3(.18,4.122,5.784),limestone,0,true)
		b.box(c+Vector3(-.687*s,.104,0),Vector3(.069,.204,5.777),bronze)
		b.box(c+Vector3(-.687*s,1.068,0),Vector3(.057,.068,5.754),champagne)
		b.box(c+Vector3(-.698*s,.567,0),Vector3(.041,.939,5.771),limestone)
		b.box(c+Vector3(.058*s,4.033,0),Vector3(1.642,.297,5.856),PEARL)
		b.box(c+Vector3(.058*s,4.027,2.927),Vector3(1.667,.339,.066),nickel,0,false,.012)
		for side in [-1.,1.]:
			b.box(c+Vector3(.054*s+side*.613,3.896,0),Vector3(.094,.079,5.841),champagne)
			b.box(c+Vector3(.054*s+side*.613,3.848,0),Vector3(.047,.027,5.814),pearl_light)
		for z in [-1.698,0.,1.698]:
			b.downlight(c+Vector3(.048*s,3.882,z),.069)
		b.light(c+Vector3(0,2.827,0),Color("ffebcd"),1.088,4.7)
