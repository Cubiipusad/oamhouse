extends "res://rooms/wing.gd"
## W08 and W09 • The two galleries next to the members' lounge. Geometry is
## in room-local metres. The open ends of both links are actual cuts in the shell.
const MOULDING=preload("res://rooms/ritual_form.gd")
const TREES=preload("res://rooms/garden.gd")
const SHELF=preload("res://rooms/collection_books.gd")
const WATER=preload("res://rooms/collection_water.gdshader")
const ENTRY=2.094
const END=10.625
var trim=MOULDING.new()
var nursery=TREES.new()
var chrome:StandardMaterial3D
var graphite:StandardMaterial3D
var velvet:StandardMaterial3D
var lacquer:StandardMaterial3D
var dial:StandardMaterial3D
var teal:StandardMaterial3D
var lining:StandardMaterial3D
var ash:StandardMaterial3D
var glass:StandardMaterial3D

func furnish(b,id:String):
	trim._prepare_room(b,false)
	chrome=trim.tint(b,"chrome","e2e0d8",.249)
	graphite=trim.tint(b,"bronze","434441",.314)
	velvet=trim.tint(b,"fabric","726a61",.731)
	lacquer=trim.tint(b,"ivory","292b2a",.227)
	dial=trim._lamp(b,"ffc979",.95)
	teal=trim.tint(b,"fabric","548083",.714)
	lining=trim.tint(b,"fabric","e7ddd0",.742)
	ash=trim.tint(b,"walnut","c8bbaa",.314)
	glass=trim.tint(b,"glass","bccbd0",.123)
	glass.albedo_color.a=.118
	if id=="winter":
		shell(b,"tile",{"E":[[ENTRY,2.45,3.35]]},{"S":[[0.,4.10,2.295,3.15]]})
		_winter(b)
	else:
		shell(b,"tile",{"W":[[ENTRY,2.45,3.35]]},{"S":[[-.91,3.35,2.295,3.15]]})
		_listening(b)
	trim.finish(b)

func _winter(b):
	# From the side entrance, a small water garden is on axis. The quiet
	# library heads north, and seats under the pergola look to the south.
	var water=b.group(v(-2.5,0,ENTRY),HALF)
	_pond(water)
	_readers(b)
	_garden_end(b)
	_winter_canopy(b)
	for z in [-8.481,-4.04,-.073,4.624,8.765]:
		b.light(v(0,3.107,z),Color("fff3df"),1.817,5.182)
	b.light(v(-.714,2.6,ENTRY),Color("d6f2ed"),1.746,4.172)
	b.light(v(0,2.729,9.606),Color("d8e9ff"),1.335,4.122)

func _pond(g):
	g.box(v(0,1.817,.117),v(4.811,3.634,.194),trim.vellum,0,false,.06)
	for s:float in [-1.,1.]:
		g.box(v(s*2.379,1.801,.242),v(.163,3.613,.231),trim.cream,0,false,.036)
		g.box(v(s*2.381,1.807,.359),v(.029,3.439,.021),trim.satin)
		for i in 2:
			g.box(v(s*(1.284+.502*i),1.916,.235),v(.413,3.163,.064),trim.opal)
		for j in 6:
			g.box(v(s*(1.063+.232*j),1.86,.31),v(.031,3.259,.049),trim.satin)
		# Jasmine climbs the two narrow metal lattices.
		for j in 3:
			nursery._foliage(g,"jasmine",v(s*1.713,3.506-j*.665,.434),v(1.281,1.413,1.16),0. if s>0 else PI)
	g.box(v(0,3.47,.441),v(4.513,.123,.419),trim.cream,0,false,.036)
	g.box(v(0,3.397,.518),v(4.382,.031,.127),trim.edge_light)
	for row in [[.197,.363,trim.vellum],[.385,.036,trim.satin],[.442,.077,trim.cream]]:
		trim._race(g,v(0,row[0],.782),4.697,1.437,row[1],row[2])
	g.collider(v(0,.233,.766),v(4.349,.466,1.354))
	var pool=g.group(v(0,0,.782))
	var ripple:=ShaderMaterial.new()
	ripple.shader=WATER
	var spill=ShaderMaterial.new()
	spill.shader=preload("res://rooms/jet.gdshader")
	trim._ellipse(pool,1.981,.531,.481,.016,ripple)
	trim._turned(pool,[[2.038,.487,.564],[2.056,.487,.581]],trim.satin)
	# A shallow, backlit stone lip feeds three bronze bowls at different heights.
	for j in 3:
		var x:=(j-1)*.748
		var y:=1.055 if j!=1 else 1.449
		var r:=.348 if j!=1 else .39
		var bowl=g.group(v(x,y,.624))
		bowl.cyl(v(0,-.5*(y-.389),0),.151,y-.501,trim.vellum,false,40,.086)
		bowl.cyl(v(0,-.145,0),.103,.046,trim.satin,false,32)
		bowl.cyl(v(0,-.061,0),.116,.131,trim.bronze_dark,false,48,r)
		bowl.cyl(v(0,.012,0),r,.03,trim.satin,false,52)
		bowl.cyl(v(0,.028,0),r-.019,.009,ripple,false,52)
		bowl.cyl(v(0,.012,r+.006),.043,.013,chrome,false,12)
		bowl.beam(v(0,.019,r+.009),v(0,.486-y,r+.043),.015,spill)
		bowl.ring(v(0,.495-y,r+.043),.066,.0036,chrome)
	for s:float in [-1.,1.]:
		for j in 3:
			nursery._foliage(g,"grass",v(s*(1.328+.292*j),.465,.523+.176*(j%2)),v(.592,.561+.173*j,.633),s*2.371*j)
		g.spot(v(s*1.558,3.36,1.063),v(s*1.437,1.297,.374),MILK,1.793,3.856,33.)
	g.letters(v(0,2.837,.224),"WINTER GARDEN",.109,2.014,trim.bronze_dark,0.,.183)

func _readers(b):
	var end=b.group(v(0,0,-END))
	_fitted(end,4.343,2.231)
	for s:float in [-1.,1.]:
		var shelf=b.group(v(2.5*s,0,-7.535),-s*HALF)
		_fitted(shelf,4.076,2.231)
		var seat=v(s*.992,.013,-7.787)
		trim._president(b,seat,-s*.399,1.059,.883,trim.cashmere,chrome)
		_lamp(b,v(s*1.537,.002,-8.712),1.367)
	_low_table(b,v(0,.005,-7.129),.48,"tile")
	_folio(b,v(.006,.451,-7.093),1)
	_rug(b,0,-7.417,3.597,3.153,"carpet","bronze")
	# An open reading table in the middle bay, alongside a planted low wall.
	_planting(b,v(-1.869,0,-2.844),4.106,1.123,1)
	var wall=b.group(v(2.5,0,-2.998),-HALF)
	wall.box(v(0,.358,.345),v(4.264,.716,.569),trim.vellum,0,true,.045)
	wall.box(v(0,.74,.567),v(4.44,.094,.991),trim.cream,0,true,.039)
	wall.box(v(0,.701,1.061),v(4.33,.019,.016),trim.satin)
	wall.box(v(0,1.651,.137),v(4.248,1.597,.144),trim.opal,0,false,.028)
	wall.box(v(0,2.457,.181),v(4.402,.074,.246),trim.satin)
	for j in 2:
		var x:=(j-.5)*1.783
		trim._stall(wall,v(x,.005,1.582),PI,lining,trim.cream,chrome)
		trim._folio(wall,v(x,.793,.721),PI)
		_folio(wall,v(x-.526,.793,.473),j)
		_cup(wall,v(x+.528,.798,.724))
		var lamp=wall.group(v(x,.788,.262))
		lamp.cyl(v(0,.022,0),.108,.041,graphite,false,24)
		lamp.beam(v(0,.034,0),v(0,.507,.066),.018,chrome)
		lamp.beam(v(0,.507,.066),v(0,.587,.393),.017,chrome)
		lamp.box(v(0,.579,.377),v(.446,.063,.146),trim.cream,0,false,.026)
		lamp.box(v(0,.546,.377),v(.389,.011,.098),trim.edge_light)
		wall.spot(v(x,1.317,.67),v(x,.794,.75),MILK,.273,1.107,54.)
	wall.box(v(0,2.774,.167),v(4.257,.484,.231),trim.cream,0,false,.044)
	for k in 3:wall.box(v(0,2.687+k*.09,.282),v(4.165,.029,.037),trim.satin)

func _fitted(g,width:float,height:float):
	var bottom:=.618
	g.box(v(0,bottom*.5,.322),v(width+.064,bottom,.477),trim.cream,0,true,.028)
	for j in 6:
		var x:=width*((j+.5)/6.-.5)
		g.box(v(x,bottom*.5,.569),v(width/6.-.022,bottom-.084,.053),trim.vellum,0,false,.014)
		g.box(v(x,.507,.604),v(.174,.014,.019),trim.satin)
	SHELF.fit(g,v(0,bottom,.312),width,height)
	g.box(v(0,bottom+height+.046,.312),v(width+.123,.092,.593),trim.satin,0,false,.026)
	g.box(v(0,bottom+height-.014,.512),v(width-.088,.023,.058),trim.edge_light)
	_biblio_wash(g,width)

func _biblio_wash(g,w:float):
	for s:float in [-1.,1.]:
		g.spot(v(s*w*.269,3.634,1.234),v(s*w*.26,1.58,.371),MILK,1.273,3.793,33.)

func _planting(b,p:Vector3,length:float,depth:float,species:int):
	var g=b.group(p,HALF)
	var h:=.411
	g.shade(Vector3.ZERO,length,depth)
	trim._race(g,v(0,.088,0),length-.099,depth-.104,.175,trim.bronze_dark)
	trim._race(g,v(0,.254,0),length,depth,.272,trim.vellum,true)
	trim._race(g,v(0,.379,0),length+.008,depth+.012,.023,trim.satin)
	trim._race(g,v(0,h,0),length+.069,depth+.063,.046,trim.cream)
	trim._race(g,v(0,h+.029,0),length-.091,depth-.09,.013,"544634")
	for k in 2:
		var x:=(k-.5)*length*.407
		var ht:=2.88 if k==0 else 2.453
		var tree=["dogwood","olive","linden","cypress"][posmod(species+k,4)]
		nursery._foliage(g,tree,v(x,h+.025,0),v(2.284,ht,1.311),.0)
	for j in 8:
		var x:=(j-3.5)*(length-.521)/8.
		var plant:="snowbell" if j%3==0 else "grass"
		nursery._foliage(g,plant,v(x,.418,sin(j)*.146),v(.642,.359+.171*sin(j*.82),.569),j*2.397)
	g.collider(v(0,.095,0),v(length-.16,.19,depth-.081))

func _garden_end(b):
	_planting(b,v(1.81,0,6.205),4.958,1.231,0)
	var g=b.group(v(-1.962,0,6.337),HALF)
	g.sofa(Vector3.ZERO,3.364,0,trim.cashmere)
	_low_table(g,v(0,0,1.13),.412,"tile")
	_folio(g,v(0,.447,1.141),2)
	for s:float in [-1.,1.]:
		var seat=v(.968*s,.001,9.086)
		trim._president(b,seat,s*-.133,1.002,.836,lining,trim.satin)
	_low_table(b,v(0,0,9.337),.374,"tile")
	_cup(b,v(.046,.445,9.261))
	_lamp(g,v(-1.958,0,.047),1.536)
	# A slatted overhead frame carries the hanging greenery over the bench.
	for i in 7:
		var z:=4.12+i*.701
		b.box(v(0,3.484,z),v(4.697,.142,.118),trim.cream,0,false,.028)
		b.box(v(0,3.415,z),v(3.974,.017,.048),trim.hearth)
	for s:float in [-1.,1.]:
		b.box(v(2.033*s,3.541,6.202),v(.137,.143,4.634),trim.satin,0,false,.022)
		for j in 4:
			var z:=4.536+j*1.117
			nursery._foliage(b,"wisteria" if j%2==0 else "jasmine",v(1.816*s,3.533,z),v(.914,.826,1.164),s*HALF)

func _winter_canopy(b):
	# A softly lit ceiling rather than simulated outdoor glazing.
	for z:float in [-5.26,-.437,3.681,8.809]:
		_crosspiece(b,z,trim.vellum)
	for j in 11:
		var z:=-9.85+j*1.222
		b.box(v(0,4.462,z),v(2.334,.163,1.144),trim.opal,0,false,.046)
		b.box(v(0,4.362,z-.586),v(2.373,.018,.027),trim.satin)
	for s:float in [-1.,1.]:
		b.box(v(s*1.194,4.347,-3.725),v(.068,.133,13.432),trim.satin,0,false,.023)
		for j in 9:b.downlight(v(s*1.391,4.57,-9.424+2.223*j),.069)

func _crosspiece(b,z:float,m):
	var r:=.733
	var ht:=4.25-r
	var x:float=b.w*.5-.106
	for s:float in [-1.,1.]:
		var g=b.group(v(s*x,0,z),-HALF*s)
		g.box(v(0,ht*.5,.105),v(.243,ht,.25),m,0,false,.038)
		g.box(v(0,ht*.5,.232),v(.046,ht,.036),trim.satin)
		trim._bend(g,v(0,ht,.229),.245,r,.193,m)
		trim._bend(g,v(0,ht,.251),.046,r-.022,.027,trim.satin)
	b.box(v(0,4.347,z),v(2.*(x-.229-r),.194,.245),m)
	b.box(v(0,4.248,z),v(2.*(x-.229-r),.029,.046),trim.satin)

func _listening(b):
	# Two separate, quiet listening areas. All media and equipment here are
	# sculpted props. The two handheld panels use the usual information hooks.
	var sound=b.group(v(0,0,-END))
	_stereo(sound)
	_rug(b,0,-4.547,4.773,6.986,"carpet","bronze")
	for s:float in [-1.,1.]:
		_speaker(b.group(v(s*1.806,0,-8.744),-s*.303))
		for j in 2:
			var x:=s*(.726 if j==0 else 1.276)
			var z:=-4.936+j*2.254
			var pos:=v(x,.014,z)
			trim._president(b,pos,PI+s*.141,1.16,.988,lining if j==0 else velvet,chrome)
			# A small linked footrest in front of each recliner.
			var leg=b.group(pos,PI+s*.141)
			leg.cyl(v(0,.117,.867),.19,.229,graphite,false,24,.127)
			leg.cushion(v(0,.245,.867),v(.613,.17,.456),lining if j==0 else velvet,Vector3(.144,0,0))
			leg.collider(v(0,.152,.867),v(.546,.281,.407))
		_lamp(b,v(s*2.074,0,-3.495),1.527)
		var wall=b.group(v(s*2.96,0,-5.329),-s*HALF)
		_damping(wall)
		b.light(v(s*1.938,2.799,-7.814),Color("ffe3c1"),1.353,5.813)
		b.light(v(s*1.71,2.863,-2.879),Color("fff2de"),1.352,5.616)
	_low_table(b,v(0,.016,-2.579),.472,"tile")
	_cup(b,v(.169,.462,-2.646))
	trim._tablet(b,v(-.076,.462,-2.501),0.)
	_crosspiece(b,-.404,trim.cream)
	_crosspiece(b,4.193,trim.cream)
	_hifi_bar(b.group(v(2.96,0,ENTRY),-HALF))
	_hifi_end(b)
	for z in [-8.219,-5.114,-2.108]:
		var q=b.group(v(0,0,z))
		trim._ellipse(q,2.157,1.012,4.442,.231,trim.cream)
		trim._ellipse(q,2.101,.96,4.318,.057,chrome)
		trim._ellipse(q,2.053,.923,4.279,.044,trim.hearth)
		trim._ellipse(q,1.914,.829,4.226,.096,trim.cream)
		for x in [-1.337,-.448,.448,1.337]:q.downlight(v(x,4.171,0),.087)
	_halo(b,v(0,4.548,ENTRY),1.236,.894,"chrome")
	_halo(b,v(0,4.548,7.061),1.394,1.07,"chrome")
	b.light(v(-.048,3.169,ENTRY),MILK,2.117,6.141)
	b.light(v(-.186,2.876,7.246),MILK,1.956,6.215)
	b.light(v(-.758,2.372,9.989),COOL,1.367,4.075)

func _damping(g):
	# Splayed acoustic ribs on a continuous felt backing. They are shallow
	# enough that the front loudspeakers can be seen from both rows.
	g.box(v(0,1.969,.118),v(9.081,3.376,.113),velvet,0,false,.047)
	for i in 24:
		var x:=(i-11.5)*.366
		var extent:=.104+.126*(.5+.5*cos(i*.593))
		g.box(v(x,1.972,.145+extent*.5),v(.242,3.271,extent),trim.cream if i%6==2 else trim.vellum,.193*sin(i*.817),false,.042)
		if i%4==1:g.box(v(x-.133,1.987,.199),v(.019,3.03,.06),trim.amber)
	for y in [.299,3.658]:
		g.box(v(0,y,.235),v(9.161,.084,.319),chrome,0,false,.032)
		g.box(v(0,y-.042,.369),v(8.942,.026,.049),trim.edge_light)
	for x in [-2.741,0.,2.741]:
		g.spot(v(x,3.831,.958),v(x,1.966,.296),MILK,1.122,3.346,33.)

func _stereo(g):
	g.box(v(0,2.059,.127),v(5.397,3.472,.166),velvet,0,false,.084)
	for i in 22:
		var x:=(i-10.5)*.229
		g.box(v(x,2.053,.221),v(.142,3.298,.137),trim.vellum,.181*sin(i*.84),false,.039)
	g.box(v(0,2.079,.296),v(2.519,1.919,.133),trim.cream,0,false,.061)
	for j in 4:
		var r:=.789-j*.052
		g.ring(v(0,2.156,.374),r,.009 if j>0 else .019,chrome if j<3 else trim.satin,Vector3(HALF,0,0))
	g.logo(v(0,2.156,.374),.697)
	for side:float in [-1.,1.]:
		g.spot(v(side*.903,3.684,1.326),v(side*.514,2.111,.275),MILK,2.324,3.967,27.)
	# Low rack with separate brushed-aluminium decks, needle meters and tubes.
	g.box(v(0,.332,.746),v(3.566,.56,.779),ash,0,true,.058)
	g.box(v(0,.631,.746),v(3.634,.073,.861),trim.cream,0,false,.034)
	for j in 4:
		var point=g.group(v((j-1.5)*.841,.342,1.141))
		_amplifier(point)
		g.box(v((j-1.5)*.871,.077,.871),v(.288,.154,.281),graphite,0,false,.039)
	_player_deck(g.group(v(0,.668,.788)))
	for side:float in [-1.,1.]:
		var q=g.group(v(side*1.192,.667,.795))
		q.box(v(0,.051,0),v(.749,.101,.512),graphite,0,false,.039)
		q.box(v(0,.11,0),v(.709,.031,.48),chrome)
		for i in 4:
			var x:=(i-1.5)*.148
			q.cyl(v(x,.234,.101),.043,.216,glass,false,24,.049)
			q.cyl(v(x,.233,.101),.028,.184,graphite,false,20)
			q.cyl(v(x,.206,.101),.031,.08,dial,false,16)
			for y in [.153,.314]:
				q.cyl(v(x,y,.101),.052,.028,chrome,false,24)
		q.box(v(0,.216,-.123),v(.621,.191,.181),lacquer,0,false,.023)

func _disc(g,p:Vector3,r:float,depth:float,m):
	g._place(g._tube(44,1.),m,Basis(Vector3.RIGHT,HALF).scaled_local(v(r,depth,r)),p)

func _amplifier(g):
	g.box(Vector3.ZERO,v(.823,.353,.093),graphite,0,false,.028)
	g.box(v(0,.002,.048),v(.793,.338,.028),chrome,0,false,.012)
	g.box(v(0,.017,.065),v(.493,.198,.032),lacquer,0,false,.014)
	for s:float in [-1.,1.]:
		_disc(g,v(s*.315,0,.089),.056,.063,graphite)
		_disc(g,v(s*.315,0,.128),.049,.021,chrome)
		g.box(v(s*.315,.033,.142),v(.004,.021,.007),lacquer)
		var p:=v(s*.112,.023,.084)
		g.box(p,v(.194,.113,.011),dial,0,false,.005)
		g.beam(p+v(0,-.051,.009),p+v(.048*s,.027,.009),.0026,lacquer)
		for j in 9:
			var a:=(j-4)*.15
			g.beam(p+v(sin(a)*.122,cos(a)*.091-.058,.008),p+v(sin(a)*.139,cos(a)*.101-.058,.008),.0015,lacquer)
	for j in 8:_disc(g,v((j-3.5)*.042,-.114,.082),.009,.027,chrome if j>0 else dial)

func _player_deck(g):
	g.box(v(0,.078,0),v(1.028,.156,.706),ash,0,false,.037)
	g.box(v(0,.161,0),v(1.044,.079,.714),chrome,0,false,.033)
	var platter:=v(-.11,.219,0)
	g.cyl(platter,.317,.071,graphite,false,96)
	g.cyl(platter+U*.035,.316,.017,chrome,false,96)
	g.cyl(platter+U*.045,.306,.011,lacquer,false,96)
	for i in 7:g.ring(platter+U*.051,.124+.025*i,.001,graphite)
	g.cyl(platter+U*.053,.091,.006,trim.satin,false,56)
	g.cyl(platter+U*.07,.01,.06,chrome,false,16)
	g.cyl(v(.341,.272,-.19),.069,.169,lacquer,false,28)
	g.cyl(v(.341,.354,-.19),.059,.049,chrome,false,32)
	g.beam(v(.364,.352,-.24),v(.223,.341,.14),.013,chrome)
	g.beam(v(.223,.341,.14),v(.098,.323,.157),.013,chrome)
	g.box(v(.081,.296,.157),v(.091,.052,.048),graphite,0,false,.016)

func _speaker(g):
	# Rounded piano-lacquer cabinets with a modelled cone, suspension,
	# dust cap and recessed fixings on each driver.
	g.shade(Vector3.ZERO,.821,.847)
	g.box(v(0,.077,0),v(.738,.109,.792),graphite,0,true,.045)
	g.box(v(0,.153,0),v(.692,.039,.764),chrome,0,false,.018)
	g.box(v(0,1.067,0),v(.587,1.829,.661),trim.cream,0,true,.084)
	g.box(v(0,1.067,.313),v(.515,1.799,.089),lacquer,0,false,.043)
	for spec in [[.476,.211],[.966,.211],[1.416,.158],[1.756,.09]]:
		var p:=v(0,spec[0],.368)
		var r:float=spec[1]
		_disc(g,p,r+.023,.041,graphite)
		g.ring(p+Vector3.BACK*.026,r+.001,.008,chrome,Vector3(HALF,0,0))
		g.ring(p+Vector3.BACK*.029,r*.84,r*.12,lacquer,Vector3(HALF,0,0))
		g._place(g._tube(42,.293),chrome if r<.185 else velvet,Basis(Vector3.RIGHT,-HALF).scaled_local(v(r*.781,.061,r*.781)),p+Vector3.BACK*.033)
		g.ellipsoid(p+Vector3.BACK*.048,v(r*.791,.781*r,.061),graphite if r>.1 else trim.satin,Vector3.ZERO)
		for j in 6:
			var a:=(j+.5)*TAU/6.
			_disc(g,p+v(sin(a)*(r+.014),cos(a)*(r+.014),.023),.005,.009,chrome)
	_disc(g,v(0,.212,.373),.008,.013,trim.edge_light)

func _hifi_bar(g):
	g.box(v(0,.429,.478),v(3.836,.858,.744),trim.vellum,0,true,.071)
	g.box(v(0,.889,.485),v(3.976,.092,.814),trim.cream,0,false,.042)
	g.box(v(0,1.907,.197),v(3.71,2.024,.227),trim.opal,0,false,.073)
	g.box(v(0,2.817,.217),v(3.834,.283,.264),chrome,0,false,.036)
	g.box(v(0,2.83,.365),v(3.689,.232,.053),trim.cream,0,false,.026)
	g.letters(v(0,2.828,.393),"LISTENING ROOM",.103,2.741,graphite,0.,.272)
	for s:float in [-1.,1.]:
		g.box(v(s*1.82,1.828,.322),v(.087,1.864,.167),chrome,0,false,.031)
		g.spot(v(s*1.054,3.196,1.17),v(s*.886,1.471,.47),MILK,1.72,3.08,37.)
	for j in 3:
		var q=g.group(v((j-1)*1.131,.944,.547))
		_headset(q,0.,[graphite,trim.cream,ash][j])
		var amp=g.group(v((j-1)*1.132,.489,.859))
		_amplifier(amp)

func _headset(g,yaw:float,m):
	var station=g.group(Vector3.ZERO,yaw)
	station.cyl(v(0,.027,0),.202,.053,chrome,false,56)
	station.cyl(v(0,.056,0),.181,.019,graphite,false,56)
	station.beam(v(0,.061,-.093),v(0,.657,-.093),.022,chrome)
	station.box(v(0,.656,-.036),v(.182,.041,.211),graphite,0,false,.017)
	var band=station.group(v(0,.446,0))
	var tilt:=Basis(Vector3.RIGHT,-HALF)
	band.transform=Transform3D(tilt,v(0,.446,0))
	band.xf=station.xf*band.transform
	band.arc(Vector3.ZERO,.231,.269,.111,-1.73,1.73,m)
	band.arc(Vector3.ZERO,.216,.232,.093,-1.316,1.316,lacquer)
	for s:float in [-1.,1.]:
		band.arc(v(0,s*.057,0),.246,.255,.006,-1.716,1.716,chrome)
		station.beam(v(s*.245,.441,0),v(s*.224,.344,0),.018,chrome)
		var cup=station.group(v(s*.204,.289,0),s*HALF)
		cup.ellipsoid(v(0,0,.01),v(.213,.268,.164),m,Vector3.ZERO)
		cup.ellipsoid(v(0,0,-.057),v(.222,.264,.093),lacquer,Vector3.ZERO)
		_disc(cup,v(0,0,.08),.081,.018,chrome)
		_disc(cup,v(0,0,.092),.073,.013,velvet)
		_disc(cup,v(0,0,.111),.023,.014,chrome)
		cup.ring(v(0,0,.098),.067,.003,trim.satin,Vector3(HALF,0,0))

func _hifi_end(b):
	_rug(b,-.31,7.263,4.297,5.237,"carpet","chrome")
	for s:float in [-1.,1.]:
		var q=b.group(v(-.323+s*1.265,.017,7.788),-s*HALF)
		trim._president(q,Vector3.ZERO,.11*s,1.181,1.013,trim.cashmere,chrome)
		var plinth=q.group(v(s*1.156,0,0))
		_low_table(plinth,Vector3.ZERO,.369,"tile")
		_headset(plinth.group(v(0,.451,0)),0.,graphite if s<0 else teal)
		_lamp(q,v(-.731,0,-.553),1.417)
	_low_table(b,v(-.321,.013,7.676),.566,"tile")
	trim._tablet(b,v(-.269,.459,7.657),.335)
	_cup(b,v(-.571,.463,7.834))
	# Empty sleeves in a fitted media cabinet; no songs or audio are included.
	var wall=b.group(v(2.96,0,7.503),-HALF)
	wall.box(v(0,.973,.337),v(5.325,1.948,.491),trim.vellum,0,true,.047)
	wall.box(v(0,1.947,.353),v(5.373,.077,.621),chrome,0,false,.031)
	for i in 7:
		var x:=(i-3)*.716
		for j in 4:
			var y:=.167+j*.426
			wall.box(v(x,y+.182,.587),v(.701,.391,.042),graphite)
			wall.box(v(x,y,.693),v(.716,.044,.229),trim.cream,0,false,.012)
			for k in 11:
				var t:=posmod(17*k+9*i+3*j,7)
				wall.box(v(x+(k-5)*.053,y+.194,.679),v(.047,.329,.177),[ash,graphite,lining,trim.satin,teal,chrome,trim.cream][t])
				wall.box(v(x+(k-5)*.053,y+.31,.769),v(.034,.029,.006),trim.cream if t%2==1 else graphite)
	for i in 3:
		var x:=(i-1)*1.434
		wall.box(v(x,2.781,.139),v(.973,.973,.164),chrome,0,false,.039)
		wall.box(v(x,2.781,.221),v(.874,.874,.031),trim.cream)
		_disc(wall,v(x,2.781,.239),.374,.011,graphite)
		_disc(wall,v(x,2.781,.253),.134,.028,[teal,trim.satin,lining][i])
		_disc(wall,v(x,2.781,.269),.021,.012,chrome)
		wall.spot(v(x,3.896,1.063),v(x,2.39,.373),MILK,1.15,3.108,36.)
