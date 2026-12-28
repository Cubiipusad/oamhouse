extends Node3D
## Garden line. One vehicle shuttles between real platforms on the same map.
const R=preload("res://detail.gd")
const B=preload("res://build.gd")
const D=preload("res://door.gd")
const P=preload("res://plan.gd")
const PEARL=Color(1,.958,.91)
const Y=Vector3.UP
const TRACK=12.779
var car
var platform=[]
var doors=[]
var gate
var station=1
var next=1
var target=1
var phase="idle"
var speed=0.0
var direction=1
var driver=false
var departure=1
var traction=0.0
var assist=false
var running_board=[]
var signal_pads=[]
var previous_status=""
var aboard=false
var powering=false
var levers=[]
var boards=[]
var platform_status=[]
var line_text:Label3D
var lamps=[]
var braking=false
var car_door_z=-2.011

func install(parent):
	parent.add_child(self)
	name="Garden Line"
	position.y=-10.8
	for i in P.STOPS.size():_platform(i)
	_tunnel()
	_car()
	return self

func _platform(i):
	var g=B.new()
	add_child(g)
	g.init(12,8,4.61)
	g.position=Vector3(P.STOPS[i],0,0)
	platform.append(g)
	g.box(Vector3(0,-.135,6.897),Vector3(12,.27,7.681),"tile",0,true)
	g.box(Vector3(0,4.31,6.915),Vector3(12.039,.178,7.671),"plaster",0,true)
	for k in [-1,1]:
		g.box(Vector3(6*k,2.127,6.88),Vector3(.171,4.266,7.683),"stone",0,true)
		g.box(Vector3(4.236*k,2.111,3.218),Vector3(3.513,4.244,.12),"stone",0,true)
		g.box(Vector3(k*3.686,2.139,10.574),Vector3(4.625,4.306,.107),"glass",0,true)
		for j in 3:g.box(Vector3(k*(1.408+j*2.191),2.112,10.594),Vector3(.078,4.264,.125),"chrome")
		g.box(Vector3(k*2.249,4.155,6.932),Vector3(.178,.083,6.715),"glow")
		g.box(Vector3(k*3.801,1.092,10.47),Vector3(4.412,.051,.148),"bronze")
	g.box(Vector3(0,3.47,10.594),Vector3(2.845,1.64,.129),"plaster",0,true)
	g.box(Vector3(0,3.806,10.472),Vector3(5.556,.344,.111),"bronze")
	var stops=P.STOPS.size()
	var names=["West lifts","Assembly","East lifts","Sculpture gardens","First Goetheanum"]
	var accent=["9e8565","a18559","786d5f","5f7767","8a5943"][i]
	var gateface=g.group(Vector3(0,0,10.403),PI)
	# The overhead route diagram is seen from the approach. East is to the left.
	gateface.box(Vector3(0,3.593,.037),Vector3(9.181,.521,.184),"stone")
	gateface.box(Vector3(0,3.359,.139),Vector3(9.127,.024,.025),"bronze")
	gateface.box(Vector3(0,3.468,.133),Vector3(7.266,.012,.01),"bronze")
	for j in stops:
		var dx=(2-j)*1.824
		gateface.letters(Vector3(dx,3.69,.133),P.STATIONS[j],.107,1.541,"sign",0,.103)
		var dot=gateface.group(Vector3(dx,3.468,.147))
		dot.ring(Vector3.ZERO,.066,.011,"bronze",Vector3(PI*.5,0,0))
		dot.ball(Vector3(0,0,.016),Vector3(.099,.099,.022),"green" if i==j else "ivory")
	for s in [-1,1]:
		g.box(Vector3(s*1.497,1.386,10.379),Vector3(.129,2.738,.142),"chrome")
		g.box(Vector3(s*1.497,1.386,10.296),Vector3(.032,2.69,.035),"glow")
		g.box(Vector3(s*4.114,.36,10.444),Vector3(3.334,.716,.213),"stone")
		g.box(Vector3(s*4.114,.728,10.407),Vector3(3.386,.064,.315),"chrome")
		g.box(Vector3(s*4.114,.598,10.33),Vector3(3.316,.026,.059),"glow")
	g.box(Vector3(0,.006,9.723),Vector3(11.824,.012,.093),"brass")
	for j in 66:g.cyl(Vector3((j-32.5)*.175,.009,9.881),.023,.016,"bronze",false,10)
	g.box(Vector3(-1.837,1.279,10.338),Vector3(.354,.602,.155),"bronze",0,false,.026)
	g.box(Vector3(-1.837,1.279,10.253),Vector3(.307,.562,.037),"#24373a",0,false,.016)
	g.label(Vector3(-1.837,1.392,10.226),"CALL",.062,"glow",PI)
	g.ring(Vector3(-1.837,1.172,10.226),.077,.009,"green",Vector3(PI*.5,0,0))
	g.ball(Vector3(-1.837,1.172,10.233),Vector3(.126,.126,.045),"chrome")
	var frame=g.group(Vector3(0,0,3.45))
	R.surround(frame,4.824,3.236,.167,.27,.235,"stone")
	R.surround(frame.group(Vector3(0,0,.07)),4.784,3.216,.147,.035,.15,"chrome")
	frame.box(Vector3(0,3.87,0),Vector3(5.381,.762,.193),"stone",0,true)
	frame.letters(Vector3(0,3.764,.097),names[i],.175,4.613)
	var ticker=g.group(Vector3(0,2.988,10.237),PI)
	ticker.box(Vector3.ZERO,Vector3(5.68,.62,.19),"bronze",0,false,.06)
	ticker.box(Vector3(0,.001,.083),Vector3(5.595,.547,.051),"#203234",0,false,.021)
	platform_status.append(_text(ticker,Vector3(1.743,0,.118),0,.109,"BOARDING",Color("d3ede3")))
	ticker.label(Vector3(-1.036,0,.126),"%02d    "%(i+1)+P.STATIONS[i].to_upper(),.155,"ivory")
	ticker.box(Vector3(.634,0,.118),Vector3(.009,.379,.012),"brass")
	for k in [-1,1]:
		var wall=g.group(Vector3(k*5.892,0,6.92),-k*PI*.5)
		wall.box(Vector3(0,2.058,.043),Vector3(7.54,4.164,.108),"stone")
		for v in [-1,1]:
			wall.box(Vector3(v*3.091,2.071,.157),Vector3(.471,4.166,.209),"ivory")
			wall.box(Vector3(v*2.84,2.101,.164),Vector3(.046,4.13,.142),"bronze")
			wall.box(Vector3(v*2.791,2.101,.142),Vector3(.026,4.129,.074),"glow")
		if k<0:
			wall.box(Vector3(0,2.313,.144),Vector3(5.225,1.566,.103),"ivory")
			wall.box(Vector3(0,2.332,.208),Vector3(5.246,.008,.025),"brass")
			wall.letters(Vector3(0,2.746,.198),names[i],.222,4.748)
			wall.letters(Vector3(0,1.964,.198),"Garden Line   /   %02d"%(i+1),.12,3.874,"sign",0,.22)
		else:
			wall.art(Vector3(0,2.413,.132),4.779,1.657,0,[0,2,1,3,4][i])
		for j in 5:
			wall.box(Vector3(0,.916+j*.073,.117),Vector3(5.448,.033,.054),"stone")
		# Two small seating bays with a central side table instead of one long platform bench.
		for signum in [-1,1]:
			wall.sofa(Vector3(signum*1.553,0,.804),2.179,0,"ivory")
			wall.spot(Vector3(signum*1.278,3.772,1.432),Vector3(signum*1.099,1.834,.124),PEARL,2.553,4.79,33)
		wall.cyl(Vector3(0,.249,.855),.224,.492,"#"+accent,true,32,.133)
		wall.cyl(Vector3(0,.523,.855),.373,.086,"tile",false,48)
		wall.ring(Vector3(0,.523,.855),.375,.013,"brass")
		g.box(Vector3(k*3.979,4.07,6.914),Vector3(4.013,.31,7.486),"ivory")
		for j in [2.074,4.418]:
			g.box(Vector3(k*j,3.895,6.904),Vector3(.083,.036,7.156),"glow")
		for j in 3:g.downlight(Vector3(k*3.43,3.92,4.685+2.169*j),.105)
		R.run(g,Vector3(k*R.LANE,0,3.112),Vector3(k*R.LANE,0,9.717),"bronze")
		g.light(Vector3(k*3.36,3.424,6.861),PEARL,1.911,6.43)
		g.box(Vector3(k*4.247,2.026,3.334),Vector3(3.018,3.973,.111),"stone")
		var signwall=g.group(Vector3(k*4.244,2.189,3.405))
		signwall.letters(Vector3(0,.258,0),"0"+str(i+1),.564,1.502,"bronze")
		signwall.letters(Vector3(0,-.356,0),P.STATIONS[i],.11,2.33)
		signwall.box(Vector3(0,-.592,0),Vector3(2.319,.022,.062),"#"+accent)
		g.plant(Vector3(k*5.302,0,4.101),1.31)
		g.box(Vector3(k*1.889,4.031,6.883),Vector3(.037,.291,7.391),"brass")
	# A softly illuminated ceiling well spans the waiting room.
	for j in [-1,0,1]:
		var p=Vector3(0,4.162,6.921+j*2.231)
		g.box(p,Vector3(3.383,.096,1.906),"stone",0,false,.043)
		g.box(p-Vector3.UP*.056,Vector3(3.209,.031,1.702),"!f6efe1")
		for k in [-1,1]:g.box(p+Vector3(k*1.529,-.075,0),Vector3(.014,.024,1.713),"bronze")
	g.light(Vector3(0,3.431,6.851),PEARL,1.961,7.571)
	g.finish()
	var d=D.new().install(g,Vector3(0,0,10.568),0,2.774,2.68,"rail","Platform")
	doors.append(d)
	d.target=i==1
	d.move(1 if i==1 else 0)

func _tunnel():
	var g=B.new()
	add_child(g)
	var start=P.STOPS[0]-9.5
	var finish=P.STOPS[-1]+9.5
	var length=finish-start
	g.init(length,5,5)
	var c=(finish+start)*.5
	g.box(Vector3(c,-1,TRACK),Vector3(length,.282,6.75),"ink",0,true)
	g.box(Vector3(c,4.266,TRACK),Vector3(length,.19,5.21),"#535c60",0,true)
	g.box(Vector3(c,1.638,15.443),Vector3(length,5.289,.127),"#3d5059",0,true)
	var ends=[]
	for x in P.STOPS:ends.append(x-6)
	ends.append(finish)
	for end in ends:
		g.box(Vector3((end+start)/2,1.687,10.522),Vector3(end-start,5.11,.166),"#405159",0,true)
		start=end+12
	for s in [-1,1]:
		g.box(Vector3(c,-.672,TRACK+s*1.206),Vector3(length,.288,.172),"chrome")
		g.box(Vector3(c+s*(length*.5-.342),1.667,TRACK),Vector3(.178,5.392,5.455),"ink",0,true)
	for j in ceili((length-1.0)/3.048):
		var x=-63.734+j*3.048
		g.box(Vector3(x,-.798,TRACK),Vector3(.379,.102,3.441),"bronze")
		g.box(Vector3(x,1.668,15.299),Vector3(.191,5.011,.22),"chrome")
		g.box(Vector3(x,2.297,15.153),Vector3(.091,2.067,.079),"#8eaaa9" if j%4 else "!a3c2bd")
		g.box(Vector3(x,3.961,TRACK),Vector3(.172,.237,5.005),"chrome")
		g.box(Vector3(x,3.808,TRACK),Vector3(.078,.086,2.815),"#91a6a7")
		if j%4==0:g.light(Vector3(x,3.381,TRACK),Color(.747,.902,1),1.931,6.518)
	for y in [.34,.49,3.773]:g.box(Vector3(c,y,15.137),Vector3(length-.85,.027,.059),"!aac5c7")
	for side in [-1,1]:
		g.box(Vector3(c,3.72,TRACK+side*.866),Vector3(length-.43,.106,.326),"bronze")
		g.box(Vector3(c,3.664,TRACK+side*.866),Vector3(length-.43,.044,.177),"glow")
		g.box(Vector3(c,-.566,TRACK+side*1.784),Vector3(length-.27,.071,.138),"!bae2e3")
	var prev=P.STOPS[0]
	for station_x in P.STOPS.slice(1):
		var span=station_x-prev-12.
		for y in [.834,2.909]:
			g.box(Vector3((station_x+prev)*.5,y,10.608),Vector3(span,.084,.061),"chrome")
			g.box(Vector3((station_x+prev)*.5,y,10.637),Vector3(span,.03,.021),"!a2c0c1")
		var frames=ceili(span/5.48)
		for i in frames:
			var x=prev+6.+(i+.5)*span/frames
			g.box(Vector3(x,1.974,10.624),Vector3(.214,4.303,.137),"#7d8b8e")
			g.box(Vector3(x,1.977,10.709),Vector3(.038,4.301,.056),"#aac3c3")
		prev=station_x
	g.finish()

func _text(node,pos,yaw,px,value,color=Color.WHITE):
	var label=Label3D.new()
	label.font=B.sign_face(.016,565)
	label.font_size=80
	label.pixel_size=px/56.0
	label.outline_size=0
	label.double_sided=false
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.modulate=color
	label.rotation.y=yaw
	label.position=pos
	label.text=value
	node.add_child(label)
	return label

func _console(s):
	var yaw=-s*PI*.5
	var desk=car.group(Vector3(s*3.744,0,0),yaw)
	desk.box(Vector3(0,.449,-.088),Vector3(2.643,.913,.676),"#48555b",0,true,.138)
	desk.box(Vector3(0,.492,.235),Vector3(2.41,.663,.086),"stone",0,false,.042)
	desk.box(Vector3(0,.162,.268),Vector3(2.163,.029,.096),"glow")
	# One brass ribbon joins the two destination displays across the instrument binnacle.
	desk.box(Vector3(0,.901,.047),Vector3(2.749,.113,.829),"chrome",0,false,.055)
	desk.box(Vector3(0,.954,.047),Vector3(2.739,.039,.852),"brass",0,false,.019)
	desk.box(Vector3(0,.979,.03),Vector3(2.741,.061,.869),"#25363a",0,false,.03)
	desk.box(Vector3(0,1.202,-.158),Vector3(2.378,.429,.198),"chrome",0,false,.081)
	desk.box(Vector3(0,1.198,-.085),Vector3(2.332,.418,.154),"bronze",0,false,.063)
	desk.box(Vector3(0,1.193,-.048),Vector3(2.288,.392,.102),"#0b2024",0,false,.047)
	for k in [-1,1]:
		desk.box(Vector3(.382*k,1.2,.009),Vector3(.004,.287,.005),"#90a8a9")
		desk.box(Vector3(1.244*k,1.047,.054),Vector3(.163,.113,.728),"chrome",0,false,.056)
		desk.box(Vector3(1.244*k,1.066,.065),Vector3(.151,.102,.687),"#485054",0,false,.048)
		desk.beam(Vector3(1.228*k,.135,.279),Vector3(1.228*k,.837,.279),.026,"chrome")
		desk.box(Vector3(1.138*k,1.016,.209),Vector3(.014,.008,.337),"!dfbf84")
	var center=Vector3(0,1.2,.01)
	var face=QuadMesh.new()
	face.size=Vector2(.371,.371)
	var dial=ShaderMaterial.new()
	dial.shader=preload("res://art/speedometer.gdshader")
	desk._place(face,dial,Basis.IDENTITY,center)
	var gauge=_text(desk,center+Vector3(0,.017,.011),0,.091,"00")
	_text(desk,center+Vector3(0,-.069,.011),0,.031,"km/h",Color("b4d7d5"))
	for side in [-1,1]:
		_text(desk,center+Vector3(.14*side,-.137,.007),0,.022,"0" if side<0 else "60",Color("b4d7d5"))
		for j in 5:
			desk.box(Vector3((.222+.024*j)*side,1.199,.01),Vector3(.002,.087-.013*j,.004),"#a99271")
	var title=_text(desk,Vector3(-.761,1.194,.012),0,.064,"GARDENS")
	var upcoming=_text(desk,Vector3(-.761,1.306,.012),0,.033,"NEXT",Color("a8ebd9"))
	desk.box(Vector3(-.761,1.087,.01),Vector3(.506,.006,.009),"#739999")
	var marks=[]
	for j in P.STOPS.size():
		var marker=desk.mat("green").duplicate()
		marker.albedo_color=Color("31494b")
		desk.ball(Vector3(-.761+(j-2)*.126,1.087,.019),Vector3(.028,.028,.016),marker)
		marks.append(marker)
	var range_text=_text(desk,Vector3(.616,1.219,.013),0,.077,"00 m")
	var status=_text(desk,Vector3(.616,1.108,.014),0,.039,"READY",Color("a8ebd9"))
	_text(desk,Vector3(.616,1.326,.013),0,.029,"D I S T A N C E",Color("b8cece"))
	boards.append([s,gauge,title,range_text,status,dial,marks,upcoming])
	# The power handle carries a chrome yoke and a mechanical gate with detents.
	desk.box(Vector3(.874,1.014,.206),Vector3(.316,.037,.423),"chrome",0,false,.018)
	desk.box(Vector3(.874,1.033,.206),Vector3(.286,.02,.406),"ink",0,false,.009)
	for k in [-1,1]:
		desk.box(Vector3(.874+k*.068,1.049,.206),Vector3(.013,.014,.378),"bronze")
	for k in range(-5,6):
		var z=.205-k*.0318
		desk.box(Vector3(.874,1.047,z),Vector3(.108,.016,.023),"#455054",0,false,.006)
		for edge in [-1,1]:
			desk.box(Vector3(.874+edge*.111,1.047,z),Vector3(.047 if k%5==0 else .023,.01,.008),"!debc77" if k<=-1 else ("!84cec6" if k>0 else "ivory"))
	var arm=B.new()
	car.add_child(arm)
	arm.position=Vector3(3.539*s,1.012,.874*s)
	arm.init(.32,.28,.36)
	for side in [-1,1]:
		arm.box(Vector3(0,.122,.064*side),Vector3(.058,.201,.022),"chrome",0,false,.01)
		arm.box(Vector3(0,.12,.077*side),Vector3(.014,.147,.007),"brass")
	arm.box(Vector3(0,.204,0),Vector3(.11,.091,.316),"bronze",0,false,.042)
	arm.box(Vector3(0,.212,0),Vector3(.112,.099,.253),"#2c393c",0,false,.042)
	arm.box(Vector3(0,.263,0),Vector3(.015,.005,.171),"!ecd8ac")
	for k in [-1,1]:
		arm.beam(Vector3(0,.209,.126*k),Vector3(0,.209,.139*k),.051,"chrome")
		arm.beam(Vector3(0,.209,.161*k),Vector3(0,.209,.166*k),.029,"brass")
	arm.finish()
	levers.append([arm,s])
	for j in 4:
		var p=Vector3(-1.026+.203*j,1.019,.218)
		desk.box(p,Vector3(.187,.034,.33),"chrome",0,false,.015)
		desk.box(p+Y*.018,Vector3(.17,.03,.305),"#14272d",0,false,.014)
		var pad=desk.mat(["green","goldlight","cyan","red"][j]).duplicate()
		pad.albedo_color=Color(["479582","cda868","67979d","bd7051"][j])
		signal_pads.append([pad,s,j])
		desk.box(p+Vector3(0,.035,-.116),Vector3(.109,.009,.021),pad)
		var key=desk.group(p+Y*.039)
		key.basis=Basis(Vector3.RIGHT,-PI*.5)
		key.xf=desk.xf*key.transform
		var sign_color="!e5e5dc"
		# Engraved transport keys. The rocker and the lettering are one hit area.
		if j==0:
			for side in [-1,1]:key.beam(Vector3(-.029,.038+side*.035,0),Vector3(.027,.038,0),.006,sign_color)
		elif j==1:
			for side in [-1,1]:key.box(Vector3(0,.04+side*.015,0),Vector3(.062,.01,.006),sign_color)
		elif j==2:
			key.ring(Vector3(0,.038,0),.036,.005,sign_color,Vector3(PI*.5,0,0))
			_text(key,Vector3(0,.039,.003),0,.034,"A")
		else:
			for side in [-1,1]:key.box(Vector3(side*.018,.04,0),Vector3(.013,.057,.006),sign_color)
		_text(key,Vector3(0,-.071,0),0,.028,["RUN","COAST","AUTO","BRAKE"][j])
	# Independent illuminated centre keys. Labels and ray targets share
	# the same lateral coordinate, and the leading key changes with mode.
	for j in 2:
		var z=.139+.216*j
		desk.box(Vector3(-.044,1.024,z),Vector3(.49,.046,.17),"chrome",0,false,.018)
		desk.box(Vector3(-.044,1.044,z),Vector3(.463,.035,.15),"#112e35",0,false,.011)
		var label=_text(desk,Vector3(-.044,1.065,z),0,.039,"R   /   STOPS" if j==0 else "DOCK")
		label.rotation.x=-PI*.5
		if j==1:
			var led=car.mat("cyan").duplicate()
			led.albedo_color=Color("21464c")
			desk.box(Vector3(-.044,1.065,z+.062),Vector3(.373,.007,.008),led)
			dock_pads.append([s,label,led])
	var placard=desk.group(Vector3(.468,1.015,.207))
	placard.basis=Basis(Vector3.RIGHT,-PI*.5)
	placard.xf=desk.xf*placard.transform
	for j in 3:
		placard.label(Vector3(0,(1-j)*.149,0),["W  POWER","0  COAST","S  BRAKE"][j],.032,"ivory")
	for i in 10:
		placard.box(Vector3(.164,(i-4.5)*.038,0),Vector3(.03,.004,.007),"chrome")
	var sign_frame=desk.group(Vector3(0,2.497,0))
	sign_frame.box(Vector3.ZERO,Vector3(1.857,.307,.119),"#1e363f",0,false,.048)
	sign_frame.label(Vector3(0,-.007,.069),"E A S T B O U N D" if s>0 else "W E S T B O U N D",.081,"ivory")
	for k in [-1,1]:
		sign_frame.box(Vector3(.617*k,.193,0),Vector3(.035,.171,.069),"chrome")

func _car():
	car=B.new()
	add_child(car)
	car.init(8.6,4,2.94)
	car.position=Vector3(0,0,TRACK)
	car.box(Vector3(0,-.183,0),Vector3(8.616,.366,4.153),"chrome",0,true,.112)
	car.box(Vector3(0,.001,0),Vector3(8.383,.007,4.117),"carpet")
	car.box(Vector3(0,2.884,0),Vector3(8.629,.257,4.141),"plaster",0,true,.113)
	car.box(Vector3(0,1.388,2.012),Vector3(8.469,2.771,.083),"glass",0,true)
	car.box(Vector3(0,.389,2.008),Vector3(8.503,.781,.117),"ivory",0,true)
	for s in [-1,1]:
		car.box(Vector3(s*2.858,1.391,-2.017),Vector3(2.879,2.794,.069),"glass",0,true)
		car.box(Vector3(s*2.858,.383,-2.016),Vector3(2.872,.766,.107),"ivory",0,true)
		car.box(Vector3(s*4.247,1.393,0),Vector3(.091,2.789,4.057),"glass",0,true)
		car.box(Vector3(s*4.211,.39,0),Vector3(.152,.78,4.067),"plaster",0,true)
		var end=car.group(Vector3(s*4.145,0,0),-s*PI*.5)
		R.surround(end,3.556,2.587,.536,.204,.187,"ivory",.801,true)
		R.surround(end,3.524,2.571,.52,.027,.214,"bronze",.817,true)
		for k in [-1,1]:
			car.box(Vector3(s*4.188,1.382,1.983*k),Vector3(.232,2.786,.175),"bronze",0,false,.049)
			car.box(Vector3(s*1.421,1.371,1.992*k),Vector3(.118,2.753,.146),"chrome")
			car.box(Vector3(s*2.651,.011,k*1.748),Vector3(2.82,.015,.033),"bronze")
			car.box(Vector3(s*2.824,2.681,k*1.879),Vector3(2.778,.192,.239),"bronze",0,false,.07)
			car.box(Vector3(s*2.797,2.576,k*1.826),Vector3(2.741,.031,.044),"glow")
			car.box(Vector3(s*2.777,.833,k*1.906),Vector3(2.631,.078,.161),"chrome",0,false,.026)
		var surround=car.group(Vector3(1.493*s,0,0),-s*PI*.5)
		R.surround(surround,3.683,2.491,.453,.236,.153,"ivory")
		R.surround(surround,3.669,2.484,.446,.027,.182,"chrome")
		R.surround(surround,3.653,2.476,.438,.014,.061,"glow",.823)
		car.box(Vector3(0,2.704,s*1.368),Vector3(8.121,.097,.133),"bronze",0,false,.044)
		car.box(Vector3(0,2.659,s*1.368),Vector3(8.12,.035,.088),"glow")
		car.box(Vector3(0,.016,s*.658),Vector3(6.416,.013,.036),"brass")
		car.box(Vector3(0,2.693,s*.722),Vector3(8.026,.117,.093),"stone",0,false,.04)
		car.sofa(Vector3(s*2.207,0,1.404),1.836,PI,"fabric")
		car.light(Vector3(s*1.997,2.363,0),PEARL,1.261,4.861)
		_console(s)
		car.beam(Vector3(s*1.612,.111,-1.629),Vector3(s*1.612,2.592,-1.629),.029,"chrome")
		for y in [.142,2.435]:
			car.beam(Vector3(s*1.612,y,-1.626),Vector3(s*1.612,y,-1.993),.029,"chrome")
	for j in [-1,0,1]:
		car.cyl(Vector3(j*2.609,2.758,0),.548,.093,"ivory",false,44)
		car.ring(Vector3(j*2.609,2.694,0),.517,.031,"glow")
		car.ring(Vector3(j*2.609,2.705,0),.572,.018,"bronze")
	var board=car.group(Vector3(0,0,1.89),PI)
	board.box(Vector3(0,2.38,0),Vector3(2.826,.776,.124),"#17333f",0,false,.056)
	board.label(Vector3(0,2.623,.077),"G A R D E N    L I N E",.062,"goldlight")
	line_text=_text(board,Vector3(0,2.416,.079),0,.115,P.STATIONS[station].to_upper())
	var help=_text(board,Vector3(0,2.159,.079),0,.074,"R    /    CHOOSE A STOP",Color("d1eee0"))
	running_board.append(help)
	# Passenger selector below the route display, opposite the boarding doors.
	board.box(Vector3(0,1.553,0),Vector3(1.43,.58,.131),"bronze",0,false,.056)
	board.box(Vector3(0,1.553,.059),Vector3(1.377,.52,.048),"#14292d",0,false,.019)
	board.label(Vector3(0,1.684,.095),"AUTOMATIC    /    R",.062,"ivory")
	board.box(Vector3(0,1.474,.091),Vector3(1.096,.013,.009),"chrome")
	for j in P.STOPS.size():
		var p=Vector3(.271*(j-2),1.474,.114)
		var mark=board.mat("green").duplicate()
		mark.albedo_color=Color("9fe3d5")
		board.ball(p,Vector3(.074,.074,.032),mark)
		board.label(p-Vector3.UP*.109,"%02d"%(j+1),.047,"ivory")
		running_board.append(mark)
	board.box(Vector3(0,.818,.017),Vector3(2.681,.161,.136),"stone",0,false,.055)
	board.beam(Vector3(-1.37,.984,.079),Vector3(1.37,.984,.079),.041,"chrome")
	for k in [-1,1]:
		board.beam(Vector3(k*1.281,.984,.081),Vector3(k*1.281,.982,-.117),.024,"bronze")
		board.box(Vector3(1.326*k,.461,.021),Vector3(.069,.871,.106),"chrome")
	car.finish()
	car.anchor_materials()
	gate=D.new().install(car,Vector3(0,0,car_door_z),0,2.82,2.71,"rail","Garden line")
	gate.move(1)
	gate.target=true
	_update_displays()

func inside(p:Vector3):
	var q=car.to_local(p)
	return absf(q.x)<4.28 and absf(q.z)<2.053 and q.y>-.51 and q.y<2.778

func near(p:Vector3):
	for i in P.STOPS.size():
		if p.distance_to(Vector3(P.STOPS[i],-10.8,9.344))<3.37:return i
	return -1

# Both the point-and-hold desk commands and the keyboard operate the same
# mechanism. Aim is transformed into the moving desk's own coordinates.
var pad_command=""
var handle_input=0.0
var settle=0.0

# Driver demand is held mechanically. The actual handle may also be moved
# by station protection, separately from a driver's selected notch.
var demand=0.
var passing=false
var repeat_after=0.
var key_axis=0
var dock_pads=[]
const STEPS=5
const MAX_SPEED=16.4
const SERVICE_BRAKE=6.32

func set_notch(value:float):
	demand=clampf(roundf(value*STEPS)/STEPS,-1.,1.)

func nudge(amount:int):
	if not driver:return
	set_notch(demand+float(amount)/STEPS)
	handle_input=demand

func coast():
	if not driver:return
	set_notch(0.)
	release_pad()

func _reset_power():
	key_axis=0
	repeat_after=0.
	powering=false
	braking=false
	demand=0.
	release_pad()

func end_stop():
	return P.STOPS.size()-1 if direction>0 else 0

func dock_locked():
	return next==end_stop() or phase=="open"

func will_pass():
	return (driver or phase in ["close","run"]) and target!=next

func toggle_dock():
	if not driver:return ""
	if dock_locked():return "End of the line   ·   Automatic stop"
	if not passing:
		passing=true
		target=end_stop()
		assist=false
		_update_displays()
		return "Passing intermediate stations   ·   X to dock"
	# Never promise a stop after passing the required brake point.
	passing=false
	target=next if can_select(next) else next+direction
	_update_displays()
	if target!=next:return "Too close to "+P.STATIONS[next]+"   ·   Dock at "+P.STATIONS[target]
	return "Dock at "+P.STATIONS[target]

func _read_handle(dt,controls):
	if not driver:return 0.
	if has_meta("remote_control"):return demand
	if not controls:
		# The selector and map suspend key-repeat, never the held detent.
		# Choosing a destination explicitly hands the service to automatic.
		key_axis=0
		repeat_after=0.
		return demand
	var plus=Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var minus=Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var axis=-1 if minus else (1 if plus else 0)
	if axis!=0:
		if key_axis!=axis:
			# A direct brake command has priority, even from full power.
			if demand*axis<0.:demand=0.
			nudge(axis)
			repeat_after=.153
		else:
			repeat_after-=dt
			if repeat_after<=0.:
				nudge(axis)
				repeat_after+=.081
	key_axis=axis
	return demand

func aim_at_desk(player):
	if not driver:return ""
	var origin=car.to_local(player.eye.global_position)
	var ray=-player.eye.global_basis.z
	if ray.y>-.077:return ""
	var p=origin+ray*((1.035-origin.y)/ray.y)
	var x=p.z*direction
	var z=3.744-p.x*direction
	if z>-.04 and z<.503:
		if x> -1.131 and x<-.32:
			return ["power","coast","automatic","brake"][clampi(floori((x+1.1275)/.203),0,3)]
		if x>=-.315 and x<=.229:
			var key_hit=origin+ray*((1.065-origin.y)/ray.y)
			return "service" if 3.744-key_hit.x*direction<.247 else "dock"
		if x>.425 and x<1.076:return "handle"
	# The head of the handle is higher and projects further than its slot.
	var high=origin+ray*((1.196-origin.y)/ray.y)
	if absf(high.z*direction-.874)<.163 and absf(high.x*direction-3.539)<.181:return "handle"
	return ""

func release_pad():
	pad_command=""
	handle_input=0.

func press_pad(player):
	var hit=aim_at_desk(player)
	if hit in ["power","coast","brake","handle"]:
		pad_command=hit
		if hit=="power":set_notch(1.)
		if hit=="coast":set_notch(0.)
		if hit=="brake":set_notch(-1.)
		handle_input=demand
	return hit

func slide_handle(offset):
	if not driver or pad_command!="handle":return false
	handle_input=clampf(handle_input-offset/83.,-1.,1.)
	set_notch(handle_input)
	return true

func metres_to(index:int):
	# Match both cab dials and HUD. Only read zero at the platform.
	return ceili(absf(P.STOPS[index]-car.position.x))

func can_select(index:int):
	if index<0 or index>=P.STOPS.size():return false
	if phase!="run":return index!=station
	if index==target:return true
	var dist=(P.STOPS[index]-car.position.x)*direction
	return dist>maxf(.21,speed*speed/(2.*SERVICE_BRAKE)+.71)

func to_station(index:int,player):
	if not inside(player.position):return "Step into the carriage"
	if index<0 or index>=P.STOPS.size():return "Choose a stop"
	if not can_select(index):
		return "Choose a stop ahead of the train" if phase=="run" else "Already at "+P.STATIONS[station]
	var q=car.to_local(player.position)
	if absf(q.z+2.143)<.744 and absf(q.x)<1.916:return "Step clear of the doors"
	driver=false
	passing=false
	_reset_power()
	if phase!="run":
		departure=station
		direction=signi(index-station)
		next=station+direction
		phase="close"
	target=index
	_update_displays()
	return "Automatic ride   ·   "+("First Goetheanum" if index==4 else P.STATIONS[index])

func call_train(index):
	if index<0 or index>=P.STOPS.size():return "Choose a stop"
	if phase!="idle" or driver:return "Train in motion"
	if station==index:return "Step aboard"
	departure=station
	target=index
	direction=signi(index-station)
	next=station+direction
	passing=false
	_reset_power()
	driver=false
	phase="close"
	return "Train called   ·   "+P.STATIONS[index]

func controls_at(p):
	var q=car.to_local(p)
	if absf(q.x)<1.821 or absf(q.z)>1.279 or not inside(p):return 0
	return signi(roundi(q.x))

func take_controls(player,side:int):
	if driver or side==0:return ""
	if phase=="idle":
		if station+side<0 or station+side>=P.STOPS.size():return "End of line    /    Try the opposite desk"
		direction=side
		next=station+side
		target=next
	elif phase!="run" or side!=direction:
		return "Controls at the leading end"
	# Keep both original departure and destination on a moving takeover.
	passing=target!=next
	_reset_power()
	driver=true
	player.rotation.y=-PI*.5*side
	player.pitch=-.23
	player.eye.rotation.x=player.pitch
	settle=.47
	release_pad()
	player.velocity=Vector3.ZERO
	_update_displays()
	return "W   or   Wheel up    ·    Apply power"

func leave_controls():
	_reset_power()
	driver=false
	passing=false
	_update_displays()
	return "Automatic driving to "+P.STATIONS[target] if phase in ["close","run"] else "Controls released"

func depart(dir:int,piloted=false):
	if phase!="idle":return
	if station+dir<0 or station+dir>=P.STOPS.size():return
	driver=piloted
	departure=station
	direction=dir
	next=station+dir
	target=end_stop() if piloted and passing else next
	phase="close"

func tick(dt,player,controls:bool):
	var prev=phase
	assist=false
	if not controls or not driver:release_pad()
	if driver and settle>0.:
		# Step smoothly into position in front of the leading desk.
		var foot=car.to_local(player.position)
		var dest=Vector3(2.331*direction,foot.y,0)
		var q=settle/.47
		settle=maxf(0.,settle-dt)
		var a=smoothstep(0.,1.,q)
		var b=smoothstep(0.,1.,settle/.47)
		player.position=car.to_global(foot.lerp(dest,1.-b/maxf(a,.000001)))
	var command=_read_handle(dt,controls)
	powering=command>.085
	braking=command<-.085
	if driver and phase=="idle" and powering and not braking:depart(direction,true)
	if phase=="close":
		var q=car.to_local(player.position)
		if absf(q.x)<1.916 and absf(q.z+2.143)<.74 and absf(q.y)<2.6:
			phase="open"
			driver=false
		else:
			gate.target=false
			doors[station].target=false
			if gate.amount<.002 and doors[station].amount<.002:
				phase="run"
				aboard=inside(player.position)
				next=station+direction
				speed=0
				if driver and not aboard and not has_meta("remote_control"):driver=false
	elif phase=="run":
		var remaining=absf(P.STOPS[target]-car.position.x)
		# Brake only for the requested platform. Keep full wheel speed
		# over skipped platforms, with both sets of doors interlocked.
		var stop_limit=sqrt(2.*SERVICE_BRAKE*remaining)
		var limit=minf(MAX_SPEED,stop_limit)
		var requested=13.84
		var rate=4.16
		if driver:
			if powering:
				requested=MAX_SPEED
				rate*=command
			elif braking:
				requested=0.
				rate=-command*8.76
			else:
				requested=maxf(speed-dt*.234,0.)
				if remaining<1.19:requested=maxf(requested,.68)
		# Cruising at the governor is not a station brake application.
		# Pass-through platforms must never pull the handle into brake.
		assist=stop_limit<speed+.04 and speed>.21
		if assist or not driver and speed>requested:rate=maxf(rate,6.966)
		speed=move_toward(speed,minf(requested,limit),dt*rate)
		var old=car.position.x
		car.position.x=move_toward(old,P.STOPS[target],speed*dt)
		if remaining<.024:car.position.x=P.STOPS[target]
		if aboard:
			var advance=car.position.x-old
			player.position.x+=advance
			if player.seated:player.resting.x+=advance
			var local=car.to_local(player.position)
			local.x=clampf(local.x,-3.779,3.779)
			local.z=clampf(local.z,-1.592,1.587)
			player.position=car.to_global(local)
		if (car.position.x-P.STOPS[next])*direction>=0.:
			station=next
			if station==target:
				phase="open"
				speed=0.0
				aboard=false
				driver=false
				passing=false
				_reset_power()
			else:
				next+=direction
				if next==target:passing=false
	elif phase=="open":
		doors[station].target=true
		gate.target=true
		if gate.amount>.999:phase="idle"
	gate.update(dt,player.position,true)
	for d in doors:d.update(dt,player.position,true)
	var handle_target=0.0
	if phase=="run":
		if assist:handle_target=-1.
		elif driver:handle_target=command
		elif speed<13.75:handle_target=1.
	if driver and not assist:handle_target=handle_input if pad_command=="handle" else demand
	traction=move_toward(traction,handle_target,dt*5.83)
	if phase!=prev or phase=="run" or driver:_update_displays()
	for control in levers:
		var active=control[1]==direction and (phase=="run" or driver)
		var handle=control[0]
		var angle=0.0
		if active:angle=.643*traction*direction
		handle.rotation.z=lerpf(handle.rotation.z,-angle,1.-exp(-dt*18.))
	return prev=="run" and phase=="open"

func _update_displays():
	var rolling=phase=="run"
	var travelling=phase=="run" or phase=="close"
	var lead=P.STATIONS[target if travelling or driver else station].to_upper()
	var km=roundi(speed*3.6)
	line_text.text=lead
	var mode_name="MANUAL" if driver else "AUTOMATIC"
	running_board[0].text=mode_name+"    /    %d km/h"%km if travelling else ("READY    /    W    POWER" if driver else "R    /    CHOOSE A STOP")
	for j in P.STOPS.size():
		var mark=running_board[j+1]
		mark.emission_energy_multiplier=2.22 if j==(target if travelling or driver else station) else .08
		mark.emission=Color("f4d694") if travelling else Color("7ce2c0")
	for pad in signal_pads:
		var item=3 if braking or assist else (2 if not driver else (0 if powering else 1))
		pad[0].emission_energy_multiplier=1.87 if pad[2]==item and pad[1]==direction and (driver or travelling) else .046
	for item in boards:
		var signum=item[0]
		var toward=next if (travelling or driver) and direction==signum else station+signum
		item[1].text=("%02d"%km)
		var dest=P.STATIONS[toward].to_upper() if toward>=0 and toward<P.STOPS.size() else "TERMINUS"
		item[2].text=dest
		item[2].pixel_size=(.047 if dest.length()>9 else .062)/56.0
		var m=metres_to(clampi(toward,0,P.STOPS.size()-1))
		item[3].text=("%02d m"%m) if dest!="TERMINUS" else "—"
		var state="READY"
		if rolling:state="AUTO" if direction==signum else "INACTIVE"
		if driver and direction==signum:state="BRAKE" if braking else ("POWER" if powering else ("COAST" if rolling else "MANUAL"))
		if assist and direction==signum:state="DOCKING"
		if phase=="close":state="DOORS"
		item[4].text=state
		var through=toward==next and (travelling or driver) and direction==signum and will_pass()
		var light=Color("ffd392") if through else Color("93e1d7")
		item[7].text=(("PASS" if through else "NEXT")+"    /    %02d"%(toward+1)) if dest!="TERMINUS" else "END OF LINE"
		item[7].modulate=light
		item[4].modulate=Color("ffd392") if state in ["DOCKING","BRAKE","DOORS"] else Color("99e4d3")
		item[5].set_shader_parameter("velocity",speed*.06)
		for j in item[6].size():
			item[6][j].emission=light if j==toward else Color("e7edef")
			item[6][j].emission_energy_multiplier=1.32 if j==toward else (.69 if j==station else .056)
	for pad in dock_pads:
		var is_lead=(driver or travelling) and pad[0]==direction
		var bypass=is_lead and will_pass()
		pad[1].text="X   /   PASS" if bypass else ("X   /   DOCK" if is_lead and driver and not dock_locked() else "DOCK")
		pad[1].modulate=Color("ffda97") if bypass else Color("97eedb")
		pad[2].emission=pad[1].modulate
		pad[2].emission_energy_multiplier=1.51 if is_lead else .02
	for i in platform_status.size():
		platform_status[i].text="BOARDING" if i==station and phase=="idle" else ("ARRIVING" if i==target and phase!="idle" else "CALL  /  E")
