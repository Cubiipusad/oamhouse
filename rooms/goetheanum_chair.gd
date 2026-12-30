extends RefCounted
## The second Saalstuhl in Fäth plates 135–136. The sides of its crown
## make a 36 degree turn from the central facet, as on a regular decagon.
## The body of the chair is unupholstered timber. Z points to the stage.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const TOP=.929
const HALF=.206
const CROWN=HALF/(1.+2.*cos(PI*.2))
const SHOULDER=TOP-2.*CROWN*sin(PI*.2)
var s=Surface.new()
var taper:float

func _point(origin:Vector3,x:Vector3,y:Vector3,z:Vector3,p:Vector2,d:float):
	var q=origin+x*p.x+y*p.y+z*d
	# Turn the cheeks into wedges around the very tight outside corners.
	# Every back remains a full seat width, even in the forward rows.
	q.x*=1.-taper*clampf(q.z+.183,0.,.427)
	return q

func _vertex(q:Vector3,tint:float,horizontal:bool):
	var h=clampf((q.y+.030)*2.2,0.,1.)
	var ao=lerpf(.63,.98,h)
	var grain=Vector2(q.x+.74*q.z,q.y)
	if horizontal:grain=Vector2(q.y+.41*q.z,q.x+.75*q.z)
	var tone=tint*ao
	var k=s.vertex(q,tone,grain*Vector2(1.34,.758))
	s.colours[k]*=Color("ddbd98")
	return k

func _join(a:int,b:int,c:int,face:Vector3):
	if (s.vertices[c]-s.vertices[a]).cross(s.vertices[b]-s.vertices[a]).dot(face)>0.:
		s.triangle(a,b,c)
	else:
		s.triangle(c,b,a)

func _strip(a:Vector3,b:Vector3,c:Vector3,d:Vector3,face:Vector3,tint:float,turn:bool):
	var first=_vertex(a,tint,turn)
	_vertex(b,tint,turn)
	_vertex(c,tint,turn)
	_vertex(d,tint,turn)
	_join(first,first+1,first+2,face)
	_join(first+2,first+3,first,face)

func _board(profile:Array,origin:Vector3,across:Vector3,up:Vector3,depth:float,edge:float,light:float,turn:bool=false):
	var loop=PackedVector2Array(profile)
	if Geometry2D.is_polygon_clockwise(loop):loop.reverse()
	var n=loop.size()
	var axis=across.cross(up).normalized()
	var inside=PackedVector2Array()
	for i in n:
		var before=(loop[i]-loop[(i+n-1)%n]).normalized()
		var after=(loop[(i+1)%n]-loop[i]).normalized()
		var bisector=(before+after).orthogonal().normalized()
		inside.append(loop[i]-bisector*minf(edge/maxf(.3,bisector.dot(after.orthogonal())),2.4*edge))
	var cuts=Geometry2D.triangulate_polygon(inside)
	assert(cuts.size()==(n-2)*3)
	var faces=[]
	var rebates=[]
	for side in [-1.,1.]:
		var plane=axis*side
		var ends=[]
		var arris=[]
		var start=s.vertices.size()
		for i in n:
			var p=_point(origin,across,up,axis,inside[i],depth*.5*side)
			_vertex(p,light,turn)
			ends.append(p)
			arris.append(_point(origin,across,up,axis,loop[i],(depth*.5-edge)*side))
		for i in range(0,cuts.size(),3):
			_join(start+cuts[i],start+cuts[i+1],start+cuts[i+2],plane)
		faces.append(ends)
		rebates.append(arris)
	for i in n:
		var k=(i+1)%n
		var outward=(rebates[0][k]-rebates[0][i]).cross(axis).normalized()
		_strip(rebates[0][i],rebates[0][k],rebates[1][k],rebates[1][i],outward,light*.959,turn)
		for j in 2:
			var bevel=outward+axis*(2.*j-1.)
			_strip(rebates[j][i],faces[j][i],faces[j][k],rebates[j][k],bevel,light*1.045,turn)

func make(wedge:float):
	taper=wedge
	s.has_uv=true
	# A separate cross-grain top rail and a broad, raked back panel.
	var tilt=Vector3(0,1,-.127)
	var anchor=Vector3(0,0,-.092)
	_board([Vector2(-.21,.412),Vector2(.21,.412),Vector2(HALF,.801),Vector2(-HALF,.801)],
		anchor,Vector3.RIGHT,tilt,.033,.0026,.995)
	_board([Vector2(-HALF,.8),Vector2(HALF,.8),Vector2(HALF,SHOULDER),Vector2(CROWN,TOP),Vector2(-CROWN,TOP),Vector2(-HALF,SHOULDER)],
		anchor,Vector3.RIGHT,tilt,.037,.0023,1.039,true)
	# The slightly dished board rolls over at the front. A narrow stretcher
	# runs between the two rear legs well below it.
	_board([Vector2(-.169,.401),Vector2(.142,.415),Vector2(.187,.41),Vector2(.198,.419),
		Vector2(.196,.438),Vector2(.179,.45),Vector2(.145,.452),Vector2(-.085,.429),Vector2(-.169,.434)],
		Vector3.ZERO,Vector3.BACK,Vector3.UP,.387,.0032,.94,true)
	_board([Vector2(-.201,.208),Vector2(.201,.208),Vector2(.201,.236),Vector2(-.201,.236)],
		Vector3(0,0,-.153),Vector3.RIGHT,Vector3.UP,.029,.0021,.845,true)
	for side in [-1.,1.]:
		var offset=Vector3(.211*side,0,0)
		# Foot ends extend a little below the rake so all four meet the boards.
		_board([Vector2(-.196,-.062),Vector2(-.154,-.062),Vector2(-.13,.333),Vector2(-.132,.434),
			Vector2(-.18,.804),Vector2(-.215,.804),Vector2(-.174,.418)],
			offset,Vector3.BACK,Vector3.UP,.04,.0024,.937)
		_board([Vector2(.158,-.061),Vector2(.196,-.061),Vector2(.19,.176),Vector2(.173,.438),
			Vector2(.175,.616),Vector2(.132,.616),Vector2(.133,.405),Vector2(.151,.183)],
			offset,Vector3.BACK,Vector3.UP,.041,.0023,.964)
		_board([Vector2(-.161,.394),Vector2(.144,.401),Vector2(.158,.613),Vector2(.089,.619),
			Vector2(-.084,.646),Vector2(-.122,.671),Vector2(-.145,.713),Vector2(-.187,.713)],
			offset,Vector3.BACK,Vector3.UP,.0365,.0024,.985,true)
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		# OpenGL has little contact shade inside the chair. Tint the inside
		# of each elbow and let the upper edges catch the reflected wash.
		# Done once per taper, shared by every seat of that size.
		for j in s.vertices.size():
			var p=s.vertices[j]
			var normal=s.normals[j].normalized()
			var wash=.845+.205*smoothstep(.419,.89,p.y)
			wash+=.226*maxf(0.,normal.y)
			if p.x*normal.x<-.116:wash-=.135
			if normal.z>.56 and p.z<-.12:wash-=.12*(1.-smoothstep(.4,.67,p.y))
			s.colours[j]*=Color(.777*wash,.749*wash,.744*wash)
	return s.mesh()
