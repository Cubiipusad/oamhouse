extends RefCounted
## One sheet of toughened glass per leaf. Top profile and the jamb use the
## same centre of curvature as suites._frame. The grips clear the pocket.
const D=preload("res://detail.gd")
static func finish():
	var material=ShaderMaterial.new()
	material.shader=preload("res://rooms/etched_leaf.gdshader")
	return material

static func leaf(g,side,width,tall,material):
	var h=tall-.009
	var radius=minf(.423,width*.182)
	var spring=h-radius
	var half=width*.25
	var seam=side*(-half+.004)
	var jamb=side*(half-.012)
	var centre=side*(half-.009-radius)
	var rim=.024
	var verts=PackedVector3Array([Vector3(seam,.086,0),Vector3(seam,h-.011,0)])
	for k in 17:
		var t=PI*.5*k/16.
		verts.append(Vector3(centre+side*(radius-.013)*sin(t),spring+(radius-.013)*cos(t),0))
	verts.append(Vector3(jamb,.086,0))
	var sheet=SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,verts.size()-1):
		for idx in [0,i,i+1]:
			sheet.set_normal(Vector3.BACK)
			sheet.add_vertex(verts[idx])
	g._place(sheet.commit(),material,Basis.IDENTITY,Vector3.ZERO)
	g.collider(Vector3(0,h*.5,0),Vector3(half*2-.016,h-.012,.065))
	g.box(Vector3(0,.057,0),Vector3(half*2-.018,.088,.059),"chrome",0,false,.008)
	g.box(Vector3(0,.111,0),Vector3(half*2-.019,.012,.052),"bronze")
	g.box(Vector3(seam+side*.012,h*.5,0),Vector3(.024,h-.009,.052),"bronze")
	g.box(Vector3(jamb-side*rim*.5,spring*.5,0),Vector3(rim,spring,.049),"chrome")
	var top=absf(centre-seam)
	g.box(Vector3((centre+seam)*.5,h-.003-rim*.5,0),Vector3(top,rim,.049),"chrome")
	var head=D.face(g,Vector3(centre,spring,0))
	head.arc(Vector3.ZERO,radius-rim-.003,radius-.003,.049,0,side*PI*.5,"chrome")
	var x=seam+side*.142
	for z in [-1,1]:
		for y in [.886,1.486]:
			g.beam(Vector3(x,y,0),Vector3(x,y,z*.067),.016,"chrome")
			g.beam(Vector3(x,y,z*.008),Vector3(x,y,z*.023),.029,"bronze")
		g.beam(Vector3(x,.852,z*.068),Vector3(x,1.52,z*.068),.016,"chrome")
		for y in [.891,1.461]:g.cyl(Vector3(x,y,z*.068),.017,.017,"brass",false,12)
