extends "res://rooms/halls_common.gd"
## The four public rooms have uninterrupted walks to the surrounding portals.
## Points for the player and presentation system are in metres, local to b.
const SIDES:=[-1.,1.]
const ACOUSTIC=preload("res://rooms/members_acoustic.gdshader")
var alabaster:StandardMaterial3D
var stone:StandardMaterial3D
var bronze:StandardMaterial3D
var cove:StandardMaterial3D
var silk:StandardMaterial3D
var linen_light:StandardMaterial3D
var housing:StandardMaterial3D
var suede:StandardMaterial3D

func build(b,id:String):
	prepare(b,.61 if id=="cinema" else .83)
	alabaster=tint(b,"ivory","f7f1e7",.412)
	stone=tint(b,"stone","f0e6d4",.471)
	bronze=tint(b,"bronze","857460",.321)
	cove=_lamp(b,"ffd69a",2.351)
	silk=_lamp(b,"fff5df",3.471)
	linen_light=_lamp(b,"ffe8c7",1.395)
	housing=tint(b,"bronze","403e3d",.418)
	suede=tint(b,"fabric","625a57",.81)
	match id:
		"cinema":_cinema(b)
		"coursepacks":_theory(b)
		"well":_purification(b)
		"chapel":_chapel(b)
	finish(b)


func _slab(g,w:float,d:float,h:float,flooring,ceiling):
	g.box(Vector3(0,-.067,0),Vector3(w,.15,d),flooring,0,true)
	g.box(Vector3(0,h-.042,0),Vector3(w,.084,d),ceiling,0,true)


func _end(g,w:float,z:float,h:float,x:float,opening:float,top:float,material,trim):
	# Model the reveal only. Hallway entrance leaves belong to the campus.
	var back:=z>0.
	var wall=g.group(Vector3(0,0,z),PI if back else .0)
	var centre:float=-x if back else x
	for s:float in SIDES:
		var end:=s*w*.5
		var begin:=centre+s*opening*.5
		wall.box(Vector3((begin+end)*.5,h*.5,.068),Vector3(absf(end-begin),h,.136),material,.0,true)
		wall.box(Vector3(begin+s*.058,top*.5,.106),Vector3(.11,top,.204),trim)
		wall.box(Vector3(begin+s*.082,top*.5,.218),Vector3(.023,top-.036,.021),champagne)
		wall.box(Vector3((begin+end+s*.116)*.5,.083,.154),Vector3(absf(end-begin)-.116,.151,.056),bronze)
	wall.box(Vector3(centre,(top+h)*.5,.068),Vector3(opening,h-top,.136),material,0,true)
	wall.box(Vector3(centre,top+.055,.106),Vector3(opening+.226,.111,.204),trim)
	wall.box(Vector3(centre,top+.014,.183),Vector3(opening,.021,.046),linen_light)


func _dot(g,p:Vector3,r:=.069,m=null):
	g.cyl(p-Vector3.UP*.013,r*1.264,.042,housing,false,24)
	g.cyl(p-Vector3.UP*.034,r,.011,m if m else silk,false,24)
	g.ring(p-Vector3.UP*.033,r*1.105,.009,nickel)


func _wash(g,p:Vector3,intensity:float,r:float,colour:="ffe6c4"):
	var lamp=g.light(p,Color(colour),intensity,r)
	lamp.light_specular=.186


func _disc(g,p:Vector3,r:float,t:float,m):
	g._place(g._tube(48,1.),m,Basis(Vector3.RIGHT,HALF).scaled_local(Vector3(r,t,r)),p)


func _cinema(b):
	var carpet=tint(b,"carpet","766965",.94)
	var wall=tint(b,"fabric","635956",.973)
	var oak=tint(b,"veneer","745541",.432)
	var lid=tint(b,"plaster","736767",.696)
	var panel:=ShaderMaterial.new()
	panel.shader=ACOUSTIC
	panel.set_shader_parameter("weave",b.texture("res://art/weave.jpg"))
	panel.set_shader_parameter("local",b.global_transform.affine_inverse())
	var driver:=PanelDriver.new()
	driver.panel=panel
	b.add_child(driver)
	_slab(b,12.,15.76,4.60,carpet,lid)
	_end(b,12.,7.88,4.60,.0,3.60,3.35,wall,bronze)
	_end(b,12.,-7.88,4.60,-4.60,1.49,2.70,wall,bronze)
	b.box(Vector3(-4.6,-.067,-7.98),Vector3(1.49,.15,.2),carpet,0,true)
	b.box(Vector3(-4.6,3.61,-7.98),Vector3(1.49,1.82,.2),wall,0,true)
	b.letters(Vector3(-4.6,3.104,-7.719),"Theory room",.112,1.317,linen_light,.0,.137)
	for s:float in SIDES:
		b.box(Vector3(-4.60+s*.799,1.356,-7.98),Vector3(.108,2.712,.2),bronze,0,true)
		var side=b.group(Vector3(s*6.,0,0),-s*HALF)
		side.box(Vector3(0,2.3,.051),Vector3(15.76,4.60,.102),housing,0,true)
		side.box(Vector3(0,.118,.144),Vector3(15.452,.22,.086),bronze)
		side.box(Vector3(0,.607,.139),Vector3(15.483,.773,.096),oak)
		side.box(Vector3(0,1.013,.165),Vector3(15.483,.044,.087),bronze)
		side.box(Vector3(0,4.282,.14),Vector3(15.483,.513,.114),oak)
		for i in 16:
			var x:float=(i-7.5)*.955
			side.box(Vector3(x,2.551,.151),Vector3(.943,3.023,.132),panel,0,false,.029)
			side.box(Vector3(x+.474,.609,.186),Vector3(.014,.732,.021),bronze)
		for i in 4:
			var x:float=s*(-5.73+i*3.82)
			var c:=Vector3(x,2.975,.262)
			side.box(Vector3(x,3.588,.226),Vector3(.043,1.148,.055),bronze)
			_disc(side,c,.233,.072,housing)
			_disc(side,c+Vector3.BACK*.042,.204,.035,nickel)
			_disc(side,c+Vector3.BACK*.064,.172,.029,silk)
			side.ring(c+Vector3.BACK*.069,.184,.014,champagne,Vector3(HALF,0,0))
			_wash(side,c+Vector3.BACK*.397,.959,3.385,"ffdeb4")
		side.box(Vector3(0,4.164,.367),Vector3(15.495,.061,.396),cove)
		side.box(Vector3(0,4.263,.612),Vector3(15.484,.196,.141),bronze)
		side.box(Vector3(0,4.403,1.326),Vector3(15.481,.252,1.438),lid)
		side.box(Vector3(0,4.266,2.016),Vector3(15.481,.045,.034),nickel)
		for j in 8:
			_dot(side,Vector3((j-3.5)*1.894,4.285,1.341),.042,pearl_light)
		# Glass-covered toe lighting along the two clear outer aisles.
		for x:float in [3.917,5.363]:
			b.box(Vector3(x*s,.011,-.076),Vector3(.039,.005,13.856),bronze)
			b.box(Vector3(x*s,.014,-.076),Vector3(.014,.002,13.841),honey)
	b.box(Vector3(0,4.458,-.021),Vector3(7.904,.128,15.49),housing)
	for i in 9:
		var z:float=(i-4)*1.716
		b.box(Vector3(0,4.369,z),Vector3(7.753,.094,1.688),lid,0,false,.042)
		for x:float in [-2.883,2.883]:
			_dot(b,Vector3(x,4.322,z),.037,pearl_light)
	_screen(b)
	_projection(b)
	var cover=b.textile("aea49a")
	var rear=b.textile("968e87")
	for row in 6:
		var z:=4.194-row*1.218
		for s:float in SIDES:
			for i in 4:
				var x:float=s*(.928+i*.777)
				_cinema_seat(b,Vector3(x,.009,z),cover,rear,i==3,s)
	# Tungsten ceiling wash and shielded projector give a softer house level
	# than the public foyer. A separate key illuminates the lecturer.
	for x:float in [-2.491,2.491]:
		for z:float in [-4.71,-.023,4.201]:
			_wash(b,Vector3(x,3.717,z),1.271,5.917,"ffe6cc")
	b.spot(Vector3(2.472,4.174,-2.588),Vector3(2.445,1.165,-5.349),Color("ffebcf"),3.955,6.114,26.33)
	_wash(b,Vector3(-4.659,2.527,-7.147),1.029,3.451)


class PanelDriver extends Node:
	var panel:ShaderMaterial
	var power:=-1.
	func _process(_dt:float):
		var room=get_parent()
		if not room.is_visible_in_tree():return
		var next:=float(room.get_meta("lights",1.))
		if is_equal_approx(next,power):return
		power=next
		panel.set_shader_parameter("level",power)

func _screen(b):
	# Cinema datum. 6.04 m wide, hung on a blackout surround behind the
	# lecturer. The playback surface and registered terminal share one shader.
	var m:=ShaderMaterial.new()
	m.shader=PRESENT
	m.set_shader_parameter("display_aspect",16./9.)
	m.set_shader_parameter("output_level",1.124)
	b.set_meta("cinema_screen",m)
	var centre:=Vector3(0,2.433,-7.31)
	var size:=Vector2(6.04,3.3975)
	b.terminals.append([Transform3D(Basis.IDENTITY,centre),3,"cinema",size,m])
	b.box(centre-Vector3.BACK*.118,Vector3(6.877,3.922,.191),housing)
	b.quad(centre,size.x,size.y,m)
	for s:float in SIDES:
		for i in 11:
			var x:=s*(3.219+i*.044)
			b.cyl(Vector3(x,2.307,-7.011+.053*cos(i*.96)),.041,4.018,suede,false,14)
		b.box(Vector3(s*3.161,2.341,-7.181),Vector3(.052,4.001,.059),bronze)
		b.box(Vector3(s*3.048,2.43,-7.319),Vector3(.051,3.482,.063),housing)
		b.box(centre+Vector3(0,1.724*s,-.022),Vector3(6.094,.052,.085),housing)
	b.box(Vector3(0,.181,-5.959),Vector3(7.239,.358,3.448),housing,0,true)
	b.box(Vector3(0,.363,-5.951),Vector3(7.249,.077,3.467),mink,0,false,.038)
	b.box(Vector3(0,.287,-4.212),Vector3(7.137,.064,.037),bronze)
	b.box(Vector3(0,.256,-4.196),Vector3(7.102,.019,.023),honey)
	b.box(Vector3(0,.513,-7.211),Vector3(6.581,.234,.272),housing)
	b.box(Vector3(0,.537,-7.057),Vector3(5.813,.027,.026),bronze)
	_ramp(b,Vector3(0,.008,-3.31),1.951,.393,.916,3,mink,PI)
	_lectern(b,Vector3(2.387,.403,-5.318),-.236)


func _projection(b):
	# Accessible booth at the back. The operator faces the screen through
	# glazing with a low sightline and can leave via the right aisle.
	b.set_meta("cinema_console",Vector3(3.07,.014,6.438))
	var g=b.group(Vector3(3.052,.013,5.127))
	g.box(Vector3(0,.478,0),Vector3(2.351,.961,.209),suede,0,true)
	g.box(Vector3(0,.937,0),Vector3(2.351,.078,.233),bronze)
	g.box(Vector3(0,3.412,0),Vector3(2.353,2.141,.204),suede,0,true)
	var pane=tint(b,"glass","d4e5e8",.17)
	pane.albedo_color.a=.179
	pane.cull_mode=BaseMaterial3D.CULL_DISABLED
	g.quad(Vector3(0,1.637,0),2.267,1.394,pane)
	g.collider(Vector3(0,1.637,0),Vector3(2.267,1.394,.055))
	for q:float in SIDES:
		g.box(Vector3(q*1.127,1.647,0),Vector3(.092,1.461,.192),nickel)
		g.box(Vector3(q*1.125,1.656,-.102),Vector3(.022,1.374,.034),honey)
	g.box(Vector3(-1.078,2.179,1.344),Vector3(.173,4.351,2.573),suede,0,true)
	g.box(Vector3(0,2.408,.261),Vector3(2.263,.178,.597),bronze)
	g.box(Vector3(0,2.324,.499),Vector3(2.173,.03,.069),linen_light)
	g.letters(Vector3(0,2.631,-.114),"Projection",.087,1.824,linen_light,PI,.154)
	g.box(Vector3(.081,.733,.456),Vector3(2.061,.093,.701),nickel,0,true,.046)
	g.box(Vector3(-.711,.352,.431),Vector3(.414,.711,.596),housing,0,true)
	g.box(Vector3(.87,.352,.431),Vector3(.297,.711,.596),housing,0,true)
	for i in 2:
		var k=g.group(Vector3((i-.5)*.867,.774,.488),.081 if i else -.081)
		k.box(Vector3(0,.117,-.199),Vector3(.079,.301,.084),nickel)
		k.box(Vector3(0,.329,-.171),Vector3(.778,.422,.05),housing,0,false,.024)
		k.quad(Vector3(0,.329,-.144),.692,.389,b.get_meta("cinema_screen") if i else _meters())
		k.box(Vector3(0,.024,.114),Vector3(.781,.048,.313),housing,0,false,.023)
		for j in 11:
			var x:=.062*(j-5)
			k.box(Vector3(x,.049,.104),Vector3(.013,.006,.206),bronze)
			k.box(Vector3(x,.058,.089+.061*sin(j)),Vector3(.037,.021,.043),nickel)
	for i in 4:
		g.box(Vector3(.021,.564+i*.395,2.431),Vector3(1.908,.374,.326),bronze,0,true)
		g.box(Vector3(.021,.564+i*.395,2.256),Vector3(1.812,.304,.038),housing)
		for j in 13:
			g.box(Vector3((j-6)*.124,.575+i*.395,2.229),Vector3(.086,.016,.014),pearl_light if j%3==1 else bronze)
	_wash(g,Vector3(.374,2.047,1.166),.998,3.265)
	b.box(Vector3(0,4.066,5.942),Vector3(1.181,.57,1.539),housing,0,false,.081)
	_disc(b,Vector3(0,4.014,5.164),.192,.118,bronze)
	_disc(b,Vector3(0,4.014,5.097),.142,.071,housing)
	_disc(b,Vector3(0,4.014,5.033),.078,.081,linen_light)


func _meters():
	if not console_face:
		console_face=ShaderMaterial.new()
		console_face.shader=CONSOLE
	return console_face


func _cinema_seat(b,p:Vector3,cover,rear,outer:bool,s:float):
	var g=b.group(p,PI)
	g.seat(Vector3.ZERO)
	g.shade(Vector3.ZERO,.783,.793)
	g.collider(Vector3(0,.461,0),Vector3(.734,.806,.545))
	g.box(Vector3(0,.139,.001),Vector3(.549,.278,.386),housing,0,false,.062)
	g.box(Vector3(0,.307,.044),Vector3(.664,.146,.609),rear,0,false,.064)
	g.cushion(Vector3(0,.426,.059),Vector3(.674,.156,.598),cover)
	_formed(g,Vector3(0,.18,-.246),Vector2(.653,.718),.827,.154,.064,-.071,rear,.285,24)
	_formed(g,Vector3(0,.382,-.192),Vector2(.598,.653),.625,.158,.069,-.092,cover,.325,24)
	g.cushion(Vector3(0,.568,-.101),Vector3(.608,.172,.087),cover,Vector3(-.178,0,0))
	for q:float in SIDES:
		if q==-s and not outer:continue
		g.box(Vector3(q*.386,.357,.012),Vector3(.112,.601,.566),rear,0,false,.052)
		g.box(Vector3(q*.386,.629,.017),Vector3(.118,.021,.523),bronze,0,false,.009)
		g.cushion(Vector3(q*.386,.677,.019),Vector3(.123,.086,.541),suede)
		if q==-s and outer:g.box(Vector3(q*.446,.273,.091),Vector3(.016,.089,.129),honey,0,false,.008)

func _theory(b):
	_slab(b,11.5,4.22,4.6,tint(b,"tile","eae2d6",.33),alabaster)
	_end(b,11.5,2.11,4.6,-4.85,1.49,2.7,stone,nickel)
	_end(b,11.5,-2.11,4.6,3.021,2.08,3.35,stone,nickel)
	b.set_meta("course_pickup",Vector3(-2.17,.014,.166))
	b.letters(Vector3(3.021,3.72,-1.967),"Bookshop",.143,1.776,shadow,0,.174)
	b.letters(Vector3(-4.85,3.02,1.962),"Cinema",.106,1.287,shadow,PI,.155)
	for s:float in SIDES:
		var unit=b.group(Vector3(s*5.75,0,0),-s*HALF)
		unit.box(Vector3(0,2.302,.061),Vector3(4.22,4.61,.122),stone,0,true)
		_bend(unit,Vector3(0,3.603,.149),3.933,.827,.108,alabaster)
		unit.box(Vector3(0,3.578,.174),Vector3(3.926,.051,.118),champagne)
		unit.box(Vector3(0,3.621,.175),Vector3(3.926,.034,.085),pearl_light)
		if s>0:
			unit.books(Vector3(0,.008,.402),3.748,2.949)
			unit.box(Vector3(0,3.071,.362),Vector3(3.824,.158,.569),stone)
			unit.box(Vector3(0,2.994,.622),Vector3(3.822,.048,.05),silk)
	for s:float in SIDES:
		b.box(Vector3(0,4.25,s*1.698),Vector3(11.247,.508,.573),alabaster)
		b.box(Vector3(0,3.998,s*1.416),Vector3(11.206,.038,.061),silk)
		for i in 8:_dot(b,Vector3((i-3.5)*1.327,4.007,s*1.698),.057)
	for i in 4:
		var x:float=(i-1.5)*2.681
		var h:=4.307
		b.box(Vector3(x,h,0),Vector3(.383,.298,2.847),alabaster,0,false,.053)
		b.box(Vector3(x,h-.149,0),Vector3(.142,.036,2.127),silk,0,false,.018)
		_wash(b,Vector3(x,3.27,0),2.211,5.221,"ffeed8")
	b.books(Vector3(-1.017,.011,-1.718),5.286,2.758)
	b.box(Vector3(-1.019,3.039,-1.706),Vector3(5.467,.521,.542),alabaster,0,false,.052)
	b.box(Vector3(-1.019,2.79,-1.419),Vector3(5.382,.049,.059),linen_light)
	b.letters(Vector3(-1.019,3.063,-1.425),"Course materials",.174,4.295,shadow,.0,.163)
	var g=b.group(Vector3(-1.044,.01,-.998))
	for part in [[.111,.222,.769,bronze],[.248,.046,.84,honey],[.568,.606,.856,stone],[.873,.047,.841,champagne],[.942,.093,.917,alabaster]]:
		_race(g,Vector3(0,part[0],0),4.997,part[2],part[1],part[3],part[0]==.568)
	for i in 9:
		g.box(Vector3((i-4)*.464,.556,.432),Vector3(.012,.568,.013),bronze)
		var piles:=0 if i in [1,2] else 2+(i*7)%4
		for j in piles:
			_book(g,Vector3((i-4)*.461,1.017+.063*j,.021),i,.037*sin(j*4.31))
	_tablet(g,Vector3(-1.124,.995,.297),0.)
	# Shared writing ledge, kept to the side of the cross-room route.
	var desk=b.group(Vector3(.062,.011,1.593),PI)
	desk.box(Vector3(0,.378,-.192),Vector3(7.671,.755,.259),stone,0,true)
	desk.box(Vector3(0,.749,.025),Vector3(7.817,.093,.761),alabaster,0,true,.043)
	desk.box(Vector3(0,.701,.392),Vector3(7.722,.043,.045),nickel)
	desk.box(Vector3(0,1.987,-.276),Vector3(7.736,2.166,.207),alabaster,0,false,.074)
	desk.box(Vector3(0,3.058,-.137),Vector3(7.801,.146,.287),champagne)
	desk.box(Vector3(0,2.986,-.021),Vector3(7.746,.033,.061),silk)
	for i in 4:
		var x:=float(i-1.5)*1.917
		var d=desk.group(Vector3(x,0,0))
		d.box(Vector3(0,1.401,-.138),Vector3(1.768,.632,.086),stone)
		d.box(Vector3(0,1.367,-.083),Vector3(1.639,.035,.046),champagne)
		d.box(Vector3(0,.806,.061),Vector3(.731,.016,.434),mink,0,false,.008)
		_book(d,Vector3(.594,.828,.061),i,.063)
		_tablet(d,Vector3(-.503,.806,.023),.0)
		_seat(d,Vector3(0,0,.787),PI,cashmere)
		if i!=3:d.box(Vector3(.958,1.844,-.133),Vector3(.043,1.922,.076),bronze)
		for j in 4:
			var p:=Vector3((j-1.5)*.364,2.195,-.112)
			d.box(p,Vector3(.322,.601,.102),stone,0,false,.043)
			for k in 3:
				d.box(p+Vector3(0,.14-.07*k,.067),Vector3(.221,.006,.009),champagne)


func _book(g,p:Vector3,variant:int,yaw:float):
	var face=[housing,bronze,stone,suede][posmod(variant,4)]
	var h=g.group(p,yaw)
	h.box(Vector3.ZERO,Vector3(.311,.048,.411),alabaster)
	for side:float in SIDES:h.box(Vector3(0,.027*side,0),Vector3(.323,.007,.419),face)
	h.box(Vector3(-.158,0,0),Vector3(.012,.057,.423),face,0,false,.006)
	h.box(Vector3(.033,.033,-.096),Vector3(.183,.003,.018),champagne)
	h.box(Vector3(-.128,.033,0),Vector3(.009,.003,.415),champagne)

func _purification(b):
	var service=WellValve.new()
	b.add_child(service)
	b.set_meta("purification_point",Vector3(0,.014,-.565))
	b.set_meta("well_controller",service)
	_slab(b.group(Vector3(0,0,-2.38)),12.,11.,4.60,limestone,alabaster)
	_slab(b.group(Vector3(-3.25,0,5.5)),5.5,4.76,4.60,stone,alabaster)

class WellValve extends Node:
	var cycle:=.0
	func pour():
		cycle=6.2

func _chapel(b):
	_slab(b,7.75,17.51,5.38,stone,alabaster)
