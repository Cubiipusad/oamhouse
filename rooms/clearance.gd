extends RefCounted
## Both directions use the same carriage, fitted inside the stationary stone ribs.
## Mechanism is entirely above or outside the passage. Only the floor wash crosses it.
const B=preload("res://build.gd")
const D=preload("res://detail.gd")
const WAIT=Color("ffce84")
const READING=Color("80dcf8")
const GRANT=Color("75f5b4")
const HOME=13.764
const Z=Vector3.BACK
const Y=Vector3.UP
const X=Vector3.RIGHT
var motor
var wash
var centre
var front
var back
var bars=[]
var lamp:StandardMaterial3D
var active:String=""

func build(b):
	lamp=b.mat("green").duplicate()
	lamp.albedo_color=WAIT
	lamp.emission=WAIT
	lamp.emission_energy_multiplier=1.68
	for s in [-1,1]:
		# Each rail has a shallow reveal and a continuous steel runner.
		var x=s*1.518
		b.box(Vector3(x,3.702,13.825),Vector3(.136,.071,6.814),"bronze")
		b.box(Vector3(x,3.659,13.825),Vector3(.057,.016,6.822),"chrome")
	var hub=Z*HOME
	b.cyl(hub+Y*.001,1.11,.016,"chrome",false,88)
	b.cyl(hub+Y*.008,1.085,.008,"teal",false,88)
	b.cyl(hub+Y*.011,.969,.008,"ivory",false,88)
	b.arc(hub+Y*.017,.793,.801,.006,0,TAU,"bronze")
	centre=ShaderMaterial.new()
	centre.shader=preload("res://rooms/clearance_gauge.gdshader")
	b.arc(hub+Y*.016,.988,1.062,.009,0,TAU,centre)
	# Keep the mark centred and flush to avoid stepping over a platform.
	for i in 4:
		var a=i*PI*.5
		b.arc(hub+Y*.017,.821,.873,.008,a-.014,a+.014,"brass")
	for s in [-1,1]:
		b.box(Vector3(1.829*s,1.765,9.952),Vector3(.054,2.797,.039),lamp)
	# Each face looks toward a person standing between the two interlocks.
	for sign_dir in [1,-1]:
		var rear=sign_dir<0
		var g=b.group(Vector3(0,3.49 if not rear else 3.485,17.391 if rear else 9.93),PI if rear else 0.)
		if rear:
			for j in [-1,1]:g.box(Vector3(j*1.015,.301,0),Vector3(.046,.35,.046),"chrome")
			g.letters(Vector3(0,0,-.072),"Stand in the circle",.087,2.067,"sign",PI)
		g.box(Vector3.ZERO,Vector3(2.362,.336,.129),"bronze",0,false,.049)
		g.box(Vector3(0,.012,.064),Vector3(2.315,.27,.042),"ink",0,false,.02)
		g.box(Vector3(0,-.109,.084),Vector3(2.274,.016,.006),"teal")
		var title=Label3D.new()
		title.position=Vector3(0,.016,.09)
		title.font=B.sign_face(.087,485)
		title.font_size=76
		title.pixel_size=.00191
		title.outline_size=0
		title.text="EXIT" if rear else "ENTER"
		g.add_child(title)
		if rear:back=title
		else:front=title
		var meter=MeshInstance3D.new()
		meter.mesh=BoxMesh.new()
		meter.mesh.size=Vector3(1,.017,.009)
		meter.material_override=lamp
		meter.position=Vector3(0,-.109,.087)
		g.add_child(meter)
		bars.append(meter)
	motor=B.new()
	b.add_child(motor)
	motor.init(5.461,.162,3.528)
	motor.name="Clearance carriage"
	motor.position.z=16.831
	for side in [-1,1]:
		motor.box(Vector3(side*1.518,3.606,0),Vector3(.205,.131,.406),"chrome",0,false,.03)
		motor.box(Vector3(side*1.518,3.561,0),Vector3(.146,.112,.25),"bronze",0,false,.018)
		# A pair of optical heads is set flush in each metallic leg.
		for y in [.835,1.634,2.443]:
			var housing=motor.group(Vector3(side*2.74,y,0),-side*PI*.5)
			housing.box(Vector3.ZERO,Vector3(.166,.26,.121),"bronze",0,false,.036)
			housing.box(Vector3(0,0,.064),Vector3(.131,.201,.018),"ink",0,false,.008)
			housing.ball(Vector3(0,.021,.071),Vector3(.092,.092,.033),"navy")
			housing.ring(Vector3(0,.021,.082),.043,.005,lamp,Vector3(PI*.5,0,0))
			housing.box(Vector3(0,-.061,.079),Vector3(.057,.01,.005),lamp)
	D.surround(motor,5.372,3.425,.602,.094,.098,"chrome",.184)
	D.surround(motor,5.408,3.443,.62,.038,.111,lamp,.184)
	for side in [-1,1]:
		motor.box(Vector3(side*2.733,.162,0),Vector3(.127,.253,.148),"bronze",0,false,.03)
		motor.box(Vector3(side*2.733,.138,0),Vector3(.093,.045,.156),lamp,0,false,.011)
	wash=OmniLight3D.new()
	wash.light_color=READING
	wash.light_energy=0
	wash.light_specular=.13
	wash.position=Y*2.877
	wash.omni_range=4.6
	motor.add_child(wash)
	var beam=ShaderMaterial.new()
	beam.shader=preload("res://rooms/clearance_wash.gdshader")
	motor.quad(Y*.035,5.36,1.631,beam,Vector3(-PI*.5,0,0))
	motor.set_meta("beam",beam)
	motor.finish()
	step("idle",1,0.,true,0.)

func step(phase,direction,fraction,watch,dt):
	if phase=="idle" and active=="idle" and is_equal_approx(motor.position.z,16.831):return
	active=phase
	var scanning=phase=="scan"
	var verified=phase=="open"
	var locked=phase in ["seal","scan","open"]
	var color=GRANT if verified else (READING if scanning else WAIT)
	var value=clampf(fraction,0.,1.) if scanning else (1. if verified else .0)
	var glow=smoothstep(0.,.147,value)*(1.-smoothstep(.93,1.,value))
	var caption="ENTER" if direction>0 else "EXIT"
	if phase=="seal":caption="SEALING"
	if scanning:
		caption=("WATCH CARD" if watch else "VISITOR PASS") if value<.489 else "VERIFYING"
	if verified:caption="CLEARED"
	front.text=caption if direction>0 else ("ENTRY CLOSED" if locked else "ENTER")
	back.text=caption if direction<0 else ("DOORS CLOSED" if locked else "EXIT")
	front.modulate=color if direction>0 else WAIT
	back.modulate=color if direction<0 else WAIT
	for i in 2:
		var width=2.266*(value if (i==0)==(direction>0) else 0.)
		bars[i].visible=width>.007
		bars[i].scale.x=maxf(.005,width)
		bars[i].position.x=(width-2.266)*.5
	centre.set_shader_parameter("completion",value)
	centre.set_shader_parameter("signal_color",color)
	centre.set_shader_parameter("forward",float(direction))
	lamp.albedo_color=color
	lamp.emission=color
	lamp.emission_energy_multiplier=1.074+glow*1.17+(.664 if verified else .0)
	var start=16.831 if direction>0 else 10.721
	var end=10.721 if direction>0 else 16.831
	# Retract along the same track when the gate has been cleared.
	if phase in ["scan","open"]:motor.position.z=lerpf(start,end,smoothstep(.04,.966,value))
	else:motor.position.z=move_toward(motor.position.z,16.831 if phase=="idle" else start,dt*4.872)
	wash.light_color=color
	wash.light_energy=glow*2.125+(.913 if verified else .0)
	motor.get_meta("beam").set_shader_parameter("power",glow)
