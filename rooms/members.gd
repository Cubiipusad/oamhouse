extends "res://rooms/halls_common.gd"
## The four public rooms have uninterrupted walks to the surrounding portals.
## Points for the player and presentation system are in metres, local to b.
const SIDES:=[-1.,1.]
const COURSE_OPENING:=1.124
const BOOTH_OPENING:=1.197
const BOOTH_HEIGHT:=2.417
const BOOTH_CENTER:=Vector3(4.262,.008,6.438)
const WET=preload("res://rooms/members_water.gdshader")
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
	var wall=tint(b,"plaster","514747",.893)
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
	_end(b,12.,-7.88,4.60,-4.60,COURSE_OPENING,2.70,wall,bronze)
	b.box(Vector3(-4.6,-.067,-7.98),Vector3(COURSE_OPENING,.15,.2),carpet,0,true)
	b.box(Vector3(-4.6,3.61,-7.98),Vector3(COURSE_OPENING,1.82,.2),wall,0,true)
	b.letters(Vector3(-4.6,3.104,-7.719),"Course library",.104,1.678,linen_light,.0,.137)
	for s:float in SIDES:
		b.box(Vector3(-4.60+s*(COURSE_OPENING*.5+.054),1.356,-7.98),Vector3(.108,2.712,.2),bronze,0,true)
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
		# Cross-aisle at the back connects the foyer with both side aisles.
		var z:=3.492-row*1.243
		for s:float in SIDES:
			for i in 4:
				var x:float=s*(.928+i*.777)
				_cinema_seat(b,Vector3(x,.009,z),cover,rear,i==3,s)
	# Tungsten ceiling wash and shielded projector give a softer house level
	# than the public foyer. A separate key illuminates the lecturer.
	for x:float in [-2.491,2.491]:
		for z:float in [-4.71,-.023,4.201]:
			_wash(b,Vector3(x,3.717,z),1.271,5.917,"ffe6cc")
	b.set_meta("speaker_lamp",b.spot(Vector3(2.472,4.174,-2.588),Vector3(2.445,1.165,-5.349),Color("ffebcf"),3.955,6.114,26.33))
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
	# The lowest pixel clears the back of the first row, even at the
	# outer seats. Keep the active aperture at 16:9 on the blackout surround.
	var m:=ShaderMaterial.new()
	m.shader=PRESENT
	m.set_shader_parameter("display_aspect",16./9.)
	m.set_shader_parameter("output_level",1.124)
	b.set_meta("cinema_screen",m)
	var centre:=Vector3(0,2.64,-7.31)
	var size:=Vector2(5.68,3.195)
	b.terminals.append([Transform3D(Basis.IDENTITY,centre),3,"cinema",size,m])
	b.box(Vector3(0,2.372,-7.428),Vector3(6.877,3.901,.191),housing)
	b.quad(centre,size.x,size.y,m)
	for s:float in SIDES:
		for i in 11:
			var x:=s*(3.219+i*.044)
			b.cyl(Vector3(x,2.307,-7.011+.053*cos(i*.96)),.041,4.018,suede,false,14)
		b.box(Vector3(s*3.161,2.341,-7.181),Vector3(.052,4.001,.059),bronze)
		b.box(Vector3(s*2.868,2.64,-7.319),Vector3(.051,3.299,.063),housing)
		b.box(centre+Vector3(0,1.625*s,-.022),Vector3(5.736,.052,.085),housing)
	b.box(Vector3(0,.181,-5.959),Vector3(7.239,.358,3.448),housing,0,true)
	b.box(Vector3(0,.363,-5.951),Vector3(7.249,.077,3.467),mink,0,false,.038)
	b.box(Vector3(0,.287,-4.212),Vector3(7.137,.064,.037),bronze)
	b.box(Vector3(0,.256,-4.196),Vector3(7.102,.019,.023),honey)
	b.box(Vector3(0,.513,-7.211),Vector3(6.581,.234,.272),housing)
	b.box(Vector3(0,.537,-7.057),Vector3(5.813,.027,.026),bronze)
	_ramp(b,Vector3(0,.008,-3.31),1.951,.393,.916,3,mink,PI)
	# The platform remains solid when the lectern travels below the stage.
	# A slim surround outlines the stowed lift without leaving a hole.
	var place:=Vector3(2.387,.408,-5.318)
	b.box(place,Vector3(1.832,.011,1.149),bronze,-.236,false,.005)
	b.box(place+Vector3.UP*.006,Vector3(1.786,.012,1.107),mink,-.236,false,.005)
	var stand=preload("res://build.gd").new()
	b.add_child(stand)
	stand.name="Lift lectern"
	stand.init(1.78,1.106,1.456)
	stand.position=place+Vector3.UP*.013
	stand.rotation.y=-.236
	_lectern(stand,Vector3.ZERO)
	stand.finish()
	stand.anchor_materials()
	for endpoint in stand.terminals:
		var original=endpoint.duplicate()
		original[0]=stand.transform*endpoint[0]
		b.terminals.append(original)
	b.set_meta("lift_lectern",stand)


func _projection(b):
	# Accessible booth at the back. The operator faces the screen through
	# glazing with a low sightline and can leave via the right aisle.
	b.set_meta("cinema_console",Vector3(3.07,.014,6.438))
	var g=b.group(Vector3(3.052,.013,5.127))
	g.box(Vector3(0,.478,0),Vector3(2.351,.961,.209),suede,0,true)
	g.box(Vector3(0,.937,0),Vector3(2.351,.078,.233),bronze)
	g.box(Vector3(0,3.412,0),Vector3(2.353,2.141,.204),suede,0,true)
	var pane=tint(b,"glass","d4e5e8",.17)
	pane.albedo_color.a=.047
	pane.metallic_specular=.085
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
		var face:=Vector3(0,.329,-.144)
		k.quad(face,.692,.389,b.get_meta("cinema_screen") if i else _meters())
		k.root.terminals.append([k.xf.translated_local(face),i,"desk",Vector2(.692,.389)])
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
	# Full-height acoustic return. The pocket opens directly into the
	# right aisle without taking any space from the projection desk.
	var side=b.group(BOOTH_CENTER,HALF)
	for s:float in SIDES:
		var w:=1.313-BOOTH_OPENING*.5
		var edge:=s*BOOTH_OPENING*.5
		side.box(Vector3(edge+s*w*.5,2.135,0),Vector3(w,4.27,.202),suede,.0,true)
		side.box(Vector3(edge+s*w*.5,.098,.11),Vector3(w,.177,.042),bronze)
		side.box(Vector3(edge+s*.057,BOOTH_HEIGHT*.5,.0),Vector3(.113,BOOTH_HEIGHT,.276),bronze)
		side.box(Vector3(edge+s*.064,BOOTH_HEIGHT*.5,.141),Vector3(.013,BOOTH_HEIGHT-.021,.019),champagne)
		side.box(Vector3(1.268*s,2.116,.108),Vector3(.054,4.232,.043),bronze)
	side.box(Vector3(0,(4.27+BOOTH_HEIGHT)*.5,0),Vector3(BOOTH_OPENING,4.27-BOOTH_HEIGHT,.202),suede,.0,true)
	side.box(Vector3(0,BOOTH_HEIGHT+.036,0),Vector3(BOOTH_OPENING+.226,.073,.274),bronze)
	side.box(Vector3(0,BOOTH_HEIGHT+.034,.14),Vector3(BOOTH_OPENING+.17,.018,.017),linen_light)
	side.letters(Vector3(0,2.753,.112),"Projection booth",.084,1.855,linen_light,.0,.164)
	side.box(Vector3(0,3.047,.116),Vector3(.774,.012,.022),champagne)
	g.box(Vector3(.065,4.113,1.331),Vector3(2.411,.227,2.629),suede,.0,true)
	g.box(Vector3(.061,3.983,1.341),Vector3(2.126,.053,2.343),bronze)
	g.box(Vector3(.061,3.951,1.341),Vector3(2.037,.017,2.261),housing)
	g.box(Vector3(.061,3.935,1.341),Vector3(1.607,.017,.051),linen_light)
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
	_end(b,11.5,2.11,4.6,-4.85,COURSE_OPENING,2.7,stone,nickel)
	_end(b,11.5,-2.11,4.6,3.021,2.08,3.35,stone,nickel)
	b.set_meta("course_pickup",Vector3(-2.17,.014,.166))
	b.letters(Vector3(3.021,3.72,-1.967),"Bookshop",.143,1.776,shadow,0,.174)
	b.letters(Vector3(-4.85,3.02,1.962),"Cinema",.106,1.287,shadow,PI,.155)
	for s:float in SIDES:
		var unit=b.group(Vector3(s*5.75,0,0),-s*HALF)
		if s<0.:_fenestration(unit,4.22,[[-1.376,1.376]])
		else:unit.box(Vector3(0,2.302,.061),Vector3(4.22,4.61,.122),stone,0,true)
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
	var service:=WellValve.new()
	b.add_child(service)
	b.set_meta("purification_point",Vector3(0,.014,-.565))
	b.set_meta("well_controller",service)
	var tile=tint(b,"tile","f2ead6",.264)
	var vestibule=b.group(Vector3(-3.25,0,5.5))
	_slab(b.group(Vector3(0,0,-2.38)),12.,11.,4.60,tile,alabaster)
	_slab(vestibule,5.5,4.76,4.6,stone,alabaster)
	_end(vestibule,5.5,2.38,4.6,0.,3.3,3.35,stone,nickel)
	_end(b,12.,3.12,4.6,-3.25,2.347,3.121,stone,nickel)
	b.box(Vector3(0,2.301,-7.797),Vector3(12.,4.602,.164),stone,0,true)
	vestibule.letters(Vector3(0,3.571,-2.372),"Purification",.143,2.943,bronze)
	for s:float in SIDES:
		b.box(Vector3(s*5.911,2.3,-2.38),Vector3(.178,4.6,11.),stone,0,true)
		var g=vestibule.group(Vector3(s*2.75,0,0),-s*HALF)
		g.box(Vector3(0,2.3,.062),Vector3(4.761,4.6,.124),stone,0,true)
		g.box(Vector3(0,.116,.226),Vector3(4.283,.232,.325),bronze)
		for j in 5:
			var x:=float(j-2)*.757
			g.box(Vector3(x,1.776,.392),Vector3(.748,3.268,.461),alabaster,0,true,.027)
			g.box(Vector3(x,2.142,.633),Vector3(.704,2.319,.048),stone,0,false,.022)
			g.box(Vector3(x-.257,1.931,.674),Vector3(.037,.426,.066),champagne,0,false,.018)
			g.box(Vector3(x-.257,2.244,.671),Vector3(.068,.061,.038),bronze)
			g.box(Vector3(x-.257,2.254,.698),Vector3(.044,.011,.012),silk)
		g.box(Vector3(0,3.584,.418),Vector3(4.414,.348,.902),alabaster,0,false,.129)
		g.box(Vector3(0,3.412,.776),Vector3(4.143,.062,.044),honey)
		_race(g,Vector3(0,.459,.877),3.189,.541,.127,cashmere,true)
		for q:float in SIDES:
			g.seat(Vector3(q*.394,0,.907))
			g.box(Vector3(q*1.074,.217,.827),Vector3(.166,.436,.378),bronze,0,true,.031)
			for k in 3:
				g.cushion(Vector3(q*1.173,.565+k*.081,.863),Vector3(.517,.093,.379),cashmere)
		_bend(g,Vector3(0,3.697,.131),4.486,.778,.076,stone)
		for j in 3:_dot(g,Vector3((j-1)*1.29,4.48,1.568),.075)
		_wash(g,Vector3(0,3.582,1.844),1.512,4.657)
		vestibule.box(Vector3(s*1.224,1.556,-2.312),Vector3(.086,3.111,.147),champagne)
		vestibule.box(Vector3(s*1.224,1.556,-2.229),Vector3(.034,3.012,.043),pearl_light)
	var p=b.group(Vector3(0,.012,-2.57))
	# Tall, uninterrupted travertine drum, cut away only at the offset entry.
	for item in [[.143,.286,4.935,5.116,bronze],[.301,.052,4.912,5.143,honey],[2.152,3.644,5.026,5.133,stone],
		[4.111,.326,4.888,5.151,alabaster],[3.911,.076,4.924,5.071,silk],[4.311,.105,4.962,5.173,cove]]:
		p.arc(Vector3.UP*item[0],item[2],item[3],item[1],.017,5.183,item[4],item[1]>3.)
	for i in 17:
		var a:=lerpf(.019,5.181,float(i)/16.)
		var g=p.group(_circle(5.011,a),a+PI)
		g.box(Vector3(0,2.121,.014),Vector3(.047,3.648,.062),champagne)
		if i%2==0:
			g.box(Vector3(0,2.164,.081),Vector3(.274,3.434,.164),alabaster,0,false,.073)
			g.box(Vector3(0,2.164,.172),Vector3(.067,3.069,.035),linen_light,0,false,.017)
			g.box(Vector3(0,2.187,.217),Vector3(.022,2.923,.072),nickel)
			_wash(g,Vector3(0,2.957,.774),1.652,3.851,"ffdeb2")
		else:
			for n in 5:g.box(Vector3((n-2)*.061,2.134,.043),Vector3(.014,3.547,.022),nickel)
	# A ribbed lantern over the water, with a distinct reflected halo.
	for part in [[4.319,3.043,5.229,.229,alabaster],[4.311,2.994,3.044,.196,champagne],[4.374,2.933,3.026,.088,cove],
		[4.394,2.319,2.928,.095,stone],[4.346,2.247,2.329,.126,nickel],[4.438,1.311,2.255,.119,linen_light]]:
		p.arc(Vector3.UP*part[0],part[1],part[2],part[3],0.,TAU,part[4])
	p.cyl(Vector3.UP*4.417,1.316,.152,alabaster,false,96)
	for i in 24:
		var a:=TAU*i/24.
		_dot(p,_circle(3.767,a)+Vector3.UP*4.197,.073)
		p.box(_circle(1.786,a)+Vector3.UP*4.354,Vector3(.029,.045,1.034),champagne,a)
	for r:float in [1.714,1.763,2.971,3.103]:
		p.arc(Vector3.UP*.005,r,r+.017,.007,.0,TAU,bronze)
	for s:float in SIDES:
		for z:float in [-2.091,2.091]:
			_wash(p,Vector3(s*1.783,3.514,z),2.099,6.849)
	_wash(p,Vector3(0,2.703,0),2.799,4.725,"d4f2ff")
	_fountain(p,service)


func _lathe(g,sections:Array,m):
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sections.size()-1:
		var a=sections[i]
		var c=sections[i+1]
		var slope:=Vector2(c[1]-a[1],a[0]-c[0]).normalized()
		for j in 104:
			var t:=TAU*j/104.
			var u:=TAU*(j+1)/104.
			var z:=_circle(1.,t)
			var y:=_circle(1.,u)
			_quad(surface,z*a[0]+Vector3.UP*a[1],z*c[0]+Vector3.UP*c[1],y*c[0]+Vector3.UP*c[1],y*a[0]+Vector3.UP*a[1],z*slope.x+Vector3.UP*slope.y,y*slope.x+Vector3.UP*slope.y)
	surface.index()
	g._place(surface.commit(),m,Basis.IDENTITY,Vector3.ZERO)


func _fountain(g,controller):
	g.cyl(Vector3.UP*.344,1.344,.676,bronze,true,72)
	g.cyl(Vector3.UP*.095,1.424,.156,alabaster,false,96,1.38)
	g.ring(Vector3.UP*.171,1.369,.034,honey)
	_lathe(g,[[1.352,.173],[1.287,.258],[1.32,.433],[1.447,.604],[1.51,.673],[1.523,.758],[1.503,.804],[1.452,.833],[1.369,.821],[1.336,.785],[1.303,.647]],alabaster)
	g.ring(Vector3.UP*.707,1.517,.014,champagne)
	g.ring(Vector3.UP*.816,1.458,.016,nickel)
	g.ring(Vector3.UP*.264,1.295,.033,champagne)
	_lathe(g,[[.322,.703],[.314,.813],[.198,.93],[.143,1.152],[.161,1.302],[.239,1.366],[.222,1.416],[.0,1.434]],stone)
	g.ring(Vector3.UP*1.364,.237,.017,champagne)
	g.ring(Vector3.UP*1.276,.155,.016,champagne)
	g.ring(Vector3.UP*.823,.316,.019,cove)
	var sheet:=ShaderMaterial.new()
	sheet.shader=WET
	var jet:ShaderMaterial=sheet.duplicate()
	jet.set_shader_parameter("jet",true)
	controller.materials=[sheet,jet]
	g.cyl(Vector3.UP*.743,1.348,.012,sheet,false,96)
	var stream:=SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 33:
		for k in 15:
			var t:=TAU*k/14.
			stream.set_normal(_circle(1.,t))
			stream.set_uv(Vector2(float(k)/14.,float(i)/32.))
			stream.add_vertex(Vector3(sin(t),float(i)/32.,cos(t)))
	for i in 32:
		for k in 14:
			var a:=i*15+k
			for index in [a,a+1,a+16,a,a+16,a+15]:stream.add_index(index)
	var curve:=stream.commit()
	curve.custom_aabb=AABB(Vector3(-.13,.653,.361),Vector3(.26,.813,1.018))
	for i in 4:
		var spout=g.group(Vector3.ZERO,i*HALF)
		spout.box(Vector3(0,1.314,.304),Vector3(.188,.132,.491),champagne,0,false,.049)
		spout.box(Vector3(0,1.316,.542),Vector3(.146,.065,.046),bronze,0,false,.022)
		spout._place(curve,jet,Basis.IDENTITY,Vector3.ZERO)


class WellValve extends Node:
	var cycle:=.0
	var materials:Array=[]
	var last:=-1.
	func pour():
		cycle=6.2

	func _process(dt:float):
		var b=get_parent()
		if not b.is_visible_in_tree():return
		var power:=float(b.get_meta("lights",1.))
		if cycle==0. and is_equal_approx(last,power):return
		last=power
		cycle=maxf(0.,cycle-dt)
		var flow:=smoothstep(.0,1.926,cycle)*smoothstep(.0,.761,6.2-cycle)
		for m in materials:
			m.set_shader_parameter("flow",flow)
			m.set_shader_parameter("power",power)

func _chapel(b):
	# The chapel faces the other way down the promenade. A clear central
	# processional aisle leads between two banks of upholstered pews.
	var g=b.group(Vector3.ZERO,PI)
	var ivory=tint(g,"tile","e8dcc8",.321)
	var lapis_book=g.textile("45635f")
	var plaster=tint(g,"plaster","fff6ea",.52)
	var pew=tint(g,"oak","af9376",.49)
	var cloth=g.textile("c6bdaa")
	_slab(g,7.75,17.51,5.38,ivory,plaster)
	_end(g,7.75,8.755,5.38,.0,3.3,3.35,stone,nickel)
	g.box(Vector3(0,2.69,-8.676),Vector3(7.75,5.38,.158),stone,0,true)
	for s:float in SIDES:
		var wall=g.group(Vector3(3.875*s,0,0),-s*HALF)
		wall.box(Vector3(0,2.69,.084),Vector3(17.234,5.383,.169),stone,0,true)
		wall.box(Vector3(0,.114,.196),Vector3(17.226,.211,.084),bronze)
		wall.box(Vector3(0,.233,.202),Vector3(17.21,.031,.066),champagne)
		wall.box(Vector3(0,3.526,.208),Vector3(17.23,.184,.121),alabaster)
		wall.box(Vector3(0,3.603,.255),Vector3(17.231,.037,.089),cove)
		for i in 7:
			var x:=s*(-5.175+i*2.121)
			wall.box(Vector3(x,1.934,.184),Vector3(.427,3.198,.064),alabaster,0,false,.032)
			wall.box(Vector3(x,2.042,.235),Vector3(.083,2.662,.039),champagne)
			wall.box(Vector3(x,2.155,.251),Vector3(.052,2.207,.042),linen_light)
			if i%2:_wash(wall,Vector3(x,2.331,.713),.897,3.612)
		for x:float in [1.012,1.083,3.369]:
			g.box(Vector3(s*x,.012,.964),Vector3(.021,.005,14.913),champagne)
		for j in 6:
			var place=g.group(Vector3(s*2.106,.009,-1.829+j*1.257),PI)
			place.shade(Vector3.ZERO,2.178,.754)
			place.collider(Vector3(0,.456,0),Vector3(2.081,.798,.538))
			for i in range(-1,2):
				place.seat(Vector3(i*.637,0,.029))
				place.cushion(Vector3(i*.639,.442,.023),Vector3(.637,.141,.539),cloth)
			for q:float in SIDES:
				place.box(Vector3(.984*q,.332,.021),Vector3(.117,.661,.581),pew,0,false,.056)
				place.cushion(Vector3(.984*q,.681,.042),Vector3(.124,.062,.532),cashmere)
				place.box(Vector3(.984*q,.118,.023),Vector3(.13,.048,.578),champagne)
			place.box(Vector3(0,.354,.017),Vector3(2.035,.104,.539),pew,0,false,.041)
			_formed(place,Vector3(0,.304,-.251),Vector2(2.018,2.126),.634,.113,.033,-.064,pew,.197,30)
			_formed(place,Vector3(0,.419,-.185),Vector2(1.891,1.94),.508,.113,.063,-.091,cloth,.237,30)
			_formed(place,Vector3(0,.417,-.325),Vector2(1.89,1.953),.435,.042,.032,-.062,cloth,.205,28)
			place.box(Vector3(0,.553,-.379),Vector3(1.86,.045,.171),pew,0,false,.022)
			place.box(Vector3(0,.578,-.456),Vector3(1.854,.049,.024),champagne,0,false,.011)
			for k in [-1.,1.]:
				place.box(Vector3(k*.749,.517,-.388),Vector3(.03,.066,.132),bronze,0,false,.009)
				place.box(Vector3(k*.749,.605,-.39),Vector3(.191,.059,.072),lapis_book if j%2 else suede,0,false,.008)
				place.box(Vector3(k*.749,.655,-.39),Vector3(.187,.041,.069),alabaster,0,false,.006)
	_vault(g,-8.63,8.648,0.,plaster)
	for j in 7:
		var z:float=-5.175+j*2.121
		_vault(g,z-.183,z+.183,.057,stone)
		_vault(g,z-.113,z-.074,.061,cove if j%2==0 else champagne)
		_vault(g,z+.074,z+.113,.061,champagne)
		if j%2==0:_wash(g,Vector3(0,4.211,z),1.985,6.099,"ffecd0")
	# A concave, stepped sanctuary. Thin warm blades behind fluted stone
	# reflect into the reredos, opening into a double-sided radiance.
	var sanctuary=g.group(Vector3(0,.009,-4.941))
	var flagstone=tint(g,"tile","e2d4ba",.367)
	for part in [[.086,.172,3.188,pew],[.182,.047,3.192,alabaster],[.207,.019,3.205,champagne],[.228,.024,3.198,flagstone]]:
		g.box(Vector3(0,part[0],-6.192),Vector3(part[2]*2.,part[1],4.478),part[3],0,true)
	_ramp(g,Vector3(0,.008,-3.353),2.197,.232,.601,2,ivory,PI)
	for i in 27:
		var t:=float(i-13)/13.
		var a:=PI+1.462*t
		var c= sanctuary.group(_circle(3.232,a),a+PI)
		var h:=4.939-1.223*pow(absf(t),1.36)
		c.box(Vector3(0,(h+.15)*.5,0),Vector3(.379,h-.15,.212),stone,0,true)
		c.box(Vector3(0,(h+.212)*.5,.106),Vector3(.339,h-.219,.215),alabaster,0,false,.077)
		c.box(Vector3(0,h*.51,.219),Vector3(.241,h-.318,.067),linen_light if i in [0,4,8,18,22,26] else stone,0,false,.03)
		c.box(Vector3(-.142,h*.51,.238),Vector3(.027,h-.307,.059),champagne)
		if i%5==3:_wash(c,Vector3(0,2.822,.656),.753,3.022,"ffd793")
	# A luminous, layered mountain horizon in a bronze lens. The central
	# glass catches the real reading lights, and the housing masks the back.
	var centre:=Vector3(0,2.983,-7.396)
	g._place(g._tube(96,1.),bronze,Basis(Vector3.RIGHT,HALF).scaled_local(Vector3(1.238,.132,1.238)),centre-Vector3.BACK*.087)
	var glass=ShaderMaterial.new()
	glass.shader=preload("res://rooms/chapel_glass.gdshader")
	g.quad(centre,2.386,2.386,glass)
	g.ring(centre+Vector3.BACK*.013,1.164,.039,champagne,Vector3(HALF,0,0))
	g.ring(centre+Vector3.BACK*.021,1.236,.043,bronze,Vector3(HALF,0,0))
	g.spot(Vector3(0,4.522,-5.013),centre,Color("fffaee"),1.346,4.678,38.)
	for j in 2:
		var r:=1.278+j*.096
		var pos:=centre-Vector3.BACK*.041
		g.ring(pos,r,.035 if j else .027,champagne if j else cove,Vector3(HALF,0,0))
		for s:float in SIDES:
			g.beam(pos+Vector3(s*r,0,-.023),pos+Vector3(s*r,0,-.291),.017,champagne)
	for s:float in SIDES:
		var p:=Vector3(s*1.833,.248,-6.087)
		g.cyl(p+Vector3.UP*.062,.341,.124,stone,false,48,.301)
		g.cyl(p+Vector3.UP*.546,.085,.915,champagne,true,36,.062)
		g.cyl(p+Vector3.UP*.994,.168,.171,alabaster,false,32,.314)
		for i in 3:
			var q:=p+Vector3((i-1)*.144,1.268+float(i%2)*.074,.036)
			g.cyl(q,.054,.521,alabaster,false,24)
			g.ball(q+Vector3.UP*.295,Vector3(.044,.108,.044),cove)
	var altar=g.group(Vector3(0,.244,-5.393))
	for q:float in SIDES:
		_formed(altar,Vector3(q*.756,0,0),Vector2(.442,.653),.851,.661,.0,.0,stone)
		altar.box(Vector3(.756*q,.093,0),Vector3(.568,.067,.664),champagne,0,false,.033)
	_race(altar,Vector3(0,.837,0),2.69,.977,.079,nickel)
	_race(altar,Vector3(0,.898,0),2.771,1.019,.047,cove)
	_race(altar,Vector3(0,.959,0),2.842,1.047,.114,alabaster,true)
	_race(altar,Vector3(0,1.032,.012),.653,.441,.032,champagne)
	_race(altar,Vector3(0,1.062,.012),.611,.409,.033,lapis_book)
	var reading=altar.group(Vector3(0,1.079,.023))
	reading.scale=Vector3(1.245,1.245,1.245)
	reading.xf=altar.xf*reading.transform
	preload("res://rooms/collection.gd").new()._open_volume(reading,Vector3.ZERO,0)
	for q:float in SIDES:
		for j in 6:
			var a=q*(.595+.063*j)
			altar.box(Vector3(a,.47,.329),Vector3(.017,.649,.023),champagne,0,false,.008)
	_wash(altar,Vector3(0,2.928,-.337),2.079,5.872)
	g.spot(Vector3(0,4.798,-3.053),Vector3(0,1.151,-5.279),Color("fff2d9"),2.75,6.715,31.)


func _vault(g,begin:float,end:float,drop:float,m):
	var arch:=SurfaceTool.new()
	arch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r:=3.754-drop
	var h:=1.659-drop
	var run:=Vector3(0,0,end-begin)
	for i in 80:
		var a:=PI*(i/80.-.5)
		var c:=PI*((i+1)/80.-.5)
		var p:=Vector3(r*sin(a),3.596+h*cos(a),begin)
		var q:=Vector3(r*sin(c),3.596+h*cos(c),begin)
		var n:=Vector3(-h*sin(a),-r*cos(a),0).normalized()
		var v:=Vector3(-h*sin(c),-r*cos(c),0).normalized()
		_quad(arch,p,p+run,q+run,q,n,v)
		if drop>.01:
			_quad(arch,p,p-n*.089,q-v*.089,q,Vector3.FORWARD,Vector3.FORWARD)
			_quad(arch,p+run,p+run-n*.089,q+run-v*.089,q+run,Vector3.BACK,Vector3.BACK)
	arch.index()
	g._place(arch.commit(),m,Basis.IDENTITY,Vector3.ZERO)

func _fenestration(g,width:float,ranges:Array,height:=4.6):
	# Clear laminated glass, an actual cut in the outer wall, and a narrow
	# sill. All sizes measured along the incoming wall, facing local +Z.
	const LOWER:=1.052
	const HEAD:=3.521
	const MID:=(LOWER+HEAD)*.5
	var glass=tint(g,"glass","cbd7da",.149)
	glass.albedo_color.a=.089
	glass.metallic_specular=.116
	var low:float=-width*.5
	for r in ranges:
		var a:float=r[0]
		var c:float=r[1]
		var w:=c-a
		if a>low+.001:g.box(Vector3(.5*(a+low),height*.5,.081),Vector3(a-low,height,.162),stone,0,true)
		low=c
		var pane=g.group(Vector3((a+c)*.5,0,0))
		pane.box(Vector3(0,LOWER*.5,.081),Vector3(w,LOWER,.162),stone,0,true)
		pane.box(Vector3(0,(HEAD+height)*.5,.081),Vector3(w,height-HEAD,.162),stone,0,true)
		pane.quad(Vector3(0,MID,.079),w,HEAD-LOWER,glass)
		pane.collider(Vector3(0,MID,.079),Vector3(w,HEAD-LOWER,.083))
		pane.box(Vector3(0,HEAD+.123,.177),Vector3(w+.233,.251,.283),alabaster,0,false,.052)
		pane.box(Vector3(0,HEAD+.037,.317),Vector3(w+.137,.039,.043),champagne)
		pane.box(Vector3(0,LOWER,.161),Vector3(w+.135,.084,.321),alabaster,0,false,.032)
		pane.box(Vector3(0,LOWER-.061,.209),Vector3(w,.037,.064),pearl_light)
		var count:=ceili(w/1.812)
		for j in count+1:
			var x:=w*(float(j)/count-.5)
			pane.box(Vector3(x,MID,.104),Vector3(.063,HEAD-LOWER,.182),nickel)
			pane.box(Vector3(x,MID,.186),Vector3(.026,HEAD-LOWER,.043),bronze)
		for j in 5:
			pane.block(Vector3(0,HEAD-.081-j*.064,.186),Vector3(w-.026,.031,.137),alabaster,Vector3(.303,0,0))
	if low<width*.5:g.box(Vector3((width*.5+low)*.5,height*.5,.081),Vector3(width*.5-low,height,.162),stone,0,true)
