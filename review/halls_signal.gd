extends SceneTree
## The handset recalculates every .28 seconds. Follow the new line after
## each refresh with actual capsules, including when halfway up a flight.
const P=preload("res://rooms/halls_routes.gd")
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
var Stations={"box_left":Vector3(-P.GALLERY,P.FRONT_BOX,-11.45),"box_right":Vector3(P.GALLERY,P.FRONT_BOX,-11.45),"upper_left":Vector3(-P.GALLERY,P.SKY_RAIL,-11.45),"upper_right":Vector3(P.GALLERY,P.SKY_RAIL,-11.45),"upper_circle":P.SKY_CROSS,"green_room":Vector3(30.36,P.STAGE,-38.4),"wardrobe":Vector3(-30.36,P.STAGE,-38.4),"crossover":Vector3(0,P.STAGE,-47.3),"left_gallery":Vector3(-P.GALLERY,P.RAIL,-11.45),"right_gallery":Vector3(P.GALLERY,P.RAIL,-11.45),"stage_left":Vector3(23.8,P.STAGE,-38.4),"stage_right":Vector3(-23.8,P.STAGE,-38.4),"exit":P.OUT,"booth":P.BOOTH,"stage":P.DAIS,"balcony":P.BALCONY,"stalls":P.STALLS}
var failures=0
var checked=0
var walkers=[]
var history=[]
var route_only:=false
var quick:=false
var rapid:=false
var galleries:=false
const STEP:=1.0/18.0

func _initialize():
	galleries="galleries" in OS.get_cmdline_user_args()
	route_only="paths" in OS.get_cmdline_user_args()
	quick="sample" in OS.get_cmdline_user_args()
	rapid=quick or "rapid" in OS.get_cmdline_user_args()
	if rapid:Engine.physics_ticks_per_second=18
	call_deferred("_test")

func _add(p:Vector3,id:String):
	if route_only:
		walkers.append({start=p,goal=Stations[id],tag=id})
		return
	if quick:
		if id not in ["seat_71_1","seat_72_28","seat_70_14","seat_66_28","seat_67_8","seat_64_70","seat_55_1","seat_55_43","crossover","upper_circle","box_left","exit","stage_left","booth","wardrobe","stage"]:return
		if p not in [P.OUT,P.SKY_CROSS,P.DAIS,Vector3(0,P.STAGE,-47.3),Vector3(P.GALLERY,P.FRONT_BOX,-11.45),Vector3(-P.GALLERY,P.SKY_RAIL,-11.45),P.seat_target(68,1),P.seat_target(70,14)]:return
	var man=CharacterBody3D.new()
	man.collision_layer=0
	var col=CollisionShape3D.new()
	var cap=CapsuleShape3D.new()
	cap.height=1.791
	cap.radius=.331
	col.shape=cap
	col.position.y=cap.height*.5
	man.add_child(col)
	man.floor_max_angle=deg_to_rad(36.0)
	man.floor_snap_length=.267
	man.position=p+Vector3.UP*.03
	root.add_child(man)
	walkers.append({man=man,start=p,goal=Stations[id],tag=id,route=[],best=555.,wait=0})

func _check_cues(b):
	var ctrl=b.get_meta("theatre")
	var labels=b.get_meta("seat_labels")
	var seats={}
	for label in labels:seats[label]=true
	if labels.size()!=4536 or b.seats.size()!=4536 or seats.size()!=4536:failures+=1; print("Failed ","if labels.size()!=4536 or b.seats.size()!=4536 or seats.size()!=4536")
	for i in [0,2,3,1]:
		ctrl.set_staging(i)
		for j in ctrl.scenery.size():
			var cart=ctrl.scenery[j]
			if cart.visible!=(i==j+1) or (cart.shell.collision_layer!=0)!=cart.visible:failures+=1; print("Failed ","if cart.visible!=(i==j+1) or (cart.shell.collision_layer!=0)!=cart.visible")
		if ctrl.deck.get_shader_parameter("staging")!=i:failures+=1; print("Failed ","if ctrl.deck.get_shader_parameter(\"staging\")!=i")
	for j in range(ctrl.VELVETS.size()-1,-1,-1):
		ctrl.set_velvet(j)
		var c:=Color(str(ctrl.VELVET_COLORS[j])).srgb_to_linear()
		for m in ctrl.drapes:
			var shade:Vector3=m.get_shader_parameter("velour")
			if not shade.is_equal_approx(Vector3(c.r,c.g,c.b)):failures+=1; print("Failed ","if not shade.is_equal_approx(Vector3(c.r,c.g,c.b))")
	for j in range(ctrl.GELS.size()-1,-1,-1):
		ctrl.set_gel(j)
		ctrl._process(2.)
		if j>0 and not ctrl.colour.is_equal_approx(Color(str(ctrl.GEL_COLORS[j]))):failures+=1; print("Failed ","if j>0 and not ctrl.colour.is_equal_approx(Color(str(ctrl.GEL_COLORS[j])))")
	ctrl.set_curtain(false)
	ctrl._curtain_frame(7.01)
	ctrl.set_curtain(true)
	ctrl._curtain_frame(1.95)
	var started:float=ctrl.curtain_position
	if started<.01 or started>.59:failures+=1; print("Failed ","if started<.01 or started>.59")
	ctrl.set_curtain(false)
	ctrl._curtain_frame(.881)
	if ctrl.curtain_position>=started:failures+=1; print("Failed ","if ctrl.curtain_position>=started")
	ctrl.set_curtain(true)
	ctrl._curtain_frame(7.01)
	if ctrl.curtain_position!=1. or ctrl.carriers[0].position.x>-17.4:failures+=1; print("Failed ","if ctrl.curtain_position!=1. or ctrl.carriers[0].position.x>-17.4")
	ctrl.set_curtain(false)
	ctrl._curtain_frame(7.01)
	if ctrl.curtain_position!=0. or ctrl.carriers[0].position.x<-1.:failures+=1; print("Failed ","if ctrl.curtain_position!=0. or ctrl.carriers[0].position.x<-1.")
	ctrl.set_main_curtain(false)
	ctrl._curtain_frame(7.)
	if ctrl.main_curtain_position!=0. or not ctrl.fly[1].visible:failures+=1; print("Failed ","if ctrl.main_curtain_position!=0. or not ctrl.fly[1].visible")
	ctrl.set_curtain(true)
	ctrl._curtain_frame(7.2)
	if ctrl.main_curtain_position!=0. or ctrl.curtain_position!=1.:failures+=1; print("Failed ","if ctrl.main_curtain_position!=0. or ctrl.curtain_position!=1.")
	ctrl.set_apron(true)
	for i in 360:ctrl._process(.02)
	if ctrl.main_curtain_position!=0. or absf(ctrl.scenery[0].position.z-5.74)>.001:failures+=1; print("Failed ","if ctrl.main_curtain_position!=0. or absf(ctrl.scenery[0].position.z-5.74)>.001")
	ctrl.set_apron(false)
	ctrl.set_main_curtain(true)
	for i in 360:ctrl._process(.02)
	if ctrl.main_curtain_position!=1. or ctrl.scenery[0].position.z!=0.:failures+=1; print("Failed ","if ctrl.main_curtain_position!=1. or ctrl.scenery[0].position.z!=0.")
	ctrl.set_curtain(false)
	ctrl._curtain_frame(7.2)
	ctrl.set_fader(1,1.121)
	ctrl.set_fader(2,-1.7)
	ctrl.set_fader(3,2.28)
	if not ctrl.customized or absf(ctrl.fader_value(1)-1.121)>.001:failures+=1; print("Failed ","if not ctrl.customized or absf(ctrl.fader_value(1)-1.121)>.001")
	if ctrl.fader_value(2)!=0 or absf(ctrl.fader_value(3)-1.32)>.001:failures+=1; print("Failed ","if ctrl.fader_value(2)!=0 or absf(ctrl.fader_value(3)-1.32)>.001")
	var last:Vector3=ctrl.rig.mounts[0].last
	for i in [1,2,3,0]:
		ctrl.set_focus(i)
		ctrl._process(.16)
		if ctrl.focus_mix[i]>.1 or ctrl.focus_mix[i]<=.0:failures+=1; print("Failed ","if ctrl.focus_mix[i]>.1 or ctrl.focus_mix[i]<=.0")
		ctrl._process(2.1)
		if not is_equal_approx(ctrl.focus_mix[i],1.):failures+=1; print("Failed ","if not is_equal_approx(ctrl.focus_mix[i],1.)")
		var target:Vector3=ctrl.rig.mounts[0].last
		if target.distance_to(last)<.5 or ctrl.current_focus!=i:failures+=1; print("Failed ","if target.distance_to(last)<.5 or ctrl.current_focus!=i")
		last=target
	var test:=[2,3,1,4,0]
	for cue in test:
		b.set_meta("lights",.711)
		ctrl.set_scene(cue)
		for j in range(87):ctrl._process(1.0/60)
		var light=ctrl.circuits[0]
		var beam=ctrl.circuits[ctrl.house_lights]
		for circuit in [light,beam]:
			var expected=circuit[1]*ctrl.PRESETS[cue][circuit[2]]*.711
			if absf(circuit[0][0].light_energy-expected)>.005:failures+=1; print("Failed ","if absf(circuit[0][0].light_energy-expected)>.005")
		if ctrl.customized:failures+=1; print("Failed ","if ctrl.customized")
		if cue==4:
			if ctrl.stage_image.get_shader_parameter("output_level")>.001:failures+=1; print("Failed ","if ctrl.stage_image.get_shader_parameter(\"output_level\")>.001")
			if ctrl.guide_light.emission_energy_multiplier<.01:failures+=1; print("Failed ","if ctrl.guide_light.emission_energy_multiplier<.01")
			for point in ctrl.rig.mounts:
				if point.light.light_energy>.001:failures+=1; print("Failed ","if point.light.light_energy>.001")
		if ctrl.proxies[cue].emission_energy_multiplier<2:failures+=1; print("Failed ","if ctrl.proxies[cue].emission_energy_multiplier<2")
		history.append([light[0][0].light_energy,beam[0][0].light_energy,ctrl.knobs[0].position.z])
	print("Unique seats ",seats.size(),", cue house, stage, fader values ",history)

func _test():
	if not route_only:
		var b=Build.new()
		root.add_child(b)
		var size=Interior.size("keynote")
		b.init(size.x,size.z,size.y)
		Interior.build(b,"keynote")
		b.finish()
		_check_cues(b)
	if galleries:
		_gallery_routes()
	else:
		_default_routes()
	await _run_walkers()

# Exercise both sides of every box terrace, including both transitions on
# the short outer stairs. Start some runs at a turn as a handset refresh can
# land between the inner rail and the actual centreline of the flight.
func _gallery_routes():
	for row in [51,52,53,54,65,66,67,68,69,70,71,72]:
		var s:=P.box_side(row)
		var tier:=P.box_tier(row)
		var turn:=P.BOX_TURN if tier==1 else P.box_turn(tier)
		var x:=P.BOX_WALL*s
		for seat in [1,P.BOX_COUNT/2,P.BOX_COUNT]:
			var id:="seat_%d_%d"%[row,seat]
			Stations[id]=P.seat_target(row,seat)
			_add(P.OUT,id)
			_add(Stations[id],"exit")
			if row%2==0 and seat==1:
				var floor:=P._side_y(tier,x,turn)
				_add(Vector3(x,floor,turn),id)
				_add(Vector3(s*28.0289,P._side_y(tier,28.0289,turn-.526),turn-.526),id)
				_add(Stations[id],"seat_%d_%d"%[row-1,seat])
				_add(Stations["seat_%d_%d"%[row-1,seat]],id)

func _default_routes():
	for start in Stations:
		for dest in Stations:
			if start!=dest:_add(Stations[start],dest)
	for z:float in [-39.917,-47.49,-35.55]:
		for dest in ["stage_left","stage_right","exit"]:
			_add(Vector3(0,P.STAGE,z),dest)
	for address in [[1,1],[2,54],[33,18],[33,19],[36,49],[37,1],[37,19],[37,24],[37,35],[37,70],[42,23],[50,70],[51,1],[52,1],[52,14],[53,8],[54,1],[54,14],[51,28],[52,28],[55,1],[55,43],[64,70],[65,1],[66,28],[67,8],[68,1],[70,14],[71,1],[72,28]]:
		var id:="seat_%d_%d"%address
		Stations[id]=P.seat_target(address[0],address[1])
		_add(P.OUT,id)
		_add(P.BOOTH,id)
		_add(Stations[id],"exit")
	for s:float in [-1.0,1.0]:
		for x:float in [6.711,18.195,25.5,32.27]:
			var z=P.FRONT+12.5*P.PITCH-P.sag(x)
			for dest in ["booth","stage","exit"]:
				_add(Vector3(s*x,P.floor_y(x,z),z),dest)
			if x>24:continue
			z=P.FIRST+5.5*P.PITCH-P.sag(x)
			for dest in ["booth","stage","exit"]:
				_add(Vector3(s*x,P.floor_y(x,z,true),z),dest)
		_add(Vector3(s*(P.REST_FROM+.761),(P.DECK+P.UPPER)*.5,P.WALK),"exit")
		_add(Vector3(s*(P.REST_FROM+.761),(P.DECK+P.UPPER)*.5,P.WALK),"balcony")

func _run_walkers():
	if route_only:
		if "seats" in OS.get_cmdline_user_args():
			for row in range(1,P.ROWS_TOTAL+1):
				for n in range(1,P.seat_count(row)+1):
					var id:="seat_%d_%d"%[row,n]
					Stations[id]=P.seat_target(row,n)
					_add(P.OUT,id)
		_test_map()
		return
	for i in 3:await physics_frame
	var refresh:=5 if rapid else 17
	var dt:=STEP if rapid else (1./60.)
	var frame=0
	while not walkers.is_empty():
		await physics_frame
		for w in walkers.duplicate():
			var man=w.man
			var d=man.position.distance_to(w.goal)
			if d<.165:
				walkers.erase(w)
				man.queue_free()
				checked+=1
				continue
			if frame%refresh==0:
				w.route=P.auditorium(man.position,w.tag)
				var remaining=0.
				for j in range(1,w.route.size()):remaining+=w.route[j-1].distance_to(w.route[j])
				if remaining<w.best-.13:
					w.wait=0
					w.best=remaining
				else:w.wait+=1
			if w.wait>8 or frame>3800:
				print("BLOCKED ",w.start," -> ",w.tag," at ",man.position," now aims for ",w.route.slice(0,4))
				for j in man.get_slide_collision_count():
					var hit=man.get_slide_collision(j)
					var obj=hit.get_collider_shape()
					if hit.get_normal().y<.7 and obj is CollisionShape3D:
						print("    contact ",hit.get_position()," normal ",hit.get_normal()," body centre ",obj.global_position," size ",obj.shape.size if obj.shape is BoxShape3D else obj.shape)
						break
				walkers.erase(w)
				man.queue_free()
				failures+=1
				continue
			var velocity=Vector3.ZERO
			while not w.route.is_empty():
				var step:Vector3=w.route[0]-man.position
				step.y=0.
				if step.length()<.043:
					w.route.pop_front()
					continue
				velocity=step.normalized()*minf(4.37,step.length()*.986/dt)
				break
			velocity.y=man.velocity.y-19.*dt
			man.velocity=velocity
			man.move_and_slide()
		frame+=1
	print("Routes completed ",checked,", failures ",failures)
	quit(failures)

func _test_map():
	# Replay handset refreshes using the full route, including the two
	# ends of every flight. This cheap sweep catches a reversal or oscillation
	# before the more expensive test walks physical character controllers.
	for w in walkers:
		var position:Vector3=w.start
		var pass_route:=false
		var route:=[]
		for i in 300:
			route=P.auditorium(position,w.tag)
			var distance:=1.2236
			for point:Vector3 in route:
				var d:=position.distance_to(point)
				if d>distance:
					position=position.move_toward(point,distance)
					break
				distance-=d
				position=point
			if position.distance_to(w.goal)<.166:
				checked+=1
				pass_route=true
				break
		if not pass_route:
			failures+=1
			if failures<=9:print("Route reversed ",w.start," -> ",w.tag," at ",position," aims for ",route.slice(0,4))
	print("Handset routes ",checked,", failures ",failures)
	quit(failures)
