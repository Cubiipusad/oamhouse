extends RefCounted
## Coordinates of each historic triptych. Local origin at window sill.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const Glass=preload("res://rooms/goetheanum_glass.gdshader")
const CAST=preload("res://rooms/goetheanum_cast.gdshader")
const ATLAS=preload("res://art/goetheanum_etch.res")
const COLOURS=["bf1420","116f47","146c46","123aab","1232a6","652597","6c2995","d14f67","d45468"]
# The coordinates are in pixels on the nine original prints. Each row
# records the base and shoulder of both jambs followed by nine measurements
# of the rounded head. The final caption strip lies below the window sill.
# Order from the west entrance, then each northern and southern pair.
const PRINTS=[
	[1024,796,18,[
		[25,251,23,245,720,[249,207,178,153,135,123,122,127,169]],
		[288,737,279,733,720,[147,82,47,27,19,26,47,80,146]],
		[770,994,766,993,717,[160,116,114,127,143,160,181,207,249]]]],
	[935,1024,30,[
		[51,249,52,253,931,[211,155,129,111,98,92,89,95,141]],
		[291,647,290,647,929,[145,86,57,39,31,38,57,87,144]],
		[689,881,687,882,929,[149,101,94,98,106,120,141,169,218]]]],
	[937,1024,40,[
		[35,247,40,246,932,[221,184,154,132,116,104,101,112,158]],
		[285,649,291,645,931,[161,101,68,51,42,52,71,103,160]],
		[689,896,684,898,931,[173,134,126,132,144,161,185,214,254]]]],
	[933,1024,34,[
		[53,252,44,243,930,[233,178,143,119,105,96,94,104,151]],
		[295,650,285,639,929,[151,87,59,40,34,42,61,91,154]],
		[692,892,681,881,927,[153,109,96,102,112,128,151,179,227]]]],
	[947,1024,26,[
		[61,254,54,250,924,[228,184,149,124,111,100,99,106,151]],
		[298,648,290,653,923,[145,78,49,35,28,34,49,82,148]],
		[689,881,692,885,923,[152,124,111,114,124,139,157,186,223]]]],
	[931,1024,35,[
		[58,260,46,252,921,[224,173,143,124,111,104,103,117,158]],
		[301,660,287,644,916,[157,91,63,45,36,42,62,95,155]],
		[695,892,675,879,915,[135,99,86,91,103,116,139,166,218]]]],
	[924,1024,27,[
		[40,247,35,238,934,[212,172,146,123,112,108,106,116,160]],
		[290,646,282,635,928,[139,81,51,34,27,33,48,80,141]],
		[687,894,679,888,924,[151,109,98,105,114,133,155,184,233]]]],
	[919,1024,38,[
		[46,241,41,238,925,[233,186,161,142,123,114,110,121,168]],
		[284,638,281,627,923,[169,99,60,46,39,48,65,99,165]],
		[678,872,669,865,925,[166,122,107,112,124,142,164,191,228]]]],
	[936,1024,23,[
		[54,255,48,250,934,[229,178,150,124,109,103,105,117,158]],
		[298,645,291,638,932,[162,93,55,32,25,31,54,90,163]],
		[690,893,684,888,929,[154,103,99,111,127,147,168,195,226]]]]
]
const N=48

static func _profile(id:int):
	var info=PRINTS[id]
	var leaves=info[3]
	var x0=leaves[0][0]
	var x1=leaves[2][1]
	var extents=Vector4(float(x0)/info[0],float(info[2])/info[1],float(x1)/info[0],float(leaves[1][4])/info[1])
	var spans=[]
	for leaf in leaves:
		# Correct the few pixels of photographic skew at each jamb without
		# redrawing the print or sharing side motifs across windows.
		var lo=inverse_lerp(x0,x1,leaf[0])-.5
		var hi=inverse_lerp(x0,x1,leaf[1])-.5
		spans.append(Vector2(lo,hi))
	return [spans,extents]

static func add(b,id:int,w:float,h:float,wood,inner,rim):
	var pane=Surface.new()
	pane.has_uv=true
	var frame=Surface.new()
	var groove=Surface.new()
	var cap=Surface.new()
	var info=PRINTS[id]
	var grid=_profile(id)
	var spans=grid[0]
	var size=Vector2(info[0],info[1])
	var mullions=[]
	for j in [0,1]:
		mullions.append((spans[j].y+spans[j+1].x)*.5)
	for l in 3:
		var leaf=info[3][l]
		var a=spans[l].x
		var d=spans[l].y
		var width=(d-a)*w
		var header=[]
		var edge=Surface.curve(leaf[5],6)
		for i in 2:
			for j in N+1:
				var t=j/float(N)
				var u=lerpf(a,d,t)
				var v=1.-inverse_lerp(info[2],leaf[4],edge[j]) if i else 0.
				var pix=Vector2(lerpf(leaf[2*i],leaf[2*i+1],t),edge[j] if i else leaf[4])
				var k=pane.vertex(Vector3(u*w,v*h,.026),1.,pix/size)
				if i and j:pane.band(k,N+1)
				if i:header.append(Vector3(u*w,v*h,.046))
		var right=header[-1]
		var left=header[0]
		header.push_front(Vector3(left.x,0,.046))
		header.append(Vector3(right.x,0,.046))
		var weights=[]
		weights.resize(header.size())
		weights.fill(w*.0081)
		groove.moulding(header,weights,1.05,Vector3.BACK,10)
		b.box(Vector3((a+d)*w*.5,-.006,.054),Vector3(width+.041,.107,.135),rim,0.,false,.019)
	for j in 2:
		var u=mullions[j]
		var spacing=w*(spans[j+1].x-spans[j].y)
		var length=.929*h
		b.box(Vector3(w*u,length*.5,.086),Vector3(spacing*.847,length,.174),inner,0.,false,.018)
		b.box(Vector3(w*u,length*.5,.211),Vector3(spacing*.42,length+.029,.111),wood,0.,false,.016)
	for side in [-1,1]:
		var levels=[[0.,.534,.076],[.075,.539,.14],[.224,.554,.172],[.462,.552,.106],[.695,.559,.108],[.834,.534,.132],[.931,.447,.092],[.986,.314,.081],[1.022,.155,.069],[1.054,0.,.047]]
		var spine=[]
		for row in levels:spine.append(Vector3(row[1]*side*w,row[0]*h,row[2]))
		var points=Surface.curve(spine,5)
		var widths=[]
		for j in points.size():
			var t=j/float(points.size()-1)
			widths.append(w*(.024+.022*pow(sin(PI*t),2.)))
		frame.moulding(points,widths,1.12,Vector3.BACK,12)
		for i in points.size():
			points[i]+=Vector3(side*w*.031,.019,0.)
			widths[i]*=.37
		cap.moulding(points,widths,.72,Vector3.BACK,8)
		b.box(Vector3(side*w*.518,h*.404,.166),Vector3(w*.03,h*.819,.216),inner,0.,false,.03)
		for t in [.0,.058]:
			var tendril=Surface.curve([Vector3(absf(mullions[0 if side<0 else 1])*w*side,.878*h,.163),Vector3(.257*w*side,(.951+t)*h,.212),Vector3(.355*w*side,(.988+t)*h,.176),Vector3(.47*w*side,(.928+t)*h,.139)],5)
			var sizes=[]
			for j in tendril.size():sizes.append(.011+.095*pow(sin(PI*j/(tendril.size()-1.)),.58))
			frame.moulding(tendril,sizes,1.65,Vector3.BACK,8)
	b.box(Vector3(0,-.113,.157),Vector3(w*1.171,.189,.472),wood,0.,false,.046)
	b.box(Vector3(0,-.224,.056),Vector3(w*1.135,.089,.364),inner,0.,false,.027)
	b._place(frame.mesh(),wood,Basis.IDENTITY,Vector3.ZERO)
	b._place(cap.mesh(),inner,Basis.IDENTITY,Vector3.ZERO)
	b._place(groove.mesh(),rim,Basis.IDENTITY,Vector3.ZERO)
	var glass=ShaderMaterial.new()
	glass.shader=Glass
	glass.set_shader_parameter("engraving",ATLAS)
	glass.set_shader_parameter("cell",Vector2(id%3,floori(id/3.)))
	glass.set_shader_parameter("pigment",Color(COLOURS[id]))
	b._place(pane.mesh(),glass,Basis.IDENTITY,Vector3.ZERO)
	var tint=Color(COLOURS[id]).lerp(Color("fff0d6"),.18)
	b.light(Vector3(0,h*.46,1.01),tint,3.65,10.4)
	b.spot(Vector3(0,h*.67,.15),Vector3(-2.,-2.,6.2),tint,2.2,13.6,28.)
	_projection(b,id,w,h,grid[1])

static func _projection(b,id,w,h,extents):
	# Match the plane of the falling aisle as well as the level vestibule.
	# The short transition at -27 is shared with the audience floor.
	var mesh=Surface.new()
	mesh.has_uv=true
	var offset=2.69 if id==0 else 1.18
	var length=5.71 if id==0 else h*.89
	var shear=.48 if id%2 else -.48
	var n=24
	for i in n+1:
		var v=i*1.25/n-.125
		for j in n+1:
			var u=j*1.25/n-.125
			var p=Vector3(w*(u-.5)+shear*v,0,offset+length*v)
			var z=(b.xf*p).z
			p.y=.012-b.xf.origin.y+.1*minf(0.,z+27.)
			var k=mesh.vertex(p,1.,Vector2(u,v))
			if i and j:mesh.band(k,n+1,true)
	var material=ShaderMaterial.new()
	material.shader=CAST
	material.set_shader_parameter("engraving",ATLAS)
	material.set_shader_parameter("print_bounds",extents)
	material.set_shader_parameter("cell",Vector2(id%3,floori(id/3.)))
	material.set_shader_parameter("pigment",Color(COLOURS[id]))
	material.render_priority=-9
	b._place(mesh.mesh(),material,Basis.IDENTITY,Vector3.ZERO)
