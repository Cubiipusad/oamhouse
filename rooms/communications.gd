extends "res://rooms/members.gd"
## Watch communications floor. All traffic, feeds and forms are local models.
const MATRIX=preload("res://rooms/communications_matrix.gdshader")
var system:PatchBay
var glass:StandardMaterial3D

func build(b,id:String):
	prepare(b,.854)
	alabaster=tint(b,"ivory","f6f2ec",.412)
	stone=tint(b,"stone","ede4d8",.467)
	bronze=tint(b,"bronze","867663",.377)
	cove=_lamp(b,"ffdbab",1.911)
	silk=_lamp(b,"fff4e2",2.286)
	linen_light=_lamp(b,"ffeccb",1.541)
	housing=tint(b,"bronze","42413d",.412)
	suede=tint(b,"fabric","68625e",.733)
	glass=tint(b,"glass","b3cbcb",.186)
	glass.albedo_color.a=.118
	system=PatchBay.new()
	system.international=id=="international"
	b.add_child(system)
	b.set_meta("comm_controller",system)
	_shell(b,system.international)
	if system.international:_international(b)
	else:_staff(b)
	system.refresh()
	finish(b)


class PatchBay extends Node:
	const CHANNELS=["Data links","Radio relays","Field stations"]
	const CLASSES=["Message routing","Duty transfer","Visitor enquiries"]
	const FORMS=["Dispatch request","Transfer note","Visitor record"]
	const STEPS=[
		["Receive","Record","Assign","Confirm"],
		["Review","Prioritise","Brief","Sign off"],
		["Welcome","Identify","Connect","Follow up"]]
	var page:=0
	var copy:=-1
	var phase:=0.
	var yaw:=.0
	var level:=-1.
	var international:=false
	var office:OfficePlates
	var sphere:Node3D
	var display:Label3D
	var steps:Array[Label3D]=[]
	var slip:Node3D
	var receipt:Label3D
	var finishes:Array[ShaderMaterial]=[]

	func refresh():
		for m in finishes:m.set_shader_parameter("page",page)
		if display:display.text=(CHANNELS[page] if international else CLASSES[page]).to_upper()
		for i in steps.size():steps[i].text=STEPS[page][i]
		yaw=[-.262,1.359,-1.726][page]

	func advance()-> String:
		page=posmod(page+1,3)
		refresh()
		return CHANNELS[page] if international else CLASSES[page]

	func forms()-> String:
		copy=posmod(copy+1,3)
		if office:office.show_record(2,copy)
		phase=1.
		if receipt:receipt.text=FORMS[copy].to_upper()
		return FORMS[copy]

	func _process(dt:float):
		var b=get_parent()
		if not b.is_visible_in_tree():return
		if sphere:
			sphere.rotation.y=lerp_angle(sphere.rotation.y,yaw,1.-exp(-2.316*dt))
		if slip and phase>0.:
			phase=maxf(.0,phase-1.227*dt)
			slip.position.z=1.022+smoothstep(.0,1.,1.-phase)*.491
		var next:=float(b.get_meta("lights",1.))
		if not is_equal_approx(next,level):
			level=next
			for m in finishes:m.set_shader_parameter("energy",next)


func _matrix(g,index:int)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=MATRIX
	m.set_shader_parameter("earth",g.texture("res://art/suites_earth.png"))
	m.set_shader_parameter("surface",index)
	system.finishes.append(m)
	return m


func _caption(b,p:Vector3,m:float,text:String,colour:=Color("f8ecd3"),rot:=Vector3.ZERO)->Label3D:
	var tag=Label3D.new()
	tag.text=text
	tag.font=b.sign_face(m)
	tag.font_size=108
	tag.pixel_size=m/86.
	tag.outline_size=0
	tag.modulate=colour
	tag.double_sided=false
	tag.shaded=false
	tag.position=p
	tag.rotation=rot
	b.add_child(tag)
	return tag

func _shell(b,network:bool):
	var width:=13. if network else 24.
	var core=b.group(Vector3(0,0,-2.38))
	var side:=3.25 if network else -3.25
	var lobby=b.group(Vector3(side,0,5.5))
	var hall:=6.5 if network else 17.5
	var textile=tint(b,"carpet","b2a28f",.853)
	_slab(core,width,11.,4.6,textile,alabaster)
	_slab(lobby,hall,4.76,4.6,textile,alabaster)
	_end(lobby,hall,2.38,4.6,0.,3.32 if network else 3.6,3.35,stone,nickel)
	_fenestration(b.group(Vector3(0,0,-7.88)),width,[[-4.918,-1.129],[1.845,5.07]] if network else [[-10.833,-7.13],[-6.72,-2.673],[5.89,10.163]])
	for s:float in SIDES:
		var g=b.group(Vector3(width*.5*s,0,-2.38),-s*HALF)
		if (s<0.)==network:
			_fenestration(g,11.,[[-3.066,3.084]])
		else:
			g.box(Vector3(0,2.3,.086),Vector3(11.,4.6,.172),stone,0,true)
		g.box(Vector3(0,.119,.171),Vector3(10.961,.224,.084),bronze)
		_bend(g,Vector3(0,3.774,.188),10.733,.764,.107,alabaster)
		g.box(Vector3(0,3.732,.204),Vector3(10.687,.081,.114),champagne)
		g.box(Vector3(0,3.795,.245),Vector3(10.692,.038,.067),silk)
		lobby.box(Vector3(s*(hall*.5-.082),2.3,0),Vector3(.164,4.6,4.76),stone,0,true)
		lobby.box(Vector3(s*(hall*.5-.176),.093,0),Vector3(.087,.182,4.462),bronze)
		lobby.box(Vector3(s*(hall*.5-.51),4.308,0),Vector3(.682,.447,4.472),alabaster)
		lobby.box(Vector3(s*(hall*.5-.815),4.096,.0),Vector3(.085,.042,4.497),silk)
		for j in range(-1,2):_dot(lobby,Vector3(s*(hall*.5-.55),4.091,j*1.321),.057)
		core.box(Vector3(0,4.308,s*5.052),Vector3(width-1.22,.447,.647),alabaster)
		core.box(Vector3(0,4.067,s*4.861),Vector3(width-1.513,.047,.068),silk)
		for j in 6:
			core.box(Vector3(0,4.076,s*(5.004+.036*j)),Vector3(width-2.923,.018,.017),bronze)
	var cut:= -3.25 if network else 8.75
	b.box(Vector3(cut,2.3,3.04),Vector3(6.5,4.6,.16),stone,0,true)
	b.box(Vector3(cut,.116,2.942),Vector3(6.435,.232,.065),bronze)
	var n:=4 if network else 8
	for i in n:
		var x:=width*((i+.5)/n-.5)
		for j in 4:
			var p:=Vector3(x,3.412,-6.115+2.548*j)
			_wash(b,p,1.526,5.918,"ffefd8")
		if not network or i in [0,3]:
			for s:float in SIDES:
				for k in 4:_dot(b,Vector3(x+s*.373,4.519,-5.997+k*2.492),.061)
			core.box(Vector3(x,4.461,0),Vector3(.194,.153,8.462),nickel,0,false,.061)
			core.box(Vector3(x,4.382,0),Vector3(.081,.042,8.357),linen_light,0,false,.021)
	for j in (2 if network else 5):
		var x:=hall*((j+.5)/(2. if network else 5.)-.5)
		_wash(lobby,Vector3(x,3.013,0),1.934,5.132)
		for q:float in SIDES:_dot(lobby,Vector3(x,4.516,q*1.193),.082)
	for part in [[1.562,1.679,.123,champagne],[1.456,1.568,.134,silk],[1.358,1.448,.131,alabaster]]:
		lobby.arc(Vector3(0,4.344,0),part[0],part[1],part[2],.0,TAU,part[3])


func _panel(g,p:Vector3,w:float,h:float,m):
	g.box(p,Vector3(w+.082,h+.082,.103),housing,.0,false,.044)
	g.quad(p+Vector3.BACK*.056,w,h,m)


func _arc_display(b,p:Vector3,width:float,height:float,bow:float,lean:float,material:Material):
	# Bonded glass, eased backward around its long axis. The same centre and
	# opening angle drive the emissive face, the bezel and the fine nickel lip.
	var g=b.group(p)
	g.rotation.x=-lean
	g.xf=b.xf*g.transform
	var r:=(width*width*.25+bow*bow)/(2.*bow)
	var a:=asin(width*.5/r)
	var c:=Vector3(0,0,r)
	g.arc(c,r+.008,r+.091,height+.074,PI-a-.041/r,PI+a+.041/r,housing)
	g.arc(c,r+.092,r+.11,height+.081,PI-a-.042/r,PI+a+.042/r,nickel)
	for s:float in SIDES:
		g.arc(c+Vector3.UP*(s*(height*.5+.022)),r-.007,r+.014,.028,PI-a-.042/r,PI+a+.042/r,bronze)
		g.box(Vector3(s*(width*.5+.016),0,bow),Vector3(.034,height+.039,.028),bronze,-s*a)
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 65:
		var u:=k/64.
		var phi:=a*(u*2.-1.)
		var n:=Vector3(-sin(phi),0,cos(phi))
		for s:float in SIDES:
			tool.set_normal(n)
			tool.set_uv(Vector2(u,.5-.5*s))
			tool.add_vertex(c-r*n+Vector3.UP*height*.5*s)
		if k<64:
			var first:=k*2
			for index in [0,1,3,0,3,2]:tool.add_index(first+index)
	g._place(tool.commit(),material,Basis.IDENTITY,Vector3.ZERO)
	g.root.terminals.append([g.xf,3,"panorama",Vector2(width,height),material])
	return g


func _touch(b,p:Vector3,width:float,height:float,mat:Material,tilt:float=.094):
	# The port's brushed shell and the face are mounted to one physical plane.
	var g=b.group(p)
	g.rotation.x=tilt-HALF
	g.xf=b.xf*g.transform
	g.box(Vector3(0,0,-.031),Vector3(width+.082,height+.078,.044),nickel,0,false,.021)
	g.box(Vector3(0,0,-.012),Vector3(width+.046,height+.051,.022),housing,0,false,.01)
	g.quad(Vector3.ZERO,width,height,mat)
	g.root.terminals.append([g.xf,3,"tablet",Vector2(width,height)])
	return g


func _listen(g,s:float):
	# A low wireless headset on a machined charging shoe.
	var c=g.group(Vector3(s*.679,.811,-.079),-s*.481)
	_race(c,Vector3(0,.023,0),.293,.195,.044,nickel)
	c.box(Vector3(0,.166,-.043),Vector3(.031,.257,.014),bronze)
	c.box(Vector3(0,.292,-.022),Vector3(.094,.024,.094),housing,0,false,.011)
	for i in 10:
		var a:float=(i/10.-.5)*PI
		var d:float=((i+1.)/10.-.5)*PI
		c.beam(Vector3(.127*sin(a),.177+.128*cos(a),.0),Vector3(.127*sin(d),.177+.128*cos(d),.0),.013,bronze)
	for q:float in SIDES:
		c.ellipsoid(Vector3(q*.116,.126,.0),Vector3(.068,.124,.113),housing,Vector3(.0,.0,-q*.166))
		c.ellipsoid(Vector3(q*.093,.126,.0),Vector3(.051,.113,.106),cashmere,Vector3(.0,.0,-q*.166))
		c.ellipsoid(Vector3(q*.148,.126,.0),Vector3(.018,.061,.072),champagne,Vector3(.0,.0,-q*.166))
	c.box(Vector3(0,.023,.099),Vector3(.041,.008,.015),linen_light)


func _link_table(b):
	# Three operators can annotate the flat, map-registered link surface under
	# the west window. The phosphor rings stay live with the main globe.
	var g=b.group(Vector3(-4.411,.013,-2.882),HALF)
	g.shade(Vector3.ZERO,3.404,1.657)
	for s:float in SIDES:
		var a:=Vector3(s*1.012,0.,0)
		_race(g,a+Vector3.UP*.062,1.099,.693,.102,bronze)
		_formed(g,a+Vector3.UP*.112,Vector2(.898,.657),.524,.587,.049,.0,stone)
		_race(g,a+Vector3.UP*.625,.773,.626,.051,champagne)
	for slab in [[.669,3.353,1.271,.077,nickel],[.716,3.434,1.309,.032,honey],
		[.766,3.476,1.369,.073,alabaster],[.817,3.383,1.284,.044,housing]]:
		_race(g,Vector3.UP*slab[0],slab[1],slab[2],slab[3],slab[4],slab[0]==.766)
	_touch(g,Vector3(0,.858,0),2.266,1.098,_matrix(g,9),.0)
	for s:float in SIDES:
		g.ring(Vector3(s*1.421,.846,.0),.163,.009,nickel)
		g.ring(Vector3(s*1.421,.846,.0),.136,.006,honey)
		g.cyl(Vector3(s*1.421,.856,.0),.073,.031,bronze)
		g.cyl(Vector3(s*1.421,.874,.0),.048,.009,alabaster)
		_seat(g,Vector3(.731*s,.003,-1.197),-.118*s,cashmere,true)
	_seat(g,Vector3(0,.003,1.261),PI,cashmere,true)
	g.beam(Vector3(-1.141,.854,-.602),Vector3(-.813,.854,-.602),.013,champagne)


func _sound_gallery(b):
	var g=b.group(Vector3(-3.216,0,2.941),PI)
	# Acoustic return around two live positions. The narrow vertical reveals
	# are indirectly lit. No vintage patch racks or panelling interrupt them.
	for s:float in SIDES:
		g.box(Vector3(s*2.366,2.297,.064),Vector3(1.011,4.574,.123),bronze,0,true,.036)
		for j in 6:
			var x:=s*(1.945+.167*j)
			g.box(Vector3(x,2.021,.166),Vector3(.143,3.974,.123+.082*cos(j*1.08)),stone,0,false,.044)
		g.box(Vector3(s*2.931,2.017,.149),Vector3(.057,3.942,.102),honey,0,false,.016)
	g.box(Vector3(0,3.451,.235),Vector3(4.644,.511,.445),alabaster,0,false,.082)
	g.letters(Vector3(0,3.447,.467),"Voice studio",.163,3.978,shadow,.0,.169)
	g.box(Vector3(0,3.188,.401),Vector3(4.314,.036,.076),silk)
	var board=_arc_display(g,Vector3(0,2.187,.224),4.396,1.672,.217,.031,_matrix(g,6))
	_caption(board,Vector3(0,.518,.037),.085,"DUPLEX    /    02")
	var desk=g.group(Vector3(0,0,1.128))
	_race(desk,Vector3(0,.385,-.117),3.723,.646,.721,stone,true)
	_race(desk,Vector3(0,.677,.0),4.212,.991,.129,bronze)
	_race(desk,Vector3(0,.754,.0),4.262,1.014,.032,honey)
	_race(desk,Vector3(0,.782,.0),4.319,1.071,.064,alabaster,true)
	for s:float in SIDES:
		var q=desk.group(Vector3(.988*s,0,.0),-s*.081)
		_touch(q,Vector3(0,.913,.073),1.022,.442,_matrix(g,10 if s<0 else 6),.227)
		_listen(q,s)
		_microphone(q,Vector3(-s*.644,.815,.102),.0,true)
		_seat(q,Vector3(.0,.015,1.097),PI,cashmere,true)
		g.spot(Vector3(s*1.138,3.879,1.637),Vector3(s*.891,.926,1.161),Color("ffedcd"),1.182,3.721,36.)
	g.box(Vector3(0,3.99,.626),Vector3(5.976,.204,1.229),alabaster,0,false,.084)
	g.box(Vector3(0,3.889,1.011),Vector3(5.483,.033,.051),cove)


func _globe_console(b):
	var g=b.group(Vector3(6.311,0,-2.499),-HALF)
	# A single curved viewing wall, flanked by two tall, independent
	# instrument columns. The focal axis crosses the centre of the globe.
	for s:float in SIDES:
		var q=g.group(Vector3(s*3.313,.0,.329),-s*.139)
		q.box(Vector3(0,1.903,.0),Vector3(1.398,3.799,.308),stone,0,true,.081)
		q.box(Vector3(s*.681,1.897,.144),Vector3(.046,3.574,.044),champagne)
		q.box(Vector3(s*.632,1.897,.148),Vector3(.028,3.579,.054),honey)
		q.letters(Vector3(0,3.123,.168),"Channels" if s>0 else "Field links",.089,1.093,shadow,0,.091)
		_panel(q,Vector3(0,2.097,.22),1.058,1.683,_matrix(q,8 if s>0 else 10))
		q.box(Vector3(0,.531,.211),Vector3(1.207,1.061,.442),alabaster,0,true,.066)
		q.box(Vector3(0,1.029,.189),Vector3(1.258,.041,.522),bronze,0,false,.011)
		_touch(q,Vector3(0,1.127,.31),.692,.348,_matrix(q,7),.218)
		g.box(Vector3(s*2.444,2.301,.142),Vector3(.136,4.579,.286),alabaster,0,false,.05)
		g.box(Vector3(s*2.444,2.219,.303),Vector3(.027,4.321,.049),silk)
	g.box(Vector3(0,3.617,.269),Vector3(4.823,.359,.517),stone,0,false,.067)
	g.box(Vector3(0,3.454,.526),Vector3(4.711,.019,.061),honey)
	_arc_display(g,Vector3(0,2.248,.155),4.347,2.108,.257,.0,_matrix(g,5))
	system.display=_caption(g,Vector3(0,3.639,.541),.158,"",Color("30271f"))
	for i in 4:
		var x:float=(i-1.5)*1.066
		var q=g.group(Vector3(x,0,.474))
		q.box(Vector3(0,.472,.0),Vector3(1.057,.884,.482),stone,0,true,.011)
		q.box(Vector3(0,.798,.253),Vector3(.71,.042,.028),bronze,0,false,.008)
	g.box(Vector3(0,.939,.483),Vector3(4.364,.087,.633),alabaster,0,false,.042)
	var console=g.group(Vector3(0,0,1.456))
	console.shade(Vector3.ZERO,3.411,1.157)
	for s:float in SIDES:
		var p:=Vector3(s*1.112,.0,-.111)
		_race(console,p+Vector3.UP*.054,.868,.643,.098,bronze)
		_formed(console,p+Vector3.UP*.096,Vector2(.663,.517),.602,.495,.079,.034,stone)
		_race(console,p+Vector3.UP*.655,.737,.508,.067,champagne)
	_race(console,Vector3(0,.709,.0),3.582,1.095,.093,bronze)
	_race(console,Vector3(0,.774,.0),3.624,1.116,.071,alabaster,true)
	# A tilted desktop panorama, two angled auxiliary screens and a
	# single swivel position. The user has space to approach from either side.
	_arc_display(console,Vector3(0,1.214,-.271),1.369,.539,.077,.273,_matrix(b,10))
	console.box(Vector3(0,.916,-.344),Vector3(.406,.264,.089),nickel,0,false,.043)
	_touch(console,Vector3(0,.861,.257),1.027,.271,_matrix(b,8),.102)
	for s:float in SIDES:
		var wing=console.group(Vector3(s*.986,0,.0),-s*.338)
		_touch(wing,Vector3(0,.943,.014),.512,.384,_matrix(b,6 if s<0 else 7),.545)
		wing.box(Vector3(0,.846,-.046),Vector3(.39,.101,.198),bronze,0,false,.043)
		for j in 3:
			wing.box(Vector3((j-1)*.14,.828,.313),Vector3(.116,.032,.061),linen_light if j==1 else housing,0,false,.011)
	_microphone(console,Vector3(-1.389,.811,-.141),.0,true)
	_president(console,Vector3(.0,.016,1.193),PI,1.227,.801,cashmere,nickel)
	b.light(Vector3(4.34,2.141,-2.494),Color("dbeaff"),.609,3.456)


func _intake(b):
	# Visitors meet a seat and the live summary, not a row of equipment racks.
	var bench=b.group(Vector3(.797,0,5.315),HALF)
	bench.sofa(Vector3.ZERO,2.374,0.,"ivory")
	bench.box(Vector3(0,2.037,-.611),Vector3(3.293,2.89,.057),alabaster,0,false,.027)
	bench.art(Vector3(0,2.098,-.567),2.681,1.561,0.,5)
	bench.box(Vector3(0,3.463,-.434),Vector3(3.425,.109,.373),bronze,0,false,.036)
	bench.box(Vector3(0,3.411,-.313),Vector3(3.321,.036,.062),cove)
	bench.spot(Vector3(0,3.363,.423),Vector3(0,1.571,-.528),Color("ffe8c4"),1.531,3.978,35.)
	var port=b.group(Vector3(6.303,.01,5.357),-HALF)
	_arc_display(port,Vector3(0,1.983,.206),3.374,1.489,.154,.012,_matrix(b,3))
	port.box(Vector3(0,3.091,.213),Vector3(3.948,.534,.267),alabaster,0,false,.074)
	port.letters(Vector3(0,3.096,.359),"International",.176,3.556,shadow,0,.157)
	port.box(Vector3(0,.444,.311),Vector3(3.713,.838,.616),stone,0,true,.069)
	port.box(Vector3(0,.906,.349),Vector3(3.821,.117,.697),alabaster,0,false,.05)
	port.box(Vector3(0,.819,.628),Vector3(3.672,.024,.057),honey)
	for j in 4:
		_caption(port,Vector3((j-1.5)*.802,1.627,.334 if j in [0,3] else .268),.068,["London","Cairo","Mumbai","Tokyo"][j])
	_caption(port,Vector3(0,2.471,.232),.098,"RELAY NETWORK")


# Three locally drawn staff applications. A single surface per role is shared
# by the casework desk and the standing terminal at the entrance.
class OfficeFrame extends Control:
	const B=preload("res://build.gd")
	const ROLES=["Staff files","Mail desk","Staff forms"]
	const LINES=[
		["Appointments","Duty records","Leave requests","Visiting staff"],
		["Internal post","Priority handover","Collection desk","Outgoing tray"],
		["Dispatch request","Transfer note","Visitor record","Issue register"]]
	const SECOND=[
		["Team assignments","Current rotation","Pending review","Temporary passes"],
		["Distribution list","Duty coordinator","Incoming items","Dispatch manifest"],
		["Mail and supplies","Duty and assets","Access record","Signed copies"]]
	const HUES=["204d57","425677","705840"]
	const INK=Color("253b42")
	const PAPER=Color("f7f3e9")
	const GOLD=Color("edcc93")
	var role:int
	var selected:int=0

	func _font(p:Vector2,label:String,px:int,ink:Color,weight=508,caps=false):
		draw_string(B.sign_face(.082 if caps else .009,weight),p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

	func _draw():
		var tone=Color(HUES[role])
		var pearl=PAPER.lerp(tone,.133)
		draw_rect(Rect2(0,0,1000,625),PAPER)
		draw_rect(Rect2(0,0,1000,118),tone)
		_font(Vector2(39,77),ROLES[role],51,PAPER,529)
		_font(Vector2(654,68),"STAFF SERVICES",24,GOLD,501,true)
		draw_rect(Rect2(0,118,383,507),PAPER.lerp(tone,.045))
		for i in 4:
			var top=154.+i*103.
			var active=i==selected
			if active:
				draw_rect(Rect2(23,top,344,91),tone)
				draw_rect(Rect2(23,top,7,91),GOLD)
			_font(Vector2(47,top+37.),LINES[role][i],28,PAPER if active else INK,536)
			_font(Vector2(47,top+68.),SECOND[role][i],22,GOLD if active else tone)
		var ink=tone.lerp(PAPER,.4)
		_font(Vector2(434,205),LINES[role][selected],38,tone,562)
		draw_line(Vector2(435,228),Vector2(937,228),ink,3.)
		match role:
			0:
				draw_circle(Vector2(517,325),55.,pearl,true,-1.,true)
				draw_circle(Vector2(517,317),18.,tone,true,-1.,true)
				draw_arc(Vector2(517,365),30.,PI,TAU,37,tone,13.,true)
				for i in 3:
					_font(Vector2(610,300+i*39),["Team","Station","Hours"][i],22,ink)
					_font(Vector2(724,300+i*39),["Operations","East wing","09.00 – 17.00"][i],23,tone)
				for i in 5:
					var pos=Vector2(447.+96.*i,444.)
					draw_rect(Rect2(pos,Vector2(83,68)),pearl)
					_font(pos+Vector2(12.,30.),["Mon","Tue","Wed","Thu","Fri"][i],21,tone)
					draw_rect(Rect2(pos+Vector2(12,44),Vector2(59,6)),tone if i!=3 else GOLD)
			1:
				for j in 4:
					var pos=Vector2(446.,268.+70.*j)
					draw_rect(Rect2(pos,Vector2(47.,32.)),tone,false,3.)
					draw_polyline(PackedVector2Array([pos,pos+Vector2(23.5,18.),pos+Vector2(47.,0.)]),tone,3.,true)
					_font(pos+Vector2(77,27),["Member services","Training desk","Treasury","Council office"][j],26,INK)
					draw_circle(pos+Vector2(453.,14.),7.,tone if j!=2 else GOLD,true,-1.,true)
			2:
				for j in 3:
					var top=268.+73.*j
					_font(Vector2(452.,top+21.),["Requested by","Department","Reference"][j],23,INK)
					draw_rect(Rect2(656.,top-8.,265.,45.),pearl)
				_font(Vector2(453,525),"Signed",23,INK)
				draw_line(Vector2(656.,527.),Vector2(921.,527.),tone,2.)
		draw_rect(Rect2(429.,561.,504.,4.),pearl)


class OfficePlates extends Node:
	var screens:Array[StandardMaterial3D]=[]
	var cards:Array[OfficeFrame]=[]
	var panels:Array[SubViewport]=[]
	var pages=[0,0,0]

	func prepare():
		for i in 3:
			var mat=StandardMaterial3D.new()
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color=Color("e8e4dc")
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
			screens.append(mat)

	func _process(_dt):
		if not get_parent().is_visible_in_tree():return
		set_process(false)
		if DisplayServer.get_name()=="headless":return
		for i in 3:
			var pane:=SubViewport.new()
			pane.disable_3d=true
			pane.size=Vector2i(1000,625)
			pane.render_target_update_mode=SubViewport.UPDATE_ONCE
			add_child(pane)
			var card:=OfficeFrame.new()
			card.role=i
			card.selected=pages[i]
			card.size=Vector2(pane.size)
			pane.add_child(card)
			cards.append(card)
			panels.append(pane)
			screens[i].albedo_texture=pane.get_texture()

	func show_record(role:int,item:int)->String:
		pages[role]=posmod(item,4)
		if cards.size()>role:
			cards[role].selected=pages[role]
			cards[role].queue_redraw()
			panels[role].render_target_update_mode=SubViewport.UPDATE_ONCE
		return OfficeFrame.LINES[role][pages[role]]

	func advance(role:int)->String:
		return show_record(role,pages[role]+1)


func _display_case(g,p:Vector3,w:float,which:int):
	var q=g.group(p)
	var h:float=w*.625
	q.rotation.x=-.126
	q.xf=g.xf*q.transform
	q.box(Vector3.ZERO,Vector3(w+.038,h+.051,.036),nickel,0,false,.016)
	q.box(Vector3(0,.008,.017),Vector3(w+.021,h+.026,.011),housing,0,false,.005)
	q.quad(Vector3(0,.01,.025),w,h,system.office.screens[which])
	q.root.terminals.append([q.xf.translated_local(Vector3(0,.01,.025)),which,"desk",Vector2(w,h)])


func _letters(g,p:Vector3,amount:int,yaw:float):
	var pile=g.group(p,yaw)
	for k in amount:
		var item=pile.group(Vector3(.008*sin(k*2.),.006*k,.007*cos(k)),.013*k)
		item.box(Vector3(0,.002,0),Vector3(.229,.005,.143),alabaster if k%2 else biscuit)
		if k==amount-1:
			for s:float in SIDES:
				item.beam(Vector3(.113*s,.005,-.064),Vector3(0,.005,.006),.0016,bronze)
			item.box(Vector3(0,.006,.039),Vector3(.083,.002,.009),nickel)


func _dispatch_point(g,i:int):
	# Files, post and forms each get a distinct working surface and tool.
	var side:=1. if i!=1 else -1.
	var dx:float=side*.287
	var paper=tint(g,"ivory","fdfbf5",.559)
	_race(g,Vector3(0,.738,.131),2.258,.982,.071,alabaster,true)
	_race(g,Vector3(0,.693,.131),2.207,.952,.026,bronze)
	g.box(Vector3(-side*.751,.348,.072),Vector3(.473,.656,.669),stone,0,true,.042)
	for j in 3:
		g.box(Vector3(-side*.752,.149+j*.198,.428),Vector3(.425,.175,.055),alabaster,0,false,.021)
		g.box(Vector3(-side*.752,.193+j*.198,.463),Vector3(.187,.021,.045),bronze,0,false,.008)
	g.box(Vector3(side*.849,.357,.109),Vector3(.089,.674,.676),nickel,0,false,.042)
	g.box(Vector3(side*.841,.046,.107),Vector3(.129,.085,.701),bronze,0,false,.023)
	var desk=g.group(Vector3(dx,.779,.037))
	_race(desk,Vector3(0,.013,0),.311,.194,.021,nickel)
	desk.box(Vector3(0,.163,-.061),Vector3(.083,.305,.043),nickel,0,false,.019)
	_display_case(desk,Vector3(.0,.344,0),.754,i)
	desk.box(Vector3(.0,.014,.369),Vector3(.473,.024,.148),nickel,0,false,.009)
	for row in range(5):
		for col in range(15):
			if row==4 and col>3 and col<11:continue
			desk.box(Vector3((col-7)*.029,.029,.369+(row-2)*.026),Vector3(.025,.006,.021),paper)
	desk.box(Vector3(.0,.029,.421),Vector3(.201,.006,.021),paper,0,false,.003)
	desk.ellipsoid(Vector3(.329,.023,.367),Vector3(.081,.048,.115),alabaster,Vector3(-.15,.0,.0))
	desk.ellipsoid(Vector3(.329,.044,.341),Vector3(.008,.009,.021),bronze,Vector3(-.15,0,0))
	_seat(g,Vector3(dx,.0,1.026),PI,cashmere,true)
	var q=g.group(Vector3(-side*.581,.781,.016))
	if i==0:
		# Angled filing stand with individual cloth-bound folders and tabs.
		q.box(Vector3(0,.037,.0),Vector3(.604,.074,.318),bronze,0,false,.028)
		for j in 7:
			var f=q.group(Vector3((j-3)*.072,.083,0))
			f.box(Vector3(0,.146,.0),Vector3(.063,.287,.263),[suede,stone,housing][j%3],0,false,.006)
			f.box(Vector3(0,.189,.136),Vector3(.039,.137,.009),alabaster)
			f.box(Vector3(0,.268,.137),Vector3(.039,.019,.009),champagne)
		_book(q,Vector3(.157,.029,.382),2,.016)
	elif i==1:
		for j in 3:
			q.box(Vector3(0,.029+j*.108,0),Vector3(.547,.027,.329),nickel,0,false,.012)
			_letters(q,Vector3(.0,.047+j*.108,0),4+j,.053)
		for s:float in SIDES:
			q.box(Vector3(.252*s,.143,-.05),Vector3(.023,.241,.143),bronze)
		_letters(q,Vector3(-.014,-.002,.327),4,-.117)
	else:
		var scan=q.group(Vector3(.042,0,0))
		scan.box(Vector3(0,.069,0),Vector3(.627,.138,.389),housing,0,false,.057)
		scan.box(Vector3(0,.162,0),Vector3(.602,.081,.381),alabaster,0,false,.037)
		scan.box(Vector3(0,.072,.199),Vector3(.403,.059,.021),shadow)
		scan.box(Vector3(.201,.171,.191),Vector3(.091,.017,.023),honey)
		scan.box(Vector3(0,.062,.287),Vector3(.207,.011,.234),paper)
		for j in 6:scan.box(Vector3(0,.069,.241+j*.021),Vector3(.161,.003,.003),bronze)


func _international(b):
	b.set_meta("comm_button",Vector3(0,.012,-.1))
	b.set_meta("comm_positions",[Vector3(-4.41,.012,-.69),Vector3(3.13,.012,-1.11)])
	var table=b.group(Vector3(0,.014,-2.484))
	table.shade(Vector3.ZERO,3.984,3.984)
	for item in [[1.531,.13,.261,bronze],[1.46,.304,.072,cove],[1.613,.549,.39,stone],[1.791,.798,.103,nickel],
		[1.873,.882,.084,housing],[1.426,.931,.048,champagne],[1.315,.976,.046,glass]]:
		table.cyl(Vector3.UP*item[1],item[0],item[2],item[3],item[1]==.798,80)
	for r:float in [1.784,1.819,1.846]:table.ring(Vector3.UP*.932,r,.009,honey)
	for j in 8:
		var a:=TAU*j/8.
		var g=table.group(_circle(1.568,a),a)
		g.block(Vector3(0,.967,0),Vector3(.748,.113,.343),bronze,Vector3(.301,0,0))
		var panel:=Transform3D(Basis(Vector3.RIGHT,.301-HALF),Vector3(0,1.027,.023))
		g.quad(panel.origin,.706,.269,_matrix(b,[6,7,8,10][j%4]),panel.basis.get_euler())
		g.root.terminals.append([g.xf*panel,3,"desk",Vector2(.706,.269)])
	for s:float in SIDES:
		table.box(Vector3(s*1.267,1.568,0),Vector3(.089,1.228,.169),champagne)
		table.box(Vector3(s*1.266,1.476,.087),Vector3(.037,1.003,.038),honey)
		table.cyl(Vector3(s*1.267,.949,0),.165,.115,bronze)
		_disc(table,Vector3(s*1.265,2.158,.041),.113,.188,nickel)
	table.ring(Vector3.UP*2.158,1.254,.031,nickel,Vector3(HALF,0,0))
	table.ring(Vector3.UP*2.158,1.221,.012,honey,Vector3(HALF,0,0))
	_globe(table)
	for item in [[4.221,1.881,2.097,.136,stone],[4.134,1.779,1.932,.045,cove],[4.259,1.632,1.746,.23,nickel],[4.179,1.578,1.655,.093,silk]]:
		table.arc(Vector3.UP*item[0],item[1],item[2],item[3],.0,TAU,item[4])
	table.cyl(Vector3.UP*4.382,1.848,.25,stone,false,72)
	for i in 12:_dot(table,_circle(1.217,TAU*i/12.)+Vector3.UP*4.266,.045)
	_wash(table,Vector3(0,3.536,.748),1.143,4.682,"e6f5ff")
	_intake(b)
	_sound_gallery(b)
	_globe_console(b)
	_link_table(b)
	for q:float in SIDES:
		b.box(Vector3(q*3.283,.427,-7.181),Vector3(5.32,.857,.537),alabaster,0,true,.063)
		b.box(Vector3(q*3.284,.911,-7.14),Vector3(5.443,.077,.631),nickel,0,false,.038)
		for i in 7:
			b.box(Vector3(q*3.284+(i-3)*.717,.441,-6.907),Vector3(.699,.709,.057),stone,0,false,.026)
			b.box(Vector3(q*3.284+(i-3)*.717,.707,-6.86),Vector3(.361,.031,.052),champagne)
	b.box(Vector3(.351,1.964,-7.552),Vector3(1.567,3.878,.289),alabaster,0,false,.066)
	b.letters(Vector3(.351,2.624,-7.392),"Links",.139,1.067,shadow,0,.146)
	_panel(b,Vector3(.351,1.932,-7.352),1.211,.789,_matrix(b,7))
	for s:float in SIDES:
		b.box(Vector3(.351+s*.714,1.967,-7.393),Vector3(.033,3.693,.039),cove)


func _station(x:float,y:float)->Vector3:
	var u:=deg_to_rad(x)
	var v:=deg_to_rad(y)
	return _circle(cos(v),u)+Vector3.UP*sin(v)


func _globe(g):
	# Globe and cable tracks share an equirectangular projection. Authoring
	# in longitude and latitude keeps the relay dots on the real coastlines.
	var earth:=Node3D.new()
	g.add_child(earth)
	earth.position=Vector3(0,2.158,0)
	system.sphere=earth
	var mesh:=SphereMesh.new()
	mesh.radius=1.083
	mesh.height=2.166
	mesh.radial_segments=112
	mesh.rings=67
	var globe:=MeshInstance3D.new()
	globe.mesh=mesh
	globe.material_override=_matrix(g,0)
	globe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	earth.add_child(globe)
	var places:=[[-.1,51.5],[-73.93,40.7],[-118.25,34.06],[-43.18,-22.94],[3.4,6.47],[18.42,-33.91],[30.05,30.02],[72.88,19.07],[103.89,1.37],[139.76,35.68],[151.1,-33.84],[2.35,48.85]]
	var wires:=SurfaceTool.new()
	wires.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices:=0
	var circuits:=[[0,1,2,3,4,0,6,7,8,9,10,5,4],[11,1,3,5,4,11,6,8,10,2],[7,4,6,11,1,0,7,10,8,9]]
	for mode in 3:
		var route=circuits[mode]
		for i in route.size()-1:
			var a=places[route[i]]
			var c=places[route[i+1]]
			var first:=_station(a[0],a[1])
			var last:=_station(c[0],c[1])
			var axis:=first.cross(last).normalized()
			var offset:=indices
			indices+=287
			for j in 41:
				var t:=j/40.
				var n:=first.slerp(last,t)
				var p:=n*(1.081+.13*sin(t*PI))
				for k in 7:
					var bend:=axis.rotated(axis.cross(n),k*TAU/6.)
					wires.set_color(Color(mode*.5,float(i)/12.,0.))
					wires.set_uv(Vector2(t,k/6.))
					wires.set_normal(bend)
					wires.add_vertex(p+.0081*bend)
			for j in 40:
				for k in 6:
					var index:=offset+j*7+k
					for m in [index,index+1,index+8,index,index+8,index+7]:wires.add_index(m)
	var cords:=MeshInstance3D.new()
	cords.mesh=wires.commit()
	cords.material_override=_matrix(g,1)
	cords.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	earth.add_child(cords)
	var station_mesh:=SphereMesh.new()
	station_mesh.radial_segments=12
	station_mesh.rings=6
	for point in places:
		var lamp:=MeshInstance3D.new()
		lamp.mesh=station_mesh
		lamp.position=_station(point[0],point[1])*1.085
		lamp.scale=Vector3.ONE*.041
		lamp.material_override=linen_light
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		earth.add_child(lamp)

func _staff(b):
	system.office=OfficePlates.new()
	system.office.prepare()
	b.add_child(system.office)
	b.set_meta("staff_terminals",system.office)
	b.set_meta("staff_points",[Vector3(3.679,.012,4.423),Vector3(3.679,.012,5.516),Vector3(3.679,.012,6.609)])
	b.set_meta("staff_forms",Vector3(-6.6,.012,2.31))
	b.set_meta("comm_button",Vector3(4.11,.012,-2.32))
	# A glazed elevation with an uninterrupted opening at the west end of
	# the first training row. The intake and the teaching spaces share light.
	var classroom=b.group(Vector3(1.752,0,-2.38),HALF)
	# Two independent glazed runs stop short of the 2.4 m clear doorway.
	_fenestration(classroom.group(Vector3(-4.49,0,0)),2.02,[[-.792,.796]])
	_fenestration(classroom.group(Vector3(2.215,0,0)),6.57,[[-2.989,2.873]])
	classroom.box(Vector3(-2.275,3.947,.079),Vector3(2.411,1.301,.158),stone,0,true)
	for x:float in [-3.488,-1.061]:
		classroom.box(Vector3(x,1.711,.077),Vector3(.112,3.422,.291),nickel,0,true)
		classroom.box(Vector3(x,1.712,-.077),Vector3(.038,3.211,.048),linen_light)
	var sign=b.group(Vector3(1.714,0,-.1),-HALF)
	sign.box(Vector3.ZERO+Vector3.UP*3.356,Vector3(3.538,.504,.088),alabaster)
	sign.letters(Vector3(0,3.355,.054),"Staff training",.141,3.191,shadow,0,.149)
	b.box(Vector3(3.589,2.302,3.04),Vector3(3.844,4.604,.16),stone,0,true)
	var counter=b.group(Vector3(-7.024,.011,.959))
	for item in [[.117,.236,1.063,bronze],[.267,.068,1.099,cove],[.593,.632,1.141,stone],
		[.931,.044,1.151,champagne],[.988,.064,1.211,alabaster]]:
		_race(counter,Vector3(0,item[0],0),6.384,item[2],item[1],item[3],item[1]>.49)
	for j in [-5,-4,-3,3,4,5]:counter.box(Vector3(j*.459,.582,.569),Vector3(.018,.576,.021),champagne)
	counter.letters(Vector3(.0,.606,.583),"Staff forms",.128,2.223,shadow,0,.147)
	for s:float in SIDES:
		counter.monitor(Vector3(s*2.107,1.022,-.117),PI,2)
		_tablet(counter,Vector3(s*1.188,1.022,.288),.0)
		_seat(counter,Vector3(s*2.107,0,-1.051),0.,cashmere)
	# The selected physical form slides out of the front slot.
	var f=counter.group(Vector3(.424,1.022,.01))
	f.box(Vector3(0,.188,0),Vector3(.909,.375,.551),bronze,0,false,.051)
	f.box(Vector3(0,.188,.278),Vector3(.777,.232,.044),housing,0,false,.016)
	f.box(Vector3(0,.144,.301),Vector3(.578,.048,.026),shadow)
	f.box(Vector3(0,.292,.308),Vector3(.067,.016,.016),linen_light)
	f.box(Vector3(0,.111,.431),Vector3(.581,.048,.401),nickel,0,false,.019)
	var slip:=Node3D.new()
	b.add_child(slip)
	system.slip=slip
	slip.position=Vector3(-6.6,1.185,1.511)
	var card:=MeshInstance3D.new()
	slip.add_child(card)
	card.mesh=b._round(Vector3(.448,.009,.479),.004)
	card.material_override=alabaster
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	system.receipt=_caption(b,Vector3(0,.007,-.099),.022,"DISPATCH REQUEST",Color("343a40"),Vector3(-HALF,0,0))
	system.receipt.reparent(slip,false)
	for k in 6:
		var rule:=MeshInstance3D.new()
		slip.add_child(rule)
		rule.mesh=b._cube()
		rule.material_override=bronze
		rule.scale=Vector3(.363,.001,.004)
		rule.position=Vector3(0,.008,-.044+.033*k)
		rule.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var back=b.group(Vector3(-6.964,0,-2.183))
	back.box(Vector3(0,2.278,0),Vector3(7.683,4.556,.253),stone,0,true)
	back.box(Vector3(0,3.333,.203),Vector3(7.733,.874,.321),alabaster,0,false,.077)
	back.box(Vector3(0,2.951,.377),Vector3(7.593,.052,.037),cove)
	back.letters(Vector3(0,3.39,.373),"Staff communications",.248,6.467,shadow,0,.183)
	for i in 7:
		var x:float=(i-3)*1.022
		back.box(Vector3(x,1.428,.393),Vector3(.972,2.781,.544),bronze,0,true)
		for j in 6:
			var y:=.283+j*.441
			back.box(Vector3(x,y,.693),Vector3(.927,.417,.064),alabaster,0,false,.024)
			back.box(Vector3(x,y-.051,.758),Vector3(.318,.061,.067),nickel,0,false,.029)
			back.box(Vector3(x,y+.093,.729),Vector3(.414,.061,.019),biscuit)
			back.box(Vector3(x-.362,y+.107,.737),Vector3(.04,.042,.017),honey if (i+j)%3==0 else bronze)
	for s:float in SIDES:
		back.box(Vector3(s*3.802,2.216,.394),Vector3(.214,4.431,.844),stone,0,true,.061)
		back.box(Vector3(s*3.799,2.238,.837),Vector3(.073,4.346,.041),silk)
	# Private operator benches behind the sorting wall.
	for i in 3:
		var x:float=-6.964+(i-1)*2.636
		_dispatch_point(b.group(Vector3(x,.013,-6.746)),i)
	for i in 4:
		var x:float=-9.971+i*2.043
		b.box(Vector3(x,.422,-2.627),Vector3(1.998,.839,.61),alabaster,0,true,.059)
		b.box(Vector3(x,.874,-2.642),Vector3(2.031,.078,.672),stone,0,false,.039)
		for j in range(-1,2):
			_book(b,Vector3(x+j*.539,.948,-2.661),i,.09*sin(i))
	# A staff-facing sorting return shares the reception backboard. Each
	# station has its own archive trays with a clear work surface below.
	for i in 4:
		var g=b.group(Vector3(-6.964+(i-1.5)*1.841,0,-2.312),PI)
		g.box(Vector3(0,2.137,.053),Vector3(1.803,1.781,.095),bronze,0,false,.034)
		for row in 3:
			var y:=1.297+row*.416
			g.box(Vector3(0,y,.246),Vector3(1.727,.047,.43),alabaster,0,false,.008)
			g.box(Vector3(0,y+.032,.466),Vector3(1.721,.045,.018),champagne)
			for col in 4:
				var dx:=(col-1.5)*.43
				g.box(Vector3(dx-.216,y+.221,.259),Vector3(.021,.399,.435),nickel)
				if (col+i+row)%4:
					g.box(Vector3(dx,y+.068,.286),Vector3(.379,.06,.313),alabaster,0,false,.011)
					g.box(Vector3(dx,y+.081,.456),Vector3(.371,.027,.016),biscuit)
			g.box(Vector3(.857,y+.21,.249),Vector3(.024,.426,.43),nickel)
		g.box(Vector3(0,2.786,.273),Vector3(1.776,.472,.449),stone,0,false,.038)
		g.box(Vector3(0,2.558,.473),Vector3(1.702,.039,.081),honey)
		g.letters(Vector3(0,2.801,.505),["Dispatch","Review","Returns","Filed"][i],.104,1.479,shadow,0.,.14)
	var panel=b.group(Vector3(-11.794,0,-4.421),HALF)
	panel.art(Vector3(0,2.052,.0),2.896,1.715,.0,2)
	panel.spot(Vector3(0,3.844,1.202),Vector3(0,1.893,.043),Color("fff2eb"),2.12,4.173,31.)
	# Staff resource cabinets and three walk-up office terminals.
	var waiting=b.group(Vector3(-11.639,0,4.657),HALF)
	waiting.books(Vector3(0,0,.27),4.374,2.927)
	for i in 3:
		var g=b.group(Vector3(4.919,0,4.423+i*1.093),-HALF)
		g.box(Vector3(0,1.454,.0),Vector3(1.051,2.907,.298),alabaster,0,true,.051)
		g.box(Vector3(0,1.635,.159),Vector3(.931,2.209,.092),stone)
		g.box(Vector3(0,.966,.326),Vector3(1.005,.093,.413),bronze,0,true,.043)
		_display_case(g,Vector3(0,1.522,.261),.754,i)
		g.box(Vector3(0,1.024,.359),Vector3(.441,.024,.147),nickel,0,false,.01)
		for k in 4:
			g.box(Vector3(0,1.041,.36+(k-1.5)*.03),Vector3(.416,.012,.024),alabaster)
		g.box(Vector3(.364,1.043,.33),Vector3(.137,.063,.148),bronze,0,false,.023)
		g.box(Vector3(.364,1.079,.33),Vector3(.076,.009,.021),silk)
		g.letters(Vector3(0,2.054,.222),OfficeFrame.ROLES[i],.079,.878,shadow,0,.087)
	_classroom(b)


func _classroom(b):
	# Two teaching rows, a 1.3 m centre aisle and working space behind each seat.
	# The teaching board advances between three labelled physical workflows.
	var wall=b.group(Vector3(6.793,0,2.901),PI)
	wall.letters(Vector3(0,3.219,.018),"Training",.224,4.278,shadow,0,.139)
	for i in 7:
		var x:float=(i-3)*1.214
		wall.box(Vector3(x,.478,.108),Vector3(1.194,.956,.209),stone,0,true,.041)
		wall.box(Vector3(x,.974,.13),Vector3(1.211,.064,.253),nickel)
		for j in 2:
			wall.box(Vector3(x+.573*j-.29,.533,.216),Vector3(.551,.752,.059),alabaster,0,false,.024)
			wall.box(Vector3(x+.573*j-.29,.754,.252),Vector3(.256,.034,.052),bronze)
	var teaching=b.group(Vector3(6.982,.009,-5.716))
	teaching.box(Vector3(0,2.191,0),Vector3(6.484,4.378,.238),stone,0,true)
	teaching.box(Vector3(0,2.404,.117),Vector3(6.187,3.608,.063),champagne)
	_panel(teaching,Vector3(0,2.405,.213),5.989,3.371,_matrix(b,3))
	# Present over the illuminated captions, leaving the idle lesson in place.
	var screen=teaching.xf.translated_local(Vector3(0,2.405,.287))
	b.root.terminals.append([screen,3,"wall",Vector2(5.989,3.371)])
	system.display=_caption(teaching,Vector3(0,3.576,.279),.194,"")
	for i in 4:
		system.steps.append(_caption(teaching,Vector3((i-1.5)*1.413,1.692,.282),.108,""))
	teaching.box(Vector3(0,.433,.237),Vector3(6.439,.604,.412),alabaster,0,true,.071)
	teaching.box(Vector3(0,.686,.432),Vector3(6.319,.038,.059),honey)
	for s:float in SIDES:
		teaching.box(Vector3(s*3.218,2.251,.092),Vector3(.189,4.501,.601),alabaster,0,true,.052)
		teaching.box(Vector3(s*3.209,2.275,.417),Vector3(.069,4.348,.062),linen_light)
	var desk=b.group(Vector3(4.11,.012,-3.294))
	_race(desk,Vector3(0,.486,0),1.828,.771,.926,stone,true)
	_race(desk,Vector3(0,.994,0),2.017,.904,.079,alabaster,true)
	_tablet(desk,Vector3(0,1.033,-.172),PI)
	_microphone(desk,Vector3(-.539,1.033,.018),0.,true)
	_book(desk,Vector3(.484,1.065,.0),2,.161)
	for row in 2:
		for col in 2:
			var g=b.group(Vector3(5.154+col*3.816,.011,-1.56+row*2.26))
			g.box(Vector3(0,.763,0),Vector3(2.514,.086,.669),alabaster,0,true,.042)
			g.box(Vector3(0,.561,-.249),Vector3(2.333,.269,.078),stone)
			for s:float in SIDES:
				g.box(Vector3(s*1.104,.369,0),Vector3(.091,.737,.517),nickel,0,true,.044)
				_seat(g,Vector3(s*.627,0,.733),PI,cashmere)
				_tablet(g,Vector3(s*.626,.809,-.143),.0)
				g.box(Vector3(s*.627,.811,.124),Vector3(.473,.013,.193),biscuit)
