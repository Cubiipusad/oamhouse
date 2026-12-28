extends Node3D
## A shared rest-pose contract keeps network traffic independent of the meshes.
## Place the root at floor height facing -Z. Seated origins are on the floor at
## the chair, where player.resting is measured. Animations use no global clock.

const Fold=preload("res://rooms/wardrobe_fold.gd")
const LABELS=["Pearl","Graphite","Celadon","Champagne","Cascade","Mantle","Sash"]
const FIRST=4
const SURFACE=preload("res://rooms/wardrobe_tailoring.gdshader")
const MODELS=[
	preload("res://art/identity/look_0.res"),preload("res://art/identity/look_1.res"),
	preload("res://art/identity/look_2.res"),preload("res://art/identity/look_3.res"),
	preload("res://art/identity/fold_0.res"),preload("res://art/identity/fold_1.res"),
	preload("res://art/identity/fold_2.res")
]
const SEAT_SCALE=[.752,.668,.686,.618]
const KEEL_Y=[.759,.681,.747,.679]
var selection=-1
var rig:Skeleton3D
var figure:MeshInstance3D
var material:ShaderMaterial
var bone={}
var rest_position=[]
var clock=0.
var rolling=0.
var steering=0.
var forward=0.
var lateral=0.
var amount=0.
var sit=0.
var spring=0.
var wave_left=0.
var attentive=0.
var initialized=false
var layers=1
var feet:MeshInstance3D
var lean=0.
var glance=0.
var viewing=false
var folded

func fit(which:int,mask:int=1):
	if not rig:
		rig=Skeleton3D.new()
		rig.name="Assembly"
		add_child(rig)
		figure=MeshInstance3D.new()
		figure.name="Shell"
		figure.skeleton=NodePath("..")
		material=ShaderMaterial.new()
		material.shader=SURFACE
		figure.material_override=material
		figure.extra_cull_margin=.65
		rig.add_child(figure)
		feet=MeshInstance3D.new()
		feet.name="Contact"
		var mark=QuadMesh.new()
		mark.size=Vector2(1.264,1.15)
		feet.mesh=mark
		feet.rotation.x=-PI*.5
		feet.position.y=.019
		var shadow=ShaderMaterial.new()
		shadow.shader=preload("res://rooms/wardrobe_contact.gdshader")
		feet.material_override=shadow
		feet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(feet)
		clock=fposmod(get_instance_id()*.1321,4.1)
	var index=clampi(which,0,MODELS.size()-1)
	if index==selection and layers==mask:return self
	layers=mask
	# The jewel alone uses the private head layer. The shader adjusts only
	# the wearer’s view of the jacket when looking down.
	figure.layers=1 if index>=FIRST and mask==(1<<17) else mask
	feet.layers=figure.layers
	selection=index
	feet.material_override.set_shader_parameter("rolling",index==1)
	feet.material_override.set_shader_parameter("walking",index>=FIRST)
	initialized=false
	if folded:
		folded.jewel.visible=false
		folded.jewel.skin=null
	var mesh=MODELS[index]
	var table=mesh.get_meta("rig")
	bone.clear()
	rest_position.clear()
	rig.clear_bones()
	for row in table:
		var i=rig.add_bone(row[0])
		bone[row[0]]=i
		var origin=row[2]
		if row[1]>=0:
			rig.set_bone_parent(i,row[1])
			origin-=table[row[1]][2]
		rest_position.append(origin)
		rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,origin))
	rig.reset_bone_poses()
	figure.mesh=mesh
	figure.skin=rig.create_skin_from_rest_transforms()
	if index>=FIRST:
		material.shader=Fold.FABRIC
		if not folded:folded=Fold.new()
		folded.prepare(self)
	else:material.shader=SURFACE
	return self

func _rot(key,rx,ry=0.,rz=0.):
	rig.set_bone_pose_rotation(bone[key],Quaternion.from_euler(Vector3(rx,ry,rz)))

func _move(key,offset):
	var i=bone[key]
	rig.set_bone_pose_position(i,rest_position[i]+offset)

func _size(key,scale:Vector3):
	rig.set_bone_pose_scale(bone[key],scale)

func wave():
	wave_left=2.13

func preview(delta:float,index:int,active:bool):
	# Preserve the plinth's local transform. A preview is an actual moving
	# mechanism, with the same articulated parts as the playable version.
	if selection!=index:fit(index)
	viewing=true
	feet.visible=false
	rotation.y=PI+.134*sin(clock*.761)+(.351*sin(clock*.987) if active else 0.)
	if index>=FIRST:
		scale=Vector3.ONE*.733
		position.y=1.276
		_animate(delta,Vector3.ZERO,false,false)
		return
	var span=[1.087,1.746,1.19,1.145][index]
	var factor=(1.259 if index==1 else .941)/span
	scale=Vector3.ONE*factor
	position.y=(1.291 if index==1 else 1.517)-([.759,0.,.747,.679][index]*factor)
	_animate(delta,Vector3.ZERO,false,false)

func pose(dt:float,feet_world:Vector3,yaw:float,pitch:float,velocity:Vector3,seated:bool,airborne:bool=false,eye_turn:float=0.):
	if not rig:fit(0)
	global_transform=Transform3D(Basis(Vector3.UP,yaw),feet_world)
	feet.visible=not airborne
	feet.position.y=.464 if seated and selection<FIRST else .019
	feet.scale=Vector3(.338,.31,1.) if seated and selection<FIRST else Vector3.ONE
	feet.position.z=-.321 if seated and selection>=FIRST else 0.
	lean=lerpf(lean,clampf(pitch,-.981,.953),1.-exp(-11.4*dt))
	glance=lerpf(glance,clampf(eye_turn,-.93,.93),1.-exp(-12.5*dt))
	_animate(dt,global_basis.inverse()*velocity,seated,airborne)

func _animate(dt:float,motion:Vector3,seated:bool,airborne:bool):
	var progress=1.-exp(-10.964*dt) if initialized else 1.
	var speed=Vector2(motion.x,motion.z).length()
	var stopped=seated or viewing
	forward=lerpf(forward,0. if stopped else clampf(-motion.z/5.6,-1.,1.),progress)
	lateral=lerpf(lateral,0. if stopped else clampf(motion.x/5.6,-1.,1.),progress)
	amount=lerpf(amount,0. if stopped else clampf(speed/5.6,0.,1.),progress)
	sit=lerpf(sit,float(seated),progress)
	spring=lerpf(spring,float(airborne and not seated),progress)
	wave_left=maxf(0.,wave_left-dt)
	attentive=lerpf(attentive,smoothstep(.05,.49,wave_left),1.-exp(-7.87*dt))
	clock+=dt
	initialized=true
	if selection>=FIRST:
		folded.animate(dt,motion)
		return
	var t=clock
	var phase=sin(10.7*t)*attentive
	var floating=sin(t*2.176)+.236*sin(t*.989)
	var gaze=sin(t*1.03)+.232*sin(t*2.81)
	var q=fposmod(t,4.147)
	var blink=clampf(absf(q-2.81)/.134,.11,1.)
	if q<1.:blink=clampf(absf(q-.205)/.094,.149,1.)
	var unit=lerpf(1.,SEAT_SCALE[selection],sit)
	_size("Root",Vector3.ONE*unit)
	var perch=.471 if selection==1 else .556
	var seat_offset=(perch-SEAT_SCALE[selection]*KEEL_Y[selection])*sit
	_move("Root",Vector3(0,seat_offset,.029*sit))
	var roll=-.197*lateral+.056*phase+.013*gaze
	var pitch=-.133*forward-.065*spring
	var bob=.021*floating+.027*attentive+.019*spring
	if selection==1:
		bob=.006*floating+.021*attentive+.014*spring
		roll*=.48
		pitch*=.589
	_move("Chassis",Vector3(.012*gaze,bob,0))
	_rot("Chassis",pitch,.045*gaze,roll)
	_rot("Crown",.36*lean+.039*floating+.086*phase,-.048*gaze-.114*lateral,.026*floating)
	material.set_shader_parameter("active",attentive)
	match selection:
		0:
			# The optic and the whole crown are independent gimbals.
			_move("Focus",Vector3(.012*gaze,.011*sin(1.512*t)+.011*lean,0))
			var aperture=1.+.051*floating+.134*attentive-.049*amount
			_size("Spark1",Vector3(aperture,aperture,1.))
			_rot("Spark1",0.,0.,.07*gaze)
			_rot("Drive",0.,t*(.547+amount),0.)
			for side in [-1,1]:
				var s=str(side)
				_rot("Fin"+s,.07*floating+.23*amount,0.,side*(.049*gaze-.061*attentive)+.23*phase)
				_rot("Petal"+s,-.142*forward-.117*spring,.117*side*amount,side*(.071*floating+.128*amount-.117*sit)+(.517*attentive+.329*phase if side>0 else 0.))
		1:
			# The wheel spins under a sprung saddle. Both fork and wheel
			# telescope into the casing when lowered onto a theatre chair.
			var travel=-1. if motion.z>.13 else 1.
			var turn=atan2(-lateral*travel,maxf(.001,absf(forward)))*smoothstep(.018,.31,amount)
			steering=lerp_angle(steering,turn,progress)
			rolling=fposmod(rolling-dt*travel*speed/.29,TAU)
			_rot("Drive",rolling,steering)
			_rot("Keel",0.,steering)
			_move("Drive",Vector3(0,.533*sit,0))
			_size("Drive",Vector3.ONE*(1.-.787*sit))
			_move("Keel",Vector3(0,.11*sit,0))
			_size("Keel",Vector3(1.,1.-.772*sit,1.))
			_move("Focus",Vector3(.019*gaze,.018*lean+.009*attentive,0))
			for side in [-1,1]:
				var s=str(side)
				_size("Spark"+s,Vector3(1.+.126*attentive,blink*(1.+.113*phase*side),1.))
				_rot("Spark"+s,0.,0.,-side*.18*attentive)
				_rot("Tip"+s,.109*amount+.059*gaze,0.,.06*side+.16*phase)
				_rot("Petal"+s,.056*amount,0.,.147*side*attentive)
		2:
			_rot("Crown",.114*lean+.016*floating,.014*gaze,.025*phase)
			_move("Focus",Vector3(.008*gaze,.013*lean+.008*phase,0))
			for side in [-1,1]:
				var s=str(side)
				_size("Spark"+s,Vector3(1.+.056*phase,blink*(1.+.214*attentive),1.))
				_rot("Fin"+s,.135*amount+.036*phase,0.,-.143*side*gaze+.226*phase+.211*side*sit)
				_rot("Tip"+s,.075*amount,.046*phase,.127*side*sin(2.79*t-.117*side)-.121*phase)
				_rot("Petal"+s,-.295*forward,0.,side*(.07*floating+.194*amount+.156*spring-.156*sit)+(.713*attentive+.26*phase if side>0 else 0.))
			_rot("Keel",.127*floating,0.,.139*gaze)
			_move("Drive",Vector3(.018*gaze,.016*floating,0))
		3:
			_rot("Crown",.127*lean,.025*gaze,.018*floating)
			_rot("Halo",.11*floating,.063*gaze,.08*attentive)
			_rot("Drive",.25*sin(t*1.227)+.35*phase,0.,0.)
			_rot("Gimbal",-.385*cos(t*.904)-.37*phase-.22*amount,0.,0.)
			_rot("Focus",0.,0.,.468*t)
			_size("Spark1",Vector3.ONE*(1.+.094*floating+.178*attentive))
			_rot("Keel",.08*floating,0.,.094*gaze)
