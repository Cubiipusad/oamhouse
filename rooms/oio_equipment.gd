extends "res://rooms/wing.gd"
## Three physical exhibits in the concealed rooms. The engraved meridian
## follows the city selected at the existing chart table. All motion is local.
const Build=preload("res://build.gd")
const DialFace=preload("res://rooms/oio_optics.gdshader")
const F=Vector3.BACK
const X=Vector3.RIGHT
const ONYX="#202126"
const SHELL="#5a5b5d"
const ENAMEL="#222328"
const CARBON="#191b1e"
const PEARL_LIGHT="!f6e4c8"
const ANGLES=[18,45,75,90]
const RATES=[1.,2.,.5]
var panels:Array=[]
var covers:Array=[]
var exposed:=false
var slide:=0.
var deployed:=false
var rise:=0.
var shelf_switch:Vector3
var table_switch:Vector3
var switches:Array=[]
var instrument:Node3D
var wheel:Node3D
var rotation_angle:=.0
var inclination:=.316
var orbit:=0
var rate:=0
var clocks:Array=[]
var last_hour:=-1.
var luminous:ShaderMaterial
var panel_faces:Array=[]
var dial:Node3D
var active_marker:=-1
var focus=Vector2.ZERO
var destination=Vector2.ZERO
var caption:Label3D
var command:=""

func _moving(q,p,title):
	# Moving fittings are batched in their own coordinate system.
	var member=Build.new().init(1.,1.,1.)
	member.name=title
	q.add_child(member)
	member.position=p
	return member

func _surface(index):
	var mat=ShaderMaterial.new()
	mat.shader=DialFace
	mat.set_shader_parameter("atlas",load(EARTH))
	mat.set_shader_parameter("panel",index)
	return mat

func screen(q,pos,w,h,index):
	var frame=q.group(pos)
	frame.box(F*.037,v(w,h,.077),"bronze",0,false,.033)
	frame.box(F*.078,v(w-.043,h-.043,.026),CARBON,0,false,.011)
	var mat=_surface(index)
	frame.quad(F*.093,w-.063,h-.063,mat)
	frame.root.terminals.append([frame.xf.translated_local(F*.093),index-1,"wall",Vector2(w-.063,h-.063)])
	if index>=3:panel_faces.append(mat)

func _roundel(q,x,y,z,r,d,tone):
	var ring=_face_on(q,v(x,y,z))
	ring.cyl(Vector3.ZERO,r,d,tone,false,56)

func _hands(q,radius,depth,zone):
	var hours=_moving(q,F*depth,"Hour")
	hours.box(U*radius*.208,v(radius*.066,radius*.548,.008),"ivory",0,false,.003)
	hours.finish()
	var minutes=_moving(q,F*(depth+.009),"Minute")
	minutes.box(U*radius*.322,v(radius*.038,radius*.799,.007),"brass",0,false,.003)
	minutes.finish()
	q.ball(F*(depth+.016),v(radius*.119,radius*.119,.013),"brass")
	clocks.append([hours,minutes,zone])

func hour_row(wall,side):
	# These are offsets from the building's simulated clock. There is
	# no connection to real-world time zones or personal calendars.
	wall.letters(v(0,3.154,.157),"House time",.084,1.584,"sign",0,.181)
	for i in 3:
		var zone=[-8,-5,-3][i] if side<0 else [3,8,10][i]
		var clock=wall.group(v((i-1)*1.061,2.404,.157))
		_roundel(clock,0,0,.029,.445,.051,"bronze")
		_roundel(clock,0,0,.058,.423,.021,ONYX)
		clock.ring(F*.069,.421,.009,"brass",v(HALF,0,0))
		for j in 60:
			var a=TAU*j/60.
			var ray=v(sin(a),cos(a),0)
			var major=j%5==0
			clock.beam(ray*.389+F*.075,ray*(.332 if major else .367)+F*.075,.009 if major else .003,"brass" if major else "ivory")
		_hands(clock,.415,.084,zone)
		clock.letters(v(.033,-.618,.004),"%02d H"%abs(zone),.063,.342,"sign",0,.132)
		clock.box(v(-.136,-.618,.009),v(.071,.009,.018),"sign")
		if zone>0:clock.box(v(-.136,-.618,.009),v(.009,.071,.019),"sign")
	last_hour=-1.
	_time()

func _time():
	if not site or is_equal_approx(site.clock_hour,last_hour):return
	last_hour=site.clock_hour
	for clock in clocks:
		clock[0].rotation.z=-TAU*(last_hour+clock[2])/12.
		clock[1].rotation.z=-TAU*fposmod(last_hour,1.)

func _chronograph(q):
	# This instrument shows local house time.
	q.box(v(0,.179,.038),v(.142,.351,.087),"bronze",0,false,.031)
	q.box(v(0,.032,0),v(.427,.059,.202),"brass",0,false,.023)
	_roundel(q,0,.397,.02,.257,.103,"brass")
	_roundel(q,0,.397,.087,.241,.035,ENAMEL)
	q.ring(v(0,.397,.111),.234,.012,"chrome",v(HALF,0,0))
	for j in 60:
		var a=TAU*j/60.
		var length=.042 if j%5==0 else .017
		var ray=v(sin(a),cos(a),0)
		q.beam(v(0,.397,.112)+ray*.214,v(0,.397,.112)+ray*(.214-length),.005 if j%5==0 else .002,"brass")
	for j in SIDES:
		q.ring(v(.089*j,.392,.112),.044,.003,"brass",v(HALF,0,0))
		q.beam(v(.089*j,.392,.114),v(.089*j+.017,.421,.114),.002,"chrome")
	_hands(q.group(v(0,.397,0)),.222,.121,0)
	q.letters(v(0,.301,.112),"OIO",.018,.114,"sign_light")

func _camera(q):
	q.box(v(0,.055,0),v(.552,.111,.184),"bronze",0,false,.023)
	q.box(v(0,.277,0),v(.621,.339,.208),CARBON,0,false,.044)
	q.box(v(0,.428,0),v(.616,.069,.209),"chrome",0,false,.019)
	q.box(v(.18,.441,0),v(.173,.081,.194),"bronze",0,false,.022)
	q.box(v(.18,.444,.098),v(.112,.049,.017),ENAMEL,0,false,.007)
	q.box(v(-.274,.272,.047),v(.108,.279,.213),"leather",0,false,.033)
	for i in 5:
		q.box(v(-.28,.169+.05*i,.157),v(.072,.014,.012),CARBON,0,false,.005)
	q.cyl(v(-.191,.48,-.012),.079,.046,CARBON,false,28)
	q.cyl(v(-.191,.505,-.012),.052,.01,"chrome",false,28)
	q.cyl(v(-.058,.472,.033),.029,.026,"brass")
	for row in [[.11,.142,.044,"chrome"],[.151,.136,.054,CARBON],[.182,.139,.014,"bronze"],
				[.209,.134,.044,CARBON],[.24,.136,.029,"brass"],[.263,.122,.03,CARBON]]:
		_roundel(q,.025,.282,row[0],row[1],row[2],row[3])
	var lens=q.mat("#153b55").duplicate()
	lens.metallic=.69
	lens.roughness=.13
	q.ball(v(.025,.282,.272),v(.191,.191,.051),lens)
	q.ring(v(.025,.282,.283),.096,.005,"chrome",v(HALF,0,0))
	q.ball(v(.058,.321,.293),v(.031,.025,.009),"#5f9999")

func _field_glass(q):
	q.box(v(0,.039,0),v(.557,.072,.19),"bronze",0,false,.024)
	q.cyl(v(0,.162,0),.039,.19,"brass")
	q.box(v(0,.28,0),v(.366,.145,.129),SHELL,0,false,.042)
	for s in SIDES:
		var tube=q.group(v(.174*s,.313,.031))
		tube.rotation.x=-.264
		tube.xf=q.xf*tube.transform
		for row in [[-.083,.097,.118,"bronze"],[.0,.113,.114,SHELL],[.123,.132,.138,ENAMEL],[.187,.141,.046,"brass"],[.212,.125,.039,CARBON]]:
			_roundel(tube,0,0,row[0],row[1],row[2],row[3])
		tube.ball(v(0,0,.222),v(.198,.198,.073),"#3b7476")
		tube.ring(v(0,0,.24),.101,.006,"chrome",v(HALF,0,0))
	q.cyl(v(0,.385,0),.065,.166,"bronze")
	q.cyl(v(0,.47,0),.054,.034,"brass")

func field_case(q):
	shelf_switch=q.to_global(v(0,1.375,.796))
	q.box(v(0,2.147,.139),v(9.222,2.558,.246),"bronze",0,false,.043)
	q.box(v(0,2.133,.272),v(9.124,2.458,.052),ENAMEL,0,false,.024)
	# Two wings glide over the side cases without touching the cabinet pulls.
	for signum in SIDES:
		var flank=q.group(v(signum*3.314,0,.302))
		for i in 3:
			for j in 4:
				var at=v((i-1)*.68,1.312+j*.544,0)
				flank.box(at+F*.095,v(.663,.529,.189),"ivory",0,false,.023)
				flank.box(at+F*.191,v(.251,.097,.016),"bronze",0,false,.007)
				flank.box(at+v(0,-.069,.213),v(.217,.023,.051),"brass",0,false,.008)
				var n=1+(i+3*j)+(12 if signum>0 else 0)
				flank.letters(at+F*.202,"%02d"%n,.044,.181,"sign_light",0,.147)
		q.box(v(signum*2.139,2.129,.402),v(.089,2.445,.31),"brass",0,false,.019)
		var shutter=_moving(q,v(signum*1.079,2.152,.683),"Sliding screen")
		shutter.box(Vector3.ZERO,v(2.153,2.417,.095),"bronze",0,false,.037)
		shutter.box(F*.053,v(2.115,2.363,.041),ONYX,0,false,.018)
		for i in 23:
			var x=signum*(.979-.065*i)
			shutter.box(v(x,.0,.085),v(.017,2.266,.032),SHELL,0,false,.007)
		shutter.box(v(-signum*.716,0,.09),v(.021,2.241,.026),"brass")
		shutter.box(v(-signum*.902,0,.099),v(.047,.763,.042),"brass",0,false,.013)
		shutter.box(v(-signum*.902,0,.127),v(.021,.676,.019),PEARL_LIGHT,0,false,.008)
		shutter.finish()
		panels.append(shutter)
	q.box(v(0,3.529,.362),v(9.328,.176,.722),"ivory",0,false,.039)
	q.box(v(0,3.451,.702),v(9.175,.039,.071),"brass")
	q.letters(v(0,3.531,.726),"Field instruments",.079,3.616,"sign",0,.214)
	q.box(v(0,1.136,.454),v(4.149,.328,.311),"ivory",0,false,.037)
	q.box(v(0,1.304,.463),v(4.152,.039,.322),"brass")
	q.box(v(0,1.323,.452),v(4.119,.016,.29),PEARL_LIGHT)
	for i in range(-1,2):
		var x=i*1.341
		q.box(v(x,2.29,.31),v(1.307,1.856,.039),"#393a40",0,false,.018)
		q.box(v(x,1.789,.439),v(1.018,.093,.323),"bronze",0,false,.023)
		q.box(v(x,1.834,.45),v(.958,.018,.309),PEARL_LIGHT)
		q.letters(v(x,1.554,.336),["Field camera","Chronometer","Optics"][i+1],.048,1.133,"sign_light",0,.152)
		q.letters(v(x,2.839,.336),"%02d"%(i+2),.127,.351,"brass")
		q.box(v(x,3.182,.458),v(1.202,.047,.221),HONEY,0,false,.008)
		q.spot(v(x,3.111,.921),v(x,1.913,.398),MILK,.879,1.958,27.)
		var display=q.group(v(x,1.847,.412))
		match i:
			-1:
				display.scale=Vector3.ONE*.72
				display.xf=q.xf*display.transform
				_camera(display)
			0:_chronograph(display)
			1:
				display.scale=Vector3.ONE*.793
				display.xf=q.xf*display.transform
				_field_glass(display)
	q.box(v(0,.891,.713),v(.329,.055,.091),ENAMEL,0,false,.021)
	q.box(v(0,.923,.718),v(.152,.015,.057),HONEY,0,false,.007)

func orbit_wall(q):
	q.box(v(0,2.163,.077),v(9.254,2.585,.141),ENAMEL,0,false,.034)
	for i in range(-1,2):
		var frame=q.group(v(i*3.013,0,.146))
		screen(frame,v(0,2.137,.016),2.978,1.672,i+4)
		frame.letters(v(0,3.219,.012),["Inclination","Orbital model","Orbit speed"][i+1],.081,2.502,"sign_light",0,.232)
		frame.box(v(0,1.057,.012),v(2.725,.024,.023),"brass")
		_panel_key(frame,i+1)
	q.box(v(0,3.485,.194),v(9.316,.117,.394),"ivory",0,false,.022)
	q.box(v(0,3.427,.343),v(9.02,.021,.061),PEARL_LIGHT)

func _panel_key(q,index):
	q.box(v(0,.884,.341),v(.784,.05,.342),"bronze",0,false,.023)
	q.box(v(0,.941,.324),v(.329,.096,.134),ENAMEL,0,false,.019)
	var key=q.group(v(0,1.022,.339))
	key.rotation.x=-.87
	key.xf=q.xf*key.transform
	key.box(Vector3.ZERO,v(.708,.385,.049),"brass",0,false,.021)
	key.box(F*.018,v(.689,.363,.031),ENAMEL,0,false,.014)
	var idx=[1,4,2][index]
	var mat=_surface(idx)
	if idx==4:panel_faces.append(mat)
	key.quad(F*.035,.587,.324,mat)
	key.root.terminals.append([key.xf.translated_local(F*.035),index,"desk",Vector2(.587,.324)])
	switches.append(key.to_global(F*.035))
	for s in SIDES:
		key.box(v(s*.322,0,.037),v(.019,.103,.009),"bronze",0,false,.004)
		key.box(v(s*.322,.033,.043),v(.013,.024,.006),HONEY)

func orbit_table(q):
	# The opening has a real recessed drum. Both brass half discs slide
	# below the tabletop before the orbital model rises on its spindle.
	table_switch=q.to_global(U*.934)
	q.shade(Vector3.ZERO,2.31,2.31)
	q.cyl(U*.037,.633,.072,"bronze",false,72)
	q.arc(U*.367,.39,.522,.609,0,TAU,ENAMEL)
	q.ring(U*.119,.527,.011,"brass")
	q.ring(U*.627,.527,.018,"brass")
	q.arc(U*.665,.382,1.018,.063,0,TAU,"bronze")
	q.arc(U*.743,.386,1.036,.067,0,TAU,"ivory")
	q.ring(U*.779,.954,.007,"brass")
	q.ring(U*.777,.39,.008,"brass")
	q.arc(U*.779,.404,.424,.006,.0,TAU,PEARL_LIGHT)
	var housing=CollisionShape3D.new()
	housing.shape=CylinderShape3D.new()
	housing.shape.height=.724
	housing.shape.radius=1.027
	housing.transform=q.xf*Transform3D(Basis.IDENTITY,U*.413)
	q.root.shell.add_child(housing)
	for signum in SIDES:
		var cover=_moving(q,U*.704,"Iris")
		cover.arc(Vector3.ZERO,.0005,.389,.012,.0,signum*PI,"brass")
		cover.arc(U*.007,.0002,.367,.005,.0,signum*PI,ONYX)
		cover.arc(U*.012,.303,.313,.004,.0,signum*PI,"brass")
		cover.arc(U*.012,.195,.201,.004,.0,signum*PI,"brass")
		cover.finish()
		covers.append(cover)
	for j in 4:
		var dinner=q.group(Vector3.ZERO,TAU*(j+.5)/4.)
		dinner.chair(v(0,0,1.485),PI,"ivory")
		_paper(dinner,v(0,.781,.715),.108,"leather")
		_cup(dinner,v(.342,.781,.67))
	var key=q.group(v(0,.782,-.795))
	key.cyl(U*.008,.089,.015,"bronze",false,28)
	key.cyl(U*.022,.069,.016,ONYX,false,28)
	key.ring(U*.032,.042,.005,PEARL_LIGHT)
	key.ball(U*.031,v(.021,.016,.021),"brass")
	# Small, moving polished rings acted like a flashing point source
	# under the table light. Give this instrument a satin finish only.
	var gold=q.mat("brass").duplicate()
	var nickel=q.mat("chrome").duplicate()
	for metal in [gold,nickel]:
		metal.roughness=.575
		metal.metallic=.39
		metal.metallic_specular=.245
	instrument=_moving(q,U*.366,"Orrery")
	instrument.cyl(-U*.343,.377,.032,ENAMEL,false,72)
	instrument.ring(-U*.326,.352,.004,gold)
	instrument.cyl(-U*.31,.267,.035,"bronze",false,48)
	instrument.cyl(-U*.291,.176,.032,gold,false,48,.134)
	instrument.cyl(-U*.215,.031,.157,gold)
	instrument.cyl(-U*.144,.048,.023,"bronze")
	var globe=ShaderMaterial.new()
	globe.shader=preload("res://rooms/research_globe.gdshader")
	globe.set_shader_parameter("districts",load(EARTH))
	var body=SphereMesh.new()
	body.radius=.147
	body.height=.294
	body.radial_segments=64
	body.rings=32
	instrument._place(body,globe,Basis.IDENTITY,Vector3.ZERO)
	instrument.ring(Vector3.ZERO,.171,.005,gold,v(HALF,0,.313))
	instrument.ring(Vector3.ZERO,.246,.006,nickel,v(-.583,.197,0))
	instrument.ring(Vector3.ZERO,.264,.005,gold,v(.482,.298,.712))
	for j in SIDES:
		instrument.ball(Basis.from_euler(v(HALF,0,.313))*(X*.171*j),v(.023,.023,.023),"ivory")
	instrument.finish()
	wheel=_moving(instrument,Vector3.ZERO,"Transit")
	wheel.rotation.x=.316
	wheel.ring(Vector3.ZERO,.31,.0055,gold)
	var sat=wheel.group(F*.311)
	sat.cyl(Vector3.ZERO,.026,.044,gold,false,12)
	sat.cyl(U*.029,.023,.014,nickel,false,12,.039)
	sat.ball(U*.036,v(.019,.019,.019),"ivory")
	sat.beam(-X*.101,X*.101,.004,gold)
	for s in SIDES:
		sat.box(X*s*.076,v(.066,.046,.006),ENAMEL)
		for j in range(-1,2):
			sat.box(X*(s*.076+j*.023),v(.018,.041,.008),"#324e63")
	wheel.finish()
	instrument.visible=false

func meridian_wall(q):
	# A physical brass longitude index rotates around a flush glass lens.
	# The selected city's location always coincides with the etched cross.
	q.box(v(0,1.957,.047),v(12.336,3.381,.082),ONYX,0,false,.035)
	for signum in SIDES:
		var block=q.group(v(3.807*signum,0,.105))
		block.box(v(0,1.998,.057),v(3.902,3.227,.103),"ivory",0,false,.044)
		block.box(v(0,1.988,.111),v(3.842,3.126,.039),"stone",0,false,.017)
		for i in range(-8,9):
			var h=2.409-.267*(cos(i*.51)+1.)
			var x=i*.157
			block.box(v(x,1.936,.162),v(.051,h,.064),"bronze",0,false,.023)
			block.box(v(x,1.936,.199),v(.021,h-.08,.028),"brass",0,false,.009)
		for j in SIDES:
			block.box(v(j*1.689,1.996,.145),v(.039,2.897,.071),"bronze",0,false,.014)
			block.box(v(j*1.656,1.996,.148),v(.027,2.84,.034),PEARL_LIGHT,0,false,.009)
			q.spot(v(signum*3.83+j*.949,3.418,1.49),v(signum*3.705+j*.824,1.71,.179),AMBER,1.164,3.531,31.)
	var optic=q.group(v(0,2.087,.108))
	for row in [[.0,1.398,.111,"bronze"],[.061,1.37,.051,PEARL_LIGHT],[.119,1.339,.083,"brass"],
			[.168,1.297,.033,ENAMEL],[.191,1.107,.027,"brass"],[.213,1.061,.022,CARBON]]:
		_roundel(optic,0,0,row[0],row[1],row[2],row[3])
	luminous=_surface(0)
	optic.quad(F*.229,2.107,2.107,luminous)
	optic.ring(F*.227,1.044,.022,"brass",v(HALF,0,0))
	optic.ring(F*.202,1.273,.007,"bronze",v(HALF,0,0))
	for j in 120:
		var angle=TAU*j/120.
		var ray=v(sin(angle),cos(angle),0)
		var length=.131 if j%10==0 else (.082 if j%5==0 else .036)
		var point=F*.189+ray*1.241
		optic.beam(point,point-ray*length,.009 if j%5==0 else .005,"brass" if j%10==0 else "ivory")
	dial=_moving(optic,F*.211,"Longitude")
	dial.beam(U*1.107,U*1.282,.014,PEARL_LIGHT)
	dial.ball(U*1.199,v(.094,.094,.05),"brass")
	dial.ball(U*1.199+F*.019,v(.055,.055,.021),PEARL_LIGHT)
	dial.finish()
	q.box(v(0,.469,.139),v(2.781,.353,.123),"bronze",0,false,.044)
	q.box(v(0,.469,.193),v(2.728,.291,.056),ENAMEL,0,false,.022)
	caption=Label3D.new()
	q.add_child(caption)
	caption.position=v(0,.469,.226)
	caption.font=Build.sign_face(.144,475)
	caption.font_size=100
	caption.pixel_size=.00153
	caption.outline_size=0
	caption.modulate=Color("e3ceb1")
	caption.double_sided=false
	show_city(0,true)

func show_city(index:int,snap=false):
	if index<0 or index>=CITIES.size() or active_marker==index:return
	active_marker=index
	var city=CITIES[index]
	destination=Vector2(deg_to_rad(city[1]),deg_to_rad(city[2]))
	caption.text=city[0]
	if snap:
		focus=destination
		_align()

func _align():
	luminous.set_shader_parameter("centre",focus)
	dial.rotation.z=-focus.x

func tick(dt:float):
	_time()
	if not focus.is_equal_approx(destination):
		var amount=1.-exp(-4.28*dt)
		focus.x=lerp_angle(focus.x,destination.x,amount)
		focus.y=lerpf(focus.y,destination.y,amount)
		if absf(angle_difference(focus.x,destination.x))+absf(focus.y-destination.y)<.0002:focus=destination
		_align()
	var target=1. if exposed else .0
	if slide!=target:
		slide=move_toward(slide,target,.68*dt)
		for j in panels.size():
			panels[j].position.x=(2*j-1)*(1.079+2.129*smoothstep(.0,1.,slide))
	target=1. if deployed else .0
	if rise!=target:
		rise=move_toward(rise,target,.491*dt)
		for j in covers.size():
			covers[j].position.x=(2*j-1)*.398*smoothstep(.0,.357,rise)
		instrument.visible=rise>.001
		var extension=smoothstep(.358,1.,rise)
		instrument.position.y=.366+.737*extension
		for face in panel_faces:face.set_shader_parameter("elevation",extension)
	if rise>.01:
		rotation_angle=fposmod(rotation_angle+dt*.659*RATES[rate],TAU)
		inclination=lerpf(inclination,deg_to_rad(ANGLES[orbit]),1.-exp(-3.4*dt))
		wheel.basis=Basis(X,inclination)*Basis(U,rotation_angle)
		instrument.rotation.y+=dt*.266

func _aim(eye,point,distance):
	var delta=point-eye.global_position
	return delta.length()<distance and -eye.global_basis.z.dot(delta.normalized())>.71

func prompt(eye):
	command=""
	if _aim(eye,shelf_switch,2.67):
		command="case"
		return "Conceal field instruments" if exposed else "Reveal field instruments"
	if _aim(eye,table_switch,2.19):
		command="orbit"
		return "Stow orbital model" if deployed else "Raise orbital model"
	for i in switches.size():
		if not _aim(eye,switches[i],2.127):continue
		command=["incline","orbit","speed"][i]
		match command:
			"incline":return "Change inclination    /    %d°"%ANGLES[orbit]
			"orbit":return "Stow orbital model" if deployed else "Raise orbital model"
			"speed":return "Change orbit speed    /    %s×"%str(RATES[rate])
	return ""

func operate():
	match command:
		"case":exposed=not exposed
		"orbit":deployed=not deployed
		"incline":
			orbit=(orbit+1)%ANGLES.size()
			deployed=true
		"speed":
			rate=(rate+1)%RATES.size()
			deployed=true
	if command in ["speed","incline"]:
		for mat in panel_faces:
			mat.set_shader_parameter("inclination",deg_to_rad(ANGLES[orbit]))
			mat.set_shader_parameter("rate",RATES[rate])
