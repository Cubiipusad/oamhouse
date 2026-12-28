extends RefCounted
## World-space pedestrian graph. Lighting is applied only to horizontal runs
## and accessible rakes, but the graph keeps the full stair and vehicle links.
const P=preload("res://plan.gd")
const D=preload("res://detail.gd")
const Station=preload("res://rooms/station_stair.gd")
const L=D.LANE
const A=D.ARRIVAL
const R=D.GUIDE
const F=6.52
const SIDES=[-1,1]
const POOL=Vector3(0,0,-32.436)
const POOL_R=3.113
const GALLERY_X=10.998
const GALLERY_Z=-12.
const GALLERY_HEAD=-20.389
const GALLERY_TURN=.863
class WalkGraph extends AStar3D:
	var stairs=false
	var ride=false
	var links={}
	func _estimate_cost(a:int,b:int) -> float:
		return get_point_position(a).distance_to(get_point_position(b))*.08 if ride else get_point_position(a).distance_to(get_point_position(b))
	func _compute_cost(a:int,b:int) -> float:
		var d=get_point_position(a).distance_to(get_point_position(b))
		match links.get(Vector2i(mini(a,b),maxi(a,b)),""):
			"lift":return d+(2000.0 if stairs else 2.6)
			"train":return d*(.08 if ride else 1.9)
			"west_flight":return d if stairs else d+88.
		return d

var graph=WalkGraph.new()
var names={}
var labels={}
var edges=[]
var lookup={}
var zone_edges={}
var destinations={}
var docks=[]
var docking_spans=[]
var halls=[{}, {}, {}, {}]
var plan

func point(key):
	return graph.get_point_position(names[key] if key is String else key)

func node(key:String,position:Vector3):
	if names.has(key):return key
	var n=graph.get_available_point_id()
	graph.add_point(n,position)
	names[key]=n
	labels[n]=key
	return key

func joint(a,b):
	return Vector2i(mini(a,b),maxi(a,b))

func link(a,b,zone:String,steps=0,curve=[]):
	var i=names[a]
	var j=names[b]
	var key=joint(i,j)
	if lookup.has(key):return lookup[key]
	var geom=[point(a)]
	geom.append_array(curve)
	geom.append(point(b))
	var data={"a":i,"b":j,"zone":zone,"steps":steps,"line":geom}
	graph.connect_points(i,j)
	graph.links[key]=zone
	lookup[key]=data
	if not zone_edges.has(zone):zone_edges[zone]=[]
	zone_edges[zone].append(data)
	edges.append(data)
	return data

func terminal(id,key):
	if not destinations.has(id):destinations[id]=[]
	destinations[id].append(names[key])

func stroke(key,zone,items):
	for i in items.size():
		var item=items[i]
		if item is Vector3:items[i]=node("%s:%d"%[key,i],item)
		if i>0:link(items[i-1],items[i],zone)

func arc(a,b,zone,centre,r):
	var p=point(a)-centre
	var q=point(b)-centre
	var theta=atan2(p.x,p.z)
	var sweep=angle_difference(theta,atan2(q.x,q.z))
	var n=ceili(absf(sweep)*40.)
	var part=[]
	for j in range(1,n):
		var t=theta+sweep*j/n
		part.append(centre+Vector3(sin(t),0,cos(t))*r)
	link(a,b,zone,0,part)

func lane(level:int,x:float,side:int):
	var key="corr%d_%d_%d"%[level,roundi(x*1000),side]
	halls[level][key]=side
	return node(key,Vector3(x,P.LEVELS[level],side*L))

func crossing(level:int,x:float):
	var a=lane(level,x,-1)
	var b=lane(level,x,1)
	link(a,b,"walk"+str(level))

func install(p):
	plan=p
	_corridors()
	_rotunda()
	_estate()
	_atrium()
	_west_stair()
	_station()
	_suites()
	P.Sites.links(self)
	for lvl in 4:
		for side in SIDES:
			var marks=[]
			for k in halls[lvl]:
				if halls[lvl][k]==side:marks.append(k)
			marks.sort_custom(func(a,b):return point(a).x<point(b).x)
			for j in range(1,marks.size()):
				var a=marks[j-1]
				var b=marks[j]
				if lvl==1 and point(a).x<0 and point(b).x>0:continue
				link(a,b,"walk"+str(lvl))

func _corridors():
	for i in 4:
		for k in 4:
			var x=P.LIFTS[k]
			var side=P.lift_side(x)
			var stop=node("lift%d_%d"%[k,i],Vector3(x,P.LEVELS[i],side*2.859))
			link(lane(i,x,side),stop,"walk"+str(i))
			crossing(i,x)
			if i>0:
				var part=link("lift%d_%d"%[k,i-1],stop,"lift")
				part.lift=k
		for side in SIDES:
			lane(i,-72.,side)
			lane(i,83.21 if i==1 else 70.21,side)
		crossing(i,83.21 if i==1 else 70.21)
		if i!=1:crossing(i,0.)
	for id in plan.rooms:
		var r=plan.rooms[id]
		var sill=node(id+"_door",r.door)
		if r.side:link(lane(r.level,r.door.x,r.side),sill,"walk"+str(r.level))
		if id in ["relations","treasury"]:continue
		var dest=node(id,r.goal)
		terminal(id,dest)
		if id not in P.Sites.BENDS:link(sill,dest,id)

func _rotunda():
	var all=[]
	for s in SIDES:
		var pos=sqrt(R*R-A*A)
		var gate=node("entry%d"%s,Vector3(s*A,0,pos))
		all.append(gate)
		var prev=gate
		for step in [["inner",9.616],["security",13.764],["outer",18.0],["entrance",22.],["guard_cross",23.1],["porch",28.334],["court",41.],["tip",P.Estate.WALK[0].y]]:
			var pt=node(step[0]+str(s),Vector3(s*A,0,step[1]))
			if step[0] in ["court","entrance","security"]:terminal(step[0],pt)
			link(prev,pt,"park" if step[0] in ["court","tip"] else "arrival")
			prev=pt
		var d=sqrt(R*R-L*L)
		for k in SIDES:
			var portal=node("wing%d/%d"%[s,k],Vector3(d*s,0,k*L))
			all.append(portal)
			link(portal,lane(1,s*9.503,k),"reception")
		var north=node("north%d"%s,Vector3(L*s,0,-d))
		all.append(north)
		var exchange=node("atrium_door%d"%s,Vector3(L*s,0,-9.829))
		link(north,exchange,"reception")
	link("guard_cross1","guard_door","arrival")
	link("guard_cross-1","guard_cross1","arrival")
	var inner=node("reception",Vector3(0,0,3.547))
	var outer=node("arrival",Vector3(0,0,R))
	all.append(outer)
	terminal("reception",inner)
	link(outer,inner,"reception")
	# The inner desk circle shares the four cardinal bearings of the hall.
	# A visitor collecting a pass can set off in any direction without walking
	# back to the check-in side to find the first lit section.
	var desk=[inner]
	for i in range(1,4):
		var axis=[Vector3.ZERO,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][i]
		var start=node("counter%d"%i,axis*3.547)
		var stop=node("bearing%d"%i,axis*R)
		desk.append(start)
		all.append(stop)
		link(start,stop,"reception")
	for i in 4:arc(desk[i-1],desk[i],"reception",Vector3.ZERO,3.547)
	all.sort_custom(func(a,b):return atan2(point(a).x,point(a).z)<atan2(point(b).x,point(b).z))
	for i in all.size():arc(all[i-1],all[i],"reception",Vector3.ZERO,R)

func _estate():
	var previous="tip-1"
	for i in P.Estate.WALK.size():
		var v=P.Estate.WALK[i]
		var next=node("park%d"%i,Vector3(v.x,0,v.y))
		link(previous,next,"park")
		previous=next
		for j in P.Estate.STATIONS.size():
			if P.Estate.STATIONS[j][3]!=i:continue
			var id="court/%d"%j
			node(id,plan.goal(id))
			terminal(id,id)
			link(previous,id,"park")
			previous=id
	link(previous,"tip1","park")
	link("tip1","tip-1","park")

func _atrium():
	for s in SIDES:
		var key=str(s)
		var mid=node("atrium"+key,Vector3(s*L,0,-16.2))
		var cross=node("cross"+key,Vector3(s*L,0,-21.93))
		var contact=node("pool"+key,POOL+Vector3(s*L,0,sqrt(POOL_R*POOL_R-L*L)))
		var start=node("pool_side"+key,POOL+Vector3(s*POOL_R,0,0))
		terminal("atrium",mid)
		stroke("axis"+key,"atrium",["atrium_door"+key,mid,cross,contact])
		arc(contact,start,"atrium",POOL,POOL_R)
		var turn=node("start"+key,Vector3(s*GALLERY_X,0,POOL.z))
		var foot=node("stair"+key,Vector3(s*GALLERY_X,0,-31.219))
		var head=node("end"+key,Vector3(s*GALLERY_X,F,GALLERY_HEAD))
		var elbow=Vector3(s*(GALLERY_X-GALLERY_TURN),F,GALLERY_Z-GALLERY_TURN)
		var tangent=node("gallery_in"+key,elbow+Vector3.RIGHT*s*GALLERY_TURN)
		var bend=node("gallery_out"+key,elbow+Vector3.BACK*GALLERY_TURN)
		var gallery=node("gallery"+key,Vector3(s*L,F,GALLERY_Z))
		var top=node("gallery_neck"+key,Vector3(s*L,F,-10.635))
		var mouth=node("gallery_door"+key,Vector3(s*L,F,-3.12))
		terminal("gallery",gallery)
		link(start,turn,"atrium")
		link(turn,foot,"atrium")
		link(foot,head,"atrium_steps",37)
		link(head,tangent,"gallery")
		arc(tangent,bend,"gallery",elbow,GALLERY_TURN)
		stroke("bridge"+key,"gallery",[bend,gallery,top])
		link(top,mouth,"gallery")
		link(mouth,lane(2,s*L,-1),"walk2")
	arc("pool-1","pool1","atrium",POOL,POOL_R)
	link("cross-1","cross1","atrium")
	stroke("tea_line","atrium",["cross1",Vector3(11.19,0,-21.93),Vector3(11.19,0,-16.89),"tea_door"])
	stroke("book_line","atrium",["start-1",Vector3(-13.443,0,POOL.z),Vector3(-13.443,0,-29.7),"bookshop_door"])
	link("gallery-1","gallery1","gallery")

func _west_stair():
	for i in 4:
		var y=P.LEVELS[i]
		var key=node("stairs/"+str(i),Vector3(-75,y,0))
		terminal(key,key)
		for s in SIDES:
			var end=node("landing%d_%d"%[i,s],Vector3(-75,y,L*s))
			link(lane(i,-72.,s),end,"stairs")
			link(end,key,"stairs")
		if i==3:continue
		var n=4 if i==0 else 2
		var rise=(P.LEVELS[i+1]-y)/n
		var prev=key
		for j in n:
			var flip=j%2==1
			var z=1.65 if flip else -1.65
			var mid_x=-85.93 if flip else -75.
			var next_x=-75. if flip else -85.93
			var first=-84.2 if flip else -77.
			var last=-77. if flip else -84.2
			var tag="west_%d_%d"%[i,j]
			var a=node(tag+"a",Vector3(first,y,z))
			var end_y=y+rise
			var b=node(tag+"b",Vector3(last,end_y,z))
			if j==0:prev="landing%d_-1"%i
			var after=node(tag+"c",Vector3(next_x,end_y,z))
			stroke(tag+"d","stairs",[prev,Vector3(mid_x,y,z),a])
			link(a,b,"west_flight",18)
			link(b,after,"stairs")
			prev=after
			y=end_y
		link(prev,node("landing%d_1"%(i+1),Vector3(-75,P.LEVELS[i+1],L)),"stairs")

func _station():
	for i in P.STOPS.size():
		var x=P.STOPS[i]
		var y=P.LEVELS[0]
		var station=node("stop%d"%i,Vector3(x,y,9.57))
		var zone="platform%d"%i
		docks.append(Vector3(x,y,10.383))
		docking_spans.append({"zone":zone,"line":[point(station),docks[i]],"steps":0})
		if i<3:
			terminal("train/"+str(i),station)
			terminal("train",station)
		for s in SIDES:
			var x1=x+s*L
			var gate=node("rail_door%d_%d"%[i,s],Vector3(x1,y,3.112))
			var at=node("rail_at%d_%d"%[i,s],Vector3(x1,y,9.57))
			link(gate,at,zone)
			link(at,station,zone)
			if i<3:link(lane(0,x1,1),gate,"walk0")
			else:
				var stair=Station.profile(Vector3(x1,y,0.))
				var foot=node("bottom%d_%d"%[i,s],stair.front())
				var head=node("top%d_%d"%[i,s],stair.back())
				var entry=node("out%d"%i,Vector3(x,0,-23.11))
				var dest="gardens" if i==3 else "goetheanum"
				link(gate,foot,dest)
				link(foot,head,dest,Station.FLIGHTS*Station.STEPS,stair.slice(1,-1))
				stroke("exit%d_%d"%[i,s],dest,[head,Vector3(x1,0,-23.11),entry])
				if s==1:
					var end=node(dest,plan.goal(dest))
					link(entry,end,dest)
					terminal(dest,end)
		if i>0:
			link("stop%d"%(i-1),station,"train")

func room_line(id:String,name:String,pieces):
	var xf=plan.rooms[id].xf
	for i in pieces.size():
		var v=pieces[i]
		if v is Vector2:pieces[i]=xf*Vector3(v.x,0,v.y)
	stroke(id+"_"+name,id,pieces)

func loc(id:String,key:String,x,z):
	return node(key,plan.rooms[id].xf*Vector3(x,0,z))

func _suites():
	for id in ["office","waiting1","waiting2","lounge","treasury","relations"]:
		for j in P.SUITES[id].size():
			var goal=id+"/"+str(j)
			var end=node(goal,plan.goal(goal))
			terminal(goal,end)
	# The routes terminate just beyond the relevant door. Fabric and polished
	# stone floors share a continuous inserted opal lens.
	for id in ["waiting1","waiting2"]:
		var divide=loc(id,id+"_hall",0,6.93)
		link(id,divide,id)
		for j in 2:
			var s=SIDES[j]
			room_line(id,str(j),[divide,Vector2(s*3.375,6.93),Vector2(s*3.375,1.86),Vector2(s*4.7,1.86),id+"/"+str(j)])
	# Route to the side rooms on the original pair of concentric brass marks.
	var hub=plan.rooms.office.xf*Vector3(0,0,1.712)
	var rim=1.9915
	var front=node("office_front",hub+Vector3.BACK*rim)
	link("office",front,"office")
	link(front,"office/0","office")
	for s in SIDES:
		var wing="apartment" if s<0 else "atlas"
		var arm=loc("office",wing+"_arm",s*sqrt(rim*rim-.312*.312),1.4)
		arc(front,arm,"office",hub,rim)
		link("office/0",arm,"office")
		room_line("office",wing,[arm,Vector2(s*7,1.4),Vector2(s*7,-2.),wing+"_door"])
	var side=loc("lounge","club",0,8.2)
	link("lounge",side,"lounge")
	link(side,"lounge/2","lounge")
	link(side,"lounge/0","lounge")
	room_line("lounge","bar",[side,Vector2(5.9,8.2),Vector2(5.9,8.732),"lounge/1"])
	for j in 2:
		room_line("lounge",str(j),["lounge/2",Vector2(SIDES[j]*5.9,-1.41),"lounge/"+str(j+3)])
	_newsroom()
	_accounts()

# The original bronze and brass in suites.gd leave a 48 mm light well on
# either side of the walkway. Choose the side serving the requested office.
func _paired(id:String,z:float,previous:Array,join=true):
	var pair=[]
	for j in 2:
		var key="%s:%d:%d"%[id,roundi(z*1000.),j]
		pair.append(loc(id,key,SIDES[j]*.823,z))
		link(previous[j],pair[j],id)
	if join:link(pair[0],pair[1],id)
	return pair

func _frontage(id:String):
	var sill=id+"_door"
	var start=plan.rooms[id].size.z*.5
	var pair=_paired(id,start-.052,[sill,sill],false)
	pair=_paired(id,start-1.25,pair)
	for pt in pair:terminal(id,pt)
	return pair

func _director(id:String,rear:float,previous:Array,goal:String):
	var end=_paired(id,rear,previous,false)
	var axis=loc(id,id+"_return",0,rear)
	for pt in end:link(pt,axis,id)
	link(axis,goal,id)

func _newsroom():
	var pair=_frontage("relations")
	for i in 4:
		var z=[11.6,5.05,-.62,-6.28][i]
		pair=_paired("relations",z,pair)
		for j in 2:
			var goal="relations/"+str(j+([7,0,2,4][i]))
			if i==0:
				var zs=10.73 if j==0 else 12.46
				room_line("relations","welcome%d"%j,[pair[j],Vector2(SIDES[j]*1.3,zs),Vector2(SIDES[j]*7.982,zs),Vector2(SIDES[j]*8.432,11.6),goal])
			else:link(pair[j],goal,"relations")
	_director("relations",-8.97,pair,"relations/6")
	for j in 2:
		room_line("relations","annex%d"%j,["relations/"+str(4+j),Vector2(SIDES[j]*8.79,-6.28),"relations/"+str(9+j)])

func _accounts():
	var pair=_frontage("treasury")
	pair=_paired("treasury",10.8,pair)
	for j in 2:link(pair[j],"treasury/"+str(j),"treasury")
	pair=_paired("treasury",4.53,pair)
	for j in 2:
		var x=SIDES[j]*7.52
		room_line("treasury","pay%d"%j,[pair[j],Vector2(x,4.53),Vector2(x,2.5),"treasury/"+str(j+3)])
	pair=_paired("treasury",2.5,pair,false)
	for pt in pair:link(pt,"treasury/2","treasury")
	pair=_paired("treasury",-3.6,pair)
	for j in 2:
		var split=loc("treasury","audit%d"%j,SIDES[j]*7.25,-3.6)
		link(pair[j],split,"treasury")
		link(split,"treasury/"+str(j+5),"treasury")
		link(split,"treasury/"+str(j+7),"treasury")
	_director("treasury",-6.51,pair,"treasury/9")

func zones(where,p):
	match where:
		"east","west":
			var level=P.near_level(p.y)
			if level==2 and absf(p.x)<3.1 and p.z< -2.:return ["walk2","gallery"]
			return ["walk"+str(level)]
		"court":return ["park"]
		"entrance","security":return ["arrival"]
		"reception":return ["reception","arrival"]
		"atrium","gallery":return ["atrium","atrium_steps","gallery"]
		"stairs":return ["west_flight","stairs"]
		"train":
			var k=0
			for i in range(1,P.STOPS.size()):
				if absf(P.STOPS[i]-p.x)<absf(P.STOPS[k]-p.x):k=i
			return ["platform%d"%k]
	return [where]

func closest(p,where):
	# In the middle of paired inlays, either edge is equally easy to reach.
	# Offer both to the solver so a destination on the right starts on the
	# right, instead of a detour to the other side at the next junction.
	var best=INF
	var possible=[]
	var axis=Vector3(1.,3.9,1.)
	for zone in zones(where,p):
		for edge in zone_edges.get(zone,[]):
			var line=edge.line
			var rank=INF
			var anchor=Vector3.ZERO
			var trim=0.
			for i in range(1,line.size()):
				var a=line[i-1]
				var delta=line[i]-a
				var t=clampf(((p-a)*axis).dot(delta*axis)/maxf(.000001,(delta*axis).length_squared()),0.,1.)
				var on=a+t*delta
				var distance=((p-on)*axis).length_squared()
				if distance<rank:
					rank=distance
					anchor=on
					trim=i-1+t
			rank=sqrt(rank)
			best=minf(best,rank)
			if rank<=best+.39:possible.append([edge,anchor,trim,rank])
	var choices=[]
	for v in possible:
		if v[3]<best+.39:choices.append(v)
	return choices

func solve(p,where,id,prefer_stairs):
	if id.begins_with("keynote/"):id="keynote"
	if id=="stairs":id="stairs/"+str(P.near_level(p.y))
	if id not in destinations:return []
	graph.stairs=prefer_stairs or where=="stairs" or id.begins_with("stairs/")
	graph.ride=where in P.EXCURSIONS or id in P.EXCURSIONS or where=="train" and p.x>118.
	var cost=INF
	var result=[]
	for loc in closest(p,where):
		var edge=loc[0]
		for dest in destinations[id]:
			for src in [edge.a,edge.b]:
				var route=graph.get_id_path(src,dest)
				if not route:continue
				var d=point(src).distance_to(loc[1])+1.19*loc[3]
				for j in range(1,route.size()):d+=graph._compute_cost(route[j-1],route[j])
				if d<cost:
					cost=d
					result=[Array(route),edge,loc[1],loc[2]]
	return result
