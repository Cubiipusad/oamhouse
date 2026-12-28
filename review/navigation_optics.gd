extends SceneTree
## Run with --headless --script review/navigation_optics.gd.
## Inspect what actually lights up. A route can cross an unlit flight, but the
## lens geometry, powered material and real lamps must respect both landings.
const Site=preload("res://campus.gd")
const Nav=preload("res://guidance.gd")
const Hall=preload("res://rooms/halls_routes.gd")
const P=preload("res://plan.gd")
var site
var nav
var trail
var failed=0
var checks=0
var flights=0
var lamps=0
var stock_runs=0
var matched=0
var curves=0

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func _check(ok,why):
	checks+=1
	if ok:return
	failed+=1
	if failed<=20:print("FAILED ",why)

func _circuit():
	for strip in trail.stock:
		var a=strip.begin
		var b=strip.begin+strip.axis*strip.length
		if strip.radius>0:
			a=strip.begin+strip.axis*strip.radius
			b=strip.begin+strip.axis.rotated(Vector3.UP,.055)*strip.radius
		else:stock_runs+=1
		trail.clear()
		trail.render([a,b])
		var tag=str(strip.get_parent().name," ",a," to ",b)
		_check(strip in trail.lit and trail.visible,tag+" did not light in place")
		_check(trail.find_children("*","MeshInstance3D",false,false).is_empty(),tag+" has a second mesh")
		_check(trail.lit.size()==1,tag+" powers another track")
		if strip.source:
			var prev_energy=strip.source.emission_energy_multiplier
			strip.source.emission_energy_multiplier=prev_energy*.285
			strip._process(.01)
			_check(is_equal_approx(strip.lens.get_shader_parameter("lit_energy"),prev_energy*.285),tag+" lost the house dimmer")
			strip.source.emission_energy_multiplier=prev_energy
			strip._process(.01)
		trail.clear()
		_check(strip.ranges.is_empty() and not trail.visible,tag+" still on")
		_check(strip.lens.get_shader_parameter("span0").x>strip.lens.get_shader_parameter("span0").y,tag+" retained old range")
	_check(stock_runs>20,"Missing inlays")
	for edge in nav.network.edges:
		if edge.zone in ["lift","train"]:continue
		if edge.steps:
			_flight(edge.line[0],edge.line[-1],edge.zone)
			continue
		trail.clear()
		trail.render(edge.line)
		if trail.lit.is_empty():continue
		matched+=1
		if edge.line.size()>2:curves+=1
		for strip in trail.lit:
			_check(strip.ranges.size()<=4,edge.zone+" interval overflow")
		if edge.zone.begins_with("walk") and absf(edge.line[0].x-edge.line[-1].x)>.12:
			_check(not trail.personal.spans.is_empty(),edge.zone+" did not energise the corridor "+str(edge.line))
	_check(curves>=10,"Missing rotunda circuits")

func _flight(a,b,label):
	flights+=1
	for line in [[a,b],[b,a],[a.lerp(b,.74),b],[b.lerp(a,.61),a]]:
		trail.clear()
		trail.render(line)
		var tag=label+" "+str(line)
		_check(trail.gaps[1]==1,tag+" is missing its break")
		_check(not trail.visible and trail.lit.is_empty(),tag+" has a guide")
		for i in 19:
			trail._tick(.173)
			for light in trail.pools:
				if light.visible:
					_check(false,tag+" has spill at "+str(light.position))
					return

func _route(start,dest,expect_steps=true):
	nav.set_destination(dest)
	var p=start if start is Vector3 else site.plan.goal(start)
	nav.refresh(1.,p)
	var tag=str(start," to ",dest)
	var spans=[]
	for i in range(1,trail.polyline.size()):
		if not trail.gaps[i]:continue
		spans.append([trail.polyline[i-1],trail.polyline[i]])
	if expect_steps:_check(not spans.is_empty(),tag+" does not reach the stair")
	var stair_to_stair=start is String and start.begins_with("stairs/") and dest.begins_with("stairs/")
	_check(trail.visible!=stair_to_stair and not trail.finish.visible,tag+" incorrect flat illumination or visible marker")
	for strip in trail.lit:
		_check(strip.ranges.size()<=4,tag+" interval overflow")
		_check(strip in trail.stock and strip.cues.size()==strip.ranges.size(),tag+" uninstalled channel or missing fade")
	for part in trail.personal.pieces:
		_check(part.channel in trail.lit,tag+" guide outside an installed channel")
	# Approach each continuous flight from the corresponding direction.
	# The route text must remain useful while no floor guide is visible.
	if not spans.is_empty():
		var pair=spans[0]
		if absf(pair[0].y-pair[1].y)>.21:
			var mid=pair[0].lerp(pair[1],.51)
			var area=site.plan.location(mid)
			if nav._follow(mid,area):
				var way="Up" if pair[1].y>pair[0].y else "Down"
				_check(way in nav.instruction,tag+" has no "+way+" instruction on "+area)
	for phase in 37:
		trail._tick(.082)
		for light in trail.pools:
			if not light.visible:continue
			lamps+=1
			for pair in spans:
				var q=Geometry3D.get_closest_point_to_segment(light.position,pair[0],pair[1])
				if q.distance_to(light.position)<light.omni_range-.002:
					_check(false,tag+" spill near stair at "+str(light.position)+" at "+str(pair))
					return
	nav.set_destination("")
	_check(trail.lit.is_empty() and not trail.visible,tag+" did not turn off")
	for light in trail.pools:
		if light.visible:_check(false,tag+" lamps did not turn off")

func run():
	site=Site.new()
	root.add_child(site)
	site.assemble()
	nav=Nav.new()
	root.add_child(nav)
	nav.attach(site)
	trail=nav.trail
	await process_frame
	_circuit()
	for trip in Hall.flights:
		var room=site.plan.rooms.keynote
		_flight(room.xf*trip[0],room.xf*trip[1],"keynote")
	_check(flights>=23,"Expected west, atrium, both stations and nine keynote flights")
	_route("stairs/0","stairs/3")
	_route("stairs/3","stairs/0")
	for side in [-1.,1.]:
		_route(Vector3(side*10.998,0,-32.436),"gallery")
		_route(Vector3(side*10.998,6.52,-15.84),"tea")
	for i in [3,4]:
		var dest="gardens" if i==3 else "goetheanum"
		_route(Vector3(P.STOPS[i],-10.8,8.915),dest)
		_route(dest,"train/1")
	for j in P.SUITES.keynote.size():
		var id="keynote/"+str(j)
		_route("keynote",id)
		_route(id,"reception")
	for id in ["keynote/seat_22_15","keynote/seat_50_70","keynote/seat_51_10"]:
		_route("keynote",id)
		_route(id,"reception")
	for id in ["treasury/3","relations/2","office/0","library","tea","bookshop"]:
		_route("reception",id,false)
	print("Inspected %d original channels, %d matching graph edges including %d curves, %d stair flights, %d lamp samples, %d checks, %d failures."%[trail.stock.size(),matched,curves,flights,lamps,checks,failed])
	quit(1 if failed else 0)
