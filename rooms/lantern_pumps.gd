extends RefCounted
## Each dispense line has its own valve, glass, head and drip tray.
## The fourth handle is also the release for the two concealed side bays.
const Build=preload("res://build.gd")
const Pint=preload("res://rooms/lantern_pint.gdshader")
const Crystal=preload("res://rooms/lantern_crystal.gdshader")
const U=Vector3.UP
const F=Vector3.BACK
const DRAUGHTS=["Golden ale","Dry stout","Amber ale","Lantern Reserve"]
const LIVERY=["#835426","#282736","#6e2927","#154740"]
const TINT=["d68b28","4d2412","af460c","ca6b0f"]
const SECRET=3
const GLASS_Y=.046
const GLASS_Z=.142
const FULL=.965
var taps:Array=[]
var cabinets:Array=[]
var selected:=-1
var crystal:ShaderMaterial
var profile:CylinderMesh
var hollow:CylinderMesh
var elbow:ArrayMesh

func v(x,y,z):return Vector3(x,y,z)

func _mesh(mount,shape,material,point,extent):
	var mesh=MeshInstance3D.new()
	mesh.mesh=shape
	mesh.material_override=material
	mesh.position=point
	mesh.scale=extent
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(mesh)
	return mesh

func install(bar):
	crystal=ShaderMaterial.new()
	crystal.shader=Crystal
	profile=CylinderMesh.new()
	profile.top_radius=1.
	profile.bottom_radius=1.
	profile.height=1.
	profile.radial_segments=40
	profile.rings=21
	hollow=profile.duplicate()
	hollow.cap_top=false
	hollow.cap_bottom=false
	elbow=_spout_bend()
	for side in [-1,1]:
		# Face the pulls, nozzles and drip trays into the service aisle.
		# Keep the bank centres on the curve of the counter.
		var bank=bar.group(v(side*2.147,1.17,3.707),PI+.213*side)
		# Counter slab is a convex arc. Keep the rear lip and both
		# front corners of this tray entirely on the marble.
		bank.box(U*.015,v(1.407,.031,.509),"brass",0,false,.013)
		bank.box(v(0,.031,.034),v(1.367,.019,.411),"bronze",0,false,.009)
		bank.box(v(0,.041,.041),v(1.321,.004,.354),"#282e2e")
		for i in range(-27,28):
			bank.box(v(i*.024,.044,.041),v(.008,.004,.348),"chrome")
		# Keep Reserve at the original outside end after turning the bank.
		for i in [1,-1]:
			for yaw in [0.,PI]:
				var label=bank.group(v(i*.331,0,0),yaw)
				label.box(v(0,.033,.248),v(.53,.061,.031),"brass",0,false,.009)
				label.box(v(0,.034,.264),v(.511,.049,.014),"#174641",0,false,.006)
				label.letters(v(0,.034,.272),DRAUGHTS[taps.size()],.021,.469,"sign_light",0,.117)
			_pump(bank.group(v(i*.331,0,0)),taps.size())
		# Polished connecting pipe, recessed behind the two valve bodies.
		bank.beam(v(-.331,.366,-.16),v(.331,.366,-.16),.022,"brass")
		bank.beam(v(-.206,.366,-.16),v(.206,.366,-.16),.029,"chrome")
		bank.box(v(0,.388,-.142),v(.329,.119,.034),"brass",0,false,.009)
		bank.box(v(0,.388,-.123),v(.311,.1,.021),"#174641",0,false,.007)
		bank.letters(v(0,.39,-.112),"Draught",.026,.272,"sign_light",0,.137)

func _spout_bend():
	# A single radiused return from the horizontal stem to the nozzle.
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous=[]
	for j in 11:
		var a=j*PI/20.
		var centre=v(0,cos(a),sin(a))
		var row=[]
		for i in 21:
			var turn=TAU*i/20.
			var n=centre*sin(turn)+Vector3.RIGHT*cos(turn)
			row.append([centre*.044+n*.018,n])
			if j==0 or i==0:continue
			for pt in [previous[i-1],row[i],previous[i],previous[i-1],row[i-1],row[i]]:
				surface.set_normal(pt[1])
				surface.add_vertex(pt[0])
		previous=row
	surface.index()
	return surface.commit()

func _pump(tap,index):
	var finish=tap.mat(LIVERY[index]).duplicate()
	finish.roughness=.244
	finish.metallic=.142
	var base=tap.group(v(0,0,-.16))
	for step in [[.047,.074,.062,.037,"bronze"],[.083,.061,.035,.037,"brass"],
			[.117,.035,.028,.034,"chrome"],[.208,.029,.026,.157,"brass"],
			[.295,.029,.042,.021,"chrome"],[.335,.042,.041,.063,"brass"],
			[.389,.051,.044,.056,"brass"]]:
		base.cyl(U*step[0],step[1],step[3],step[4],false,26,step[2])
	for y in [.114,.279,.311,.396]:
		base.ring(U*y,.028 if y<.30 else .041,.004,"chrome")
	# Curved spout over the centre of the glass.
	base.beam(v(0,.352,.009),v(0,.352,.258),.018,"brass")
	base.beam(v(0,.352,.042),v(0,.352,.132),.023,"chrome")
	base._place(elbow,"brass",Basis.IDENTITY,v(0,.308,.258))
	tap.cyl(v(0,.302,GLASS_Z),.012,.027,"chrome",false,24,.019)
	# The link pivots in the brass yoke, independent of the spout.
	base.beam(v(-.065,.396,0),v(.065,.396,0),.031,"chrome")
	for s in [-1,1]:
		base.ball(v(s*.066,.396,0),v(.019,.047,.047),"brass")
	var handle=Build.new().init(.1,.1,.38)
	handle.name="Tap "+str(index+1)+" - "+DRAUGHTS[index]
	base.add_child(handle)
	handle.position=U*.396
	handle.cyl(U*.044,.019,.079,"chrome",false,20,.022)
	handle.cyl(U*.094,.031,.042,"brass",false,24,.022)
	handle.cyl(U*.166,.021,.123,finish,false,32,.034)
	handle.cyl(U*.235,.035,.019,"brass",false,32,.041)
	handle.ball(U*.267,v(.083,.083,.083),finish)
	handle.cyl(U*.302,.021,.012,"brass",false,22,.013)
	for y in [.122,.212]:handle.ring(U*y,.031 if y>.15 else .023,.003,"brass")
	# Each ceramic shield carries a different cast mark.
	handle.beam(v(0,.103,.018),v(0,.103,.035),.063,"brass")
	handle.beam(v(0,.103,.036),v(0,.103,.043),.057,finish)
	handle.ring(v(0,.103,.044),.052,.002,"sign_light",v(PI*.5,0,0))
	_badge(handle.group(v(0,.103,.046)),index)
	# Customers can still recognise the draught on the public face.
	var back=handle.group(v(0,.103,0),PI)
	back.beam(v(0,0,.018),v(0,0,.034),.059,"brass")
	back.beam(v(0,0,.035),v(0,0,.043),.052,finish)
	_badge(back.group(v(0,0,.046)),index)
	handle.finish()
	var glass=Node3D.new()
	tap.add_child(glass)
	glass.name="Pint"
	glass.position=v(0,GLASS_Y,GLASS_Z)
	var drink=ShaderMaterial.new()
	drink.shader=Pint
	drink.set_shader_parameter("tint",Color(TINT[index]))
	var liquid=_mesh(glass,profile,drink,U*.0905,v(.046,.163,.046))
	liquid.visible=false
	var stream=drink.duplicate()
	stream.set_shader_parameter("jet",true)
	var jet=_mesh(tap,profile,stream,v(0,.172,GLASS_Z),v(.007,.234,.007))
	jet.visible=false
	_mesh(glass,hollow,crystal,U*.088,v(.049,.176,.049))
	taps.append({"base":tap,"handle":handle,"glass":glass,"liquid":liquid,"jet":jet,
			"amount":0.,"valve":0.,"open":false,"head":.068,"pickup":0.,"unlatch":0.})

func _badge(face,i):
	var gold="sign_light"
	match i:
		0:
			face.beam(-U*.034,U*.034,.002,gold)
			for s in [-1,1]:
				for k in 3:
					face.ellipsoid(v(s*.011,k*.017-.016,0),v(.009,.023,.005),gold,v(0,0,-s*.74))
		1:
			for j in 3:
				face.ring(v((j-1)*.015,.0,0),.019,.002,gold,v(PI*.5,0,0))
		2:
			for j in 4:
				var a=PI*.5*j
				face.beam(v(.034*sin(a),.034*cos(a),0),v(.034*cos(a),-.034*sin(a),0),.002,gold)
			face.ball(Vector3.ZERO,v(.019,.019,.006),gold)
		3:
			# The brass lantern is the only external clue to the latch.
			face.ring(v(0,.028,0),.008,.002,gold,v(PI*.5,0,0))
			for s in [-1,1]:
				face.beam(v(s*.016,-.021,0),v(s*.021,.015,0),.002,gold)
				face.beam(v(s*.021,.015,0),v(0,.024,0),.002,gold)
				face.box(v(0,s*.019-.004,0),v(.046,.004,.004),gold)
			face.ball(v(0,-.005,0),v(.012,.025,.006),"!ffd89a")

func prompt(eye,watch:bool):
	selected=-1
	var nearest=.295
	var direction=-eye.global_basis.z
	for i in taps.size():
		var tap=taps[i]
		if tap.pickup>0. or tap.unlatch>0.:continue
		var centre=tap.base.global_position
		if eye.global_position.distance_squared_to(centre+U*.281)>3.78:continue
		# Aim anywhere from the pint to the handle. Keep the normal
		# drinks counter and the adjacent stools usable when looking away.
		for point in [tap.glass.global_position+U*.09,tap.handle.global_position,tap.handle.to_global(U*.254)]:
			var delta=point-eye.global_position
			if direction.dot(delta)<.137:continue
			var off_axis=delta.cross(direction).length()
			if off_axis<nearest:
				selected=i
				nearest=off_axis
	if selected<0:return ""
	var tap=taps[selected]
	var title=DRAUGHTS[selected]
	if tap.open:return "Pause pour    /    "+title
	if tap.amount>=FULL:return "Take pint    /    "+title
	if tap.amount>0.:return "Continue pouring    /    "+title
	if selected==SECRET and watch:return "Pull handle    /    "+title
	return "Pull a pint    /    "+title

func pull(watch:bool):
	if selected<0:return ""
	var tap=taps[selected]
	if tap.pickup>0. or tap.unlatch>0.:return ""
	if tap.amount>=FULL:
		tap.pickup=.001
		return DRAUGHTS[selected]+"    ·    Served"
	if selected==SECRET and watch and tap.amount==0.:
		tap.unlatch=.001
		return "Both cabinet passages released    ·    24 s"
	tap.open=not tap.open
	return ""

func tick(dt:float,watch:bool):
	for tap in taps:
		if tap.pickup>0.:
			tap.pickup+=dt
			var a=smoothstep(.0,.48,tap.pickup)
			tap.glass.position=v(0,GLASS_Y+.118*a,GLASS_Z+.235*a*a)
			if tap.pickup>.48:
				tap.liquid.visible=false
				tap.amount=0.
				tap.glass.position=v(0,GLASS_Y-.187*(1.-smoothstep(.48,1.1,tap.pickup)),GLASS_Z)
			if tap.pickup>1.1:tap.pickup=0.
			continue
		var release:bool=tap.unlatch>0.
		if release:
			var time=tap.unlatch
			tap.unlatch+=dt
			if time<.26 and tap.unlatch>=.26 and watch:
				for door in cabinets:door.release(false)
			if tap.unlatch>.71:tap.unlatch=.0
		if not tap.open and not release and tap.valve<=0. and tap.head<=.068:continue
		tap.valve=move_toward(tap.valve,1. if tap.open or release else .0,dt*3.67)
		tap.handle.rotation.x=.889*smoothstep(.0,1.,tap.valve)
		var flow=smoothstep(.17,.89,tap.valve) if tap.open else .0
		if flow>.0:
			tap.amount=minf(FULL,tap.amount+dt*flow*.305)
			if tap.amount>=FULL:
				tap.open=false
				flow=.0
		tap.head=move_toward(tap.head,.126 if flow>.0 else .068,dt*(.232 if flow>.0 else .014))
		tap.liquid.visible=tap.amount>.002
		tap.jet.visible=flow>.001
		if tap.liquid.visible:
			var mat=tap.liquid.material_override
			mat.set_shader_parameter("fill",tap.amount)
			mat.set_shader_parameter("froth",minf(tap.head,tap.amount*.32))
			mat.set_shader_parameter("flow",flow)
		if tap.jet.visible:
			tap.jet.material_override.set_shader_parameter("fill",tap.amount)
			tap.jet.material_override.set_shader_parameter("flow",flow)
