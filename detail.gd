extends RefCounted
## Shared interior profiles in the local XY plane. The front face is +Z.
const B=preload("res://build.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const HALF=PI/2
const LANE=1.322
const ARRIVAL=1.181
const GUIDE=7.782

static func face(b,p):
	var g=b.group(p)
	g.basis=Basis(X,-HALF)
	g.xf=b.xf*g.transform
	return g

static func surround(b,width:float,top:float,r:float,band:float,depth:float,m,bottom=0.0,rounded=false):
	# All dimensions at the inside of a reveal, including concentric trim layers.
	var half=width*.5
	var tangent=half-r
	var low=bottom+(r if rounded else 0.0)
	var high=top-r
	var height=high-low
	for s in [-1,1]:
		var head=face(b,Vector3(s*tangent,high,0))
		head.arc(Vector3.ZERO,r,r+band,depth,0,s*HALF,m)
		if height>.001:b.box(Vector3(s*(half+band*.5),(low+high)*.5,0),Vector3(band,height,depth),m)
		if rounded:
			var foot=face(b,Vector3(s*tangent,low,0))
			foot.arc(Vector3.ZERO,r,r+band,depth,s*HALF,s*PI,m)
	if tangent>.001:
		b.box(Y*(top+band*.5),Vector3(tangent*2,band,depth),m)
		if rounded:b.box(Y*(bottom-band*.5),Vector3(tangent*2,band,depth),m)

static func run(b,a:Vector3,c:Vector3,outer="bronze",infill="ivory",level=.004):
	# The illumination is part of the insert, not a separate strip above it.
	preload("res://inlay_stock.gd").run(b,a,c,outer,infill,level)

static func circle(b,p:Vector3,r:float,edge="brass",infill="ivory"):
	preload("res://inlay_stock.gd").circle(b,p,r,edge,infill)

static func backed_glass(_b,tint:Color):
	# Single opaque, coated surface. It keeps shallow returns from sorting through one another.
	var id="lacquer_"+tint.to_html()
	if not B.palette.has(id):
		var m=StandardMaterial3D.new()
		m.albedo_color=tint
		m.metallic=.17
		m.roughness=.266
		m.metallic_specular=.52
		m.clearcoat_enabled=true
		m.clearcoat=.24
		m.clearcoat_roughness=.27
		B.palette[id]=m
	return B.palette[id]
