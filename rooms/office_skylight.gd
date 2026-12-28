extends RefCounted
## Oval roof light above the WEARD's table. Heights are relative to the
## upper room, dimensions of the aperture are also used by the roof deck.
const CENTRE=Vector3(0,4.573,-5.819)
const SCALE=Vector3(1.197,1.,.902)
const HALF_SIZE=Vector2(3.80,2.85)
const SITE_Z=-20.459
const TOP=.902
const RADIUS=3.102
const RISE=.953
const UP=Vector3.UP
const ORIGIN=Vector3.ZERO

static func roof(exterior):
	# The two parapets either side of the building's north seam both stop
	# short of the aperture. These are also the weather kerbs for the light.
	var x=HALF_SIZE.x
	exterior.cap(-71.829,-19.419,-x,3.275,16.921)
	exterior.cap(x,-19.419,13.82,3.275,16.921)
	exterior.cap(-x,SITE_Z+HALF_SIZE.y,x,3.275,16.921)
	exterior.cap(-26.968,-24.679,-x,-19.378,16.938)
	exterior.cap(x,-24.679,13.82,-19.378,16.938)
	exterior.cap(-x,-24.679,x,SITE_Z-HALF_SIZE.y,16.938)

static func fit(b):
	# Trim the real ceiling around the lantern. No opaque slab intersects
	# it, even in low quality or from the reflection camera.
	var height=b.h+.08
	for s in [-1.,1.]:
		var x=b.w*.5+.08
		b.box(Vector3(s*(x+HALF_SIZE.x)*.5,height,0),Vector3(x-HALF_SIZE.x,.16,b.d+.16),"plaster",0,true)
		var z=s*(b.d*.5+.08)
		var inner=CENTRE.z+s*HALF_SIZE.y
		b.box(Vector3(0,height,(inner+z)*.5),Vector3(2.*HALF_SIZE.x,.16,absf(z-inner)),"plaster",0,true)
	var q=b.group(CENTRE)
	q.scale=SCALE
	q.xf=b.xf*q.transform
	var lip=SurfaceTool.new()
	lip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 96:
		var a=TAU*j/96.
		var c=TAU*(j+1)/96.
		var u=Vector3(sin(a),0,cos(a))
		var v=Vector3(sin(c),0,cos(c))
		var corner=Vector3(HALF_SIZE.x/SCALE.x,0,HALF_SIZE.y/SCALE.z)
		var m=u*corner/maxf(absf(u.x),absf(u.z))
		var n=v*corner/maxf(absf(v.x),absf(v.z))
		for level in [.027,TOP-.017]:
			var rise=UP*level
			var normal=UP if level>.5 else -UP
			b._quad(lip,u*3.076+rise,m+rise,n+rise,v*3.076+rise,normal,normal)
		b._quad(lip,m+UP*.027,m+UP*(TOP-.017),n+UP*(TOP-.017),n+UP*.027,u,v)
	lip.index()
	q._place(lip.commit(),"plaster",Basis.IDENTITY,ORIGIN)
	# From the desk the reveal is a pale cylinder with a rolled champagne
	# edge. From the roof the same curb carries the shallow glass crown.
	for band in [[-.116,3.159,3.942,.304,"stone"],[-.231,3.861,4.021,.169,"bronze"],
			[-.304,3.817,4.023,.038,"chrome"],[-.283,3.59,3.796,.063,"!ffdfa2"],
			[-.322,3.035,3.548,.208,"plaster"],[.239,3.091,3.173,1.297,"ivory"],
			[-.321,3.004,3.071,.168,"chrome"],[-.208,3.025,3.118,.045,"!fff1d5"],
			[.429,3.071,3.127,.029,"brass"],[TOP-.063,3.05,3.206,.197,"bronze"],
			[TOP+.028,3.014,3.215,.033,"chrome"]]:
		q.arc(UP*band[0],band[1],band[2],band[3],0.,TAU,band[4])
	q.ring(UP*(-.425),3.248,.022,"brass")
	for j in 8:
		var a=(j+.5)*TAU/8.
		var n=Vector3(sin(a),0,cos(a))
		q.downlight(n*3.399-UP*.424,.07)
	# Suspend from the frame only. The centre stays open to the sky.
	for j in 4:
		var a=(j+.5)*PI*.5
		var n=Vector3(sin(a),0,cos(a))
		q.beam(n*3.116-UP*.414,n*2.046-UP*1.061,.009,"chrome")
		q.ball(n*3.116-UP*.421,Vector3(.061,.048,.061),"brass")
	q.ring(UP*(-1.055),2.039,.061,"chrome")
	q.ring(UP*(-1.124),2.039,.042,"glow")
	q.ring(UP*(-1.094),1.922,.015,"brass")
	_glaze(q)
	# Sky illumination is independent of circuit power. The pendant and
	# perimeter spots remain on the office dimmer.
	var aperture=SpotLight3D.new()
	b.add_child(aperture)
	aperture.name="Light through glazing"
	aperture.position=CENTRE+UP*.39
	aperture.rotation.x=-PI*.5
	aperture.light_color=Color("e6f4ff")
	aperture.light_specular=.25
	aperture.spot_attenuation=.74
	aperture.spot_angle=48.
	aperture.spot_angle_attenuation=.621
	aperture.spot_range=7.461
	b.set_meta("clerestory",aperture)

static func _point(x:float,z:float):
	return Vector3(x,TOP+RISE*(1.-(x*x+z*z)/(RADIUS*RADIUS)),z)

static func _normal(p:Vector3):
	return (UP+Vector3(p.x,0,p.z)*(2.*RISE/(RADIUS*RADIUS))).normalized()

static func _glaze(q):
	var pane=q.mat("glass").duplicate()
	pane.albedo_color=Color(.614,.815,.919,.132)
	pane.roughness=.106
	pane.metallic_specular=.34
	var faces=SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var r0=RADIUS*i/16.
		var r1=RADIUS*(i+1)/16.
		for j in 80:
			var a=TAU*j/80.
			var c=TAU*(j+1)/80.
			var p=_point(r0*sin(a),r0*cos(a))
			var r=_point(r1*sin(a),r1*cos(a))
			var s=_point(r1*sin(c),r1*cos(c))
			var t=_point(r0*sin(c),r0*cos(c))
			for u in [p,s,r] if i==0 else [p,s,r,p,t,s]:
				faces.set_normal(_normal(u))
				faces.set_uv(Vector2(u.x,u.z))
				faces.add_vertex(u)
	faces.index()
	q._place(faces.commit(),pane,Basis.IDENTITY,ORIGIN)
	# Longitudinal seams and two swept glazing bars. They meet precisely
	# on the paraboloid, with no suspended fittings in the glass.
	for side in [-1.,1.]:
		for long_axis in [true,false]:
			var station=(1.016 if long_axis else 1.903)*side
			var span=sqrt(RADIUS*RADIUS-station*station)
			var radius=.036 if long_axis else .022
			for j in 40:
				var a=span*(j/20.-1.)
				var c=span*((j+1)/20.-1.)
				var p=_point(a,station) if long_axis else _point(station,a)
				var n=_point(c,station) if long_axis else _point(station,c)
				q.beam(p,n,radius,"chrome")
				if long_axis:q.beam(p-UP*.033,n-UP*.033,.012,"brass")
