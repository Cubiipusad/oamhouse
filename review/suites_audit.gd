extends SceneTree
# Sample capsule clearance across the actual per-room Godot collision shapes.
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
const Plan=preload("res://plan.gd")
const Guide=preload("res://guidance.gd")
const STEP=.10
const ACTION=1.48
# Minimum registered seats and information surfaces per furnished interior.
# This also detects an interrupted builder returning a partly empty room.
# The lounge count here is only the main room. ritual_links.gd checks
# the whole suite including the two seating wings and their access aisles.
const FIXTURES={
	"office":[21,4],"apartment":[14,3],"atlas":[11,7],"treasury":[57,23],
	"board":[28,3],"meeting1":[8,2],"meeting2":[10,1],"relations":[57,24],
	"office1":[7,2],"office2":[4,2],"lounge":[69,3],"training":[32,2]
}
var blocked={}
var reach={}
var failures=0
var radius=.319

func key(x,z):
	return Vector2i(roundi(x/STEP), roundi(z/STEP))

func mark(shape_node):
	var t=shape_node.transform
	var geom=shape_node.shape
	var half=geom.size/2 if geom is BoxShape3D else Vector3(geom.radius,geom.height/2,geom.radius)
	if t.origin.y+half.y<.029 or t.origin.y-half.y>1.79:return
	var extent=t.basis.x.abs()*half.x + t.basis.y.abs()*half.y + t.basis.z.abs()*half.z + Vector3.ONE*radius
	var lo=key(t.origin.x-extent.x,t.origin.z-extent.z)
	var hi=key(t.origin.x+extent.x,t.origin.z+extent.z)
	var inv=t.inverse()
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var p=inv*Vector3(x*STEP,t.origin.y,z*STEP)
			var hit=false
			if geom is BoxShape3D:
				hit=(p.abs()-half).max(Vector3.ZERO).length()<radius
			else:
				hit=p.length()<geom.radius+radius
			if hit:blocked[Vector2i(x,z)]=true

func walk(size):
	var lim=key(size.x/2-.032,size.z/2-.032)
	var start=key(0,size.z/2-.4)
	if blocked.has(start):
		printerr("  entry blocked");failures+=1;return
	var queue=[start]
	reach[start]=true
	var n=0
	while n<queue.size():
		var p=queue[n]
		n+=1
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var at=p+delta
			if absi(at.x)>lim.x or absi(at.y)>lim.y or blocked.has(at) or reach.has(at):continue
			reach[at]=true
			queue.append(at)

func nearest(p,dist):
	var d=ceili(dist/STEP)
	var ix=key(p.x,p.z)
	var min_dist=999.0
	for x in range(-d,d+1):
		for z in range(-d,d+1):
			var probe=ix+Vector2i(x,z)
			if reach.has(probe):min_dist=minf(min_dist,Vector2(probe.x*STEP-p.x,probe.y*STEP-p.z).length())
	return min_dist

# Match house.gd when looking squarely at a seat. Check the other chairs
# nearby so a reachable bench does not mask its own outboard positions.
func selectable(target, seats):
	var d=ceili(ACTION/STEP)
	var ix=key(target.x,target.z)
	for x in range(-d,d+1):
		for z in range(-d,d+1):
			var probe=ix + Vector2i(x,z)
			if not reach.has(probe):continue
			var at=Vector3(probe.x*STEP,0,probe.y*STEP)
			var near_dist=at.distance_to(target)
			if near_dist>ACTION or near_dist<.26:continue
			var forward=at.direction_to(target)
			var wins=true
			for other in seats:
				if other[0]==target:continue
				var dv=other[0]-at
				if dv.length_squared()>3.37 or absf(dv.y)>.69:continue
				var dot=dv.normalized().dot(forward)
				if dot<.33:continue
				if dv.length()+(1-dot)*.52<near_dist+.03:
					wins=false
					break
			if wins:return true
	return false

func route(id,pair):
	var a=Vector2(pair[0],pair[1])
	var b=Vector2(pair[2],pair[3])
	var n=ceili(a.distance_to(b)/STEP)
	for j in n+1:
		var p=a.lerp(b,float(j)/n)
		if not reach.has(key(p.x,p.y)):
			printerr(id, " route ",pair," obstructed at ",p)
			failures+=1
			return

# Check the actual visitor trail in addition to the denser walking grid.
func check_guidance(id,b):
	var parts={}
	parts[id]=b
	var guide=Guide.new()
	guide.campus={"parts":parts}
	var origin=Vector3(0,0,b.d/2-1.28)
	for item in Plan.SUITES.get(id,[]):
		var dest=Vector3(item[1],0,item[2])
		guide.points.clear()
		guide._add(origin)
		guide._grid_exit(id,origin,dest)
		guide._add(dest)
		for i in range(1,guide.points.size()):
			var a=guide.points[i-1]
			var z=guide.points[i]
			route(id+"/"+str(item[0]),[a.x,a.z,z.x,z.z])
	guide.free()

func _initialize():
	call_deferred("check")

func check():
	var argv=OS.get_cmdline_user_args()
	if argv.size():radius=float(argv[0])
	print("CHECKING player radius ",radius)
	for id in Interior.CATALOG["suites"]:
		var size=Interior.size(id)
		var b=Build.new()
		root.add_child(b)
		b.init(size.x,size.z,size.y)
		Interior.build(b,id)
		blocked.clear()
		reach.clear()
		for col in b.shell.get_children():
			mark(col)
		walk(size)
		var minimum=FIXTURES.get(id,[0,0])
		if b.seats.size()<minimum[0] or b.terminals.size()<minimum[1]:
			printerr(id," incomplete fixture registration")
			failures+=1
		var worst=0.0
		for seat in b.seats:
			var gap=nearest(seat[0],ACTION)
			if not selectable(seat[0],b.seats):printerr(id," masked seat ",seat[0]);failures+=1
			if gap>ACTION:
				printerr(id," seat ",seat[0]," not reachable");failures+=1
			worst=maxf(worst,gap)
		var checks=[Vector3(0,0,size.z/2-1.25)]
		for item in Plan.SUITES.get(id,[]):
			checks.append(Vector3(item[1],0,item[2]))
		for leaf in b.get_meta("doors",[]):
			# Door panels slide into their own pockets. Both approaches to
			# the moving leaves must be connected when the door is open.
			var normal=Basis(Vector3.UP,leaf[1]).z
			for sign_ in [-1,0,1]:
				checks.append(leaf[0]+normal*.734*sign_)
		match id:
			"office":
				for s in [-1,1]:
					for pair in [[0,1.4,7*s,1.4],[7*s,1.4,7*s,-2],[7*s,-2,10.4*s,-2],[0,10,0,1.4]]:
						route(id,pair)
			"apartment":checks.append_array([Vector3(4,0,-4),Vector3(-2.87,0,-3),Vector3(-6.1,0,2)])
			"treasury":
				for pair in [[0,12.86,0,-8.3],[0,10.8,-10.6,10.8],[0,10.8,10.6,10.8],[-10.6,2.5,10.6,2.5],[-10.6,-3.6,10.6,-3.6],[-7.25,-5.0,-7.25,-8.3],[7.25,-5,7.25,-8.3]]:
					route(id,pair)
				for x in [-7.25,7.25]:checks.append(Vector3(x,0,-8.42))
				for x in [-10.7,10.7]:checks.append(Vector3(x,0,2.55))
			"relations":
				for pair in [[0,14.25,0,-10.45],[0,12.37,3,12.37],[-3.84,5.05,3.84,5.05],[-3.84,-.62,3.84,-.62],[-3.84,-6.28,3.84,-6.28]]:
					route(id,pair)
				for x in [-8.79,8.79]:
					route(id,[0,-6.28,x,-6.28])
					route(id,[x,-6.28,x,-10.45])
				for pair in [[0,10.37,-8,10.37],[-8,10.37,-8,11.6],[-8,11.6,-10.1,11.6],[0,12.37,8,12.37],[8,12.37,8,11.6],[8,11.6,10.1,11.6]]:
					route(id,pair)
			"lounge":
				var bar=b.get_meta("bar")
				checks.append(bar)
				route(id,[0,bar.z,bar.x,bar.z])
				for pair in [[0,13,0,-5.94],[-7.6,8.2,7.6,8.2],[-5.9,-5.94,5.9,-5.94],[-5.9,-5.94,-5.9,-9.2],[5.9,-5.94,5.9,-9.2]]:
					route(id,pair)
			"training":checks.append_array([Vector3(0,0,-4),Vector3(-6.7,0,-4),Vector3(6.7,0,-4)])
			"atlas":checks.append_array([Vector3(0,0,3),Vector3(-4,0,1),Vector3(4,0,1),Vector3(0,0,-2)])
		check_guidance(id,b)
		for point in checks:
			if nearest(point,.125)>.125:printerr(id," target ",point," not reachable");failures+=1
		print(id," | ",b.seats.size()," seats | ",b.terminals.size()," terminals | ",reach.size()," floor samples | furthest seat ",snappedf(worst,.01))
		b.free()
	print("FAILED CHECKS = ", failures)
	quit(1 if failures else 0)
