extends RefCounted
## Two linked spaces. Wall bays follow the angles of the historical plan.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const Glass=preload("res://rooms/goetheanum_windows.gd")
const Pigment=preload("res://rooms/goetheanum_pigment.gdshader")
const Laminated=preload("res://rooms/goetheanum_beam.gdshader")
const MAJOR=preload("res://art/goetheanum_major.res")
const MINOR=preload("res://art/goetheanum_minor.res")
const SIDES=[-1,1]
const LARGE_BEAM=preload("res://art/goetheanum_audience.res")
const SMALL_BEAM=preload("res://art/goetheanum_stage.res")
var m
var relief

func _radial(a):
	return Vector3(sin(a),0,cos(a))

func build(b,material,_woods,main,east,r1,r2,tangent,seven,twelve):
	m=material
	# The architraves are continuous, carved on three faces. Grain direction
	# follows the ring via metre-based UVs stored with each timber surface.
	relief=b.mat("oak").duplicate()
	relief.uv1_world_triplanar=false
	relief.uv1_triplanar=false
	relief.uv1_scale=Vector3(1.,1.,1.)
	relief.vertex_color_use_as_albedo=true
	relief.vertex_color_is_srgb=true
	relief.roughness=.447
	relief.metallic_specular=.26
	m.relief=relief
	m.archwood=ShaderMaterial.new()
	m.archwood.shader=Laminated
	m.archwood.set_shader_parameter("stock",relief.albedo_texture)
	var limit=rad_to_deg(acos(-tangent/r1))
	var start=rad_to_deg(acos((21.-tangent)/r2))
	var west=b.group(main)
	var stage=b.group(east)
	for side in SIDES:
		var walls=[11.45,35.20,56.95,78.5,100.2,122.95,limit]
		for i in walls.size()-1:
			var a=deg_to_rad(walls[i])*side
			var d=deg_to_rad(walls[i+1])*side
			_bay(west,a,d,r1,i,side,false)
		for i in 7:
			var a=deg_to_rad(start+(180.-start)*i/7.)*side
			var d=deg_to_rad(start+(180.-start)*(i+1)/7.)*side
			_bay(stage,a,d,r2,i,side,true)
	west._place(LARGE_BEAM,m.archwood,Basis.IDENTITY,Vector3.ZERO)
	stage._place(SMALL_BEAM,m.archwood,Basis.IDENTITY,Vector3.ZERO)
	# Large architrave, small architrave, and the springings of the common arch.
	_header(west,11.52,17.04,14.49,-deg_to_rad(limit),deg_to_rad(limit))
	_header(stage,7.99,11.68,12.94,deg_to_rad(start),TAU-deg_to_rad(start))
	_dome(west,11.63,14.49,7.38,false)
	_dome(stage,8.13,12.94,5.38,true)
	# Solid backing at the organ and the junction of the intersecting drums.
	b.box(Vector3(0,12.143,-24.159),Vector3(7.085,4.832,.234),m.wall)
	b.box(Vector3(0,22.449,-47.34),Vector3(36.,.211,51.341),m.wall)
	_intersection(b,main,east)
	for g in [west,stage]:
		var large=g==west
		var h=14.6 if large else 13.
		var r=10.496 if large else 7.211
		var opening=deg_to_rad(seven[-1] if large else twelve[0])
		var a=-opening if large else opening
		var d=opening if large else TAU-opening
		_crown(g,r,14.49 if large else 12.94,0.,TAU,large)
		_graze(g,r,h,a,d,large)
		g.light(Vector3(0,h-2.97,0),Color("ffedda"),2.81,22.)
		g.light(Vector3(0,h*.412,0),Color("fff9f0"),4.32,19.01)

func _intersection(b,main,east):
	# Bridge the unequal springings with a continuous saddle. Each end follows
	# its own circular drum, leaving a pronounced dip above the meeting line.
	var s=Surface.new()
	var trims=Surface.new()
	var n=80
	for i in 19:
		var t=i/18.
		var path=[]
		var widths=[]
		for j in n+1:
			var x=lerpf(-9.88,9.88,j/float(n))
			var za=main.z-sqrt(maxf(0.,11.621*11.621-x*x))
			var zb=east.z+sqrt(maxf(0.,8.113*8.113-x*x))
			var wa=lerpf(14.59,12.99,t)
			var h=wa-sin(t*PI)*(.48+.43*smoothstep(2.,8.,absf(x)))
			var p=Vector3(x,h,lerpf(za,zb,t))
			var k=s.vertex(p,.91-.12*sin(PI*t))
			if i and j:s.band(k,n+1,true)
			if i%6==0:
				path.append(p-Vector3.UP*.083)
				widths.append(.12+.062*sin(PI*t))
		if not path.is_empty():trims.moulding(path,widths,1.18,Vector3.DOWN,9)
	b._place(s.mesh(),m.mid,Basis.IDENTITY,Vector3.ZERO)
	b._place(trims.mesh(),m.ash,Basis.IDENTITY,Vector3.ZERO)

func _bay(b,a,d,r,index,side,east):
	var angle=(a+d)*.5
	var w=2.*r*absf(sin((d-a)*.5))
	var radius=r*cos((d-a)*.5)
	var g=b.group(_radial(angle)*radius,PI+angle)
	var top=13.09 if east else 14.72
	var y=-1.32 if east else minf(0.,(radius*cos(angle)-13.5)*.1)
	g.box(Vector3(0,(top-3.2)*.5,-.25),Vector3(w+.103,top+3.2,.50),m.wall,0.,true)
	var x=side*w*.5
	g.box(Vector3(x,(top+y)*.5,.074),Vector3(.271,top-y+1.24,.31),m.ash,0.,false,.061)
	var base=y+1.44
	for row in [[0.,.31,m.dark],[.071,.216,m.mid],[.187,.134,m.light],[.267,.056,m.edge]]:
		g.box(Vector3(0,base+row[0],.101),Vector3(w+.052,row[1],.213),row[2],0.,false,.017)
	for j in 10:
		g.box(Vector3(w*((j+.5)/10.-.5),base-.915,.056),Vector3(w*.10-.012,1.72,.11),m.beech if east else m.edge)
	for j in 4:
		g.box(Vector3(0,top-2.14+j*.472,.05),Vector3(w-.027,.446,.116),m.ash)
	if not east and index<4:
		var nr=index*2+(1 if side<0 else 2)
		var frame=g.group(Vector3(0,base+.99,.184))
		var height=minf(5.71,w*.836)
		Glass.add(frame,nr,height*.939,height,m.ash,m.edge,m.dark)
		_radiator(g,base,w*.55)
	else:
		var offset=base+1.29
		var height=top-3.9-offset
		for j in SIDES:
			var sp=Surface.new()
			for k in 2:
				var x0=(.294+k*.086)*j*w
				var spine=Surface.curve([Vector3(x0,offset-.861,.056),Vector3(x0,offset+.76,.196),Vector3(x0*.903,offset+height*.62,.167),Vector3(x0*.741,offset+height*.901,.17),Vector3(0,offset+height,.089)],4)
				var widths=[]
				for l in spine.size():widths.append(.086+.103*sin(PI*l/(spine.size()-1.)))
				sp.moulding(spine,widths,1.083)
			g._place(sp.mesh(),m.ash,Basis.IDENTITY,Vector3.ZERO)
		g.spot(Vector3(0,top-3.13,1.13),Vector3(0,offset,.052),Color("ffcf96"),3.47,10.,24.)
		if not east:_radiator(g,base,w*.49)

func _radiator(g,y,w):
	g.box(Vector3(0,y-.431,.247),Vector3(w,1.267,.311),m.dark,0.,false,.06)
	for j in 18:
		var x=w*.945*((j+.5)/18.-.5)
		g.box(Vector3(x,y-.436,.423),Vector3(.056,.91,.151),m.mid,0.,false,.017)
	for i in [-1,1]:
		g.box(Vector3(0,y-.422+i*.503,.426),Vector3(w+.08,.126,.173),m.ash,0.,false,.026)
		g.box(Vector3(i*w*.483,y-.407,.436),Vector3(.142,1.153,.14),m.ash,0.,false,.024)
	g.collider(Vector3(0,y-.431,.244),Vector3(w,1.161,.438))

func _header(g,r,ro,y,a,d):
	g.arc(Vector3(0,y-.16,0),r,ro,.336,a,d,m.ash)
	g.arc(Vector3(0,y-.428,0),r+1.88,ro,.249,a,d,m.mid)
	g.arc(Vector3(0,y-.627,0),ro-.891,ro,.196,a,d,m.edge)
	g.arc(Vector3(0,y-.738,0),ro-.88,ro-.783,.039,a,d,"goldlight")

func _crown(g,r,y,a,d,large):
	var outer=11.79 if large else 8.21
	g.arc(Vector3.UP*(y-.117),r+.048,outer,.207,a,d,m.edge)
	g.arc(Vector3.UP*(y-.056),r-.019,r+.154,.077,a,d,m.ash)
	g.arc(Vector3.UP*(y+.033),r-.024,r+.148,.059,a,d,m.dark)
	g.arc(Vector3.UP*(y+.08),r-.021,r+.196,.066,a,d,"goldlight")
	g.arc(Vector3.UP*(y+.155),r-.041,r+.247,.092,a,d,m.mid)

func _graze(g,r,y,a,d,large):
	var count=7 if large else 6
	var sweep=(d-a)/count
	for i in count:
		var t=a+(i+.39)*sweep
		var p=_radial(t)*(r-1.327)+Vector3.UP*(y-4.24)
		var q=_radial(t+sweep*.46)*(r+.501)+Vector3.UP*(y-1.416)
		g.spot(p,q,Color("ffebcc"),3.44,10.72,44.)

func _dome(g,r,y,rise,small):
	var s=Surface.new()
	s.has_uv=true
	var n=112
	for i in 32:
		var t=i/31.
		var rr=r*sin(t*PI*.425)/sin(PI*.425)
		var h=y+rise*(cos(t*PI*.425)-cos(PI*.425))/(1.-cos(PI*.425))
		for j in n+1:
			var a=j*TAU/n
			var uv=Vector2(sin(a),cos(a))*.499*t+Vector2(.5,.5)
			var idx=s.vertex(_radial(a)*rr+Vector3.UP*h,1.,uv)
			if i and j:s.band(idx,n+1)
	var paint=ShaderMaterial.new()
	paint.shader=Pigment
	paint.set_shader_parameter("study",MINOR if small else MAJOR)
	g._place(s.mesh(),paint,Basis.IDENTITY,Vector3.ZERO)
