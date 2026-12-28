extends RefCounted
## Horizontal furniture profiles. A swept plan and a rolled edge have
## independent radii, so thin stone worktops can have generous end curves.
static var profiles:Dictionary={}

static func slab(b,p:Vector3,size:Vector3,radius:float,finish,bow:float=0.,roll:float=.007):
	var key=str(size,":",radius,":",bow,":",roll)
	if not profiles.has(key):
		profiles[key]=_profile(size,radius,bow,roll)
	b._place(profiles[key],finish,Basis.IDENTITY,p)

static func _profile(size:Vector3,radius:float,bow:float,roll:float):
	var f=size*.5
	var r=minf(radius,minf(f.x,f.z)*.999)
	var lip=minf(roll,minf(f.y,r)*.925)
	var centres:Array[Vector2]=[]
	var vectors:Array[Vector2]=[]
	var corners=[Vector2(1,1),Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1)]
	var sides=clampi(ceili(31.*r),6,18)
	for i in 4:
		var center=corners[i]*Vector2(f.x-r,f.z-r)
		for j in sides+1:
			var t=(i+float(j)/sides)*PI*.5
			centres.append(center)
			vectors.append(Vector2(sin(t),cos(t)))
		if not is_zero_approx(bow) and i%2==1:
			for j in range(1,24):
				centres.append(center.lerp(Vector2(-center.x,center.y),j/24.))
				vectors.append(Vector2(0.,-1. if i==1 else 1.))
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length=centres.size()
	# The depth sweep also turns the tangent normals on the long sides.
	var slope=bow/(f.x*f.x)
	var prev:Array[Vector3]=[]
	var pnorm:Array[Vector3]=[]
	for j in 6:
		var top=j>=3
		var a=[-PI*.5,-PI*.25,0.,0.,PI*.25,PI*.5][j]
		var level=(f.y-lip)*(1. if top else -1.)+sin(a)*lip
		var points:Array[Vector3]=[]
		var normals:Array[Vector3]=[]
		for i in length:
			var n=vectors[i]
			var v=centres[i]+n*(r-lip+lip*cos(a))
			points.append(Vector3(v.x,level,v.y-slope*v.x*v.x))
			var normal=Vector3(n.x+2.*slope*v.x*n.y,0,n.y).normalized()
			normals.append(normal*cos(a)+Vector3.UP*sin(a))
		for i in length:
			var k=(i+1)%length
			if j>0:
				for idx in [0,1,2,0,2,3]:
					var m=i if idx<2 else k
					var below=idx==0 or idx==3
					var pt=prev[m] if below else points[m]
					st.set_normal(pnorm[m] if below else normals[m])
					st.set_uv(Vector2(pt.x,pt.y+pt.z))
					st.add_vertex(pt)
			if j==0 or j==5:
				for vertex in [Vector3(0,level,0),points[k if top else i],points[i if top else k]]:
					st.set_normal(Vector3.UP if top else Vector3.DOWN)
					st.set_uv(Vector2(vertex.x/size.x+.5,vertex.z/size.z+.5))
					st.add_vertex(vertex)
		prev=points
		pnorm=normals
	st.index()
	return st.commit()
