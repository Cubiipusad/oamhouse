extends "res://rooms/wing.gd"
## Public rooms, arrival services, and the two daylit west galleries.
func furnish(b,id):
	match id:
		"commons":_commons(b)
		"information":_information_gallery(b)
		"checkroom","dispatch":_support(b,id=="dispatch")
		"cloister","sunwalk":_west_arcade(b,id=="sunwalk")
		"tables","salon","westdesk","eastdesk":_recess(b,id)
		"readyroom":_speaker_room(b)

func _commons(b):
	var g=world(b)
	slab(g,-71.5,-19,-59.5,-8,"carpet")
	slab(g,-65,-8,-59.5,-3.24)
	face(g,"N",-19,-71.5,-59.5,[],[[-68.5,4.131,2.201,2.673],[-62.5,4.131,2.201,2.673]])
	face(g,"W",-71.5,-19,-8)
	face(g,"E",-59.5,-19,-3.24)
	face(g,"S",-8,-71.5,-65)
	face(g,"W",-65,-8,-3.24)
	face(g,"S",-3.24,-65,-59.5,[[-62.25,3.30]])
	_cove(g,-65.5,-13.5,12,11)
	_cove(g,-62.25,-5.62,5.5,4.76,.143,.226)
	# The two halves of the same hall support different kinds of meeting.
	# Keep their shared approach free in both states of the acoustic wall.
	_commons_salon(g.group(v(-68.427,0,-14.311)))
	_commons_workshop(g.group(v(-62.725,0,-14.204)))
	for s in SIDES:
		var x=-65.5+3.*s
		g.plant(v(-65.5+5.135*s,0,-18.106),1.637)
		g.light(v(x,3.158,-14.34),MILK,1.81,6.256)
		g.downlight(v(x,4.594,-9.436))
		g.letters(v(x,3.984,-18.878),"Salon     /     A" if s<0 else "Workshop     /     B",.119,2.419,"sign")
		g.box(v(x,3.771,-18.876),v(1.354,.011,.018),"brass")
	# The lobby spans the whole room so both table groups remain accessible.
	_frame(g.group(v(-62.25,0,-8)),1.91,3.386,.431,.287)
	for s in SIDES:
		g.box(v(-62.25+s*2.347,1.671,-8),v(.809,3.342,.196),"stone",0,true)
	g.box(v(-62.25,3.989,-8),v(5.5,1.222,.172),"stone",0,true)
	seat_set(g,-68.841,-8.715,PI,3.261)
	g.art(v(-68.84,2.122,-8.048),3.312,1.345,PI,4)
	g.light(v(-68.4,3.11,-10.06),MILK,1.293,4.713)
	g.sofa(v(-60.232,0,-5.648),2.382,-HALF)
	var host=g.group(v(-64.916,0,-5.556),HALF)
	_cred(host,v(0,0,.326),2.622,0,"ivory")
	host.letters(v(0,2.806,.011),"Today",.127,2.996)
	_screen(host,v(0,1.804,.061),2.226,1.251,1)
	_folio(host,v(-.931,.861,.318),2)
	_portable(host,v(.689,.861,.311),-.201,2)
	_canopy(g,-62.25,-5.617,3.514,3.082)
	g.light(v(-62.25,3.293,-5.668),WARM,1.952,5.86)
	g.letters(v(-62.25,3.882,-7.875),"Community rooms",.143,3.36)
	var folding=preload("res://rooms/screen_wall.gd").new()
	b.set_meta("partition",folding.install(b,local(-65.5,-18.872)))

func _commons_salon(q):
	# A. The seats turn towards one another beneath a shallow drum.
	var linen=q.textile("cbc2b0")
	var fern=q.textile("82948b")
	var rug=q.mat("carpet").duplicate()
	rug.albedo_color=Color("b6ccc9")
	Mill.slab(q,v(0,.009,0),v(4.871,.014,5.862),1.087,rug)
	q.sofa(v(-1.378,.014,0),3.19,HALF,"linen_d2c8ba")
	q.sofa(v(1.379,.014,0),3.19,-HALF,"linen_cabfae")
	for s in SIDES:
		_club(q,v(-.077,.015,2.118*s),PI if s==1 else 0.,fern)
		var stand=q.group(v(1.411*s,.019,2.079))
		_low_table(stand,Vector3.ZERO,.342,"ivory")
		_lamp(stand,v(0,.441,0),.697)
	q.shade(v(0,.024,0),1.27,2.563)
	Mill.slab(q,v(0,.081,0),v(.795,.075,1.969),.382,"bronze")
	Mill.slab(q,v(0,.251,0),v(.654,.31,1.794),.325,linen)
	Mill.slab(q,v(0,.397,0),v(.962,.021,2.176),.48,"brass")
	Mill.slab(q,v(0,.429,0),v(.971,.05,2.188),.48,"tile",0.,.016)
	q.collider(v(0,.237,0),v(.89,.422,1.981))
	_folio(q,v(-.094,.456,.527),2)
	_paper(q,v(.149,.456,-.53),HALF,LAKE)
	_cup(q,v(-.238,.456,-.41))
	_cup(q,v(.192,.456,.272))
	var side=q.group(v(-2.977,0,0),HALF)
	_lining(side,0,0,4.462,.21,3.259,"ivory")
	side.art(v(0,2.108,.118),3.379,1.617,0,2)
	for s in SIDES:
		for j in 6:
			side.box(v(s*(2.385+.066*j),1.826,.06),v(.043,3.255,.124),"stone",0,false,.017)
		side.box(v(2.301*s,1.936,.118),v(.024,2.893,.019),HONEY)
	wash(side,0,3.233,.16)
	q.cyl(v(0,4.523,0),2.231,.157,"plaster",false,84)
	q.arc(v(0,4.368,0),2.026,2.194,.119,0,TAU,"!ffebcd")
	q.cyl(v(0,4.269,0),2.101,.112,"ivory",false,84)
	q.ring(v(0,4.212,0),1.967,.017,"brass")
	scallop(q,0,0,1.281,4.221,.77)
	q.cyl(v(0,3.386,0),1.168,.036,"ivory",false,64)
	for i in 6:
		var a=i*PI/3.
		q.downlight(v(.866*sin(a),3.369,.866*cos(a)),.062)
	q.light(v(0,2.979,0),MILK,.768,4.22)

func _commons_workshop(q):
	# B. A six-place worktable, a shared presentation recess, a charging
	# trough and a small library occupy the other meeting bay.
	_rug(q,0,0,4.762,6.149,"carpet","brass")
	q.shade(v(0,.023,0),1.923,4.523)
	for t in SIDES:
		var foot=q.group(v(0,.014,t*.984))
		Mill.slab(foot,v(0,.041,0),v(1.063,.062,.541),.264,"chrome")
		Mill.slab(foot,v(0,.361,0),v(.971,.615,.434),.209,"ivory")
		Mill.slab(foot,v(0,.622,0),v(.984,.024,.449),.214,"brass")
		foot.collider(v(0,.359,0),v(.881,.673,.41))
	Mill.slab(q,v(0,.69,0),v(1.421,.067,3.526),.616,"bronze")
	Mill.slab(q,v(0,.723,0),v(1.527,.023,3.651),.686,"brass")
	Mill.slab(q,v(0,.764,0),v(1.542,.067,3.672),.695,"ivory",0.,.016)
	q.collider(v(0,.758,0),v(1.491,.081,3.372))
	Mill.slab(q,v(0,.799,0),v(.33,.006,2.405),.161,"chrome")
	Mill.slab(q,v(0,.804,0),v(.29,.007,2.345),.141,"#625f55")
	_meeting_camera(q,v(0,.809,0))
	for s in SIDES:
		for j in range(-1,2):
			var a=-s*HALF-.079*j*s
			q.chair(v(s*1.226,.016,j*1.09),a,"ivory")
			var surface=q.group(v(s*.478,.798,1.06*j),a+PI)
			if j*s>0:_portable(surface,Vector3.ZERO,0.,1 if j<0 else 2)
			else:_paper(surface,Vector3.ZERO,.042,LAKE if j else "#917352")
			if j==0:_cup(surface,v(.345,0,.056))
	var wall=q.group(v(3.124,0,0),-HALF)
	_cred(wall,v(0,0,.311),4.119,0.,"ivory","ivory")
	_lining(wall,0,0,4.093,.815,2.624,"stone")
	_screen(wall,v(0,2.112,.111),3.455,1.944,1)
	for s in SIDES:
		wall.books(v(2.553*s,0,.243),.924,3.417)
		wall.box(v(s*2.076,1.739,.453),v(.029,3.383,.042),"brass")
		wall.box(v(s*2.546,3.437,.257),v(1.001,.083,.643),"plaster")
		wall.box(v(s*2.546,3.392,.477),v(.928,.027,.063),"glow")
	wall.box(v(0,3.432,.264),v(4.121,.102,.651),"ivory")
	wall.box(v(0,3.371,.481),v(4.043,.029,.061),"!fff1db")
	_folio(wall,v(-1.635,.864,.325))
	_folio(wall,v(1.571,.864,.374),3)
	_canopy(q,0,0,3.751,5.641)
	for s in SIDES:
		for t in SIDES:
			var p=v(s*.439,4.121,t*1.257)
			q.beam(p,p-U*.761,.008,"chrome")
		Mill.slab(q,v(s*.439,3.384,0),v(.133,.051,2.98),.066,"bronze")
		Mill.slab(q,v(s*.439,3.35,0),v(.126,.021,2.969),.062,"glow")
		q.downlight(v(s*1.094,4.122,0),.088)
	q.light(v(0,2.954,0),MILK,.769,4.421)

func _information_gallery(b):
	# Faces the entry doors. A real connection on the north wall leads to the lockers.
	var g=world(b)
	slab(g,-16.25,18.5,-7.5,28.10)
	face(g,"W",-16.25,18.5,28.10)
	face(g,"N",18.5,-16.25,-7.5,[[-13.3,2.03,3.35,"Visitor lockers"]])
	face(g,"S",28.10,-16.25,-7.5,[],[[-11.84,6.32,2.32,2.698]])
	face(g,"E",-7.5,18.5,28.1,[[23.1,3.60,3.35,"Entrance"]])
	bridge(g,-7.25,23.1,3.60,.5,HALF)
	_cove(b,0,0,b.w,b.d)
	var head=g.group(v(-16.203,0,23.10),HALF)
	_lining(head,0,.012,5.952,.045,3.96,"ivory")
	head.logo(v(0,2.972,.095),1.22)
	head.letters(v(0,1.979,.097),"OAM House",.238,4.514,"sign",0,.214)
	inscription(head,v(0,1.544,.097),["Organisation for the Anthropocentrical Movement"],4.82,.078)
	wash(head,0,4.361,.089)
	_service_counter(head,0,2.07,4.314,2)
	_canopy(head,0,1.893,5.237,2.928)
	head.light(v(0,2.944,2.309),MILK,1.424,6.006)
	scallop(g,-11.15,23.10,1.438,4.56,.312)
	g.cyl(v(-11.15,4.515,23.1),1.822,.145,"ivory",false,64)
	g.ring(v(-11.15,4.445,23.1),1.798,.028,"brass")
	for k in 8:
		var a=TAU*k/8
		g.downlight(v(-11.15+1.052*sin(a),4.442,23.1+1.052*cos(a)),.075)
	var guide=g.group(v(-10.062,0,18.515))
	for i in 2:
		var x=-1.006+2.012*i
		guide.box(v(x,2.151,.038),v(1.922,2.545,.085),"ivory",0,false,.042)
		guide.box(v(x,2.621,.088),v(1.651,.019,.015),"brass")
		guide.letters(v(x,2.978,.088),"The House" if i==0 else "First visit",.11,1.744)
		var lines=["A working home for OAM.","Read in the west wing,","join an open class or","meet in the atrium.","Talks take place in","the east wing."] if i==0 else ["Use the lockers here.","Walk to the circle.","Wait for the green light.","Continue to reception.","Ask at either salon","for visitor services."]
		inscription(guide,v(x,2.369,.09),lines,1.713,.067)
		guide.downlight(v(x,4.493,.831))
		guide.spot(v(x,4.387,.857),v(x,1.784,.106),MILK,2.24,4.872,29.)
	_cred(guide,v(0,0,.412),4.056,0,"ivory","oak")
	for i in 6:_folio(guide,v((i-2.5)*.565,.857,.466),i%3)
	seat_set(g,-11.95,27.312,PI,3.625)
	for x in [-15.22,-8.613]:
		g.plant(v(x,0,27.061),1.87)
		g.light(v(x,3.346,25.776),MILK,1.479,5.922)
	g.light(v(-10.325,3.364,20.571),WARM,1.616,5.722)
	b.set_meta("info_point",local(-13.223,23.1))

func _locker_bank(b,width,rows,start):
	var n=roundi(width/.519)
	var unit=width/n
	var working=room.id=="checkroom" and start==1
	if working:
		b.box(v(0,1.304,.054),v(width+.048,2.603,.1),"bronze",0,true,.022)
		for j in n+1:
			b.box(v((j-n*.5)*unit,1.304,.309),v(.023,2.61,.417),"bronze")
		b.box(v(0,.153,.317),v(width,.038,.451),"bronze")
		b.box(v(0,1.339,.317),v(width,.038,.451),"bronze")
		var r=b.group(v(-unit*.5,.17,.393))
		for x in [-.172,.172]:
			r.cyl(v(x,1.03,.092),.021,.13,"brass")
		r.box(v(0,1.122,.092),v(.407,.019,.044),"brass")
		r.box(v(0,.886,-.172),v(.406,.011,.124),"glow")
		r.box(v(0,.071,-.05),v(.267,.091,.287),"leather",0,false,.033)
		r.box(v(0,.126,-.05),v(.263,.018,.282),"brass",0,false,.009)
		r.box(v(0,.138,-.05),v(.267,.016,.284),"leather",0,false,.011)
	else:b.box(v(0,1.304,.273),v(width+.048,2.603,.541),"bronze",0,true,.035)
	b.box(v(0,2.686,.322),v(width+.16,.185,.741),"ivory",0,false,.042)
	b.box(v(0,2.593,.646),v(width-.093,.017,.031),HONEY)
	for j in rows:
		var ht=2.378/rows
		for i in n:
			var x=unit*(i-(n-1)*.5)
			var y=.16+(j+.5)*ht
			var k=start+i+j*n
			if working and k==4:
				var panel=preload("res://build.gd").new()
				b.add_child(panel)
				panel.init(unit, .06, ht)
				panel.position=v(x-unit*.5,y,.556)
				panel.box(v(unit*.5,0,0),v(unit-.011,ht-.011,.06),"#d1cbc0",0,false,.014)
				panel.box(v(unit*.5+.141,0,.035),v(.085,.129,.036),"sign",0,false,.009)
				panel.box(v(unit*.5+.141,.024,.059),v(.041,.011,.011),"!b9e7e0")
				panel.letters(v(unit*.5-.083,0,.038),"04",.045,.17,"sign")
				panel.finish()
				space.set_meta("locker_door",panel)
				continue
			b.box(v(x,y,.556),v(unit-.011,ht-.011,.06),"ivory" if i%4<2 else "#d1cbc0",0,false,.014)
			b.box(v(x+.141,y,.591),v(.085,.129,.036),"sign",0,false,.009)
			b.box(v(x+.141,y+.024,.615),v(.041,.011,.011),"!b9e7e0" if k%4 else "chrome")
			b.letters(v(x-.083,y,.594),"%02d"%k,.045,.17,"sign")

func _support(b,guard):
	var s=1 if guard else -1
	var g=world(b)
	var x=s*13.50
	var opening=12.96 if guard else -13.30
	slab(g,-16.25 if s<0 else 10.75,8,-10.75 if s<0 else 16.25,17.5)
	slab(g,-10.75 if s<0 else 4.10,10.75,-4.10 if s<0 else 10.75,17.5,"carpet")
	face(g,"N",8,x-2.75,x+2.75)
	face(g,"S",17.5,minf(s*4.1,s*16.25),maxf(s*4.1,s*16.25),[[opening,2.03,3.35,"Security office" if guard else "Visitor information"]])
	face(g,"W" if s<0 else "E",s*16.25,8,17.5)
	face(g,"E" if s<0 else "W",s*10.75,8,10.75)
	face(g,"N",10.75,s*7.425-3.325,s*7.425+3.325)
	face(g,"E" if s<0 else "W",s*4.10,10.75,17.5)
	bridge(g,opening,18.05 if guard else 18.,2.03,1.1 if guard else 1.)
	if guard:gate(v(opening,0,17.893),0,2.016,3.34,"lock","Security support",true)
	_cove(g,x,12.75,5.5,9.5,.14,.26)
	_cove(g,s*7.425,14.125,6.65,6.75,.14,.26)
	light_grid(g,5.5,9.5,1,2,v(x,0,12.75),1.93)
	light_grid(g,6.65,6.75,1,1,v(s*7.425,0,14.125),2.145)
	var head=g.group(v(x,0,8.041))
	head.letters(v(0,3.30,.03),"Equipment" if guard else "Visitor lockers",.171,3.89)
	_locker_bank(head,4.353,3 if guard else 2,1)
	_locker_bank(g.group(v(s*16.193,0,12.984),-s*HALF),6.626,2,25)
	wash(head,0,4.015,.6)
	for j in 3:scallop(g,x,9.899+2.85*j,.768,4.6,.21)
	var back=g.group(v(s*7.411,0,10.781))
	if guard:
		_whiteboard(back,v(-.728,2.135,.062),3.814,2.137)
		_screen(back,v(2.075,2.151,.069),1.418,.795,2)
		_files(back,v(0,0,.49),4.812,0,4)
		_round_meeting(back,v(-.039,0,3.515),.988,5,"ivory",true,true)
		_meeting_camera(back,v(0,.79,3.515))
		_canopy(back,0,3.471,4.445,4.285)
		_printer(back,v(2.519,0,5.612))
		back.letters(v(-.662,3.505,.071),"Shift handover",.117,3.183)
	else:
		_cred(back,v(0,0,.389),5.393,0,"ivory","oak")
		inscription(back,v(0,2.72,.024),["Leave bags here before the scan.","Take your belongings when you leave."],4.254,.114)
		back.letters(v(0,3.381,.025),"Cloakroom",.156,3.822)
		for i in 12:
			var u=(i-5.5)*.365
			back.beam(v(u,1.918,.04),v(u,1.935,.166),.021,"chrome")
			back.ball(v(u,1.94,.167),v(.066,.075,.061),"brass")
		seat_set(g,-7.464,16.654,PI,3.44)
		scallop(back,0,3.414,1.205,4.55,.597)
		back.plant(v(2.411,0,4.973),1.604)
		b.set_meta("locker_point",local(-13.80,9.35))
	wash(back,0,4.152,.16)

func _west_arcade(b,sky):
	# A long accessible winter walk overlooking the west lawn. Each storey
	# has its own collection, separated by freestanding arched ribs.
	var w=[]
	for j in 5:w.append([(j-2)*4.88,3.727,2.207,2.91 if sky else 3.187])
	shell(b,"tile",{"N":[[0,2.69]]},{"W":w,"S":[[0,2.868,2.217,2.845]]})
	for j in 5:
		var z=(j-2)*4.88
		var wall=b.group(v(1.943,0,z),-HALF)
		var captions=["The harbour","Estuary","Tide","The lake","Still water"] if not sky else ["Early light","Pale sun","Noon","Late light","At dusk"]
		if j%2==0:
			exhibition(wall,0,0,3.12,captions[j],"Landscape collection     /     %02d"%(j+1+(5 if sky else 0)),(j+int(sky))%6)
			if j==4:b.plant(v(.99,0,z+1.89),1.891)
		else:
			wall.sofa(v(0,0,.562),2.704,0,"ivory")
			wall.art(v(0,2.126,.066),2.821,1.146,0,(j+int(sky))%6)
			_lamp(wall,v(1.627,0,.64))
		scallop(b,0,z,.748,4.588,.274)
		b.light(v(-.1,3.267,z),WARM,1.579,5.732)
		if j<4:_frame(b.group(v(0,0,z+2.44)),1.593,3.782,.718,.262)

func _recess(b,id):
	var offices=room.level==3
	var table=id in ["tables","westdesk"]
	shell(b,"tile" if offices else "carpet",{"S":[[0,room.width]]})
	var w=b.w*.5
	var d=b.d*.5
	var wall=b.group(v(0,0,-d+.041))
	if offices:
		_cred(wall,v(0,0,.363),3.484,0,"ivory","oak")
		_screen(wall,v(0,2.132,.053),3.364,1.891,3 if table else 1)
		wall.letters(v(0,3.562,.009),"Research desk" if table else "Briefings",.132,3.551)
		wash(wall,0,3.85,.149)
	else:
		wall.letters(v(0,2.483,.032),"Work tables" if table else "Upper gallery",.184,3.48)
		wall.letters(v(0,1.908,.038),"Public study" if table else "Grand atrium",.089,3.38,"bronze",0,.217)
		for i in 8:wall.box(v(0,.812+i*.072,.017),v(3.497,.047,.052),"stone")
		wash(wall,0,3.74,.149)
	for s in SIDES:
		var pos=s*(w+1.758)*.5
		var width=w-2.431
		var g=b.group(v(pos,0,0))
		if table:
			g.art(v(0,2.487,-d+.047),minf(3.379,width),1.433,0,3 if s>0 else 0)
			g.desk(v(0,0,-.511),width-.216,1.023,0,"ivory")
			for i in (3 if offices else 2):
				var x=(i-1.)*1.37 if offices else (i-.5)*1.91
				g.chair(v(x,0,.555),PI,"fabric")
				if offices:g.monitor(v(x,.762,-.691),0,i)
				else:_paper(g,v(x,.765,-.422),.121*signf(x),"teal")
				_cup(g,v(x+.489,.775,-.388))
			_pendant(g,v(0,4.559,-.455),1.05)
		else:
			g.art(v(0,2.119,-d+.052),minf(width,3.811),1.381,0,2 if s>0 else 4)
			seat_set(g,0,-d+.757,0,width-.369,"ivory",1.748)
			if offices:_club(g,v(s*1.745,0,.326),-s*1.712,"fabric")
			scallop(g,0,-.34,.978,4.57,.386)
		pier(wall,s*1.91,.102)
		b.light(v(pos,3.211,-.247),WARM,1.716,5.798)
	b.light(v(.0,3.241,-.72),MILK,1.256,5.349)
	b.downlight(v(0,4.58,0),.172)

func _speaker_room(b):
	shell(b,"carpet",{"E":[[-1.115,1.82,3.35,"Staff briefing"]]},{"N":[[0,4.537,2.25,2.768]],"W":[[2.33,3.537,2.211,2.552]]})
	bridge(b,3.3,-1.115,1.82,.60,HALF,3.35,"carpet")
	var portal=b.group(v(3.281,0,-1.115),HALF)
	portal.box(v(0,3.079,0),v(1.82,.543,.346),"stone",0,true)
	portal.box(v(0,2.814,0),v(1.866,.078,.369),"bronze",0,false,.016)
	portal.box(v(0,2.866,.187),v(1.791,.022,.019),"glow")
	for k in SIDES:
		portal.box(v(.886*k,1.401,0),v(.053,2.802,.411),"bronze",0,false,.009)
		portal.box(v(.862*k,1.401,.196),v(.016,2.797,.032),"brass")
	var leaf=gate(v(-65.201,6.52,-14.615),HALF,1.714,2.777,"manual","Speaker’s lounge")
	# Carry the inscription forward of the briefing room's curved ceiling.
	# The taper still leaves the leaf opening unimpeded on both sides.
	portal.box(v(0,2.949,.373),v(2.037,.186,.527),"stone",0,false,.021)
	portal.box(v(0,3.009,.743),v(2.044,.313,.245),"ivory",0,false,.047)
	portal.box(v(0,2.867,.674),v(1.973,.044,.382),"bronze",0,false,.009)
	portal.box(v(0,2.841,.707),v(1.853,.015,.121),"glow")
	portal.letters(v(0,3.036,.869),"Speaker’s lounge",.101,1.804,"sign",0,.117)
	for s in SIDES:
		portal.box(v(.889*s,1.416,.358),v(.101,2.831,.521),"chrome",0,false,.016)
		portal.box(v(.889*s,1.389,.633),v(.046,.212,.032),"bronze",0,false,.009)
		portal.box(v(.889*s,1.407,.653),v(.023,.121,.017),leaf.status)
	_rug(b,0,2.134,4.861,5.081)
	seat_set(b,0,4.721,PI,3.479)
	b.art(v(0,2.27,5.433),3.525,1.372,PI,5)
	_club(b,v(-1.62,0,1.521),.74,"fabric")
	_club(b,v(1.56,0,1.56),-.74,"fabric")
	_service_counter(b,0,-3.307,3.687,1)
	var side=b.group(v(-2.926,0,-2.13),HALF)
	_cred(side,v(0,0,.347),3.429,0,"ivory")
	_screen(side,v(0,2.233,.062),2.805,1.573,2)
	b.plant(v(-2.303,0,-4.628),1.65)
	_canopy(b,0,2.668,3.629,3.711)
	scallop(b,0,2.71,1.176,4.161,.481)
	light_grid(b,6,11,1,2,Vector3.ZERO,2.038)
