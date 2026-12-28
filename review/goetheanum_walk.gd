extends SceneTree
## Off-line capsule walk using the installed visitor, step slope and seat clearances.
## godot --headless --fixed-fps 60 --script review/goetheanum_walk.gd
const Build=preload("res://build.gd")
const Hall=preload("res://rooms/goetheanum.gd")
const Player=preload("res://player.gd")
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
	visitor=Player.new()
	hall.add_child(visitor)
	visitor.install()
	visitor.position=Vector3(0,.039,-.71)
	await physics_frame
	var arrival=[]
	for p in Hall.egress(visitor.position,true):arrival.append([p.x,p.z])
	await _walk(arrival)
	# Enter from each side, stand in the centre and take the stairs back out.
	await _walk([[0,-48.591],[2.221,-48.674],[2.221,-50.982],[0,-50.982]])
	_check_platform()
	await _walk([[-2.221,-50.982],[0,-50.982]])
	_check_platform()
	var descent=[]
	for p in Hall.egress(visitor.position):
		descent.append([p.x,p.z])
		if absf(p.x)>2.:break
	await _walk(descent)
	var side_x=signf(visitor.position.x)*2.221
	await _walk([[side_x,-55.215],[0,-62.33],[0,-67.69]])
	await _exit()
	for side in [-1,1]:
		await _walk([[0,-25.72],[5.18*side,-26.377],[9.02*side,-29.6],[12.44*side,-33.6],[14.27*side,-38.3],[14.51*side,-42.26],[12.49*side,-47.609]])
		await _exit()
	await _walk([[0,-2.]])
	print("Capsule walkthrough complete with ",failures," stalled segments.")
	quit(failures)

func _check_platform():
	if absf(visitor.position.y+1.577)>.05:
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
	print("Reached ",visitor.position)
