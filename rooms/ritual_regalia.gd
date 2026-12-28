extends "res://rooms/ritual_form.gd"
## W07 • Inner retreat and five cases of ceremonial metalwork.
const CRYSTAL=preload("res://rooms/ritual_crystal.gdshader")
var glass:ShaderMaterial
var midnight:StandardMaterial3D
var lapis:StandardMaterial3D
var armour:StandardMaterial3D
var gilt:StandardMaterial3D
var marine:StandardMaterial3D
var chalk:StandardMaterial3D

func build(b):
	_prepare_room(b)
	glass=ShaderMaterial.new()
	glass.shader=CRYSTAL
	midnight=tint(b,"fabric","3d4142",.661)
	lapis=tint(b,"fabric","355a60",.721)
	armour=tint(b,"fabric","e0d6c4",.694)
	gilt=tint(b,"brass","e0bd80",.263)
	marine=tint(b,"chrome","355159",.236)
	chalk=tint(b,"stone","e0d2bf",.439)
	b.box(Vector3(0,4.69,0),Vector3(16.5,.18,14.),"plaster",0,true)
	_shell(b)
	_collection(b)
	_salon(b)
	_council(b)
	# Leave space to use the reader beside the store, and to open both
	# leaves without masking the switch with the tea service.
	_console(b.group(Vector3(-8.25,0,4.185),HALF))
	b.letters(Vector3(-8.164,3.18,.15),"House store",.105,1.924,bronze_dark,HALF)
	_lighting(b)
	finish(b)

func _shell(b):
	var west=b.group(Vector3(-8.25,0,0),HALF)
	_wall(west,14.,4.6,-.15,2.24,2.83)
	_surround(west.group(Vector3(-.15,0,0)),2.24,2.83,satin,.168)
	_panels(west,5.517,3.916,4,-4.241)
	_panels(west,5.801,3.916,4,4.099)
	_ledge(west,14.,4.6)
	var east=b.group(Vector3(8.25,0,0),-HALF)
	_wall(east,14.,4.6)
	_ledge(east,14.,4.6)
	for s:float in [-1.,1.]:
		var wall=b.group(Vector3(0,0,s*7.),PI if s>0 else 0.)
		if s<0.:
			_wall(wall,16.5,4.6,5.30,2.24,2.83)
			_panels(wall,12.43,4.013,8,-2.035)
			_panels(wall,1.83,4.013,1,7.335)
			_panels(wall,2.24,1.183,1,5.30,2.83)
		else:
			_wall(wall,16.5,4.6)
			_panels(wall,16.5,4.013,11)
		_ledge(wall,16.5,4.60,0.,0.,.451)
		for j in 6:
			var x:=(j-2.5)*2.647
			wall.box(Vector3(x,1.958,.116),Vector3(.243,3.916,.184),cream,0,false,.043)
			wall.box(Vector3(x,1.958,.205),Vector3(.041,3.916,.027),satin,0,false,.011)
			_bend(wall,Vector3(x,3.916,.206),.242,.546,.116,cream)
			_bend(wall,Vector3(x,3.916,.221),.041,.529,.026,satin)
		for j in 5:
			var x:=(j-2)*2.647
			if s<0. and j==4:continue
			var point=wall.group(Vector3(x,0,0))
			_sconce(point)
			if j%2==0:point.spot(Vector3(0,3.831,.973),Vector3(0,1.767,.252),Color("ffeace"),1.59,4.139,34)

func _sconce(g):
	g.box(Vector3(0,2.207,.119),Vector3(.26,1.43,.107),satin,0,false,.041)
	g.cyl(Vector3(0,2.23,.257),.087,1.232,edge_light,false,24,.132)
	for y:float in [1.632,2.842]:
		g.cyl(Vector3(0,y,.255),.099 if y<2. else .138,.061,satin,false,24)
		g.box(Vector3(0,y,.175),Vector3(.068,.057,.167),satin)
	g.beam(Vector3(0,1.621,.349),Vector3(0,2.843,.388),.006,gilt)

func _collection(b):
	var g=b.group(Vector3(8.25,0,0),-HALF)
	var width:=12.8
	g.box(Vector3(0,1.737,.121),Vector3(width,3.476,.241),cream,0,true,.046)
	g.box(Vector3(0,.317,.574),Vector3(width,.635,1.109),vellum,0,true,.089)
	g.box(Vector3(0,.116,.575),Vector3(width+.038,.119,1.127),bronze_dark)
	g.box(Vector3(0,.586,.609),Vector3(width+.047,.058,1.139),satin)
	g.box(Vector3(0,.651,.603),Vector3(width+.076,.066,1.191),cream,0,false,.029)
	g.box(Vector3(0,3.318,.565),Vector3(width,.267,1.067),vellum,0,false,.039)
	g.box(Vector3(0,3.214,.601),Vector3(width+.04,.041,1.128),satin)
	g.box(Vector3(0,3.484,.554),Vector3(width+.093,.08,1.146),hearth)
	for i in 5:
		var x:=(i-2)*2.514
		var bay=g.group(Vector3(x,0,0))
		bay.box(Vector3(0,1.937,.277),Vector3(2.48,2.523,.086),opal if i%2==0 else chalk)
		for j in 21:
			bay.box(Vector3((j-10)*.116,1.939,.328),Vector3(.031,2.509,.031),cream,0,false,.013)
		bay.quad(Vector3(0,1.943,1.063),2.466,2.525,glass)
		bay.collider(Vector3(0,1.937,1.06),Vector3(2.499,2.507,.04))
		bay.spot(Vector3(0,3.086,1.143),Vector3(0,1.946,.544),Color("fff2d9"),1.143,2.841,36)
		bay.downlight(Vector3(0,3.185,.956),.081)
		bay.box(Vector3(0,.826,.607),Vector3(1.119,.271,.591),slate,0,false,.013)
		bay.box(Vector3(0,.958,.607),Vector3(1.132,.019,.612),gilt)
		if i==2:
			_seal(bay.group(Vector3(0,.983,.655)))
		elif i%2==0:
			_honours(bay.group(Vector3(0,.98,.65)),i==0)
		else:
			_chain(bay.group(Vector3(0,.979,.655)),i==1)
		bay.letters(Vector3(0,.819,.913),["STAVES","COLLAR","HOUSE SEAL","INSIGNIA","MEDALS"][i],.042,.773,satin,0.,.22)
	for j in 6:
		var x:=(j-2.5)*2.514
		g.box(Vector3(x,1.942,.653),Vector3(.076,2.561,.921),satin)
		g.box(Vector3(x,1.941,1.122),Vector3(.037,2.56,.017),edge_light)
		g.box(Vector3(x,1.94,.458),Vector3(.073,2.547,.032),hearth)

func _badge(g,p:Vector3,r:float,finish,centre):
	# Turned rim, enamel field, chased studs and the house mark in relief.
	g.ellipsoid(p,Vector3(2.*r,2.*r,r*.481),finish,Vector3.ZERO)
	g.ring(p+Vector3.BACK*r*.132,r*.937,r*.069,finish,Vector3(HALF,0,0))
	g.ellipsoid(p+Vector3.BACK*r*.171,Vector3(r*1.59,r*1.59,r*.289),centre,Vector3.ZERO)
	g.ring(p+Vector3.BACK*r*.232,r*.718,r*.029,finish,Vector3(HALF,0,0))
	for j in 12:
		var a:=j*TAU/12.
		g.ball(p+Vector3(sin(a)*.845,cos(a)*.845,.178)*r,Vector3(.064,.064,.053)*r,finish)
	g.logo(p+Vector3.BACK*r*.301,r*1.055)

func _honours(g,staff:bool):
	if staff:
		for side:float in [-1.,1.]:
			var q=g.group(Vector3(side*.254,0,0))
			var metal=gilt if side<0. else nickel
			var other=nickel if side<0. else gilt
			q.cyl(Vector3(0,.048,0),.162,.091,metal,false,38,.13)
			q.cyl(Vector3(0,.115,0),.126,.061,bronze_dark,false,38,.08)
			q.cyl(Vector3(0,.772,0),.03,1.274,metal,false,24,.039)
			for i in 14:q.cyl(Vector3(0,.587+.023*i,0),.044,.019,midnight,false,24)
			for y:float in [.203,.556,.914,1.265,1.36]:
				q.cyl(Vector3(0,y,0),.049,.041,metal,false,26)
				q.ring(Vector3(0,y-.026,0),.045,.008,other)
			q.cyl(Vector3(0,1.417,0),.048,.128,metal,false,12,.099)
			q.cyl(Vector3(0,1.488,0),.106,.038,other,false,24,.079)
			for s:float in [-1.,1.]:
				var last=Vector3(0,1.441,0)
				for j in 14:
					var a:=PI*(j+1)/14.
					var pt=Vector3(s*.202*sin(a),1.679-.239*cos(a),0)
					q.beam(last,pt,.011,metal)
					last=pt
			_badge(q,Vector3(0,1.679,0),.163,metal,marine if side<0. else midnight)
			q.ball(Vector3(0,1.944,0),Vector3(.066,.091,.066),other)
	else:
		g.cyl(Vector3(0,.052,0),.226,.093,nickel)
		g.beam(Vector3(0,.03,-.127),Vector3(0,1.498,-.127),.024,bronze_dark)
		g.beam(Vector3(-.449,1.498,-.114),Vector3(.449,1.498,-.114),.027,gilt)
		for s:float in [-1.,1.]:g.ball(Vector3(s*.451,1.498,-.114),Vector3.ONE*.077,gilt)
		for i in 3:
			var x:=(i-1)*.304
			var k:=.762 if i==1 else .516
			var metal=[nickel,gilt,rose][i]
			g.box(Vector3(x,1.506-k*.5,-.078),Vector3(.177,k,.034),[lapis,oxblood,midnight][i])
			for s:float in [-1.,1.]:
				for line in [.044,.069]:
					g.box(Vector3(x+s*line,1.504-k*.5,-.057),Vector3(.011,k,.008),metal)
			for y:float in [1.489,1.501-k]:
				g.box(Vector3(x,y,-.071),Vector3(.195,.031,.054),metal,0,false,.012)
			g.ring(Vector3(x,1.453-k,-.074),.043,.009,metal,Vector3(HALF,0,0))
			_badge(g,Vector3(x,1.308-k,-.069),.137 if i==1 else .117,metal,marine if i==1 else bronze_dark)

func _seal(g):
	# A free-standing seal takes the former garment bay. The face is held
	# by a bronze fork, clear of the rear flutes and the front glazing.
	g.cyl(Vector3(0,.079,0),.277,.158,bronze_dark,false,48,.218)
	g.ring(Vector3(0,.145,0),.226,.017,gilt)
	g.cyl(Vector3(0,.328,0),.077,.36,satin,false,32,.058)
	for s:float in [-1.,1.]:
		var elbow=Vector3(s*.418,.634,-.013)
		g.beam(Vector3(0,.42,0),elbow,.031,gilt)
		g.beam(elbow,Vector3(s*.563,1.132,-.013),.03,gilt)
		g.beam(Vector3(s*.566,1.143,-.013),Vector3(s*.389,1.143,-.013),.042,nickel)
	g.ring(Vector3(0,1.143,0),.541,.022,gilt,Vector3(HALF,0,0))
	_badge(g,Vector3(0,1.143,0),.463,satin,marine)

func _chain(g,formal:bool):
	g.cyl(Vector3(0,.065,0),.319,.129,satin,false,40,.237)
	g.cyl(Vector3(0,.222,0),.056,.257,bronze_dark,false,20)
	_formed(g,Vector3(0,.329,0),Vector2(.524,.947),1.195,.187,.021,.114,midnight,.399,36)
	for s:float in [-1.,1.]:
		var prev=Vector3(0,.814,.069)
		for i in 11:
			var t:=(i+1)/11.
			var p:=Vector3(s*(.36*sin(t*1.39)),.814+.587*pow(t,1.317),.068-.063*t)
			var angle:=-atan2(p.x-prev.x,p.y-prev.y)
			if formal:
				g.beam(prev,p,.013,gilt)
				g.ellipsoid(p,Vector3(.051,.071,.032),gilt,Vector3(0,0,angle))
				g.ellipsoid(p+Vector3.BACK*.016,Vector3(.031,.046,.016),marine if i%3 else nickel,Vector3(0,0,angle))
				g.ring(prev.lerp(p,.482),.026,.006,satin,Vector3(HALF,0,0))
			else:
				var dir=Vector3(cos(angle),sin(angle),0)
				g.block(prev.lerp(p,.5),Vector3(.117,p.distance_to(prev)+.011,.026),lapis,Vector3(0,0,angle))
				for k:float in [-1.,1.]:
					var offset=dir*(.043*k)+Vector3.BACK*.015
					g.beam(prev+offset,p+offset,.006,satin)
			prev=p
	g.ring(Vector3(0,.799,.081),.054,.012,gilt,Vector3(HALF,0,0))
	_badge(g,Vector3(0,.65,.093),.143 if formal else .124,gilt if formal else nickel,marine if formal else oxblood)

func _salon(b):
	var g=b.group(Vector3(-.26,0,3.623))
	_ellipse(g,4.685,2.568,.004,.012,tint(g,"carpet","c4b9a8",.783))
	_turned(g,[[4.483,.014,2.39],[4.522,.014,2.429]],satin)
	for i in 3:
		var x:=(i-1)*2.667
		var z:=0.663 if i!=1 else 1.728
		var a:=PI+(i-1)*.973
		_divan(g.group(Vector3(x,.006,z),a))
	# Tables and low seats leave a continuous passage between door and cabinets.
	_table(g.group(Vector3(-.031,0,-.114)),1.576,.627,.413)
	_table(g.group(Vector3(3.869,0,1.644)),.398,.398,.513)
	g.lamp(Vector3(3.869,.553,1.644))
	for s:float in [-1.,1.]:
		_stall(g,Vector3(1.571*s,.01,-1.517),-s*.68,armour,cream,satin)
	_cups(g,Vector3(.647,.454,-.233),2)
	_folio(g,Vector3(-.725,.454,.004),.286)

func _table(g,r:float,d:float,h:float):
	g.shade(Vector3.ZERO,r*1.78,d*1.95)
	g.collider(Vector3(0,h*.496,0),Vector3(r*1.687,h,d*1.853))
	_ellipse(g,r*.832,d*.766,.047,.094,bronze_dark)
	_ellipse(g,r*.813,d*.749,.092,.014,satin)
	_turned(g,[[r*.841,h-.031,d*.771],[r*.573,h*.607,d*.454],[r*.646,.119,d*.641],[r*.791,.096,d*.694]],vellum)
	_ellipse(g,r*.887,d*.849,h-.057,.03,hearth)
	_ellipse(g,r,d,h-.002,.068,"tile")
	_ellipse(g,r*1.003,d*1.006,h+.022,.016,satin)
	_ellipse(g,r*.968,d*.967,h+.029,.021,"tile")

func _divan(g):
	g.shade(Vector3.ZERO,2.427,.927)
	g.collider(Vector3(0,.386,0),Vector3(2.44,.554,.908))
	g.box(Vector3(0,.106,0),Vector3(2.242,.212,.756),bronze_dark,0,false,.075)
	g.box(Vector3(0,.217,0),Vector3(2.317,.031,.816),satin,0,false,.015)
	g.cushion(Vector3(0,.277,0),Vector3(2.484,.171,.891),hide)
	_formed(g,Vector3(0,.167,-.429),Vector2(2.434,2.396),.786,.161,.116,.102,cream,.213,32)
	for i in 3:
		var x:=(i-1)*.692
		g.seat(Vector3(x,0,.013))
		g.cushion(Vector3(x,.437,.081),Vector3(.716,.157,.765),cashmere)
		g.cushion(Vector3(x,.705,-.236),Vector3(.713,.573,.238),armour,Vector3(-.136,0,0))
	for s:float in [-1.,1.]:
		g.cushion(Vector3(1.149*s,.504,.016),Vector3(.24,.523,.881),armour)
		g.cushion(Vector3(.862*s,.699,-.033),Vector3(.378,.462,.222),lapis if s<0 else hide,Vector3(-.112,s*.071,s*-.26))

func _council(b):
	var g=b.group(Vector3(-.75,0,-3.437))
	_ellipse(g,4.622,2.551,.004,.012,tint(g,"carpet","c7bfaf",.752))
	_turned(g,[[4.465,.014,2.389],[4.505,.014,2.429]],satin)
	_table(g,3.361,1.129,.732)
	for s:float in [-1.,1.]:
		for j in 4:
			var x:=(j-1.5)*1.176
			var z:=sqrt(1.-pow(x/3.49,2.))
			var yaw:=atan2(-x*.108,-s)
			_stall(g,Vector3(x,.011,s*(1.135*z+.615)),yaw,armour,cream,gilt)
			_folio(g,Vector3(x,.772,s*(1.112*z-.28)),yaw)
		_stall(g,Vector3(s*3.826,.011,0),-s*HALF,midnight,cream,gilt)
		_tablet(g,Vector3(s*2.85,.773,0),s*HALF)
	for j in 3:
		var x:=(j-1)*1.453
		g.cyl(Vector3(x,.779,0),.131,.015,satin,false,36)
		g.cyl(Vector3(x,.794,0),.112,.023,marine,false,36)
		g.ring(Vector3(x,.806,0),.084,.004,edge_light)
		for k in 7:
			g.cyl(Vector3(x,.81,0)+_circle(.058,k*TAU/7.),.006,.004,"ink",false,10)

func _cups(g,p:Vector3,count:int):
	for j in count:
		var x:=(j-(count-1)*.5)*.238
		var q:=p+Vector3.RIGHT*x
		g.cyl(q+Vector3.UP*.009,.093,.018,cream,false,28,.101)
		g.ring(q+Vector3.UP*.017,.098,.0023,satin)
		g.cyl(q+Vector3.UP*.063,.044,.093,cream,false,28,.058)
		g.cyl(q+Vector3.UP*.113,.052,.008,"6a4126",false,28)
		g.ring(q+Vector3.UP*.111,.056,.003,satin)
		g.ring(q+Vector3(.063,.065,0),.027,.004,cream,Vector3(HALF,0,0))

func _console(g):
	g.box(Vector3(0,.502,.481),Vector3(4.893,.974,.823),chalk,0,true,.061)
	for j in 7:
		var x:=(j-3)*.681
		g.box(Vector3(x,.506,.908),Vector3(.663,.824,.064),cream,0,false,.021)
		g.box(Vector3(x,.827,.936),Vector3(.207,.012,.037),satin,0,false,.005)
	g.box(Vector3(0,.978,.524),Vector3(4.923,.032,.967),gilt,0,false,.015)
	g.box(Vector3(0,1.017,.524),Vector3(4.943,.075,.986),"tile",0,false,.037)
	g.box(Vector3(0,2.017,.156),Vector3(4.878,1.926,.141),opal,0,false,.03)
	for j in 3:
		var y:=1.571+j*.54
		g.box(Vector3(0,y,.463),Vector3(4.683,.059,.523),satin,0,false,.025)
		g.box(Vector3(0,y-.039,.537),Vector3(4.55,.026,.274),edge_light)
		for i in 9:
			var x:=(i-4)*.391
			var p:=Vector3(x,y+.033,.491)
			var h:=.217 if i%3==1 else .271
			g.cyl(p+Vector3.UP*h*.419,.058,h*.838,marine if i%2==0 else bronze_dark,false,20,.067)
			g.cyl(p+Vector3.UP*h*.868,.067,h*.113,gilt,false,20,.047)
			g.cyl(p+Vector3.UP*h*.976,.023,h*.201,satin,false,16)
			g.cyl(p+Vector3.UP*h*.483,.067,h*.237,cream,false,20)
	_cups(g,Vector3(.886,1.056,.618),6)
	g.cyl(Vector3(-1.052,1.288,.49),.167,.441,satin,false,40,.127)
	g.cyl(Vector3(-1.052,1.486,.49),.148,.048,cream,false,40)
	g.ring(Vector3(-1.191,1.274,.502),.098,.016,marine,Vector3(HALF,0,0))
	g.beam(Vector3(-.934,1.334,.493),Vector3(-.795,1.471,.532),.029,satin)

func _lighting(b):
	# Two pools of light, one over each activity. The main door stays clear.
	for s:float in [-1.,1.]:
		var g=b.group(Vector3(-.47,0,s*3.492))
		_ellipse(g,4.538,2.32,4.521,.177,vellum)
		_ellipse(g,4.424,2.205,4.421,.039,satin)
		_ellipse(g,4.369,2.16,4.391,.038,hearth)
		_ellipse(g,4.214,2.034,4.333,.119,cream)
		_ellipse(g,4.081,1.913,4.274,.028,satin)
		_ellipse(g,4.024,1.858,4.238,.067,cream)
		for i in 16:
			var a:=TAU*i/16.
			g.downlight(Vector3(sin(a)*3.711,4.197,cos(a)*1.541),.079)
		for x:float in [-2.16,2.16]:
			for z:float in [-.407,.407]:
				g.beam(Vector3(x,3.324,z),Vector3(x,4.218,z),.009,nickel)
			g.light(Vector3(x,2.886,0),Color("fff3de"),1.729,5.426)
		for row in [[.07,3.414,satin],[.191,3.283,edge_light],[.057,3.155,satin]]:
			_turned(g,[[(2.793 if row[2]==satin else 2.783),row[1]+row[0]*.5,.681],[(2.793 if row[2]==satin else 2.783),row[1]-row[0]*.5,.681],[2.726,row[1]-row[0]*.5,.626],[2.726,row[1]+row[0]*.5,.626],[(2.793 if row[2]==satin else 2.783),row[1]+row[0]*.5,.681]],row[2],112)
	for x:float in [-6.025,5.287]:
		b.light(Vector3(x,2.671,0),Color("ffe9d0"),1.836,6.613)
		for j in 9:b.downlight(Vector3(x,4.591,(j-4)*1.369),.081)
