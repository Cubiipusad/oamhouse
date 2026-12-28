extends SceneTree
## Run with --headless --script review/navigation_share.gd. No sockets,
## rendered campus or editor imports are needed to exercise the shared circuit.
const Nav=preload("res://guidance.gd")
const Build=preload("res://build.gd")
const Stock=preload("res://inlay_stock.gd")
const Hall=preload("res://rooms/halls_routes.gd")
const Lane=preload("res://detail.gd").LANE
class Site extends Node3D:
	var plan=preload("res://plan.gd").new()
	var train={"aboard":false,"driver":false}
	var lifts=[]

var site
var nav
var trail
var strip
var ring
var failures=0
var checks=0

func _initialize():call_deferred("run")

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAILED ",label)

func line(a,b,z=0.):
	return PackedVector3Array([Vector3(a,0,z),Vector3(b,0,z)])

func powered(item):
	var total=0.
	for row in item.ranges:
		total+=row.y-row.x
	return total

func shared_length():
	var length=0.
	for path in trail.visitors:
		for pair in path.spans:length+=pair.y-pair.x
	return length

func lamps():
	var lit=0
	for lamp in trail.pools:
		if lamp.visible:lit+=1
	return lit

func _lines():
	nav.set_destination("tea")
	nav.instruction="Keep going"
	var own=line(-12,8)
	trail.render(own)
	var original=trail.personal
	var version=trail.changed
	var first=lamps()
	var back=PackedVector3Array([Vector3(8,0,0),Vector3(3,0,0),Vector3(-12,0,0)])
	nav.share_path(15,back)
	check(trail.shared[15].spans.is_empty(),"reverse visitor owns no part of local line")
	check(trail.lit.size()==1 and lamps()==first,"no doubled lens or lights")
	nav.share_path(52,line(17,1))
	check(absf(shared_length()-9.)<.001,"only the 9 m extension lights")
	var still=trail.shared[52]
	for i in 128:nav.share_path(52,line(17,1))
	check(trail.shared[52]==still,"identical packets preserve the active channel")
	nav.share_path(15,line(20,4))
	check(trail.shared[52].spans.is_empty(),"stable visitor order")
	check(absf(shared_length()-12.)<.001,"overlapping visitors have one 12 m extension")
	nav.share_path(15,PackedVector3Array())
	check(not trail.shared.has(15) and absf(shared_length()-9.)<.001,"peer exit returns shared section to remaining visitor")
	nav.clear_shared()
	check(own==trail.polyline and trail.personal==original and version==trail.changed,"shared edits preserve local circuit, polyline and revision")
	check(nav.target=="tea" and nav.instruction=="Keep going" and trail.finish.position==own[-1],"shared edits preserve destination and instruction")
	check(trail.shared.is_empty() and shared_length()==0. and lamps()==first,"remote geometry and lights cleared")
	nav.set_destination("")

func _bare_floor():
	var own=line(-12,8,2)
	trail.render(own)
	nav.share_path(12,line(19,-8,1))
	trail._tick(1.5)
	check(not trail.visible and trail.lit.is_empty() and not lamps(),"bare floor has no route mesh or spill")
	check(trail.polyline==own and trail.shared[12].spans.is_empty(),"unlit walking data stays intact")
	trail.render(line(-9,4))
	trail._tick(.2)
	nav.share_path(12,line(0,11,4))
	check(absf(strip.cues[0].y-trail.personal.started-.2)<.001,"independent gradient start times")
	check(absf(strip.lens.get_shader_parameter("clock")-strip.cues[0].y)<.001,"channels use one pulse clock")
	nav.clear_shared()
	trail.clear()

func _channels():
	var own=line(6,18,4)
	trail.render(own)
	nav.share_path(14,line(25,10,4))
	nav.share_path(17,line(1,29,4))
	check(absf(powered(strip)-28.)<.001 and strip.ranges.size()==4,"common metal channel has disjoint ownership")
	check(strip.ranges[0].z<0 and strip.ranges[1].z>0,"each free section has the correct direction")
	check(trail.lit==[strip] and trail.find_children("*","MeshInstance3D",false,false).is_empty(),"no cover mesh on installed channel")
	nav.share_path(14,PackedVector3Array())
	check(absf(powered(strip)-28.)<.001 and strip.ranges.size()==3,"widest remaining path takes over released interval")
	nav.clear_shared()
	check(absf(powered(strip)-12.)<.001 and strip.ranges.size()==1,"only local interval remains")
	nav.set_destination("")
	trail.render(line(0,2,4))
	for peer in range(1,8):nav.share_path(peer,line(peer*4,peer*4+2,4))
	check(strip.ranges.size()==8 and absf(powered(strip)-16.)<.001,"eight distinct zones on the same strip")
	check(strip.lens.get_shader_parameter("extra_count")==7,"all eight intervals reach the shader")
	nav.share_path(88,line(30,32,4))
	check(trail.shared.size()==7,"visitor budget stays bounded")
	nav.share_batch({64:line(30,32,4),1:PackedVector3Array(),44:line(20,40,4)})
	check(trail.shared.size()==7 and trail.shared.has(64) and not trail.shared.has(1),"batch frees slots before new visitors")
	check(strip.ranges.size()==8 and absf(powered(strip)-16.)<.001,"one-for-one handover preserves channel count")
	nav.share_batch({64:PackedVector3Array(),7:PackedVector3Array(),2:line(5,19,4)})
	check(not trail.shared.has(64) and not trail.shared.has(7) and trail.shared.size()==5,"several departures and a reroute in one frame")
	check(absf(powered(strip)-20.)<.001,"simultaneous replacement leaves no ghost lights")
	nav.clear_shared()
	nav.set_destination("")
	check(strip.ranges.is_empty() and strip.lens.get_shader_parameter("extra_count")==0,"neutral stock restored")

func _curve():
	var p=PackedVector3Array()
	for i in range(-12,13):p.append(ring.begin+Vector3.BACK.rotated(Vector3.UP,i*.023)*ring.radius)
	var reverse=p.duplicate()
	reverse.reverse()
	nav.share_path(9,p)
	nav.share_path(2,reverse)
	check(trail.shared[9].spans.is_empty(),"opposite rotunda arc shares existing light")
	check(absf(powered(ring)-.552*ring.radius)<.001 and ring.ranges.size()==2,"circle wraps without duplicate or blank intervals")
	check(trail.lit==[ring],"single original circular lens")
	nav.share_path(2,PackedVector3Array())
	check(absf(powered(ring)-.552*ring.radius)<.001 and not trail.shared[9].spans.is_empty(),"wrapped circle restores remaining traveller")
	nav.clear_shared()

func _stairs():
	var xf=site.plan.rooms.keynote.xf
	for run in Hall.flights:
		var a=xf*run[0]
		var b=xf*run[1]
		nav.share_path(1,PackedVector3Array([a,b]))
		nav.share_path(2,PackedVector3Array([b,a]))
		check(not trail.visible and lamps()==0 and trail.lit.is_empty(),"clear theatre stair "+str(run[0]))
	for edge in nav.network.edges:
		if edge.steps<=0:continue
		nav.share_path(1,PackedVector3Array(edge.line))
		check(not trail.visible and lamps()==0 and trail.lit.is_empty(),"clear "+edge.zone+" stair")
	var front=xf*Vector3(0,Hall.SKY_RAIL,Hall.SKY_FIRST)
	var rear=xf*Vector3(0,Hall.SKY_DECK,Hall.BACK)
	nav.share_path(1,PackedVector3Array([front,rear]))
	check(trail.visible and absf(shared_length()-front.distance_to(rear))<.003,"upper circle rake stays on")
	nav.clear_shared()

func _real_trip():
	# A normal request and rerouting must preserve the remote guide and
	# broadcast only our own course. This uses the production site graph.
	nav.set_destination("library")
	nav.refresh(1.,Vector3(-20.,0,-1.322))
	var course=trail.polyline.duplicate()
	var route=nav.points.duplicate()
	var previous=nav.instruction
	check(course.size()>1 and nav.target=="library","local corridor route generated")
	nav.share_path(4,course)
	nav.share_path(2,line(30,15,4))
	check(trail.shared[4].spans.is_empty() and absf(powered(strip)-15.)<.001,"real route deduplicated alongside separate channel")
	check(trail.polyline==course and nav.points==route and nav.instruction==previous,"remote receipt preserves local map data")
	nav.set_destination("tea")
	nav.refresh(1.,Vector3(31.,0,1.322))
	check(trail.polyline!=course and not trail.shared[4].spans.is_empty(),"old course returns to another visitor after local reroute")
	nav.set_destination("")
	check(trail.visible and trail.polyline.is_empty() and trail.shared.size()==2,"local cancellation leaves only the visitors")
	nav.clear_shared()

func _cleanup():
	var copy=line(2,15,4)
	nav.share_path(41,copy)
	copy[1]=Vector3(29,0,4)
	check(trail.shared[41].polyline!=copy,"snapshot owned by the receiver")
	nav.share_path(41,copy)
	check(absf(powered(strip)-27.)<.001,"changed packet replaces the old path")
	nav.share_path(41,PackedVector3Array([Vector3.INF,Vector3.ZERO]))
	nav.share_path(42,line(-1e12,1e12))
	var huge=PackedVector3Array()
	huge.resize(1025)
	nav.share_path(43,huge)
	check(trail.shared.size()==1 and absf(powered(strip)-27.)<.001,"malformed packets rejected")
	nav.set_destination("library")
	trail.render(line(0,10))
	site.train.aboard=true
	nav.tick(.1,Vector3.ZERO)
	check(trail.polyline.is_empty() and trail.visible and absf(powered(strip)-27.)<.001,"vehicle clears only the rider's route")
	nav.set_destination("")
	nav.clear_shared()
	nav.clear_shared()
	check(trail.polyline.is_empty() and trail.shared.is_empty() and not trail.visible and lamps()==0 and strip.ranges.is_empty(),"neutral after all visitors leave")
	var children=trail.get_child_count()
	for i in 48:
		nav.share_path(i+1,line(0,5))
		nav.share_path(i+1,PackedVector3Array())
	check(trail.get_child_count()==children and trail.pools.size()<=trail.MAX_LAMPS,"join and leave reuse the same bounded light pool")

func run():
	site=Site.new()
	root.add_child(site)
	var floor=Build.new()
	site.add_child(floor)
	Stock.run(floor,Vector3(0,0,4),Vector3(32,0,4))
	Stock.circle(floor,Vector3(0,0,14),4.)
	# Physical diffusers in the test floor. The route cannot invent them.
	Stock.run(floor,Vector3(-12,0,0),Vector3(20,0,0))
	Stock.run(floor,Vector3(-68,0,-Lane),Vector3(-11,0,-Lane))
	var xf=site.plan.rooms.keynote.xf
	Stock.run(floor,xf*Vector3(0,Hall.SKY_RAIL,Hall.SKY_FIRST),xf*Vector3(0,Hall.SKY_DECK,Hall.BACK))
	strip=floor.get_child(0)
	ring=floor.get_child(1)
	nav=Nav.new()
	root.add_child(nav)
	nav.attach(site)
	trail=nav.trail
	_lines()
	_bare_floor()
	_channels()
	_curve()
	_stairs()
	_real_trip()
	_cleanup()
	nav.share_path(12,line(12,28,4))
	nav.free()
	check(strip.ranges.is_empty(),"guide disposal releases all campus channels")
	print("Shared inlays | ",checks," checks | ",failures," failures | ",Hall.flights.size()," theatre flights")
	quit(1 if failures else 0)
