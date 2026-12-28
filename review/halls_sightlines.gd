extends SceneTree
## Trace every seated camera through the completed theatre. The collision
## model includes safety glass. Ignore only its transparent interval.
const P=preload("res://rooms/halls_routes.gd")
const B=preload("res://build.gd")
const Interior=preload("res://interior.gd")
const Vault=preload("res://rooms/halls_vault.gd")
var vault=Vault.new()
var state:PhysicsDirectSpaceState3D

func _initialize():
	call_deferred("_run")

func trace(eye:Vector3,goal:Vector3)->String:
	var dir:=(goal-eye).normalized()
	var source:=eye
	if goal.z<Vault.DEPTH and eye.z>Vault.DEPTH:
		var gate:=eye+dir*((Vault.DEPTH-eye.z)/dir.z)
		var edge:=Vector2(maxf(.0,absf(gate.x)-Vault.PORT+Vault.BEND),maxf(.0,gate.y-Vault.HEAD+Vault.BEND))
		if edge.length()>=Vault.BEND:return "portal"
		if goal.z< -31.2 and gate.y>(Vault.HEAD-.43):return "bridge"
	if goal.z< -38. and eye.z> -37.:
		var drops:=eye+dir*((-37.-eye.z)/dir.z)
		if absf(drops.x)>17.22:return "drape"
	for hit in 6:
		var row:=state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,goal))
		if row.is_empty():break
		var c=row.collider
		var col=c.shape_owner_get_owner(c.shape_find_owner(row.shape))
		var shape=col.shape
		var p:Vector3=row.position
		if shape is BoxShape3D:
			var h:float=p.y-col.global_position.y
			if absf(shape.size.x-.098)<.001 and absf(shape.size.y-1.061)<.001:
				if h+.515<.041:return "fascia"
				eye=p+dir*.17
				continue
			if absf(shape.size.x-.062)<.001 and absf(shape.size.y-1.17)<.001:
				if h+.586<.055:return "outer fascia"
				eye=p+dir*.18
				continue
			if absf(shape.size.y-.838)<.001:return "side chairs"
			if absf(shape.size.y-.896)<.001:
				if "detail" in OS.get_cmdline_user_args() and goal.z==-27. and absf(source.x)<2.7:print("chair ",source," hit ",p," at ",col.global_position)
				return "chair"
			return str("box ",shape.size.snapped(Vector3.ONE*.01)," near ",p.snapped(Vector3.ONE))
		return "tier" if shape is ConcavePolygonShape3D else str(shape.get_class()," near ",p.snapped(Vector3.ONE))
	if source.y>18.9:
		for i in 44:
			var t:=source.lerp(goal,float(i)/44.)
			if t.z< -29.4:break
			if t.y>vault._ceiling_level(t.x,t.z)-.092:return "canopy"
	return ""

func _run():
	var b=B.new()
	root.add_child(b)
	b.init(68.,100.,35.)
	Interior.build(b,"keynote")
	b.finish()
	for i in 2:await physics_frame
	state=b.get_world_3d().direct_space_state
	var faults:=0
	var aiming={"centre":Vector3(0,P.STAGE+1.601,-30.8),"projection":Vector3(0,7.46,-44.24),"lectern":Vector3(7.242,2.873,-32.61)}
	if "all" in OS.get_cmdline_user_args():
		aiming["forward"]=Vector3(7.242,2.873,-27.)
		aiming["head"]=Vector3(0,13.39,-44.24)
		aiming["stage"]=Vector3(0,P.STAGE+.075,-30.8)
	for tag in aiming:
		var id:=0
		var blocked:={}
		var rows:={}
		for row in range(1,P.ROWS_TOTAL+1):
			for place in range(1,P.seat_count(row)+1):
				var eye:Vector3=b.seats[id][0]+b.seats[id][1]*.103+Vector3.UP*1.183
				id+=1
				var issue:=trace(eye,aiming[tag])
				if issue=="" :continue
				blocked[issue]=int(blocked.get(issue,0))+1
				rows[row]=int(rows.get(row,0))+1
				faults+=1
		print(tag," issues ",str(blocked).left(720)," rows ",str(rows).left(680))
	print("Seats ",b.seats.size(),", ",aiming.size()*b.seats.size()," target rays, obstructions ",faults)
	quit(0 if faults==0 else 1)
