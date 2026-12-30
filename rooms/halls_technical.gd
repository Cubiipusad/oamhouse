extends Node3D
## Real house, stage, aisle and accent circuits. Cue recalls are multiplied by
## the same local power value used by the handset, even while fading.
const P=preload("res://rooms/halls_routes.gd")
const VELVET=preload("res://rooms/halls_velvet.gdshader")
const GRAPHICS=preload("res://rooms/halls_mix.gdshader")
const CUES := ["House lights", "Keynote", "Presentation", "Intermission", "Blackout"]
const FOCUS := ["Full stage", "Lectern", "Centre", "Wings"]
const VELVETS := ["Midnight","Claret","Evergreen","Champagne","Graphite"]
const VELVET_COLORS := ["153347","782538","194b42","dbba89","38383e"]
const GELS := ["Follow cue","Candlelight","White","Daylight","Azure","Orchid"]
const GEL_COLORS := ["ffe7c8","ffbe7d","fff5e7","d3eaff","7bc2ff","d6a2ff"]
const STAGINGS := ["Clear stage","Lectern","Panel","Interview"]
var velvet_index:=0
var gel_index:=0
var staging_index:=1
var scenery:Array[Node3D]=[]

func set_velvet(index:int):
	velvet_index=clampi(index,0,VELVETS.size()-1)
	var dye:=Color(VELVET_COLORS[velvet_index]).srgb_to_linear()
	for drape in drapes:
		drape.set_shader_parameter("velour",Vector3(dye.r,dye.g,dye.b))
	settled=false

func set_gel(index:int):
	gel_index=clampi(index,0,GELS.size()-1)
	settled=false

func set_staging(index:int):
	staging_index=clampi(index,0,STAGINGS.size()-1)
	if deck:deck.set_shader_parameter("staging",staging_index)
	for i in scenery.size():
		scenery[i].visible=i+1==staging_index
		for body in scenery[i].get_children():
			if body is StaticBody3D:
				body.collision_layer=1 if scenery[i].visible else 0
				body.collision_mask=body.collision_layer
	settled=false

const PRESETS := [
	[1.0, .88, .97, 1.0],
	[.196, 1.32, .458, .669],
	[.081, .219, .193, .573],
	[1.21, .433, 1.078, 1.04],
	[.0, .0, .0, .0]
]
const HUES := ["ffe7c8","fff4e2","c9e0ff","ffd491","ddecfc"]
var curtain_open:=true
var curtain_position:=1.0
var motor:=1.0
# Front fly, rear traverse and the speaker's carriage are independent.
# A carriage can cross the curtain line safely during a cue. The fly
# raises only enough to clear the rostrum, and then completes its move.
var main_curtain_open:=true
var main_curtain_position:=1.
var main_motor:=1.
const Track=preload("res://rooms/lectern_track.gd")
var travel:=Track.new()
var apron_forward:bool:
	get:return travel.depth==2
var apron_position:float:
	get:return clampf((travel.point.y-Track.HOME.y)/5.74,0.,1.)
var _remote_fly:=1.
var _remote_traverse:=1.
var fly:Array[MeshInstance3D]=[]
var battens:Array[CollisionShape3D]=[]
var splits:=Vector2.ZERO
var monitors:ShaderMaterial
var focus_mix:=Vector4(1.,0.,0.,0.)
var focus_start:=focus_mix
var focus_time:=1.
var mounted:=false
var drapes:Array[ShaderMaterial]=[]
var carriers:Array[CollisionShape3D]=[]
var current_cue:=0
var current_focus:=0
var customized:=false
var ambient_factor:float:
	get:return clampf(levels[0],.027,1.)
var faders:Array=[]
var rig
var guide_light:StandardMaterial3D
var readouts:Array[ShaderMaterial]=[]
var levels:=[1.0,.88,.97,1.0]
var house_lights:=0
var stage_lights:=0
var circuits: Array=[]
var lamps: Array=[]
var knobs:Array[Node3D]=[]
var proxies:Array[StandardMaterial3D]=[]
var optics:Array=[]
var deck:ShaderMaterial
var stage_image:ShaderMaterial
var legend:Label3D
var last_power:=-1.0
var colour:=Color(HUES[0])
var settled:=false

var doors:Array[AnimatableBody3D]=[]
var opening:=1.

func _leaf(door:AnimatableBody3D,room,centre:Vector3,size:Vector3,finish):
	var panel=MeshInstance3D.new()
	panel.mesh=room._cube()
	panel.material_override=room.mat(finish)
	panel.position=centre
	panel.scale=size
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(panel)


func _light_lock(room):
	# House cue parks the two acoustic leaves inside the lobby walls.
	# During a performance these act as a light lock with two-sided
	# presence detection. Never close with anyone on the threshold.
	for s:float in [-1.,1.]:
		var door:=AnimatableBody3D.new()
		door.sync_to_physics=false
		door.name="Foyer acoustic leaf"
		door.position=Vector3(s*6.859,P.DECK,33.057)
		add_child(door)
		doors.append(door)
		var shape:=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(4.512,4.418,.121)
		shape.position.y=2.209
		door.add_child(shape)
		_leaf(door,room,Vector3(0,2.22,0),Vector3(4.53,4.44,.112),"bronze")
		for q:float in [-1.,1.]:
			_leaf(door,room,Vector3(.0,2.217,q*.048),Vector3(4.425,4.293,.033),"#675d52")
			for i in 3:
				_leaf(door,room,Vector3((i-1)*1.461,2.27,q*.062),Vector3(1.435,4.096,.022),"leather")
			_leaf(door,room,Vector3(0,.18,q*.067),Vector3(4.452,.276,.029),"chrome")
			_leaf(door,room,Vector3(-s*1.837,1.733,q*.081),Vector3(.039,1.778,.045),"bronze")
			_leaf(door,room,Vector3(-s*1.791,1.733,q*.088),Vector3(.024,1.67,.014),guide_light)


func _door_frame(dt:float):
	if doors.is_empty():return
	var camera:=get_viewport().get_camera_3d()
	var park:=current_cue in [0,3] or not camera
	if camera and not park:
		var local:=to_local(camera.global_position)
		park=absf(local.x)<7.85 and absf(local.z-33.057)<8.46 and local.y<9.26
	var aim:=1. if park else .0
	if opening==aim:return
	opening=move_toward(opening,aim,dt*(1.11 if park else .673))
	var distance:=lerpf(2.265,6.859,smoothstep(.0,1.,opening))
	doors[0].position.x=-distance
	doors[1].position.x=distance


func set_focus(index:int):
	var target:=clampi(index,0,FOCUS.size()-1)
	if target==current_focus:return
	focus_start=focus_mix
	focus_time=0.
	current_focus=target
	if rig:rig.set_focus(current_focus)
	for screen:ShaderMaterial in readouts:screen.set_shader_parameter("focus",current_focus)
	settled=false

func set_fader(index:int, level:float):
	if index<0 or index>3:return
	faders[index]=clampf(level,0.,1.32)
	customized=faders!=PRESETS[current_cue]
	settled=false

func fader_value(index:int) -> float:
	return faders[clampi(index,0,3)] if faders.size()==4 else 0.

func set_curtain(open:bool):
	curtain_open=open

func set_main_curtain(open:bool):
	main_curtain_open=open

func set_apron(forward:bool):
	travel.aim(travel.target_x,2 if forward else 1)

func _place_cart():
	var p:Vector2=travel.point
	if deck:deck.set_shader_parameter("lectern_pos",p)
	for monitor:ShaderMaterial in readouts:monitor.set_shader_parameter("lectern_pos",p)
	if rig:rig.track_apron(p)
	if scenery.is_empty():return
	# The geometry, desk marker and collider share the same carriage.
	# Turn the public face gently toward the centre of the auditorium.
	var yaw:float=.12*(1.-p.x/Track.HOME.x)
	var root:=Vector3(p.x,P.STAGE,p.y)
	var swing:=Basis(Vector3.UP,yaw)
	scenery[0].transform=Transform3D(swing,root-swing*Vector3(Track.HOME.x,0,Track.HOME.y))

func follow_stage(data:PackedInt32Array,restoring:bool):
	var first:=not travel.linked
	travel.follow(data,restoring)
	_remote_fly=data[19]*.0001
	_remote_traverse=data[20]*.0001
	if first or restoring:
		_place_cart()
		main_motor=_remote_fly
		motor=_remote_traverse
		mounted=false
		_curtain_frame(.0)

func _motion(dt:float):
	var prior:Vector2=travel.point
	travel.advance(dt,main_curtain_position)
	if prior!=travel.point:_place_cart()
	if focus_time<1.:
		focus_time=minf(1.,focus_time+dt*.651)
		var mask:=Vector4.ZERO
		mask[current_focus]=1.
		focus_mix=focus_start.lerp(mask,smoothstep(.0,1.,focus_time))
		if deck:deck.set_shader_parameter("focus_mix",focus_mix)

func _fly_frame(dt:float):
	var aim:=1. if main_curtain_open else .0
	if travel.linked:aim=_remote_fly
	if staging_index==1 and travel.lift_needed():aim=maxf(aim,.259)
	var next:=move_toward(main_motor,aim,dt*(.196 if travel.linked else 1./6.35))
	var change:=main_motor!=next or not mounted
	main_motor=next
	if change:
		main_curtain_position=smoothstep(.0,1.,main_motor)
		for panel in fly:
			panel.visible=main_curtain_position<1.
			panel.material_override.set_shader_parameter("lift",main_curtain_position)
		for batten in battens:batten.position.y=10.326+19.84*main_curtain_position
		if deck:deck.set_shader_parameter("lift",main_curtain_position)
	# The two overlap seams are actor entrances, aligned to the gangways.
	# This lets someone come through a closed drop from either side.
	var q:=Vector2.ZERO
	var camera:=get_viewport().get_camera_3d() if main_curtain_position<.17 else null
	if camera:
		var local:=to_local(camera.global_position)
		if local.y<4.08 and absf(local.z+30.127)<1.64:
			q[0 if local.x<0. else 1]=1.-smoothstep(.757,1.65,absf(absf(local.x)-P.RISER))
	if not q.is_equal_approx(splits):
		splits=splits.move_toward(q,dt*4.26)
		for panel in fly:panel.material_override.set_shader_parameter("seams",splits)

func _curtain_frame(dt:float):
	if drapes.is_empty():return
	_fly_frame(dt)
	var aim:=1.0 if curtain_open else 0.0
	if travel.linked:aim=_remote_traverse
	motor=move_toward(motor,aim,dt*(.184 if travel.linked else 1./7.0))
	var at:=smoothstep(0.,1.,motor)
	if is_equal_approx(at,curtain_position) and mounted:return
	mounted=true
	curtain_position=at
	if deck:deck.set_shader_parameter("curtain",at)
	for material in drapes:material.set_shader_parameter("aperture",at)
	# Each contact follows a short chord rather than the whole width of
	# the curved curtain. Never leave an invisible barrier on the stage.
	for i in carriers.size():
		var shape:CollisionShape3D=carriers[i]
		var side:float=1. if i>=12 else -1.
		var low:=lerpf(-.047,17.422,at)
		var a:=lerpf(low,22.136,(i%12)/12.)
		var c:=lerpf(low,22.136,((i%12)+1)/12.)
		var mid:=(a+c)*.5
		shape.position=Vector3(side*mid,10.55,-37.733+1.932*pow(mid/22.65,2.0))
		shape.rotation.y=-side*atan2(2.*mid*1.932,22.65*22.65)
		shape.shape.size=Vector3(c-a+.015,18.70,.414+.222*at)

func _curtain(b):
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COUNT:=24*18
	const DROP:=52
	for y in DROP+1:
		for i in COUNT+1:
			var uv:=Vector2(float(i)/COUNT,float(y)/DROP)
			mesh.set_uv(uv)
			mesh.set_normal(Vector3.BACK)
			mesh.add_vertex(Vector3(uv.x,1.-uv.y,0))
	for y in DROP:
		for x in COUNT:
			var i:=x+y*(COUNT+1)
			for n in [i,i+1,i+2+COUNT,i+2+COUNT,i+1+COUNT,i]:mesh.add_index(n)
	var velvet:=mesh.commit()
	velvet.custom_aabb=AABB(Vector3(-23.11,1.,-38.34),Vector3(46.22,38.38,9.136))
	for index in 3:
		var x0:float=[-21.81,-P.RISER,P.RISER][index]
		var x1:float=[-P.RISER,P.RISER,21.81][index]
		var m:=ShaderMaterial.new()
		m.shader=VELVET
		m.set_shader_parameter("leg",3)
		m.set_shader_parameter("bounds",Vector2(x0,x1))
		drapes.append(m)
		var panel:=MeshInstance3D.new()
		panel.name="Grand drape %d"%index
		panel.mesh=velvet
		panel.material_override=m
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(panel)
		fly.append(panel)
		var batten:=CollisionShape3D.new()
		batten.shape=BoxShape3D.new()
		if index!=0:x0+=.724
		if index!=2:x1-=.724
		batten.shape.size=Vector3(x1-x0,18.29,.29)
		batten.position=Vector3((x0+x1)*.5,10.326,-30.127)
		b.shell.add_child(batten)
		battens.append(batten)
	for side:float in [-1.,1.]:
		var m:=ShaderMaterial.new()
		m.shader=VELVET
		m.set_shader_parameter("side",side)
		drapes.append(m)
		var cloth:=MeshInstance3D.new()
		cloth.name="Stage curtain %d"%int(side)
		cloth.mesh=velvet
		cloth.material_override=m
		cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloth)
		# Two stationary masking legs overlap in plan. Actors can still
		# enter the apron through a clear passage between the drapes.
		for leg in [1,2]:
			var trim:ShaderMaterial=m.duplicate()
			trim.set_shader_parameter("leg",leg)
			drapes.append(trim)
			var panel=MeshInstance3D.new()
			panel.name="Velour masking %d %d"%[side,leg]
			panel.mesh=velvet
			panel.material_override=trim
			panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(panel)
			var p:=Vector3(18.133*side,8.022,-34.074) if leg==1 else Vector3(20.447*side,8.022,-29.861)
			var q:=Vector3(22.081*side,8.022,-31.663) if leg==1 else Vector3(22.32*side,8.022,-30.01)
			b.collider((p+q)*.5,Vector3(.267,13.69,p.distance_to(q)),Vector3(0,atan2(q.x-p.x,q.z-p.z),0))
		for k in 12:
			var col:=CollisionShape3D.new()
			col.shape=BoxShape3D.new()
			b.shell.add_child(col)
			carriers.append(col)
	_curtain_frame(0.0)

func mount(room, start_stage:int, after_stage:int):
	name="Technical balcony"
	house_lights=start_stage
	stage_lights=after_stage
	room.add_child(self)
	room.set_meta("theatre",self)
	optics=room.get_meta("hall_optics",[])
	deck=room.get_meta("stage_finish",null)
	rig=room.get_meta("lanterns") if room.has_meta("lanterns") else null
	guide_light=room.get_meta("guide_light")
	_light_lock(room)
	_curtain(room)
	set_velvet(velvet_index)
	set_staging(staging_index)
	room.set_meta("console",P.BOOTH)
	for i in room.fixtures.size():
		var pair=room.fixtures[i]
		var role:=0 if i<start_stage else (1 if i<after_stage else 3)
		if pair[0].has_meta("crew"):role=3
		circuits.append([pair,pair[1],role,pair[0].light_color])
	for group in room.get_meta("hall_lamps"):
		lamps.append([group,group[1]])
	set_scene(0)

func set_scene(index:int):
	current_cue=clampi(index,0,CUES.size()-1)
	customized=false
	faders=PRESETS[current_cue].duplicate()
	if stage_image:stage_image.set_shader_parameter("house_cue",current_cue)
	if legend:legend.text=CUES[current_cue].to_upper()
	for m in readouts:m.set_shader_parameter("cue",current_cue)
	settled=false

func _process(dt:float):
	# The host may be in a different room while a guest works the stage.
	# Keep the carriage and the two curtains advancing even when culled.
	_motion(dt)
	if not is_visible_in_tree():
		if motor!=float(curtain_open) or main_motor!=float(main_curtain_open) or travel.state!=Track.State.DOCKED:
			_curtain_frame(dt)
		return
	_curtain_frame(dt)
	_door_frame(dt)
	var power:=float(get_parent().get_meta("lights",1.0))
	if rig:rig.follow(dt,levels[1]*power,colour)
	if settled and is_equal_approx(last_power,power):return
	settled=true
	last_power=power
	for i in 4:
		levels[i]=move_toward(levels[i],faders[i],dt*1.15)
		if levels[i]!=faders[i]:settled=false
	var hue:=Color(HUES[current_cue] if gel_index==0 else GEL_COLORS[gel_index])
	colour=colour.lerp(hue,minf(1.0,dt*4.9))
	if not colour.is_equal_approx(hue):settled=false
	else:colour=hue
	for channel in circuits:
		var pair=channel[0]
		pair[1]=channel[1]*levels[channel[2]]
		pair[0].light_energy=pair[1]*power
		if channel[2]==1:pair[0].light_color=channel[3].lerp(colour,.66)
	for item in lamps:
		var pair=item[0]
		pair[1]=item[1]*levels[2]
		pair[0].emission_energy_multiplier=pair[1]*power
	if guide_light:guide_light.emission_energy_multiplier=maxf(.039,guide_light.emission_energy_multiplier)
	for m in drapes:m.set_shader_parameter("wash",levels[1]*power)
	if stage_image:
		var projection:=.0 if current_cue==4 else clampf(.963*power,.0,1.15)
		stage_image.set_shader_parameter("output_level",projection)
	if monitors:monitors.set_shader_parameter("output_level",clampf(.86*power,.0,1.))
	var linear:=colour.srgb_to_linear()
	for m in optics:
		m.set_shader_parameter("dimmers",Vector4(levels[0],levels[1],levels[2],levels[3])*power)
		m.set_shader_parameter("lamp_colour",Vector3(linear.r,linear.g,linear.b))
	for m in readouts:
		m.set_shader_parameter("power",Vector4(levels[0],levels[1],levels[2],levels[3])*power)
	for i in knobs.size():
		knobs[i].position.z=29.036-.192*clampf(levels[i%4]/1.32,0,1)
	for i in proxies.size():
		proxies[i].emission_energy_multiplier=2.5 if i==current_cue else .2

func _key(b, p:Vector3, size:Vector3, m):
	var key:=MeshInstance3D.new()
	key.mesh=b._round(size,.006)
	key.material_override=b.mat(m)
	key.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	key.position=p
	add_child(key)
	return key

func make_controls(b,screen:ShaderMaterial):
	stage_image=screen
	# The central console is also a confidence monitor. It shares the
	# physical LED wall's material, so an externally published feed follows.
	for i in range(-1,2):
		var p:=Vector3(i*1.268,P.BOOTH.y+.78,28.708)
		var trim:float=0.055*i
		var g=b.group(p,-trim)
		g.box(Vector3(0,-.367,0),Vector3(.524,.743,.67),"bronze",0,true,.04)
		g.box(Vector3(0,-.003,0),Vector3(1.24,.095,.951),"ivory",0,false,.046)
		g.box(Vector3(0,.054,.044),Vector3(1.168,.033,.769),"ink",0,false,.016)
		g.box(Vector3(0,.216,-.311),Vector3(.064,.287,.105),"bronze")
		g.box(Vector3(0,.349,-.231),Vector3(1.033,.462,.055),"ink",0,false,.019)
		if i==0:
			g.quad(Vector3(0,.349,-.201),.718,.404,monitors)
		else:
			var meter:=ShaderMaterial.new()
			meter.shader=GRAPHICS
			meter.set_shader_parameter("plan",i==1)
			readouts.append(meter)
			g.quad(Vector3(0,.349,-.201),.981,.409,meter)
		g.root.terminals.append([g.xf.translated_local(Vector3(0,.349,-.201)),i+1,"console",Vector2(.718,.404) if i==0 else Vector2(.981,.409)])
		for j in 12:
			var v:=float(j-6)*.079+.038
			g.box(Vector3(v,.077,.229),Vector3(.009,.009,.249),"bronze")
			for k in 4:
				g.box(Vector3(v-.022,.077,.127+.072*k),Vector3(.014,.005,.005),"chrome")
			if i==0:
				knobs.append(_key(b,p+Vector3(v,.091,.271),Vector3(.048,.03,.034),"chrome"))
			else:
				g.box(Vector3(v,.089,.17+.042*sin(j*1.7)),Vector3(.048,.031,.036),"chrome",0,false,.006)
			for m in 2:
				var light=("#b8d8e2" if (j+m)%4==3 else "#66676a") if j%3 else "ivory"
				g.box(Vector3(v,.083,.002-.061*m),Vector3(.056,.017,.039),light,0,false,.008)
	for i in CUES.size():
		var face=b.mat("goldlight").duplicate()
		proxies.append(face)
		_key(b,Vector3((i-2)*.207,P.BOOTH.y+.867,28.578),Vector3(.185,.022,.065),face)
	legend=Label3D.new()
	legend.font=b.sign_face(.064)
	legend.font_size=86
	legend.pixel_size=.000387
	legend.outline_size=0
	legend.modulate=Color("ffebb9")
	legend.double_sided=false
	legend.position=Vector3(0,P.BOOTH.y+.924,28.508)
	add_child(legend)
