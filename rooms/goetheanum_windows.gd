extends RefCounted
## The nine triptychs. Side windows start in a bay floor frame, west above the entrance.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const Glass=preload("res://rooms/goetheanum_glass.gdshader")
const CAST=preload("res://rooms/goetheanum_cast.gdshader")
const ATLAS=preload("res://art/goetheanum_etch.res")
# GA 289, plates 109–113. These tints approximate the coloured body of the
# slab. The transmission curve below the surface is in goetheanum_glass.
const COLOURS=["ab2526","39a451","377f2c","4764b2","293f98","6d4a91","503474","a44244","ac4b55"]
const LIGHT_LEVEL=[1.12,1.217,1.076,1.145,1.0,1.0,.931,1.015,1.101]
const CLEARANCE=[.338,.327,.415,.519,.47,.331,.398,.374,.273]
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
const VERTICAL=4
const SILL=1.96
const RECESS=.409
# Side lights in metres, after the editorial note to GA 286, pp.242–243.
# Width of the mullions follows the surviving photographs. The green pair
# above the side entrances have shorter, raised centre lights.
const LIGHTS=[Vector2(-1.95,-1.25),Vector2(-.70,.70),Vector2(1.25,1.95)]
const CENTRES=[-.975,.975]

static func _spans(id:int,w:float)->Array:
	if id!=0:return LIGHTS
	return [Vector2(-.49,-.267)*w,Vector2(-.22,.22)*w,Vector2(.267,.49)*w]

static func _base(id:int,x:float)->float:
	if id==0:
		# Red centre and two wings rise across the doorway in one camber.
		return .163*(1.-pow(x/3.73,2.))+.191*(1.-smoothstep(.0,1.68,absf(x)))
	if (id==1 or id==2) and absf(x)<.974:
		return 1.227+.069*(1.-pow(x/.975,2.))
	return 0.

static func _border(id:int,x:float)->float:
	# Base of the raised centre stays on its lintel at the two join lines.
	if (id==1 or id==2) and absf(x)>=.974:return 1.227
	return _base(id,x)

static func _head(id:int,leaf:int,t:float,h:float)->Vector2:
	# Two quarter ellipses with a common tangent. Inward shoulders of the
	# two wings are higher. Densify samples near the vertical returns.
	var peak=.5 if leaf==1 else (.685 if leaf==0 else .315)
	var s=-cos(t*PI)
	var u=peak+s*(peak if s<0 else 1.-peak)
	var outside=(leaf==0 and s<0) or (leaf==2 and s>0)
	var cap=h if leaf==1 else (h*.846 if not id else 3.7)
	var rise=.491 if leaf==1 else (.431 if outside else .195)
	if not id:rise=1.15 if leaf==1 else (.819 if outside else .346)
	return Vector2(u,cap-rise*(1.-sin(t*PI)))

static func _arches(x:float,r:float,h:float,west:bool)->float:
	# The far side of the reveal is a single arched recess spanning all
	# three lights, as in GA 289 plates 028, 029. The jambs are plumb.
	var f=clampf(absf(x/r),0.,1.)
	var loss=1.-sqrt(maxf(0.,1.-pow(f,2. if west else 2.24)))
	return h+(.189 if west else .197)-loss*(1.875 if west else 1.032)

static func _outline(low:Vector2,high:Vector2,head:Array)->Array:
	var ring=[]
	for i in VERTICAL:ring.append(low.lerp(head[0],i/float(VERTICAL)))
	ring.append_array(head)
	for i in VERTICAL:ring.append(high.lerp(head.back(),1.-(i+1.)/VERTICAL))
	return ring

static func _cut(s,start:Array,end:Array,shape:Array):
	# Consecutive cuts meet at sharp arrises. Inside a single cut, the
	# interpolated normals of the profile roll the timber toward the light.
	for i in shape.size():
		var knot=shape[i]
		for j in start.size():
			var p:Vector2=start[j].lerp(end[j],knot[0])
			var k=s.vertex(Vector3(p.x,p.y,knot[1]),knot[2])
			if i and j:s.band(k,start.size())

static func _light(pane,frame,rebate,glassline,id:int,l:int,span:Vector2,bay:Vector2,r:float,h:float)->Array:
	var info=PRINTS[id]
	var leaf=info[3][l]
	var size=Vector2(info[0],info[1])
	var profile=Surface.curve(leaf[5],6)
	var inside=[]
	var outside=[]
	var rows=14
	var max_height=_head(id,l,.5,h).y
	var min_source=leaf[5].min()
	for i in rows+1:
		var v=i/float(rows)
		for j in N+1:
			var head=_head(id,l,j/float(N),h)
			var u=head.x
			var x=lerpf(span.x,span.y,u)
			var base=_base(id,x)
			var y=lerpf(base,head.y,v)
			# Resolve the original scan in print coordinates. The field stays
			# rectilinear below the shoulders. The last portion rolls up into
			# the arch, excluding the caption and compensating for scan skew.
			var a=clampf(u*N,0.,N-.00001)
			var j0=floori(a)
			var tip=lerpf(profile[j0],profile[j0+1],a-j0)+1.
			var px=lerpf(lerpf(leaf[0],leaf[1],u),lerpf(leaf[2],leaf[3],u),v)
			var ratio=(leaf[4]-min_source)/(max_height-base)
			var py=leaf[4]-1.-(y-base)*ratio
			py+=smoothstep(.564,1.,v)*(tip-(leaf[4]-1.-(head.y-base)*ratio))
			var k=pane.vertex(Vector3(x,y,.019),1.,Vector2(px,py)/size)
			pane.colours[k]=Color(u,v,l*.5,1.)
			if i and j:pane.band(k,N+1)
			if i==rows:
				inside.append(Vector2(x,head.y))
				var edge=lerpf(bay.x,bay.y,u)
				outside.append(Vector2(edge,_arches(edge,r,h,id==0)))
	var a=_outline(Vector2(span.x,_base(id,span.x)),Vector2(span.y,_base(id,span.y)),inside)
	var raised=l==1 and id in [1,2]
	var xl=Vector2(bay.x,_border(id,bay.x) if raised else _base(id,bay.x))
	var xr=Vector2(bay.y,_border(id,bay.y) if raised else _base(id,bay.y))
	var d=_outline(xl,xr,outside)
	_cut(glassline,a,d,[[0.,.016,.57],[.036,.039,.77],[.074,.042,.94]])
	_cut(rebate,a,d,[[.074,.042,.67],[.128,.054,.87],[.165,.057,1.]])
	_cut(frame,a,d,[[.165,.057,.65],[.195,.056,.78],[.222,.068,.85],[.294,.099,.94],[.367,.112,1.]])
	_cut(frame,a,d,[[.367,.112,.95],[.464,.112,.95],[.751,.116,.999],[1.,.116,1.]])
	return d

static func _alcove(frame,rebate,edge:Array,r:float,west:bool):
	var outer=[]
	for j in edge.size():
		var p:Vector2=edge[j]
		var f=clampf(p.x/r,-1.,1.)
		var top=sqrt(maxf(0.,1.-f*f))
		outer.append(p+Vector2(f,top)*.312)
	if not west:
		_cut(rebate,edge,outer,[[0.,.116,.53],[.074,.158,.65],[.115,.171,.81]])
		_cut(frame,edge,outer,[[.115,.171,.72],[.363,.271,.83],[.715,.377,.93],[.86,.403,.997],[1.,RECESS,1.]])
		return outer
	_cut(rebate,edge,outer,[[0.,.116,.5],[.075,.138,.66],[.131,.162,.83]])
	_cut(frame,edge,outer,[[.131,.162,.77],[.213,.267,.81],[.373,.379,.86],[.432,.399,.9],[.491,.41,.97]])
	_cut(frame,edge,outer,[[.491,.41,.983],[.546,.416,1.],[.686,.417,.99],[.763,.413,.95],[.823,.404,.85],[.86,.39,.81]])
	_cut(rebate,edge,outer,[[.86,.39,.73],[.971,.182,.72],[1.,-.024,.53]])
	return outer

static func _sill(s,id:int,x0:float,x1:float,raised=false):
	# Solid section from wall, up the fascia and back to the glass.
	var section=[
		[-.026,-.168,.61],[.262,-.160,.68],[.321,-.143,.84],[.336,-.131,.89],
		[.346,-.11,.69],[.4,-.087,.85],[.442,-.073,.93],[.447,-.039,1.],
		[.438,-.016,1.],[.406,-.009,.95],[.153,.001,.87],[.031,.001,.62],
		[-.029,.001,.47]]
	var n=72 if not id else (28 if raised else 1)
	for i in section.size():
		var row=section[i]
		for j in n+1:
			var x=lerpf(x0,x1,j/float(n))
			var base=_border(id,x) if raised else _base(id,x)
			var z=row[0]+(.079*smoothstep(.12,.42,row[0]) if id else 0.)
			var k=s.vertex(Vector3(x,base+row[1],z),row[2])
			if i and j:s.band(k,n+1)
	# Finish the end grain where the green jambs return into the door.
	for side in [0,1]:
		var x=x1 if side else x0
		var base=_border(id,x) if raised else _base(id,x)
		var a=s.vertex(Vector3(x,base-.066,.207),.78)
		for i in section.size():
			var row=section[i]
			var z=row[0]+(.079*smoothstep(.12,.42,row[0]) if id else 0.)
			var k=s.vertex(Vector3(x,base+row[1],z),.83)
			if i:
				if side:s.triangle(a,k-1,k)
				else:s.triangle(a,k,k-1)

static func _latch(door):
	# Low rectangular lock case and hinged bow. After Steiner's mechanism
	# illustrated by Fäth, Rudolf Steiner Design, p.36.
	var latch=door.group(Vector3(.419,1.13,.134))
	var iron=latch.mat("bronze").duplicate()
	iron.albedo_color=Color("604939")
	iron.roughness=.574
	var brass=latch.mat("brass").duplicate()
	brass.albedo_color=Color("af8c5f")
	brass.roughness=.371
	latch.box(Vector3(0,0,.003),Vector3(.172,.259,.014),iron,0.,false,.005)
	latch.box(Vector3(0,0,.009),Vector3(.153,.237,.011),brass,0.,false,.003)
	latch.box(Vector3(0,0,.014),Vector3(.149,.231,.006),iron,0.,false,.002)
	for hand in [-1,1]:
		for end in [-1,1]:
			var screw=Vector3(hand*.053,end*.097,.016)
			latch.beam(screw,screw+Vector3.BACK*.004,.0046,brass)
		latch.box(Vector3(hand*.05,.042,.041),Vector3(.018,.059,.019),brass,0.,false,.003)
		var pivot=Vector3(hand*.05,.065,.049)
		latch.beam(pivot,pivot+Vector3.BACK*.004,.0048,iron)
	latch.box(Vector3(0,.074,.041),Vector3(.118,.017,.019),brass,0.,false,.002)
	latch.box(Vector3(0,-.015,.039),Vector3(.145,.071,.05),iron,0.,false,.007)
	latch.box(Vector3(0,.009,.064),Vector3(.145,.024,.01),brass,0.,false,.003)
	latch.beam(Vector3(0,.009,.068),Vector3(0,.009,.072),.0033,iron)
	latch.beam(Vector3(-.033,-.073,.016),Vector3(-.033,-.073,.019),.0048,"black")
	latch.box(Vector3(-.033,-.079,.017),Vector3(.006,.011,.004),"black")

static func _green_door(b,wood,inner,rim):
	# The two green transoms mark former side entrances. The reconstruction
	# stops at their closed leaves. No routes outside the hall are assumed.
	var door=b.group(Vector3(0,-SILL,RECESS))
	door.box(Vector3(0,1.587,-.165),Vector3(1.946,3.174,.554),inner)
	var panel=Surface.new()
	var trim=Surface.new()
	var arris=Surface.new()
	var boundary=[]
	var shoulder=[]
	var reveal=[]
	for j in N+1:
		var t=j*PI/N
		var s=-cos(t)
		boundary.append(Vector2(.628*s,2.446+.279*sin(t)))
		shoulder.append(Vector2(.847*s,2.587+.349*sin(t)))
		reveal.append(Vector2(.973*s,3.086+.076*sin(t)))
	var a=_outline(Vector2(-.628,0),Vector2(.628,0),boundary)
	var d=_outline(Vector2(-.847,0),Vector2(.847,0),shoulder)
	var e=_outline(Vector2(-.973,0),Vector2(.973,0),reveal)
	_cut(arris,a,d,[[0.,.133,.78],[.036,.219,.55],[.087,.23,.67]])
	_cut(trim,a,d,[[.087,.23,.72],[.128,.272,.91],[.194,.285,1.]])
	_cut(panel,a,d,[[.194,.285,.73],[.249,.279,.85],[.407,.345,.95],[.527,.356,1.]])
	_cut(panel,a,d,[[.527,.356,.98],[.626,.352,.95],[.748,.317,.93],[1.,.292,.97]])
	_cut(panel,d,e,[[0.,.292,.96],[.319,.256,1.],[.689,.199,.9],[1.,.111,.93]])
	for j in N+1:
		var pt=boundary[j]
		var next=trim.vertex(Vector3(pt.x,0.,.132),.93)
		trim.vertex(Vector3(pt.x,pt.y,.132),1.)
		if j:trim.quad(next-2,next-1,next+1,next)
	door._place(panel.mesh(),wood,Basis.IDENTITY,Vector3.ZERO)
	door._place(trim.mesh(),inner,Basis.IDENTITY,Vector3.ZERO)
	door._place(arris.mesh(),rim,Basis.IDENTITY,Vector3.ZERO)
	for side in [-1,1]:
		door.box(Vector3(.566*side,1.216,.147),Vector3(.09,2.432,.038),inner,0.,false,.014)
	for y in [.106,.953,1.732,2.371]:
		door.box(Vector3(0,y,.143),Vector3(1.049,.067,.032),inner,0.,false,.011)
	for interval in [Vector2(.172,.887),Vector2(1.799,2.306)]:
		door.box(Vector3(0,(interval.x+interval.y)*.5,.137),Vector3(.942,interval.y-interval.x,.026),inner,0.,false,.012)
	_latch(door)
	door.collider(Vector3(0,1.473,.168),Vector3(1.935,2.946,.336))

static func add_aisle(g,id:int,w:float,top:float,m):
	# Skin the wall up to the very edge of the chamfer. Each carved opening
	# is sunk into a half-metre wall, closed to the outside by its own back.
	var side=g.group(Vector3(0,SILL,-RECESS))
	var contour=add(side,id,3.9,4.,m.ash,m.edge,m.dark)
	var r=contour.back().x
	var h=top+3.2
	var y=(top-3.2)*.5
	g.collider(Vector3(0,y,-.25),Vector3(w,h,.5))
	g.box(Vector3(0,y,-.471),Vector3(w,h,.058),m.wall)
	for dir in [-1,1]:
		var span=w*.5-r
		g.box(Vector3((r+span*.5)*dir,y,-.221),Vector3(span,h,.442),m.wall)
	var low=SILL-.052
	g.box(Vector3(0,(low-3.2)*.5,-.221),Vector3(r*2.,low+3.2,.442),m.wall)
	var skin=Surface.new()
	for j in range(VERTICAL,contour.size()-VERTICAL):
		var p=contour[j]
		var k=skin.vertex(Vector3(p.x,p.y+SILL,0))
		skin.vertex(Vector3(p.x,top,0))
		if j>VERTICAL:skin.quad(k-2,k-1,k+1,k)
	g._place(skin.mesh(),m.wall,Basis.IDENTITY,Vector3.ZERO)

static func add(b,id:int,w:float,h:float,wood,inner,rim):
	var pane=Surface.new()
	pane.has_uv=true
	var frame=Surface.new()
	var rebate=Surface.new()
	var rimline=Surface.new()
	var r=2.159 if id else w*.52
	var spans=_spans(id,w)
	var gaps=CENTRES if id else [-w*.2435,w*.2435]
	var walls=[-r,gaps[0],gaps[1],r]
	var edge=[]
	for l in 3:
		var ring=_light(pane,frame,rebate,rimline,id,l,spans[l],Vector2(walls[l],walls[l+1]),r,h)
		var start=VERTICAL+1 if l>0 else 0
		var end=ring.size()-VERTICAL if l<2 else ring.size()
		edge.append_array(ring.slice(start,end))
	var contour=_alcove(frame,rebate,edge,r,id==0)
	var width=r+(.342 if not id else .329)
	if id in [1,2]:
		_sill(frame,id,-width,gaps[0])
		_sill(frame,id,gaps[1],width)
		_sill(frame,id,gaps[0],gaps[1],true)
		_green_door(b,wood,inner,rim)
	else:_sill(frame,id,-width,width)
	b._place(frame.mesh(),wood,Basis.IDENTITY,Vector3.ZERO)
	b._place(rebate.mesh(),inner,Basis.IDENTITY,Vector3.ZERO)
	b._place(rimline.mesh(),rim,Basis.IDENTITY,Vector3.ZERO)
	var glass=ShaderMaterial.new()
	glass.shader=Glass
	glass.set_shader_parameter("engraving",ATLAS)
	glass.set_shader_parameter("cell",Vector2(id%3,floori(id/3.)))
	glass.set_shader_parameter("pigment",Color(COLOURS[id]))
	glass.set_shader_parameter("light_level",LIGHT_LEVEL[id])
	glass.set_shader_parameter("clearance",CLEARANCE[id])
	b._place(pane.mesh(),glass,Basis.IDENTITY,Vector3.ZERO)
	var tint=Color(COLOURS[id]).lerp(Color("ffefda"),.271)
	var spill=b.light(Vector3(0,h*.501,1.31),tint,2.21,8.42)
	spill.light_specular=0.
	var beam=b.spot(Vector3(0,h*.64,.504),Vector3(-2.,-2.,6.3),tint,1.97,11.43,26.)
	beam.light_specular=.05
	_projection(b,id,h,spans)
	return contour

static func _projection(b,id,h,spans):
	# Each light casts separately. Follow both the inclined aisle and the
	# vestibule, with gaps matching the actual height and width of the wood.
	var mesh=Surface.new()
	mesh.has_uv=true
	var offset=2.69 if not id else 1.06+RECESS
	var length=5.71 if not id else 3.829
	var shear=.48 if id%2 else -.48
	var info=PRINTS[id]
	var size=Vector2(info[0],info[1])
	var n=12
	for l in 3:
		var leaf=info[3][l]
		var a=spans[l]
		var lower=_base(id,(a.x+a.y)*.5)
		var upper=_head(id,l,.5,h).y
		for i in n+1:
			var v=lerpf(-.177,1.177,i/float(n))
			for j in n+1:
				var u=lerpf(-.351,1.351,j/float(n))
				var distance=lerpf(lower,upper,v)/h
				var p=Vector3(lerpf(a.x,a.y,u)+shear*distance,0,offset+length*distance)
				var z=(b.xf*p).z
				p.y=.013-b.xf.origin.y+.1*minf(0.,z+27.)
				var px=lerpf(leaf[0],leaf[1],clampf(u,.012,.988))
				var py=lerpf(leaf[4],leaf[5].min(),clampf(v,.01,.99))
				var k=mesh.vertex(p,1.,Vector2(px,py)/size)
				mesh.colours[k]=Color(.25+u*.5,.25+v*.5,l*.5,1.)
				if i and j:mesh.band(k,n+1,true)
	var material=ShaderMaterial.new()
	material.shader=CAST
	material.set_shader_parameter("engraving",ATLAS)
	material.set_shader_parameter("cell",Vector2(id%3,floori(id/3.)))
	material.set_shader_parameter("pigment",Color(COLOURS[id]))
	material.render_priority=-9
	b._place(mesh.mesh(),material,Basis.IDENTITY,Vector3.ZERO)
