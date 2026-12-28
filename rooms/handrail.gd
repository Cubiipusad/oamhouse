extends RefCounted
## A single sheet per balustrade pane, sheared with the stair rake, with plumb joints.
const B=preload("res://build.gd")
const Y=Vector3.UP

static func glass(b,tone=Color(.68,.891,.928,.116)):
	var k="glazing/"+tone.to_html()
	if not B.palette.has(k):
		var m=b.mat("glass").duplicate()
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.albedo_color=tone
		m.roughness=.161
		m.metallic=.0
		m.metallic_specular=.267
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		B.palette[k]=m
	return B.palette[k]

static func run(b,a:Vector3,c:Vector3,finish="bronze",light=false,post_start=true,post_end=true):
	var vector=c-a
	var flat=Vector3(vector.x,0,vector.z)
	var run=flat.length()
	var axis=vector.normalized()
	var n=ceili(run/1.429)
	var normal=flat.normalized().cross(Y)
	var pane=glass(b)
	if not B.shapes.has("quad"):B.shapes.quad=QuadMesh.new()
	for i in n+1:
		var p=a.lerp(c,float(i)/n)
		if (i>0 or post_start) and (i<n or post_end):
			b.beam(p-Y*.01,p+Y*1.096,.023,"chrome")
			b.cyl(p+Y*.042,.045,.091,finish,false,16)
		if i<n:
			var u=vector*(1./n-.058/run)
			var p2=a.lerp(c,(i+.5)/n)
			b._place(B.shapes.quad,pane,Basis(u,Y*.894,normal),p2+Y*.582)
	b.beam(a+Y*1.101,c+Y*1.101,.041,finish)
	b.beam(a+Y*.126,c+Y*.126,.019,"chrome")
	if light:b.beam(a+Y*1.057,c+Y*1.057,.009,"!ffdfaf")
	var angle=Vector3(-asin(axis.y),atan2(axis.x,axis.z),0)
	b.collider((a+c)*.5+Y*.576,Vector3(.078,1.22,vector.length()),angle)
