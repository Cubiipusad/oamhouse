extends "res://rooms/halls_vault.gd"
## Rear dress and upper circles flow into box terraces along both sides.
## Each edge is a continuous casting. The balustrade, follow-light channel
## and collision mesh are built from the same boundary as the carpet.
const TAIL:=19.63
const CUT:=30.374
const CHEEK:=-26.893
const DROP:=.532


func _inlay(b,p:Vector3,q:Vector3,w:=.048):
	if p.distance_squared_to(q)<.000025:return
	preload("res://inlay_stock.gd").run(b,p,q,bronze,runway,.009,w+.021,w*.848)


func _floor(b,tier:int):
	var ring:=tier>0
	var top:=SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soffit:=SurfaceTool.new()
	if ring:soffit.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width:=30.374 if ring else 33.964
	var start:=P.SKY_FIRST if tier==2 else (P.FIRST if ring else P.FRONT)
	var first:=P.ledge(tier) if ring else .021
	var last:=P.SKY_DECK if tier==2 else (P.UPPER if ring else P.DECK)
	var grade:=(last-first)/(P.BACK-start)
	var front:=start-P.OVERHANG if ring else -30.886
	var rear:=29.957 if ring else P.DOWN
	for i in 104:
		var x0:=width*(i/52.0-1.0)
		var x1:=width*((i+1)/52.0-1.0)
		var a0:=Vector3(x0,first,start-P.sag(x0))
		var a1:=Vector3(x1,first,start-P.sag(x1))
		var b0:=Vector3(x0,last,P.BACK-P.sag(x0))
		var b1:=Vector3(x1,last,P.BACK-P.sag(x1))
		var on_stair:=absf((x0+x1)*.5)<P.FOYER_HALF
		var rim:=rear if ring or on_stair else 33.33
		var c0:=Vector3(x0,last,rim)
		var c1:=Vector3(x1,last,rim)
		var f0:=Vector3(x0,first,front-P.sag(x0))
		var f1:=Vector3(x1,first,front-P.sag(x1))
		var na:=Vector3(-grade*x0/R,1,-grade).normalized()
		var nb:=Vector3(-grade*x1/R,1,-grade).normalized()
		_quad(top,f0,a0,a1,f1,Vector3.UP,Vector3.UP)
		_quad(top,a0,b0,b1,a1,na,nb)
		_quad(top,b0,c0,c1,b1,Vector3.UP,Vector3.UP)
		if ring:
			var drop:=Vector3.UP*.532
			_quad(soffit,f0-drop,a0-drop,a1-drop,f1-drop,Vector3.DOWN,Vector3.DOWN)
			_quad(soffit,a0-drop,b0-drop,b1-drop,a1-drop,-na,-nb)
			_quad(soffit,b0-drop,c0-drop,c1-drop,b1-drop,Vector3.DOWN,Vector3.DOWN)
		elif on_stair:
			var d0:=Vector3(x0,.01,P.FOOT)
			var d1:=Vector3(x1,.01,P.FOOT)
			var rise:=Vector3(0,1,DECK/(P.FOOT-P.DOWN)).normalized()
			_quad(top,c0,d0,d1,c1,rise,rise)
	top.index()
	var floor_mesh:=top.commit()
	b._place(floor_mesh,bowl_floor,Basis.IDENTITY,Vector3.ZERO)
	_collision(b,floor_mesh)
	if ring:
		soffit.index()
		b._place(soffit.commit(),finish_set[LINER],Basis.IDENTITY,Vector3.ZERO)
	# Continuous flush glass over two dark nickel arrises. A seat route
	# can be drawn along the exact same centre, including on the rake.
	var row_cross:=P.CROSS if ring else P.AISLE
	var nose:=start-.758 if ring else P.CROSS_FLOOR
	for x:float in [-P.HALF_GAP,-P.MID_GAP,0.,P.MID_GAP,P.HALF_GAP]:
		var leading:=nose-P.sag(x) if ring else nose
		if ring and absf(x)>24.3:leading=start-.818-P.sag(x)
		var a:=Vector3(x,first,start-P.sag(x))
		var c:=Vector3(x,last,P.BACK-P.sag(x))
		_inlay(b,Vector3(x,first,leading),a)
		_inlay(b,a,c)
		_inlay(b,c,Vector3(x,last,row_cross-.024))
	_inlay(b,Vector3(-P.HALF_GAP,last,row_cross),Vector3(P.HALF_GAP,last,row_cross))
	if ring:
		for s:float in LEFT_RIGHT:
			var x:float=s*P.GALLERY
			var a:=Vector3(x,first,start-P.sag(x))
			var c:=Vector3(x,last,P.BACK-P.sag(x))
			_inlay(b,Vector3(x,first,-20.123),a)
			_inlay(b,a,c)
			_inlay(b,c,Vector3(x,last,row_cross))
			_inlay(b,Vector3(s*(P.HALF_GAP+.008),last,row_cross),Vector3(x,last,row_cross))
			if tier==2:
				_inlay(b,Vector3(s*P.SKY_PASS,last,row_cross+.024),Vector3(s*P.SKY_PASS,last,P.SKY_STAIR))
				continue
			_inlay(b,Vector3(s*P.CLEAR,HIGH,row_cross+.024),Vector3(s*P.CLEAR,HIGH,P.WALK))
			_inlay(b,Vector3(s*P.END,HIGH,P.WALK),Vector3(s*P.CLEAR,HIGH,P.WALK))
			_inlay(b,Vector3(s*P.BOOTH_DOOR,HIGH,row_cross+.024),Vector3(s*P.BOOTH_DOOR,HIGH,P.BOOTH_FOOT-.033))
	else:
		_inlay(b,Vector3(0,DECK,row_cross+.024),Vector3(0,DECK,P.DOWN-.013))
		_inlay(b,Vector3(-P.HALF_GAP,.021,nose),Vector3(P.HALF_GAP,.021,nose))
		for s:float in LEFT_RIGHT:
			var x:float=s*P.RISER
			_inlay(b,Vector3(x,.021,nose-.024),Vector3(x,.021,P.front(x)-.112+P.TREAD+.03))
			_inlay(b,Vector3(s*.033,DECK,P.WALK),Vector3(s*(P.START-.028),DECK,P.WALK))
	if not ring:return
	# The same curved, recessed details continue underneath each circle.
	# Profiles follow the exact radial section of the sloping deck.
	for j in 4:
		var edge:float=lerpf(start+.517,P.BACK-.296,j/3.)
		var h:=lerpf(first,last,(edge-start)/(P.BACK-start))-DROP
		var line:=[]
		for k in 121:
			var x:=lerpf(-30.362,30.362,k/120.)
			var normal:=Vector3(x/90.,0.,sqrt(1.-x*x/8100.))
			var tangent:=Vector3(normal.z,0.,-normal.x)
			var dir:=Vector3(normal.x,grade,normal.z).normalized()
			line.append(Transform3D(Basis(dir,Vector3.UP,tangent),Vector3(x,h,edge-P.sag(x))))
		_profile(line,[[-.382,.118,LINER],[-.382,-.106,SATIN],[-.331,-.129,TAPE],
			[-.297,-.126,GRAZE],[-.238,-.071,COVE],[.179,-.076,SATIN],[.217,-.102,LINER],
			[.256,-.139,LINER],[.303,-.14,LINER],[.378,-.084,LINER],[.378,.119,LINER]])
	for i in 4:
		var z:float=lerpf(start+1.778,P.BACK-.868,i/3.)
		var y:=lerpf(first,last,(z-start)/(P.BACK-start))
		for col in range(-7,8):
			var x:=col*3.824
			_bezel(b,Vector3(x,y-.571,z-P.sag(x)),.079)


func _fascia(b,path:Array,sign_x:float,y:float,glass:=true):
	var frames:=[]
	for i in path.size():
		var pt:Vector2=path[i]
		var delta:Vector2=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		var tangent:=Vector3(sign_x*delta.x,0.,delta.y)
		var facing:=Vector3(sign_x*delta.y,0.,-delta.x)
		var p:=Vector3(sign_x*pt.x,y,pt.y)
		frames.append(Transform3D(Basis(facing,Vector3.UP,tangent),p-Vector3.UP*.269))
		if i>0:
			var a:Vector3=frames[i-1].origin+Vector3.UP*.269
			var run:=p-a
			if glass:
				_rail_profile(b,a,p,[[.026,1.048,.0,frosted]])
			b.collider((a+p)*.5+Vector3.UP*.515,Vector3(.098,1.061,run.length()+.009),Vector3(0,atan2(run.x,run.z),0))
	_profile(frames,[
		[-.192,-.53,LINER],[-.071,-.594,DARK_GOLD],[.067,-.656,SATIN],
		[.128,-.643,SATIN],[.192,-.605,DARK_GOLD],[.199,-.571,DARK_GOLD],
		[.179,-.554,TAPE],[.178,-.517,GRAZE],[.163,-.486,SATIN],[.189,-.454,SATIN],
		[.202,-.421,FASCIA],[.208,.208,SATIN],[.201,.223,TAPE],[.187,.249,TAPE],
		[.134,.268,SATIN],[.126,.281,SATIN],[.093,.308,SATIN],[-.069,.308,DARK_GOLD],
		[-.099,.284,BONE],[-.129,.196,BONE],[-.129,-.012,LINER],[-.192,-.016,LINER]])


func _box_outline(tier:int)->Array:
	var front:=P.SKY_FIRST if tier==2 else P.FIRST
	var end:=front-P.OVERHANG-P.sag(TAIL)
	var edge:=Vector2(24.753,.389)
	var shape:=[]
	if tier==0:
		shape.append([Vector2(26.32,P.FRONT_STEP),Vector2(24.341,P.FRONT_STEP),Vector2(24.641,7.899),edge])
	else:
		shape.append([Vector2(TAIL,end),Vector2(22.91,end-.726),Vector2(24.681,end*.556),edge])
	shape.append([edge,Vector2(24.765,-3.244),Vector2(24.532,-6.147),Vector2(24.517,-11.337)])
	shape.append([Vector2(24.517,-11.337),Vector2(24.588,-15.51),Vector2(24.822,-20.144),Vector2(25.13,-23.833)])
	shape.append([Vector2(25.13,-23.833),Vector2(25.361,-26.736),Vector2(26.258,CHEEK),Vector2(CUT,CHEEK)])
	var line:=[]
	for curve in shape:
		for i in 20:
			line.append(curve[0].bezier_interpolate(curve[1],curve[2],curve[3],i/20.))
	line.append(Vector2(CUT,CHEEK))
	return line


func _boxes(b,tier:int):
	var y:=P.ledge(tier)
	var outline:=_box_outline(tier)
	var plan:=outline.duplicate()
	if tier==0:
		plan.append(Vector2(CUT,P.FRONT_STEP))
	else:
		var front:=P.SKY_FIRST if tier==2 else P.FIRST
		for i in range(52,0,-1):
			var x:=CUT*i/52.
			if x<=TAIL:break
			plan.append(Vector2(x,front-P.OVERHANG-P.sag(x)))
	var triangles:=Geometry2D.triangulate_polygon(PackedVector2Array(plan))
	assert(not triangles.is_empty())
	var cap:=SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s:float in LEFT_RIGHT:
		for j in range(0,triangles.size(),3):
			var v:=[]
			for i in 3:
				var point:Vector2=plan[triangles[j+i]]
				v.append(Vector3(point.x*s,y,point.y))
			var a:Vector3=v[0]
			var c:Vector3=v[1]
			var d:Vector3=v[2]
			for p:Vector3 in ([a,c,d] if (c-a).cross(d-a).y<0. else [a,d,c]):
				cap.set_normal(Vector3.UP)
				cap.set_uv(Vector2(p.x,p.z))
				cap.add_vertex(p)
			var drop:=Vector3.UP*DROP
			_face(finish_set[LINER],a-drop,c-drop,d-drop,a-drop,Vector3.DOWN)
		var path:=[]
		if tier>0:
			var front:=P.SKY_FIRST if tier==2 else P.FIRST
			for j in 47:
				var x:=TAIL*j/47.
				path.append(Vector2(x,front-P.OVERHANG-P.sag(x)))
		path.append_array(outline)
		_fascia(b,path,s,y)
		_outer_bank(b,s,tier)
		if tier==0:_side_flight(b,s)
		for k in 9:
			var z:float=-24.146+k*3.139
			for x:float in [25.767,28.756]:_bezel(b,Vector3(x*s,y-DROP-.014,z),.071)
	cap.index()
	var deck:=cap.commit()
	b._place(deck,bowl_floor,Basis.IDENTITY,Vector3.ZERO)
	_collision(b,deck)


func _side_flight(b,s:float):
	var ledge:=P.FRONT_BOX
	var x:=P.FRONT_AXIS*s
	var floor_y:=P.floor_y(x,P.FRONT_FOOT)
	var width:=2.06
	var run:=P.FRONT_FOOT-P.FRONT_STEP
	var h:=ledge-floor_y
	_ramp(b,Vector3(x,floor_y,P.FRONT_FOOT),width,h,run,16,warm_carpet,PI,false)
	for side:float in LEFT_RIGHT:
		var a:=Vector3(x+side*(width*.5-.03),floor_y+.114,P.FRONT_FOOT)
		var upper:=a+Vector3(0,h,-run)
		_railing(b,a,upper)
		_bar(b,a-Vector3.UP*.221,upper-Vector3.UP*.221,.16,.29,pearl)
		for j in 12:
			var t:=(j+.5)/12.
			var p:=a.lerp(upper,t)
			var y:=P.floor_y(p.x,p.z)
			b.box(Vector3(p.x,(p.y+y-.11)*.5,p.z),Vector3(.131,p.y-y+.034,run/12.+.007),finish_set[STONE],0,true)
	_fascia(b,[Vector2(CUT,P.FRONT_STEP),Vector2(28.38,P.FRONT_STEP)],s,ledge)
	_inlay(b,Vector3(x,ledge,-20.123),Vector3(x,ledge,P.FRONT_STEP-.029))
	var z:=P.FRONT_LANDING
	var side_turn:=Vector3(s*P.HALF_GAP,P.floor_y(P.HALF_GAP,z),z)
	var c:=Vector3(x,P.floor_y(x,z),z)
	_inlay(b,side_turn,c)
	_inlay(b,c,Vector3(x,floor_y,P.FRONT_FOOT+.013))


func _outer_bank(b,s:float,tier:int):
	var x:=s*P.BOX_WALL
	var width:=30.354-P.BOX_WALL
	var y:=P.rear_box(tier)
	var ledge:=P.ledge(tier)
	var rear:=P.BOX_TOP
	var front:=P.BOX_FIRST-.978
	var mid:=Vector3(s*(30.354-.5*width),.5*(y+ledge),(rear+front)*.5)
	b.box(mid,Vector3(width,y-ledge-.054,rear-front),finish_set[FINS],0,true)
	b.box(mid+Vector3.UP*((y-ledge)*.5-.024),Vector3(width,.048,rear-front),warm_carpet,0,true)
	b.box(Vector3(x-s*.034,y-.347,mid.z),Vector3(.081,.626,rear-front),finish_set[DARK_GOLD])
	for j in 7:
		var seam:=front+(j+.5)*(rear-front)/7.
		b.box(Vector3(x-s*.076,y-.337,seam),Vector3(.009,.526,(rear-front)/7.-.015),finish_set[FINS])
	for item in [[.036,.055,champagne],[.071,.027,honey],[.722,.051,bronze],[.764,.024,lumens]]:
		b.box(Vector3(x-s*.085,y-item[0],mid.z),Vector3(.051,item[1],rear-front),item[2])
	var z:=P.box_foot(tier)
	var base:=P.floor_y(P.BOX_WALK,z,true) if tier==1 else ledge
	var run:=z-rear
	var climb:=y-base
	var foot:=Vector3(x,base,z)
	var start:=Vector3(x,y,rear)
	var edge:=Vector3(x,y,front)
	var steps:int=[9,12,20][tier]
	_ramp(b,foot+Vector3(s*width*.5,0,0),width,climb,run,steps,limestone,PI,false)
	_railing(b,foot,start,false)
	for bounds in [[start,edge],[edge,edge+Vector3(s*width,0,0)]]:
		var a:Vector3=bounds[0]
		var c:Vector3=bounds[1]
		_rail_profile(b,a,c,[[.0,.055,.045,champagne],[.055,1.156,.0,frosted]])
		b.collider((a+c)*.5+Vector3.UP*.586,Vector3(.062,1.17,a.distance_to(c)),Vector3(0,atan2(c.x-a.x,c.z-a.z),0))
	for i in steps:
		var at:=float(i+1)/steps
		var p:=lerpf(z,rear,at-.5/steps)
		var h:=lerpf(base,y,at)
		var lower:=P.floor_y(P.BOX_WALL,p,true) if tier==1 else ledge
		b.box(Vector3(x,(h+lower)*.5,p),Vector3(.096,h-lower,run/steps+.012),band)
	_bar(b,foot-Vector3.UP*.046,start-Vector3.UP*.046,.118,.135,nickel)
	_inlay(b,Vector3(s*P.BOX_WALK,y,front+.04),Vector3(s*P.BOX_WALK,y,rear-.053),.034)
