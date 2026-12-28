extends RefCounted
## Quiet laminar jets converging on a ring of ripples in the north basin.
## Each arc is sampled at equal time intervals, keeping the moving light
## on the water in phase with gravity rather than distance along a spline.
const Y=Vector3.UP
const WATER=.451
const N=12
const SAMPLES=42
const SIDES=10

static func build(g):
	g.shade(Vector3.ZERO,4.992,4.992)
	g.cyl(Y*.091,2.276,.177,"bronze",true,96)
	g.cyl(Y*.14,2.298,.046,"glow",false,96)
	g.cyl(Y*.309,2.291,.282,"stone",true,112,2.444)
	g.ring(Y*.225,2.317,.018,"chrome")
	g.arc(Y*.428,2.186,2.438,.107,0,TAU,"stone")
	g.ring(Y*.469,2.422,.017,"brass")
	g.ring(Y*.415,2.434,.01,"bronze")
	g.arc(Y*.45,2.166,2.185,.054,0,TAU,"bronze")
	g.ring(Y*.459,2.187,.009,"goldlight")
	var mirror=ShaderMaterial.new()
	mirror.shader=preload("res://rooms/spring.gdshader")
	g.cyl(Y*(WATER-.009),2.179,.018,mirror,false,112)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in N:
		var angle=(j+.5)*TAU/N
		var h=1.271 if j%2==0 else .831
		var ray=Vector3(sin(angle),0,cos(angle))
		var p=ray*1.931
		g.cyl(p+Y*(WATER+.008),.078,.058,"bronze",false,20,.054)
		g.ring(p+Y*(WATER+.027),.064,.01,"goldlight")
		_stream(st,ray,j,h)
	st.index()
	var water=ShaderMaterial.new()
	water.shader=preload("res://rooms/jet.gdshader")
	g._place(st.commit(),water,Basis.IDENTITY,Vector3.ZERO)
	g.light(Vector3(0,2.891,.93),Color(.839,.957,1.),2.07,5.681)

static func _stream(st,ray,idx:int,height:float):
	var t_total=sqrt(8.*height/9.81)
	var across=ray.cross(Y)
	var start=1.931
	var length=1.515
	var prev=[]
	for i in SAMPLES+1:
		var t=i/float(SAMPLES)
		var p=ray*(start-length*t)+Y*(WATER+.036+4.*height*t*(1.-t)-.07*t)
		var tangent=-ray*length+Y*(4.*height*(1.-2.*t)-.07)
		var up=across.cross(tangent.normalized())
		# The stream narrows where the water is moving more quickly.
		var thickness=.021*sqrt(3.65*t_total/tangent.length())
		var row=[]
		for j in SIDES+1:
			var a=j*TAU/SIDES
			var normal=across*sin(a)+up*cos(a)
			row.append([p+normal*thickness,normal,Vector2(j/float(SIDES),t*t_total+idx*1.12)])
		if i!=0:
			for j in SIDES:
				for v in [prev[j],row[j],row[j+1],prev[j],row[j+1],prev[j+1]]:
					st.set_normal(v[1])
					st.set_uv(v[2])
					st.add_vertex(v[0])
		prev=row
