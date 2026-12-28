extends "res://rooms/halls_stage.gd"
## A shallow elliptical lantern over the main bowl, carried on a pair of
## rising shoulders. The two halves of the vault meet above the upper rows.
const SOFFIT:=22.236
const LANTERN:=Vector3(0,SOFFIT,-14.7)
const RISE_X:=11.92
const RISE_Z:=10.8
const PANEL_X:=13.584
const FRONT_JOIN:=-26.412
const OUTER:=30.588
const REAR:=30.448


func _ceiling_level(x:float,z:float)->float:
	var high:=smoothstep(-3.49,24.115,z)
	var flank:=smoothstep(13.6,25.486,absf(x))
	var shoulder:=flank*flank*flank
	return SOFFIT+high*8.117+shoulder*(3.42-high*1.809)


func _roof_point(x:float,z:float,offset:=0.)->Vector3:
	return Vector3(x,_ceiling_level(x,z)+offset,z)


func _roof_normal(x:float,z:float)->Vector3:
	var a:=_roof_point(x+.028,z)-_roof_point(x-.028,z)
	var c:=_roof_point(x,z+.028)-_roof_point(x,z-.028)
	return a.cross(c).normalized()


func _oculus():
	# Sweep a common elliptical profile inwards. Internal ledges hide
	# three warm tapes from the eyes of people seated in either balcony.
	var path:=[]
	var n:=180
	for i in n+1:
		var t:=TAU*i/n
		var v:=Vector3(RISE_X*sin(t),0,RISE_Z*cos(t))
		var a:=Vector3(RISE_X*cos(t),0,-RISE_Z*sin(t)).normalized()
		path.append(Transform3D(Basis(v,Vector3.UP,a),LANTERN))
		if i>0:
			var w:Vector3=path[-2].basis.x
			var o:=LANTERN+Vector3.UP*1.914
			_face(finish_set[WELL],o,o+v*.639,o+w*.639,o,Vector3.DOWN)
	_profile(path,[
		[1.003,.312,CANOPY],[1.003,.003,SATIN],[1.,-.025,SATIN],[.996,-.039,DARK_GOLD],
		[.994,-.017,RIM],[.99,.431,RIM],[.982,.573,TAPE],[.979,.57,TAPE],
		[.978,.646,WELL],[.811,.72,SATIN],[.809,.726,SATIN],[.807,.756,TAPE],
		[.805,.794,TAPE],[.804,.841,COVE],[.816,1.117,WELL],[.816,1.309,WELL],
		[.634,1.376,SATIN],[.632,1.382,SATIN],[.63,1.42,TAPE],[.629,1.448,TAPE],
		[.628,1.482,COVE],[.643,1.788,WELL],[.643,1.931,WELL],[.634,1.913,MASK],
		[.634,2.102,MASK],[1.003,2.102,MASK]])
	# Join the curved lower lip to a true rectangular opening. Corner rays
	# keep the final strips watertight without adding a plane over the well.
	var angles:=[]
	for i in n:angles.append(TAU*i/n)
	for x:float in [-PANEL_X,PANEL_X]:
		for z:float in [FRONT_JOIN,-3.64]:angles.append(fposmod(atan2(x/RISE_X,(z-LANTERN.z)/RISE_Z),TAU))
	angles.sort()
	var points:=[]
	for t:float in angles:
		var v:=Vector3(RISE_X*sin(t),0,RISE_Z*cos(t))
		var end:=minf(PANEL_X/maxf(absf(v.x),.00001),absf(((-3.64 if v.z>=0 else FRONT_JOIN)-LANTERN.z)/maxf(absf(v.z),.00001)))
		points.append([LANTERN+v*1.001,LANTERN+v*end])
	for i in points.size():
		var p:Array=points[i-1]
		var q:Array=points[i]
		_face(finish_set[CANOPY],p[0],q[0],q[1],p[1],Vector3.DOWN)


func _lamp_can(b,x:float,z:float,r:float,buried:=false):
	var mask:=finish_set[CHANNEL]
	var collar:=finish_set[SATIN]
	var n:=_roof_normal(x,z)
	var side:=Vector3.UP.cross(n)
	if side.length_squared()<.002:side=Vector3.RIGHT
	else:side=side.normalized()
	var frame:=Basis(side,n,side.cross(n))
	var centre:=_roof_point(x,z,.047 if buried else -.044)
	# An astronomical pinlight between slots, an aimable cylinder inside.
	var layers:=[[1.161,.917,.041,-.009,mask],[.924,.0,.039,.004,collar],
		[.818,.0,.019,.029,finish_set[TAPE]]]
	if buried:
		layers=[[1.,.884,.102,-.073,mask],[.894,.0,.064,-.011,finish_set[DARK_GOLD]],
			[.747,.0,.033,.026,mask],[.542,.0,.024,.052,finish_set[TAPE]]]
	for ring in layers:
		var rad:float=r*ring[0]
		var shape=b._tube(18,ring[1]/ring[0] if ring[1] else 1.)
		b._place(shape,ring[4],frame.scaled_local(Vector3(rad,ring[2],rad)),centre+n*ring[3])


func _inner(z:float)->float:
	return 15.486+.863*sin((z+17.872)*.134)


func _outer(z:float)->float:
	return 21.536+.918*sin((z+16.83)*.141)


func _stripe(z:float)->Array:
	var i:=_inner(z)
	var o:=_outer(z)
	# Local x, depth into the void, finish on the following ruled strip.
	return [[PANEL_X,0.,COVE],[13.794,.018,COVE],[14.054,.081,SATIN],
		[14.054,.19,TAPE],[14.054,.229,COVE],[i-.419,.0,CHANNEL],
		[i-.419,.187,CHANNEL],[i+.419,.187,CHANNEL],[i+.419,0.,CANOPY],
		[o-.411,.0,CHANNEL],[o-.411,.18,CHANNEL],[o+.411,.18,CHANNEL],
		[o+.411,.0,CANOPY],[24.73,.0,COVE],[24.73,.233,TAPE],[24.73,.279,COVE],
		[25.13,.012,CANOPY],[29.984,.0,GRAZE],[30.289,.031,TAPE],[30.289,.19,CANOPY],[OUTER,.19,MASK]]


func _skirt(s:float,z:float)->Array:
	var row:=[]
	var parts:=_stripe(z)
	for i in parts.size()-1:
		var a:Array=parts[i]
		var c:Array=parts[i+1]
		var count:=maxi(1,ceili(absf(c[0]-a[0])/.605))
		# Preserve station correspondence even as the arcs widen.
		if i==4:count=5
		if i==8:count=14
		if i==12:count=9
		for j in count:
			var f:=float(j)/count
			var x:=lerpf(a[0],c[0],f)*s
			var p:=_roof_point(x,z,lerpf(a[1],c[1],f))
			var hint:=_roof_normal(x,z)
			if a[0]==c[0]:hint=Vector3.RIGHT*s*signf(c[1]-a[1])
			row.append([p,a[2],hint])
	row.append([_roof_point(OUTER*s,z,.19),MASK,Vector3.DOWN])
	return row


func _shoulder(b,s:float):
	var from:Array
	for i in 123:
		var z:=lerpf(DEPTH-.38,REAR,i/122.)
		var at:=_skirt(s,z)
		if i>0:
			assert(at.size()==from.size())
			for j in at.size()-1:
				_face(finish_set[at[j][1]],from[j][0],from[j+1][0],at[j+1][0],at[j][0],at[j][2])
		from=at
	# Paired lateral light slots. The projectors at the front are driven by
	# the live desk. The intervening downlights carry a separate house feed.
	for i in 33:
		var z:float=-27.427+i*1.761
		for j in 2:
			var x:float=s*(_inner(z) if j==0 else _outer(z))
			if i in [2,5,8,11] and (i+j)%2==0:
				actual_circuit.append([_roof_point(x,z,.153),_roof_normal(x,z),3,.328])
			else:_lamp_can(b,x,z,.251 if j==0 else .216,true)
	for i in 19:
		var z:float=-27.097+i*3.094
		_lamp_can(b,s*(_inner(z)+_outer(z))*.5,z,.085)
		_lamp_can(b,s*27.931,z,.076)


func _canopy(b):
	_oculus()
	for s:float in LEFT_RIGHT:_shoulder(b,s)
	# A recessed bridge in the flat header, with spotlight banks to each
	# side of the stage and spill-free dark baffles around every lens.
	var parts:=[[DEPTH-.37,.0,CANOPY],[DEPTH+.058,.0,TAPE],[DEPTH+.112,.0,CANOPY],
		[-27.711,.0,CHANNEL],[-27.711,.187,CHANNEL],[-26.846,.187,CHANNEL],[-26.846,.0,CANOPY],[FRONT_JOIN,.0,CANOPY]]
	for i in parts.size()-1:
		var a:Array=parts[i]
		var c:Array=parts[i+1]
		var hint:=Vector3.DOWN if a[0]!=c[0] else Vector3.BACK*signf(c[1]-a[1])
		_face(finish_set[a[2]],_roof_point(-PANEL_X,a[0],a[1]),_roof_point(PANEL_X,a[0],a[1]),
			_roof_point(PANEL_X,c[0],c[1]),_roof_point(-PANEL_X,c[0],c[1]),hint)
	for i in 10:
		var x:float=(i-4.5)*2.499
		actual_circuit.append([Vector3(x,SOFFIT+.166,-27.276),Vector3.DOWN,0,.368])
		_lamp_can(b,x,-28.451,.094)
		if i!=9:_lamp_can(b,x+1.2495,-27.282,.175,true)
	# The ceiling rises only beyond the lantern. The uppermost cross aisle
	# retains clear headroom and a full view of the proscenium.
	for j in 76:
		var z0:=lerpf(-3.64,REAR,j/76.)
		var z1:=lerpf(-3.64,REAR,(j+1)/76.)
		_face(finish_set[CANOPY],_roof_point(-PANEL_X,z0),_roof_point(PANEL_X,z0),
			_roof_point(PANEL_X,z1),_roof_point(-PANEL_X,z1),Vector3.DOWN)
	for row in 10:
		var d:float=-2.153+row*3.412
		for i in 8:_lamp_can(b,(i-3.5)*3.517,d,.082)
	for i in 20:
		var t:=TAU*i/20.
		_lamp_can(b,12.992*sin(t),LANTERN.z+11.471*cos(t),.064)
