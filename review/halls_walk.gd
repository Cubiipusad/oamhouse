extends SceneTree
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
var failures=0
const P=preload("res://rooms/halls_routes.gd")

func _initialize():
	call_deferred("_test")

func _walk(man: CharacterBody3D, points):
	var route := ""
	for p in points:
		var goal:Vector2=p
		var prior=man.position
		var stuck=0
		var attempts=0
		while true:
			await physics_frame
			var pos=Vector2(man.position.x,man.position.z)
			var step=goal-pos
			if step.length()<0.044: break
			if prior.distance_to(man.position)<0.001: stuck+=1
			else: stuck=0
			if stuck>18 or attempts>1220:
				print("BLOCKED at ",man.position," going to ",goal," after ",route)
				if man.get_slide_collision_count()>0:
					var hit=man.get_last_slide_collision()
					var obj=hit.get_collider_shape()
					print("  at ",hit.get_position()," normal ",hit.get_normal()," colliding ",obj," physical ",obj.global_position," ",obj.shape.size if obj.shape is BoxShape3D else obj.shape)
				failures+=1
				return
			prior=man.position
			var heading=step.normalized()*minf(4.25,step.length()*59.0)
			man.velocity=Vector3(heading.x,man.velocity.y-19.0/60.0,heading.y)
			man.move_and_slide()
			attempts+=1
		route+=str(p)+"@"+str(snappedf(man.position.y,0.01))+" "
	print("  Completed ",route if points.size()<5 else str(points.size()," waypoints"))

# Use the front cross-aisle where it meets each inlay on the built
# dress circle (halls_balconies._floor). The outer lanes run a little
# farther forward as the glass turns towards the side boxes.
func _circle_nose(x:float) -> float:
	return P.FIRST-P.sag(x)-(.818 if absf(x)>24.3 else .758)

func _test():
	# Aisle centre between the two current jury chair banks.
	const JURY_AISLE:=(8.193+9.683)*.5
	var routes={
		"ceremony":[
			[[0,12.26],[-1.83,10.31],[-1.83,-5.304],[-5.896,-5.304],[-5.896,-11.411],[-10.05,-11.411],[-10.05,10.953],[10.04,10.953],[10.04,-11.411],[5.896,-11.411],[5.896,-5.279],[1.85,-5.279],[1.85,10.093],[0,12.25]],
			[[0,12.26],[1.834,10.16],[1.834,-5.06],[4.299,-5.06],[4.299,-8.374],[-4.299,-8.374],[-4.299,-5.06],[-1.834,-5.06],[-1.834,10.16],[0,12.26]],
			[[0,12.26],[-1.827,10.3],[-1.827,0],[1.84,0],[1.84,10.3],[0,12.2]]
		],
		"sanctum":[[[0,7.45],[1.539,6.19],[1.539,-3.416],[-1.493,-3.416],[-1.493,6.291],[0,7.491]],[[0,7.45],[1.539,6.19],[1.539,-3.31],[2.837,-3.31],[2.837,-5.53],[-2.837,-5.53],[-2.837,-3.31],[-1.539,-3.31],[-1.539,6.19],[0,7.45]]],
		"keynote":[],
		"council":[
			[[0,12.17],[0,-1.496],[1.125,-1.496],[1.125,-3.357],[5.765,-3.357],[5.765,-10.553],[-5.765,-10.553],[-5.765,-3.056]],
			[[0,12.23],[0,3.38],[JURY_AISLE,3.38],[JURY_AISLE,-4.631],[JURY_AISLE,3.51],[0,3.51],[0,12.177]]
		],
		"assembly":[[[0,12.35],[0,1.948],[0,6.18],[0,12.44]]]
	}
	# Traverse each public path, including the two staircases, the crew
	# access, cross-aisles, perimeter egress corridors and stage.
	for destinations in [["left_gallery","stage_right","stage_left","right_gallery","exit"],["seat_12_36","seat_44_12","seat_54_12","booth","exit"],["booth","stage","balcony","stalls","exit"],["stage","booth","exit"],["balcony","booth","stalls","stage","exit"]]:
		var row=[[0.0,48.86]]
		var spot:=P.OUT
		for destination in destinations:
			var line=P.auditorium(spot,destination)
			for mark in line:row.append([mark.x,mark.z])
			spot=line[-1]
		routes.keynote.append(row)
	for side:float in [-1.,1.]:
		for gap:float in [P.MID_GAP,P.HALF_GAP,P.LANE]:
			var x:float=side*gap
			routes.keynote.append([[0,48.86],[0,27],[side*P.HALF_GAP,27],[side*P.HALF_GAP,25.6],[x,25.6],[x,-22.64],[0,-22.64],[0,27],[0,48.86]])
		var row=[[0,48.86],[0,27],[0,11.5*P.PITCH+P.FRONT]]
		for k in 43:
			var x:float=(k+1)*P.HALF_GAP/43.0*side
			row.append([x,P.FRONT+11.5*P.PITCH-P.sag(x)])
		row.append([side*P.HALF_GAP,27])
		row.append([0,27])
		row.append([0,48.86])
		routes.keynote.append(row)
		routes.keynote.append([[0,48.86],[0,P.WALK],[side*P.CLEAR,P.WALK],[side*P.CLEAR,P.CROSS],[side*P.HALF_GAP,P.CROSS],[side*P.HALF_GAP,_circle_nose(P.HALF_GAP)]])
		var seats=routes.keynote[-1]
		for k in 25:
			var x:float=(24-k)*P.HALF_GAP/25*side
			seats.append([x,_circle_nose(x)])
		seats.append_array([[0,P.CROSS],[side*P.CLEAR,P.CROSS],[side*P.CLEAR,P.WALK],[0,P.WALK],[0,48.86]])
	var spokes=[[0,12.357]]
	for i in range(11):
		var angle=TAU*i/10.0
		for radius in [9.78,6.116,1.983,6.116,9.78]:
			spokes.append([radius*sin(angle),radius*cos(angle)])
		if i<10:
			spokes.append([9.78*sin(angle+TAU/20.0),9.78*cos(angle+TAU/20.0)])
	spokes.append([0,12.35])
	routes["assembly"].append(spokes)
	for id in routes:
		if OS.get_cmdline_user_args().size()>0 and id not in OS.get_cmdline_user_args(): continue
		var size=Interior.size(id)
		var b=Build.new()
		root.add_child(b)
		b.init(size.x,size.z,size.y)
		Interior.build(b,id)
		b.finish()
		print(id)
		for route in routes[id]:
			var man=CharacterBody3D.new()
			var col=CollisionShape3D.new()
			var cap=CapsuleShape3D.new()
			cap.height=1.791
			cap.radius=0.331
			col.shape=cap
			col.position.y=cap.height*0.5
			man.add_child(col)
			man.floor_max_angle=deg_to_rad(36.0)
			man.floor_snap_length=0.267
			man.position=Vector3(route[0][0],0.047,route[0][1])
			root.add_child(man)
			for j in range(3): await physics_frame
			var points=[]
			for item in route.slice(1): points.append(Vector2(item[0],item[1]))
			await _walk(man,points)
			man.queue_free()
			await physics_frame
		if id=="assembly":
			var crown=b.get_node("Assembly • suspended oculus")
			b.set_meta("lights",0.15)
			for i in 99: await process_frame
			var low=crown.current
			b.set_meta("lights",1.3)
			for i in 99: await process_frame
			var high=crown.current
			print("  Dimmer drop range ", high, " to ",low)
			if absf(high-low)<0.83: failures+=1
		b.queue_free()
		await physics_frame
	print("FAILURES ",failures)
	quit(1 if failures else 0)
