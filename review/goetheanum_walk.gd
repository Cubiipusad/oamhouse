extends SceneTree
## Off-line capsule walk using the installed visitor, step slope and seat clearances.
## godot --headless --fixed-fps 60 --script review/goetheanum_walk.gd
const Build=preload("res://build.gd")
const Hall=preload("res://rooms/goetheanum.gd")
const Player=preload("res://player.gd")
const Stage=preload("res://rooms/goetheanum_stage.gd")
const Chairs=preload("res://rooms/goetheanum_seats.gd")
const LANDING=Stage.DESK.z-.68
var visitor
var failures=0

func _initialize():
	call_deferred("_run")

func _run():
	var hall=Build.new()
	root.add_child(hall)
	current_scene=hall
	hall.init(58.,95.,33.)
	Hall.new().build(hall)
	hall.finish()
	_measure(hall)
	visitor=Player.new()
	hall.add_child(visitor)
	visitor.install()
	visitor.position=Vector3(0,.039,-.71)
	await physics_frame
	var arrival=[]
	for p in Hall.egress(visitor.position,true):arrival.append([p.x,p.z])
	await _walk(arrival)
	# Enter from each side, stand in the centre and take the stairs back out.
	await _walk([[0,-49.678],[2.221,-49.678],[2.221,LANDING],[0,LANDING]])
	_check_platform()
	await _walk([[-2.221,LANDING],[0,LANDING]])
	_check_platform()
	var descent=[]
	for p in Hall.egress(visitor.position):
		descent.append([p.x,p.z])
		if absf(p.x)>2.:break
	await _walk(descent)
	var side_x=signf(visitor.position.x)*2.221
	await _walk([[side_x,-55.215],[0,-62.33],[0,-65.84]])
	await _exit()
	for side in [-1,1]:
		await _walk([[0,-25.72],[5.18*side,-26.377],[9.02*side,-29.6],[12.44*side,-33.6],[14.27*side,-38.3],[14.51*side,-42.26],[12.49*side,-47.609]])
		await _exit()
	# Sample both bends and both sides of the nave. Pass "all_rows" to
	# sweep every row from the centre aisle to the far end and back.
	var sweep="all_rows" in OS.get_cmdline_user_args()
	var tested=0
	for i in Chairs.passages.size():
		if not sweep and not i in [0,5,16,27,36,45,48]:continue
		var path=Chairs.passages[i]
		var approach=[[0.,path[0].z]]
		for v in path:approach.append([v.x,v.z])
		await _walk(approach)
		if failures:break
		var back=[]
		for p in Hall.egress(visitor.position):
			back.append([p.x,p.z])
			if absf(p.x)<.1:break
		await _walk(back)
		if failures:break
		tested+=path.size()
	print("Reached ",tested," chair positions")
	await _walk([[0,-2.]])
	print("Capsule walkthrough complete with ",failures," stalled segments.")
	quit(failures)

func _check_platform():
	if absf(visitor.position.y-(Stage.DESK.y+.75))>.05:
		push_error("Rostrum landing missed at ",visitor.position)
		failures+=1

func _exit():
	var route=Hall.egress(visitor.position)
	var points=[]
	for p in route:points.append([p.x,p.z])
	await _walk(points)

func _walk(points):
	for point in points:
		var target=Vector2(point[0],point[1])
		var initial=visitor.position
		var elapsed=0
		var blocked=0
		while elapsed<640:
			var old=visitor.position
			var delta=target-Vector2(old.x,old.z)
			if delta.length()<.056:break
			visitor.velocity=Vector3(delta.x,0,delta.y).normalized()*4.7
			visitor.velocity.y=-.38 if visitor.is_on_floor() else -4.3
			visitor.move_and_slide()
			if old.distance_to(visitor.position)<.009:blocked+=1
			else:blocked=0
			elapsed+=1
			if blocked>8 or visitor.position.y< -3.0:
				push_error("Stalled ",initial," -> ",target," at ",visitor.position)
				failures+=1
				return
			await physics_frame
		if elapsed==640:
			push_error("Timeout ",initial," -> ",target," at ",visitor.position)
			failures+=1
			return
	if not "all_rows" in OS.get_cmdline_user_args():print("Reached ",visitor.position)

func _axis_gap(a:Array,b:Array)->float:
	var best=-INF
	for i in 4:
		var axis=(a[(i+1)%4]-a[i]).orthogonal().normalized()
		var lo=INF
		var hi=-INF
		var other_lo=INF
		var other_hi=-INF
		for j in 4:
			var p=axis.dot(a[j])
			var q=axis.dot(b[j])
			lo=minf(lo,p)
			hi=maxf(hi,p)
			other_lo=minf(other_lo,q)
			other_hi=maxf(other_hi,q)
		best=maxf(best,maxf(other_lo-hi,lo-other_hi))
	return best

func _measure(hall):
	if hall.get_meta("auditorium_chairs",0)!=898 or hall.get_meta("seat_labels",[]).size()!=hall.seats.size():
		push_error("Chair count or labels changed")
		failures+=1
	# The right block includes the two extra seats in the third rank.
	# Check their footprints conservatively against every circular plinth.
	var chair_gap=INF
	var column_gap=INF
	var corners=[]
	var centers=[]
	for row in Chairs.ROWS.size():
		for i in Chairs.ROWS[row]+(2 if row==2 else 0):
			var pose=Chairs.bearing(row,1,i)
			var rotation=Basis(Vector3.UP,pose[1])
			var centre=Vector2(pose[0].x,pose[0].z)
			var outline=[]
			for sign in [-1.,1.]:
				for end in [-1.,1.]:
					var z=-.215 if sign*end>0. else .198
					var x=.232*sign*(1.-.1*pose[2]*maxf(0.,.183+z))
					var v=pose[0]+rotation*Vector3(x,0,z)
					outline.append(Vector2(v.x,v.z))
			for k in corners.size():
				if centre.distance_squared_to(centers[k])>1.1:continue
				chair_gap=minf(chair_gap,maxf(_axis_gap(outline,corners[k]),_axis_gap(corners[k],outline)))
			corners.append(outline)
			centers.append(centre)
			for j in 7:
				var angle=deg_to_rad(Hall.SEVEN[j])
				var column=Vector2(0.,Hall.AUDIENCE.z)+Vector2(sin(angle),cos(angle))*12.37
				if column.distance_squared_to(centre)>9.:continue
				var radius=(10.36+3.96*j/6.)*1.47/14.
				for k in 4:
					var a=outline[k]
					var b=outline[(k+1)%4]
					var q=Geometry2D.get_closest_point_to_segment(column,a,b)
					column_gap=minf(column_gap,column.distance_to(q)-radius)
	var apse=INF
	for i in 6:
		var angle=deg_to_rad(Hall.TWELVE[i])
		var centre=Hall.STAGE+Vector3(sin(angle),0.,cos(angle))*8.6
		var basis=Basis(Vector3.UP,angle+PI+(Chairs.TURN_EAST if i==5 else 0.)).scaled_local(Chairs.SCALE[i])
		var height=0.
		for p in Chairs.SEATS[i].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var v=centre+basis*p
			height=maxf(height,v.y)
			apse=minf(apse,v.x-2.325)
		if height<=Chairs.SHAFT[i]:
			push_error("Gap below shaft ",i+1)
			failures+=1
		print("Throne ",i+1," crown height %.3f m"%height)
	print("Gaps between chairs %.1f mm, at column bases %.1f mm, at eastern group %.1f mm" % [chair_gap*1000.,column_gap*1000.,apse*1000.])
	if minf(chair_gap,minf(column_gap,apse))<.004:
		push_error("Check timber clearance")
		failures+=1
