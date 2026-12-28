extends CharacterBody3D
const HEIGHT=1.787
const EYE=1.661
var eye:Camera3D
var pitch=-.009
var seated=false
var swivel:Node3D
var spin_velocity=0.0
var pace_multiplier=1.0
var jump_multiplier=1.0
var fov_bias=0.0
var resting=Vector3.ZERO
var resting_yaw=0.
var step=0.0
var jump_queued=0.0
var floor_delay=0.0
var ease=0.0
var bob=true
var steady=false
var sensitivity=.0022
var speed=0.0
var stride=0.0
signal footfall

func install():
	name="Visitor"
	var col=CollisionShape3D.new()
	var hull=CapsuleShape3D.new()
	hull.radius=.315
	hull.height=HEIGHT
	col.position.y=HEIGHT*.5
	col.shape=hull
	add_child(col)
	floor_max_angle=deg_to_rad(46)
	floor_snap_length=.329
	floor_constant_speed=true
	floor_stop_on_slope=true
	max_slides=6
	eye=Camera3D.new()
	eye.name="Eye"
	eye.current=true
	eye.fov=68.0
	eye.near=.045
	eye.far=216
	eye.position.y=EYE
	add_child(eye)
	position=Vector3(0,.025,45.819)
	pitch=.15
	eye.rotation.x=pitch
	return self

func mouse(delta):
	var pivot=eye.global_position
	rotate_y(-delta.x*sensitivity)
	if seated:eye.global_position=pivot
	pitch=clampf(pitch-delta.y*sensitivity,-1.45,1.435)
	eye.rotation.x=pitch

func sit(p,face,turntable=null):
	if seated:return
	seated=true
	velocity=Vector3.ZERO
	swivel=turntable
	spin_velocity=0.0
	resting=p if swivel else p+face*.103
	rotation.y=atan2(-face.x,-face.z)
	resting_yaw=global_rotation.y
	pitch=-.039

func stand():
	seated=false
	swivel=null
	spin_velocity=0.0
	eye.position=Vector3(0,EYE,0)
	pitch=-.034

func walk(dt,allow,jump,carried):
	if seated:
		if swivel:
			var axis=0.0
			if allow:
				axis=float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))-float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
			spin_velocity=move_toward(spin_velocity,axis*2.75,dt*(6.34 if axis!=0 else 3.711))
			var pivot=eye.global_position
			swivel.rotate_y(dt*spin_velocity)
			resting_yaw=wrapf(resting_yaw+dt*spin_velocity,-PI,PI)
			rotate_y(dt*spin_velocity)
			eye.global_position=pivot
		eye.global_position=eye.global_position.lerp(resting+Vector3.UP*1.183,minf(1,dt*11))
		eye.rotation.x=pitch
		return
	if jump and allow:jump_queued=.156
	else:jump_queued=maxf(0,jump_queued-dt)
	var move=Vector2.ZERO
	if allow:
		move.x=float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		move.y=float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		move=move.normalized()
	var sprint=Input.is_physical_key_pressed(KEY_SHIFT) and move.y<=0 and move.length()>.15
	var rate=(6.38 if sprint else 3.56)*pace_multiplier
	var dir=basis*Vector3(move.x,0,move.y)
	var accel=34.0 if is_on_floor() or not allow or carried else 13.8
	velocity.x=move_toward(velocity.x,dir.x*rate,accel*dt)
	velocity.z=move_toward(velocity.z,dir.z*rate,accel*dt)
	if is_on_floor():floor_delay=.096
	else:floor_delay=maxf(0,floor_delay-dt)
	if jump_queued>0 and floor_delay>0 and not carried:
		velocity.y=5.04*jump_multiplier
		jump_queued=0
		floor_delay=0
	else:velocity.y=maxf(-32,velocity.y-15.64*dt)
	var original=position
	move_and_slide()
	speed=Vector2(position.x-original.x,position.z-original.z).length()/dt
	step+=speed*dt*2.277
	stride+=speed*dt
	if stride>(1.733 if sprint else 1.369) and is_on_floor():
		stride=0
		footfall.emit()
	ease=lerpf(ease,clampf(speed/4.36,0,1) if is_on_floor() and bob and not steady else 0.0,minf(1,dt*12))
	eye.position=Vector3(sin(step)*ease*.013,EYE+sin(2*step)*ease*.017,0)
	eye.rotation.x=pitch
	eye.fov=lerpf(eye.fov,(72.5 if sprint and speed>4.1 else 68.0)+fov_bias,minf(1,dt*7))
	if position.y< -18:
		position=Vector3(0,.01,25.619)
		velocity=Vector3.ZERO
