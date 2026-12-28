extends RefCounted
## Small indexed mesh builder for the carved surfaces. Winding follows Godot.
var vertices:=PackedVector3Array()
var colours:=PackedColorArray()
var texcoords:=PackedVector2Array()
var triangles:=PackedInt32Array()
var normals:=PackedVector3Array()
var has_uv:=false

func vertex(p:Vector3,tint:float=1.0,uv:=Vector2.ZERO) -> int:
	var n=vertices.size()
	vertices.append(p)
	normals.append(Vector3.ZERO)
	colours.append(Color(tint,tint,tint))
	if has_uv:texcoords.append(uv)
	return n

func triangle(a:int,b:int,c:int):
	var axis=(vertices[c]-vertices[a]).cross(vertices[b]-vertices[a])
	if axis.length_squared()<.00000000000001:return
	axis=axis.normalized()
	triangles.append(a)
	triangles.append(b)
	triangles.append(c)
	normals[a]+=axis
	normals[b]+=axis
	normals[c]+=axis

func quad(a:int,b:int,c:int,d:int):
	triangle(a,b,c)
	triangle(c,d,a)

func band(i:int,stride:int,reverse=false):
	if reverse:quad(i-stride-1,i-stride,i,i-1)
	else:quad(i-stride-1,i-1,i,i-stride)

func mesh() -> ArrayMesh:
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	for j in normals.size():
		normals[j]=normals[j].normalized() if normals[j].length_squared()>.00000001 else Vector3.UP
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colours
	if has_uv:arrays[Mesh.ARRAY_TEX_UV]=texcoords
	arrays[Mesh.ARRAY_INDEX]=triangles
	var shape=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return shape

## A sculpted moulding passing through all knots of a Catmull-Rom curve.
## Width is evaluated along the original knot sequence, so tips can taper.
static func curve(knots:Array,samples:int=4) -> Array:
	var result=[]
	for i in knots.size()-1:
		var p=knots[maxi(0,i-1)]
		var a=knots[i]
		var b=knots[i+1]
		var q=knots[mini(i+2,knots.size()-1)]
		for j in samples:
			var u=float(j)/samples
			result.append(a+.5*u*(b-p+u*(2*p-5*a+4*b-q+u*(3*(a-b)+q-p))))
	result.append(knots.back())
	return result

func moulding(points:Array,widths:Array,depth:float,face:Vector3=Vector3.BACK,facets:int=6,shadow:float=.75):
	# Each point is the centre of a rib, on or just behind the background.
	for i in points.size():
		var p:Vector3=points[i]
		var tangent:Vector3=(points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).normalized()
		var right:Vector3=face.cross(tangent).normalized()
		var out:Vector3=tangent.cross(right)
		var w=widths[i]
		for j in facets+1:
			var a=TAU*float(j)/facets
			var tint=lerpf(shadow,1.,smoothstep(-.7,.7,sin(a)))
			var k=vertex(p+right*w*cos(a)+out*depth*w*sin(a),tint)
			if i and j:band(k,facets+1)
