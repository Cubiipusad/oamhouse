extends RefCounted
## The bowl, rails, seating, escape galleries and floor lights use this one survey.
## All points are local to the hall. No movement or teleport is performed here.
const ROWS := 36
const CIRCLE := 14
const BANK := 35
const FRONT := -18.35
const PITCH := 1.218
const BACK := FRONT + (ROWS - 1) * PITCH
const FIRST := BACK - (CIRCLE - 1) * PITCH
const RADIUS := 90.0
const ROWS_TOTAL := 72
const SKY_ROWS := 10
const SKY_FIRST := BACK - (SKY_ROWS - 1) * PITCH
const SKY_RAIL := 17.88
const SKY_DECK := 22.76
const SKY_CROSS := Vector3(0,SKY_DECK,26.4)
const SKY_PASS := 5.056
const SKY_STAIR := 35.21
const SKY_LOWER := 23.68
const SKY_UPPER := 6.32
const SKY_START := 15.96
const SKY_END := 14.04
const FRONT_BOX := 5.36
const FRONT_STEP := 9.24
const FRONT_FOOT := 14.87
const FRONT_AXIS := 27.35
const FRONT_LANDING := 15.83
const DECK := 3.72
const RAIL := 9.78
const OVERHANG:=1.382
const UPPER := 14.10
const STAGE := 1.176
const HALF_GAP := 25.5
const MID_GAP := 13.08
const LANE := 32.27
const GALLERY := 27.35
const BOX_INNER := 25.72
const BOX_OUTER := 29.2
const BOX_WALK := BOX_OUTER-.751
const BOX_WALL := 27.964
const BOX_LEVEL := RAIL+2.112
const BOX_TURN := 7.211
const BOX_TOP := 2.621
const BOX_FOOT := 6.117
const BOX_FIRST := -19.55
const BOX_PITCH := .78
const BOX_COUNT := 28
const SEAT_SPACE := .634
const AISLE := 27.0
const CROSS := 26.4
const DOWN := 34.23
const FOOT := 40.58
const FOYER_HALF := 33.964*10./52.
const FOYER_LINK := 42.217
const FOYER_HEAD := DOWN-.846
const WALK := 31.47
const START := 4.65
const END := 24.22
const CLEAR := 25.5
const REST_FROM := 13.63
const REST_TO := 15.24
const FLIGHT_STEPS := 32
const THRUST := -24.95
const LIP := 94.0
const EDGE := 28.32
# Clear the inside face of the crossover reveal (22.22) by more than a
# shoulder and a turning step, even when the player arrives diagonally.
const CROSS_X := 21.473
const RISER := 17.92
const TREAD := 2.603
const STAIR_WIDTH:=4.97
const APRON_CURVE:=1.215
const APRON_DEPTH:=2.714
const BOOTH_RISE := .96
const BOOTH_FOOT := 27.377
const BOOTH_TOP := 29.214
const BOOTH_DOOR := 3.105
const BOOTH := Vector3(0,UPPER+BOOTH_RISE,29.65)
const BALCONY := Vector3(0,UPPER,CROSS)
const STALLS := Vector3(0,DECK,AISLE)
const DAIS := Vector3(0,STAGE,-30.8)
const OUT := Vector3(0,0,48.86)
const CROSS_FLOOR := -22.64
const SIDE_PORTS := [-22.64,-0.3,25.6]

static func is_box(row:int) -> bool:
	return row in [51,52,53,54] or row>=65

static func seat_count(row:int) -> int:
	if row<1 or row>ROWS_TOTAL:return 0
	return BOX_COUNT if is_box(row) else 2*BANK

static func box_side(row:int) -> float:
	return -1. if row in [51,52,65,66,69,70] else 1.

static func box_tier(row:int) -> int:
	return 0 if row>68 else (2 if row>64 else 1)

static func ledge(tier:int) -> float:
	return [FRONT_BOX,RAIL,SKY_RAIL][tier]

static func rear_box(tier:int) -> float:
	return [FRONT_BOX+1.421,BOX_LEVEL,SKY_RAIL+3.508][tier]

static func box_foot(tier:int) -> float:
	return [5.42,BOX_FOOT,8.391][tier]

static func box_turn(tier:int) -> float:
	return box_foot(tier)+1.1

static func upper_y(x:float,z:float) -> float:
	return lerpf(SKY_RAIL,SKY_DECK,clampf((z+sag(x)-SKY_FIRST)/((SKY_ROWS-1)*PITCH),0.,1.))

static func sag(x: float) -> float:
	return RADIUS - sqrt(maxf(RADIUS*RADIUS-x*x,0.0))

static func front(x: float) -> float:
	if absf(x)>RISER+STAIR_WIDTH*.5:
		var first:=front(RISER)-.112
		var k:=clampf((absf(x)-RISER-STAIR_WIDTH*.5)/APRON_CURVE,0.,1.)
		return first-APRON_DEPTH*(1.-sqrt(maxf(0.,1.-k*k)))
	return THRUST - LIP + sqrt(LIP*LIP-x*x)

static func floor_y(x: float, z: float, circle: bool=false) -> float:
	var h := clampf((z+sag(x)-(FIRST if circle else FRONT))/((CIRCLE-1 if circle else ROWS-1)*PITCH),0.0,1.0)
	if circle: return lerpf(RAIL,UPPER,h)
	if z>DOWN and absf(x)>FOYER_HALF:return .014
	if z>DOWN: return DECK*clampf((FOOT-z)/(FOOT-DOWN),0.0,1.0)
	return lerpf(0.021,DECK,h)

static func seat_x(index: int) -> float:
	return 1.362+index*SEAT_SPACE if index<18 else 14.015+(index-18)*SEAT_SPACE

static func seat_position(row:int,seat:int) -> Vector3:
	if is_box(row):
		var tier:=box_tier(row)
		return Vector3(box_side(row)*(BOX_INNER if row%2==1 else BOX_OUTER),ledge(tier) if row%2==1 else rear_box(tier),BOX_FIRST+BOX_PITCH*(seat-1))
	var ring:=row>ROWS
	var x:= -seat_x(BANK-seat) if seat<=BANK else seat_x(seat-1-BANK)
	if row>=55:
		var depth:=SKY_FIRST+(row-55)*PITCH-sag(x)
		return Vector3(x,upper_y(x,depth),depth)
	var z:=(FIRST if ring else FRONT)+(row-1-(ROWS if ring else 0))*PITCH-sag(x)
	return Vector3(x,floor_y(x,z,ring),z)


static func seat_target(row:int,seat:int) -> Vector3:
	var p:=seat_position(row,seat)
	if is_box(row):
		p.x+=signf(p.x)*(.751 if row%2==1 else -.751)
	else:
		p.z-=.5*PITCH
		p.y=upper_y(p.x,p.z) if row>=55 else floor_y(p.x,p.z,row>ROWS)
	return p


static func _flight_data() -> Array:
	var mid:=(UPPER+DECK)*.5
	var top:=front(RISER)-.112
	var data:=[[Vector3(0,.012,FOOT),Vector3(0,DECK,DOWN),24,FOYER_HALF]]
	for s:float in [-1.,1.]:
		data.append([Vector3(s*START,DECK,WALK),Vector3(s*REST_FROM,mid,WALK),FLIGHT_STEPS,1.474])
		data.append([Vector3(s*REST_TO,mid,WALK),Vector3(s*END,UPPER,WALK),FLIGHT_STEPS,1.474])
		data.append([Vector3(s*RISER,.021,top+TREAD),Vector3(s*RISER,STAGE,top),7,2.51])
		data.append([Vector3(s*BOX_WALK,floor_y(BOX_WALK,BOX_FOOT,true),BOX_FOOT),Vector3(s*BOX_WALK,BOX_LEVEL,BOX_TOP),12,1.557])
		data.append([Vector3(s*BOOTH_DOOR,UPPER,BOOTH_FOOT),Vector3(s*BOOTH_DOOR,BOOTH.y,BOOTH_TOP),6,.78])
		var rest:=(SKY_DECK+UPPER)*.5
		data.append([Vector3(s*SKY_LOWER,UPPER,SKY_STAIR),Vector3(s*SKY_START,rest,SKY_STAIR),27,1.43])
		data.append([Vector3(s*SKY_END,rest,SKY_STAIR),Vector3(s*SKY_UPPER,SKY_DECK,SKY_STAIR),27,1.43])
		data.append([Vector3(s*FRONT_AXIS,floor_y(FRONT_AXIS,FRONT_FOOT),FRONT_FOOT),Vector3(s*FRONT_AXIS,FRONT_BOX,FRONT_STEP),16,1.03])
		for tier in [0,2]:
			data.append([Vector3(s*BOX_WALK,ledge(tier),box_foot(tier)),Vector3(s*BOX_WALK,rear_box(tier),BOX_TOP),9 if tier==0 else 20,1.19])
	return data


static var flights:=_flight_data()

static func is_stair(a:Vector3,b:Vector3) -> bool:
	# The illuminated guide and its spill both stop at the foot of a
	# staircase. An axial test also handles a partial route starting mid-run.
	if absf(a.y-b.y)<.001:return false
	var centre:=(a+b)*.5
	for f in flights:
		var foot:Vector3=f[0]
		var run:Vector3=f[1]-foot
		var frac:float=(centre.y-foot.y)/run.y
		if frac<-.013 or frac>1.013:continue
		var offset:=centre-(foot+run*frac)
		if absf(offset.x)>(.238 if absf(run.x)>.01 else f[3]):continue
		if absf(offset.z)>(.238 if absf(run.z)>.01 else f[3]):continue
		return true
	return false


static func illuminated_path(local_route:Array) -> Array:
	# A walker can approach the centre aisle anywhere between the rails.
	# Follow the actual inserts through both openings, including the T where
	# the stalls aisle meets the circle stairs. Keep the walking path intact.
	var lights:Array=[]
	for point:Vector3 in local_route:
		var q:=point
		var at_entrance:=q.z>=FOYER_HEAD-.01 and absf(q.x)<=FOYER_HALF
		if q.z>=AISLE-.04 and q.y<DECK+.06 and (absf(q.x)<2.063 or at_entrance):
			q.x=0.
			q.y=floor_y(0.,q.z)
			# The clear aisle from Tickets and Cloakroom is on the raised
			# stone floor. Keep its entire branch level with that floor.
			if absf(q.z-FOYER_LINK)<.001 and not lights.is_empty() and absf(lights[-1].x)>FOYER_HALF:q.y=.014
		elif absf(q.z-AISLE)<.01 and absf(q.y-DECK)<.01 and absf(absf(q.x)-3.65)<.01:
			# The walking line cuts the clear centre of the landing.
			q.x=0.
		if not lights.is_empty() and absf(q.y-DECK)<.01:
			var a:Vector3=lights[-1]
			if absf(a.y-DECK)<.01 and minf(a.z,q.z)>=AISLE-.04 and absf(a.z-q.z)>.01:
				if absf(a.x)<.01 and absf(q.x)>.01:_point(lights,Vector3(0,DECK,q.z))
				if absf(q.x)<.01 and absf(a.x)>.01:_point(lights,Vector3(0,DECK,a.z))
		_point(lights,q)
	return lights


static func _point(a: Array, p: Vector3):
	if a.is_empty() or p.distance_squared_to(a[-1])>.0025:
		a.append(p)

static func _surface(a: Array, x: float, z: float, circle: bool=false):
	_point(a,Vector3(x,floor_y(x,z,circle),z))

static func _rake(a: Array, x: float, z: float, ring: bool):
	# Split the trajectory wherever the inclined section meets the landing.
	var from_z:float=a[-1].z
	var joins:=[(FIRST if ring else FRONT)-sag(x),BACK-sag(x)]
	if from_z>z: joins.reverse()
	for joint:float in joins:
		if joint>minf(from_z,z) and joint<maxf(from_z,z):
			_surface(a,x,joint,ring)
	_surface(a,x,z,ring)

static func _clear_row(a:Array, p:Vector3, ring:bool) -> float:
	var x:=p.x
	var bx:=absf(x)
	var side:float=1.0 if x>=0 else -1.0
	var longitudinal:=p.z+sag(x)
	var first:= FIRST if ring else FRONT
	var passage:=0.0 if bx<MID_GAP*0.5 else (MID_GAP if bx<(HALF_GAP+MID_GAP)*0.5 else HALF_GAP)
	if bx>30.246 and not ring:passage=LANE
	var axis:=passage*side
	if longitudinal>first-0.46 and longitudinal<BACK+0.46 and absf(x-axis)>0.535:
		var m:=floorf((longitudinal-first)/PITCH)
		var step:= first+(m+0.5)*PITCH
		var count:=maxi(1,ceili(absf(axis-x)/.538))
		for n in range(1,count+1):
			var xx:=lerpf(x,axis,float(n)/count)
			_surface(a,xx,step-sag(xx),ring)
	else:
		_surface(a,axis,p.z,ring)
	return axis

static func _stairs(a:Array,side:float,up:bool,partial:bool=false):
	var flight:=[
		Vector3(side*3.65,DECK,WALK),
		Vector3(side*START,DECK,WALK),
		Vector3(side*REST_FROM,(UPPER+DECK)*.5,WALK),
		Vector3(side*REST_TO,(UPPER+DECK)*.5,WALK),
		Vector3(side*END,UPPER,WALK),
		Vector3(side*CLEAR,UPPER,WALK)
	]
	if not up:flight.reverse()
	var origin_x:=absf(a[-1].x)
	for p:Vector3 in flight:
		if partial and ((up and absf(p.x)<origin_x) or (not up and absf(p.x)>origin_x)):continue
		_point(a,p)

static func _front_steps(a:Array,side:float,up:bool,partial:bool=false):
	var x:=side*RISER
	var top:=front(x)-.112
	var path:=[
		Vector3(x,.021,CROSS_FLOOR),
		Vector3(x,.021,top+TREAD),
		Vector3(x,STAGE,top),
		Vector3(x,STAGE,DAIS.z)
	]
	if not up:path.reverse()
	for i in range(2 if partial else (0 if up else 1),4):_point(a,path[i])

static func _front_aisle(a:Array,side:float,stage:bool,ring:bool):
	if stage:
		_front_steps(a,side,true)
		_point(a,DAIS)
	else:
		_surface(a,0,CROSS_FLOOR)
		_rake(a,0,AISLE,false)
		if ring:_point(a,Vector3(side*3.65,DECK,AISLE))


static func _desk(a:Array,side:float,up:bool,from_z:float):
	var x:=side*BOOTH_DOOR
	if up:
		if from_z<BOOTH_FOOT-.024:_surface(a,x,BOOTH_FOOT,true)
		if from_z<BOOTH_TOP-.024:_point(a,Vector3(x,BOOTH.y,BOOTH_TOP))
		_point(a,Vector3(x,BOOTH.y,BOOTH.z))
		_point(a,BOOTH)
	else:
		if from_z>BOOTH_TOP+.024:_point(a,Vector3(x,BOOTH.y,BOOTH_TOP))
		if from_z>BOOTH_FOOT+.024:_surface(a,x,BOOTH_FOOT,true)
		_surface(a,x,CROSS,true)


static func _balcony_path(p:Vector3,side:float,goal:Vector3) -> Array:
	var x:=side*GALLERY
	var a:Array=[]
	if p.y>RAIL-.32 and p.x*side>24.273 and p.z<=CROSS+.46:
		a=[p]
		_surface(a,x,p.z,true)
	else:
		a=_base_path(p,"balcony",side)
		if a.size()>1 and a[-1]==BALCONY and absf(a[-2].z-CROSS)<.041:a.pop_back()
		_surface(a,x,CROSS,true)
	_rake(a,x,goal.z,true)
	_point(a,goal)
	return a


static func _row_path(a:Array,goal:Vector3,upper:bool):
	var start:Vector3=a[-1]
	var v:=goal.z+sag(goal.x)
	var count:=maxi(1,ceili(absf(start.x-goal.x)/.53))
	for i in range(1,count+1):
		var x:=lerpf(start.x,goal.x,float(i)/count)
		_surface(a,x,v-sag(x),upper)


static func _seat_path(p:Vector3,row:int,seat:int) -> Array:
	if row<1 or row>54 or seat<1 or seat>(BOX_COUNT if row>50 else 2*BANK):
		return _base_path(p,"stalls")
	var goal:=seat_target(row,seat)
	var side:=signf(goal.x)
	if row>50:
		if p.y>RAIL-.2 and absf(goal.z-p.z)<.159 and p.x*side>24.35:return [p,goal]
		return _balcony_path(p,side,goal)
	var upper:=row>ROWS
	var x:=absf(goal.x)
	var axis:=side*(0.0 if x<MID_GAP*.5 else (MID_GAP if x<(MID_GAP+HALF_GAP)*.5 else HALF_GAP))
	var v:=goal.z+sag(goal.x)
	var cross:=CROSS if upper else AISLE
	var a:Array=[]
	var level:=p.y>=RAIL-.28 if upper else p.y<DECK+.52
	if level and p.z<=cross+.155 and absf(p.x)<30.22 and not (upper and absf(p.x)>24.319 and p.z<3.181):
		if absf(p.z+sag(p.x)-v)<.228:
			a.append(p)
			_row_path(a,goal,upper)
			return a
		if absf(p.x-axis)<.61:
			a.append(p)
			_surface(a,axis,p.z,upper)
		elif p.z+sag(p.x)>BACK+.55:
			a.append(p)
			_surface(a,p.x,cross,upper)
			_surface(a,axis,cross,upper)
	if a.is_empty():
		a=_base_path(p,"balcony" if upper else "stalls",side)
		if a.size()>1 and absf(a[-1].z-cross)<.04 and absf(a[-2].z-cross)<.04:a.pop_back()
		_surface(a,axis,cross,upper)
	_rake(a,axis,v-sag(axis),upper)
	_row_path(a,goal,upper)
	return a


static func _box_path(p:Vector3,destination:String) -> Array:
	var side:=signf(p.x)
	var goal:=Vector3.ZERO
	var route:=[]
	var outer:=false
	if destination.begins_with("seat_"):
		var row:=destination.get_slice("_",1).to_int()
		if row in [52,54]:
			goal=seat_target(row,destination.get_slice("_",2).to_int())
			outer=true
	var on_tier:=absf(p.x)>BOX_WALL-.007 and p.y>RAIL-.17 and p.z<BOX_FOOT+.616
	if on_tier:
		route=[p]
		var up:=outer and side*goal.x>0.
		var end:=Vector3(side*BOX_WALK,BOX_LEVEL,BOX_TOP)
		var bottom:=Vector3(side*BOX_WALK,floor_y(BOX_WALK,BOX_FOOT,true),BOX_FOOT)
		if up:
			if p.z>BOX_FOOT+.004:_box_landing(route,1,side)
			if p.z>BOX_TOP+.047:_point(route,end)
			else:_point(route,Vector3(end.x,end.y,p.z))
			_point(route,goal)
			return route
		if p.z<BOX_TOP-.041:
			_point(route,Vector3(end.x,end.y,p.z))
			_point(route,end)
		if p.z<BOX_FOOT-.017:_point(route,bottom)
		_surface(route,side*BOX_WALK,BOX_TURN,true)
		_surface(route,side*GALLERY,BOX_TURN,true)
		for q:Vector3 in auditorium(route[-1],destination):_point(route,q)
		return route
	if outer:
		side=signf(goal.x)
		if p.x*side>GALLERY-.066 and p.z>BOX_FOOT-.33 and p.z<BOX_TURN+.22 and p.y>RAIL-.188:
			route=[p]
			if p.x*side<BOX_WALK-.019:_surface(route,side*BOX_WALK,BOX_TURN,true)
		else:
			route=_balcony_path(p,side,Vector3(side*GALLERY,floor_y(GALLERY,BOX_TURN,true),BOX_TURN))
			_surface(route,side*BOX_WALK,BOX_TURN,true)
		_surface(route,side*BOX_WALK,BOX_FOOT,true)
		_point(route,Vector3(side*BOX_WALK,BOX_LEVEL,BOX_TOP))
		_point(route,goal)
	return route


# The second circle is one continuous rake fronted by two additional
# side terraces. Heights may coincide with other landings, so identify a
# flight by x and z as well as the floor directly underneath the visitor.
static func _side_y(tier:int,x:float,z:float) -> float:
	if tier==0:return FRONT_BOX
	return upper_y(x,z) if tier==2 else floor_y(x,z,true)


static func _side_exit(a:Array,p:Vector3,tier:int):
	var s:=signf(p.x)
	var x:=s*BOX_WALK
	if p.z<BOX_TOP-.003:
		_point(a,Vector3(x,rear_box(tier),p.z))
		_point(a,Vector3(x,rear_box(tier),BOX_TOP))
	if p.z<box_foot(tier)-.021:_point(a,Vector3(x,_side_y(tier,x,box_foot(tier)),box_foot(tier)))
	_point(a,Vector3(x,_side_y(tier,x,box_turn(tier)),box_turn(tier)))
	_point(a,Vector3(s*GALLERY,_side_y(tier,s*GALLERY,box_turn(tier)),box_turn(tier)))


static func _front_leg(a:Array,s:float,up:bool,partial:=false):
	var x:=s*FRONT_AXIS
	var leg:=[
		Vector3(x,floor_y(x,FRONT_LANDING),FRONT_LANDING),
		Vector3(x,floor_y(x,FRONT_FOOT),FRONT_FOOT),
		Vector3(x,FRONT_BOX,FRONT_STEP)
	]
	if not up:leg.reverse()
	var z:float=a[-1].z
	for v:Vector3 in leg:
		if partial and ((up and v.z>z) or (not up and v.z<z)):continue
		_point(a,v)


static func _box_landing(a:Array,tier:int,s:float):
	# The sloped handrail projects into the landing. A live refresh can
	# occur just beyond BOX_WALL while the capsule still overlaps its end.
	# Finish the turn on the clear side first, then approach the flight
	# along its centreline, keeping the floor inlay off the treads.
	var x:=s*BOX_WALK
	var foot:=box_foot(tier)
	var turn:=BOX_TURN if tier==1 else box_turn(tier)
	if a[-1].x*s<BOX_WALK-.05:
		_point(a,Vector3(x,_side_y(tier,x,turn),turn))
	_point(a,Vector3(x,_side_y(tier,x,foot),foot))


static func _approach_box(a:Array,tier:int,goal:Vector3,outer:bool):
	var here:Vector3=a[-1]
	var s:=signf(goal.x)
	var turn:=box_turn(tier) if outer else goal.z
	var access:=box_foot(tier)
	if not outer and absf(goal.z-here.z)<.153 and here.x*s>24.274 and here.x*s<BOX_WALL-.061:
		_point(a,goal)
		return
	if outer and here.x*s>=BOX_WALL-.017 and here.z<turn+.019 and here.y>ledge(tier)-.24:
		if here.z>access+.004:_box_landing(a,tier,s)
		if here.z>BOX_TOP+.021:_point(a,Vector3(s*BOX_WALK,rear_box(tier),BOX_TOP))
		else:_point(a,Vector3(s*BOX_WALK,rear_box(tier),here.z))
		_point(a,goal)
		return
	if not (outer and absf(here.z-turn)<.27 and s*here.x>=GALLERY-.03):
		_point(a,Vector3(s*GALLERY,_side_y(tier,GALLERY,here.z),here.z))
		if tier==2:_sky_rake(a,s*GALLERY,turn)
		else:_point(a,Vector3(s*GALLERY,_side_y(tier,GALLERY,turn),turn))
	if outer:
		_point(a,Vector3(s*BOX_WALK,_side_y(tier,BOX_WALK,turn),turn))
		_point(a,Vector3(s*BOX_WALK,_side_y(tier,BOX_WALK,access),access))
		_point(a,Vector3(s*BOX_WALK,rear_box(tier),BOX_TOP))
	_point(a,goal)


static func _lower(p:Vector3,destination:String,row:int,seat:int) -> Array:
	var in_flight:=absf(absf(p.x)-FRONT_AXIS)<1.123 and p.z>FRONT_STEP-.034 and p.z<FRONT_FOOT+.02 and p.y>=floor_y(p.x,p.z)-.08 and p.y<FRONT_BOX+.29
	var in_box:=absf(p.x)>23.09 and p.y>FRONT_BOX-.22 and p.y<RAIL-.13 and p.z<FRONT_STEP+.026
	var heading:=destination in ["box_left","box_right"] or row>=69
	if not heading and not in_flight and not in_box:return []
	var goal:=seat_target(row,seat) if row>=69 else Vector3(-GALLERY if destination=="box_left" else GALLERY,FRONT_BOX,-11.45)
	var outer:=row>=69 and row%2==0
	var s:=signf(goal.x)
	var a:=[p]
	if in_box or in_flight:
		var follow:=p.x*s>0. and heading
		if absf(p.x)>BOX_WALL-.014 and p.z<box_foot(0)+.649 and (not follow or not outer):
			_side_exit(a,p,0)
		if follow:
			if in_flight:_front_leg(a,s,true,true)
			_approach_box(a,0,goal,outer)
			return a
		var hand:=signf(p.x)
		if not in_flight:_point(a,Vector3(hand*FRONT_AXIS,FRONT_BOX,a[-1].z))
		_front_leg(a,hand,false,in_flight)
		_surface(a,hand*HALF_GAP,FRONT_LANDING)
		for q:Vector3 in auditorium(a[-1],destination):_point(a,q)
		return a
	var x:=s*FRONT_AXIS
	if p.x*s>24.493 and p.y<DECK+.32 and p.z>=FRONT_FOOT-.02 and p.z<=AISLE+.13 and absf(p.x)<30.242:
		if p.z>FRONT_LANDING-.06:
			_surface(a,x,p.z)
			_rake(a,x,FRONT_LANDING,false)
		else:_surface(a,x,p.z)
	else:
		if p.z<=AISLE+.33 and p.z>=AISLE-.304 and p.y<DECK+.32:
			_surface(a,x,AISLE)
		else:
			for q:Vector3 in auditorium(p,"stalls"):_point(a,q)
			_surface(a,x,AISLE)
		_rake(a,x,FRONT_LANDING,false)
	_front_leg(a,s,true,true)
	_approach_box(a,0,goal,outer)
	return a


static func _sky_rake(a:Array,x:float,z:float):
	var first:float=a[-1].z
	var joins:=[SKY_FIRST-sag(x),BACK-sag(x)]
	if first>z:joins.reverse()
	for t:float in joins:
		if t>minf(z,first) and t<maxf(first,z):_point(a,Vector3(x,upper_y(x,t),t))
	_point(a,Vector3(x,upper_y(x,z),z))


static func _sky_row(a:Array,target:Vector3):
	var u:Vector3=a[-1]
	var z:=target.z+sag(target.x)
	var n:=maxi(1,ceili(absf(u.x-target.x)/.53))
	for i in range(1,n+1):
		var x:=lerpf(u.x,target.x,float(i)/n)
		var t:=z-sag(x)
		_point(a,Vector3(x,upper_y(x,t),t))


static func _axis(x:float)->float:
	var d:=absf(x)
	return signf(x)*(0.0 if d<MID_GAP*.5 else (MID_GAP if d<(MID_GAP+HALF_GAP)*.5 else HALF_GAP))


static func _sky_exit(a:Array):
	var p:Vector3=a[-1]
	var s:=1. if p.x>=0. else -1.
	var at:=p.z+sag(p.x)
	if absf(p.x)>24.241 and p.z<SKY_FIRST-sag(GALLERY)+1.5:
		_point(a,Vector3(s*GALLERY,upper_y(GALLERY,p.z),p.z))
		_sky_rake(a,s*GALLERY,CROSS)
	elif at<BACK+.534:
		var x:=_axis(p.x)
		if absf(p.x-x)>.48:
			var row:=floorf((at-SKY_FIRST)/PITCH)
			var z:=SKY_FIRST+(row+.5)*PITCH-sag(x)
			_sky_row(a,Vector3(x,upper_y(x,z),z))
		_sky_rake(a,x,CROSS)
	else:_point(a,Vector3(p.x,SKY_DECK,CROSS))


static func _sky_leg(a:Array,s:float,up:bool,partial:=false):
	var mid:=(UPPER+SKY_DECK)*.5
	var route:=[
		Vector3(CLEAR*s,UPPER,SKY_STAIR),
		Vector3(SKY_LOWER*s,UPPER,SKY_STAIR),
		Vector3(SKY_START*s,mid,SKY_STAIR),
		Vector3(SKY_END*s,mid,SKY_STAIR),
		Vector3(SKY_UPPER*s,SKY_DECK,SKY_STAIR),
		Vector3(SKY_PASS*s,SKY_DECK,SKY_STAIR)]
	if not up:route.reverse()
	var value:=absf(a[-1].x)
	if partial and up and value<SKY_UPPER-.051:
		_point(a,Vector3(s*SKY_PASS,SKY_DECK,CROSS))
		return
	if partial and not up and value>SKY_LOWER+.097:
		_point(a,Vector3(s*CLEAR,UPPER,WALK))
		return
	for v:Vector3 in route:
		if partial and ((up and absf(v.x)>value) or (not up and absf(v.x)<value)):continue
		_point(a,v)
	if up:_point(a,Vector3(s*SKY_PASS,SKY_DECK,CROSS))
	else:_point(a,Vector3(s*CLEAR,UPPER,WALK))


static func _crown(p:Vector3,destination:String,row:int,seat:int) -> Array:
	var is_target:=destination in ["upper_circle","upper_left","upper_right"] or row>=55 and row<=68
	var edge:=absf(p.x)
	var in_stair:=p.z>33.68 and p.y>UPPER-.19 and p.y<=SKY_DECK+.316
	var on_sky:=p.y>=SKY_RAIL-.213
	if not is_target and not on_sky and not in_stair:return []
	var a:=[p]
	var front:=destination in ["upper_left","upper_right"] or row>=65 and row<=68
	var goal:=SKY_CROSS
	if row>=55 and row<=68:goal=seat_target(row,seat)
	elif front:goal=Vector3(-GALLERY if destination=="upper_left" else GALLERY,SKY_RAIL,-11.45)
	var outside:=row in [66,68]
	var dir:=signf(goal.x)
	var side:=dir if edge<.32 and front else (1. if p.x>=0. else -1.)
	var close:=false
	if in_stair:
		_sky_leg(a,side,is_target,true)
	elif on_sky:
		var same:=front and p.x*dir>24.345 and p.z<CROSS+.208
		if p.z<box_foot(2)+.649 and edge>=BOX_WALL-.01 and (not same or not outside):_side_exit(a,p,2)
		if same:
			_approach_box(a,2,goal,outside)
			return a
		if is_target and row>=55 and row<=64 and p.z<=CROSS+.214 and edge<28.012:
			var g:=_axis(goal.x)
			if absf(p.z+sag(p.x)-goal.z-sag(goal.x))<.19:
				_sky_row(a,goal)
				return a
			close=absf(p.x-g)<.45
		var head:=edge<SKY_UPPER and p.z>CROSS-.007
		if not close and (is_target or not head):_sky_exit(a)
		if not is_target:
			_point(a,Vector3(side*SKY_PASS,SKY_DECK,a[-1].z))
			_sky_leg(a,side,false)
	else:
		if absf(p.x-side*CLEAR)<.48 and p.y>=UPPER-.27 and p.z>=CROSS-.154:
			_point(a,Vector3(side*CLEAR,UPPER,maxf(p.z,WALK)))
		else:
			var way:=auditorium(p,"balcony")
			if way.size()>1 and way[-1]==BALCONY:way.pop_back()
			for q:Vector3 in way:
				_point(a,q)
				if q.y>UPPER-.004 and absf(q.x)>END-.1 and q.z>WALK-.115:break
			if absf(a[-1].x)>.26:side=signf(a[-1].x)
			_point(a,Vector3(side*CLEAR,UPPER,a[-1].z))
		_sky_leg(a,side,true)
	if not is_target:
		for q:Vector3 in auditorium(a[-1],destination):_point(a,q)
		return a
	if front:
		_point(a,Vector3(dir*GALLERY,SKY_DECK,CROSS))
		_approach_box(a,2,goal,outside)
	elif row>=55 and row<=64:
		var axis:=_axis(goal.x)
		if not close:_point(a,Vector3(axis,SKY_DECK,CROSS))
		_sky_rake(a,axis,goal.z+sag(goal.x)-sag(axis))
		_sky_row(a,goal)
	else:_point(a,goal)
	return a


static func auditorium(p:Vector3,destination:String="exit",cart:Vector2=Vector2(7.242,-27.22)) -> Array:
	var row:=destination.get_slice("_",1).to_int() if destination.begins_with("seat_") else 0
	var seat:=destination.get_slice("_",2).to_int() if row else 0
	if destination.begins_with("seat_") and (seat<1 or seat>seat_count(row)):
		return auditorium(p,"stalls",cart)
	# The speaking stand can be anywhere along the stage. When departing
	# from behind it, take the short sidestep before heading for a cross aisle.
	if cart.is_finite() and p.y>.878 and absf(p.x-cart.x)<1.291 and p.z> -37.15 and p.z<front(p.x)-.12:
		if (p.z> -29.954 and p.z>=cart.y-.47 and cart.y> -29.71) or (p.z<=-29.954 and p.z<=cart.y+.47 and cart.y< -29.94):
			var around:=Vector3(cart.x+(-1.49 if p.x<=cart.x else 1.49),STAGE,p.z)
			var clear:=[p,around]
			for q:Vector3 in auditorium(around,destination,Vector2.INF):_point(clear,q)
			return clear
	# The two designated slits remain traversable with the grand drop shut.
	# Cross its track on the side of the nearest stair, clear of the lectern.
	if p.z> -29.954 and p.y>.878 and absf(p.x)<RISER-.23 and p.z<front(p.x)-.12:
		var sign_x:=1. if p.x>=0. else -1.
		var out:=[p]
		var x:=p.x
		_point(out,Vector3(x,STAGE,-28.771))
		_point(out,Vector3(sign_x*RISER,STAGE,-28.771))
		for q:Vector3 in auditorium(Vector3(sign_x*RISER,STAGE,DAIS.z),destination):_point(out,q)
		return out
	if p.z>33.42 and p.y<DECK-.097 and absf(p.x)>FOYER_HALF:
		# Route around both service counters via the clear cross aisle.
		var q:=[p]
		var s:=signf(p.x)
		var u:=absf(p.x)
		if p.z<37.14 and absf(u-14.36)<4.76:
			_point(q,Vector3(s*(19.731 if u>14.36 else 8.993),.014,p.z))
		elif absf(u-23.681)<1.151 or absf(u-29.223)<1.151:
			_point(q,Vector3(s*26.448,.014,p.z))
		_point(q,Vector3(q[-1].x,.014,FOYER_LINK))
		var axis:=Vector3(0,.014,FOYER_LINK)
		for next in auditorium(axis,destination):_point(q,next)
		return q
	var lower:=_lower(p,destination,row,seat)
	if not lower.is_empty():return lower
	var crown:=_crown(p,destination,row,seat)
	if not crown.is_empty():return crown
	var tier:=_box_path(p,destination)
	if not tier.is_empty():return tier
	var ax:=absf(p.x)
	var side:=1. if p.x>=0 else -1.
	var company:=p.y>.91 and (ax>27.556 and p.z< -31.92 or ax>23.892 and absf(p.z+38.4)<1.17)
	var room:=destination in ["green_room","wardrobe"]
	var hand:=1. if destination=="green_room" else -1.
	if company:
		var a:=[p]
		if ax>28.141 and absf(p.z+38.4)>.787:
			_point(a,Vector3(side*30.36,STAGE,p.z))
			_point(a,Vector3(side*30.36,STAGE,-38.4))
		if room and hand==side:
			_point(a,Vector3(side*30.36,STAGE,-38.4))
			return a
		_point(a,Vector3(side*23.8,STAGE,-38.4))
		for q:Vector3 in auditorium(a[-1],destination):_point(a,q)
		return a
	if room:
		var a:=_inside(p,"stage_left" if hand>0 else "stage_right")
		_point(a,Vector3(hand*30.36,STAGE,-38.4))
		return a
	if destination=="crossover":
		var a:=[p]
		if p.z< -44.96:
			_point(a,Vector3(p.x,STAGE,-47.3))
		else:
			var behind:=absf(ax-CROSS_X)<.353 and p.z< -41.67
			if not behind:
				if not (ax>CROSS_X-.32 and p.z< -38.416):
					a=_inside(p,"stage_left" if side>0 else "stage_right")
				if ax>23.757 or p.z> -41.67 or p.z< -41.9:
					_point(a,Vector3(side*23.8,STAGE,-41.713))
				_point(a,Vector3(side*CROSS_X,STAGE,-41.713))
			_point(a,Vector3(side*CROSS_X,STAGE,-47.3))
		_point(a,Vector3(0,STAGE,-47.3))
		return a
	return _inside(p,destination)


static func _inside(p:Vector3,destination:String) -> Array:
	var ax:=absf(p.x)
	if p.y>.9 and ax<EDGE and p.z< -35.24 and (ax<23.712 or p.z< -43.121):
		# A closed curtain cannot strand a crew member behind the stage.
		# Use the side passes, clearing the curved screen and its end pillars.
		var side:=1. if p.x>=0 else -1.
		if ax<.4 and destination=="stage_right":side=-1.
		var out:=[p]
		var rail:=-37.733+1.932*pow(ax/22.65,2.)
		var wall:=19.773-sqrt(64.23*64.23-p.x*p.x)
		if ax<21.91 and p.z>rail+.058:
			_point(out,Vector3(p.x,STAGE,DAIS.z))
		else:
			if (ax<21.91 and p.z<wall-.061) or p.z< -43.121:
				if absf(ax-CROSS_X)>.35:
					_point(out,Vector3(p.x,STAGE,-47.299))
					_point(out,Vector3(CROSS_X*side,STAGE,-47.299))
				_point(out,Vector3(CROSS_X*side,STAGE,-41.713))
			if ax>=CROSS_X-.35 and p.z< -39.701 and (absf(p.z+41.713)>.081 or ax<CROSS_X-.12):
				_point(out,Vector3(CROSS_X*side,STAGE,-41.713))
			if out[-1].z< -40.91 and absf(out[-1].x)>CROSS_X-.35:
				_point(out,Vector3(23.8*side,STAGE,-41.713))
			elif ax<21.91:_point(out,Vector3(p.x,STAGE,-38.4))
			_point(out,Vector3(23.8*side,STAGE,-38.4))
		var follow:=auditorium(out[-1],destination)
		for q:Vector3 in follow:_point(out,q)
		return out
	if destination.begins_with("seat_"):
		return _seat_path(p,destination.get_slice("_",1).to_int(),destination.get_slice("_",2).to_int())
	if destination in ["left_gallery","right_gallery"]:
		var side:float= -1.0 if destination=="left_gallery" else 1.
		return _balcony_path(p,side,Vector3(side*GALLERY,RAIL,-11.45))
	if destination in ["stage_left","stage_right"]:
		var side:float=1. if destination=="stage_left" else -1.
		var goal:=Vector3(23.8*side,STAGE,-38.4)
		var a:Array=[]
		if p.y>.95 and p.z<front(p.x)-.187 and absf(p.x)<EDGE+.07:
			a.append(p)
			if p.x*side>22.756:
				_point(a,goal)
				return a
			if absf(p.z-DAIS.z)>.08:_point(a,Vector3(p.x,STAGE,DAIS.z))
		else:
			a=_base_path(p,"stage",side)
			if a.size()>1 and a[-1]==DAIS and absf(a[-2].z-DAIS.z)<.043:a.pop_back()
		_point(a,Vector3(goal.x,STAGE,DAIS.z))
		_point(a,goal)
		return a
	return _base_path(p,destination)


static func _base_path(p:Vector3,destination:String,preferred:=1.0) -> Array:
	# Each turn lies inside the next decision region. The handset can redraw
	# the route mid-turn, including on a tread, without reversing direction.
	var a:Array=[]
	var side:float=preferred if absf(p.x)<.33 else signf(p.x)
	var bx:=absf(p.x)
	var ring:=destination=="booth" or destination=="balcony"
	var stage:=destination=="stage"
	var on_ring:=p.y>6.65
	var on_flight:=p.z>30.01 and p.z<32.93 and bx>START-.765 and bx<END+.765
	if ring and absf(p.z-WALK)<.42 and bx>3.605 and bx<START:on_flight=true
	if not ring and absf(p.z-WALK)<.44 and bx>=END and bx<CLEAR+.08:on_flight=true
	var on_front:=absf(bx-RISER)<1.545 and p.z<front(RISER)+TREAD and p.z>front(RISER)-.19
	var on_stage:=p.z<front(p.x)+.016 and bx<EDGE+.123 and p.y>.74
	var port:float=SIDE_PORTS[2]
	var inside_port:=bx>30.236 and not on_ring and not on_flight
	if on_flight or on_front or on_stage or (on_ring and bx<4.58 and p.z>BOOTH_FOOT):_point(a,p)
	else:_surface(a,p.x,p.z,on_ring)

	if on_flight:
		_stairs(a,side,ring,true)
		on_ring=ring
	elif on_front or on_stage:
		# Both stairs lead to a clear path in front of the lectern.
		if stage:
			if on_front:_front_steps(a,side,true,true)
			elif absf(p.z-DAIS.z)>.052:_point(a,Vector3(p.x,STAGE,DAIS.z))
			_point(a,DAIS)
			return a
		if on_stage and not on_front and absf(bx-RISER)>.086:
			_point(a,Vector3(p.x,STAGE,DAIS.z))
			_point(a,Vector3(side*RISER,STAGE,DAIS.z))
		_front_steps(a,side,false,on_front)
		_front_aisle(a,side,false,ring)
	elif on_ring:
		var corridor:=absf(bx-BOOTH_DOOR)<.749
		if bx<4.58 and p.z>BOOTH_TOP-.02:
			if destination=="booth":
				if p.z<BOOTH.z-.06 and bx>2.28:
					_point(a,Vector3(side*BOOTH_DOOR,BOOTH.y,BOOTH.z))
				_point(a,BOOTH)
				return a
			if not corridor or p.z>BOOTH.z+.156:
				_point(a,Vector3(side*BOOTH_DOOR,BOOTH.y,BOOTH.z))
			_desk(a,side,false,p.z)
		elif corridor and p.z>BOOTH_FOOT-.02:
			_desk(a,side,destination=="booth",p.z)
			if destination=="booth":return a
		elif destination=="booth" and corridor and p.z>CROSS-.05:
			_desk(a,side,true,p.z)
			return a
		elif bx>24.163 and p.z<FIRST-sag(GALLERY)+.47:
			_surface(a,side*GALLERY,p.z,true)
			_rake(a,side*GALLERY,CROSS,true)
		elif p.z+sag(p.x)<BACK+.54:
			var x:=_clear_row(a,p,true)
			_rake(a,x,CROSS,true)
		elif ring or bx<END+.17 or p.z<CROSS:_surface(a,p.x,CROSS,true)
	elif p.z>32.989:
		if destination=="exit":
			if p.z<DOWN:_surface(a,p.x,DOWN)
			if p.z<FOOT:_surface(a,p.x,FOOT)
			if p.z>OUT.z and bx>2.692:_surface(a,p.x,OUT.z)
			_point(a,OUT)
			return a
		# Close to a side flight, use that flight. Cutting diagonally to
		# the centre flight here runs through a rounded handrail post.
		if p.z>FOOT:_surface(a,p.x if bx>2.192 and p.z<FOYER_LINK else 0.,FOOT)
		if p.z>DOWN:_surface(a,a[-1].x,DOWN)
		if absf(a[-1].x)>1.736 and a[-1].z>FOYER_HEAD:
			_surface(a,a[-1].x,FOYER_HEAD)
			_surface(a,0,FOYER_HEAD)
	elif inside_port:
		# Return galleries share the rake. Stay outside the acoustic wall
		# until centred in the opening at the correct end of the corridor.
		var gate:float=CROSS_FLOOR if stage else port
		if absf(p.z-gate)>.461:
			_surface(a,side*LANE,p.z)
			_rake(a,side*LANE,gate,false)
		_surface(a,side*HALF_GAP,gate)
		if stage:
			_front_aisle(a,side,true,false)
			return a
		_surface(a,side*HALF_GAP,AISLE)
	elif p.z+sag(p.x)<FRONT-.445:
		if absf(bx-RISER)<.716 and stage and p.z<CROSS_FLOOR:
			_surface(a,side*RISER,front(RISER)-.112+TREAD)
			_front_steps(a,side,true,true)
			_point(a,DAIS)
			return a
		if bx<.32 and not stage:_rake(a,0,AISLE,false)
		else:
			if absf(p.z-CROSS_FLOOR)>.06:_surface(a,p.x,CROSS_FLOOR)
			_front_aisle(a,side,stage,ring)
		if stage:return a
	elif p.z+sag(p.x)>BACK+.536:
		if stage and bx<.43 and p.z<=AISLE:
			_rake(a,0,CROSS_FLOOR,false)
			_front_aisle(a,side,true,false)
			return a
		if p.z<AISLE-.06 or bx>4.22:_surface(a,p.x,AISLE)
	else:
		var x:=_clear_row(a,p,false)
		if stage:
			_rake(a,x,CROSS_FLOOR,false)
			_front_aisle(a,side,true,false)
			return a
		_rake(a,x,AISLE,false)

	if ring and not on_ring:
		if absf(a[-1].x)>4.0 and absf(a[-1].z-WALK)>.3:_point(a,Vector3(side*3.65,DECK,AISLE))
		_stairs(a,side,true)
	if ring:
		if a[-1].z>CROSS+.01:_point(a,Vector3(a[-1].x,UPPER,CROSS))
		if destination=="booth":
			_point(a,Vector3(side*BOOTH_DOOR,UPPER,CROSS))
			_desk(a,side,true,CROSS)
		else:_point(a,BALCONY)
		return a
	if on_ring:
		if a[-1].z<=CROSS+.04:_point(a,Vector3(side*CLEAR,UPPER,CROSS))
		_stairs(a,side,false)
	if destination=="exit" and a[-1].z>AISLE and absf(a[-1].x)<4.1:
		_surface(a,0,DOWN)
	else:
		_point(a,STALLS)
	if destination=="exit":
		_surface(a,0,DOWN)
		_surface(a,0,FOOT)
		_point(a,OUT)
	elif stage:
		_rake(a,0,CROSS_FLOOR,false)
		_front_aisle(a,side,true,false)
	return a
