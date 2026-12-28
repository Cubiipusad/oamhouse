extends "res://rooms/halls_balconies.gd"
## Three raked floors, six pairs of gallery rows and two complete rear circles.
## A single console recalls architectural, stage, wing and drapery states.
const Seating = preload("res://rooms/halls_seating.gd")
const Theatre = preload("res://rooms/halls_technical.gd")
func build(b):
	prepare(b,.672)
	_satin(b)
	warm_carpet=tint(b,"carpet","9d988f",.95)
	band=tint(b,"stone","e0d4c0",.419)
	pale_oak=tint(b,"oak","d6bd9c",.51)
	ceiling=tint(b,"plaster","f8f3e9",.636)
	shell=tint(b,"stone","f9f8ef",.477)
	dark=tint(b,"bronze","393634",.465)
	sill=tint(b,"tile","aa9883",.325)
	edge_lamp=_lamp(b,"fff2dd",1.39)
	frosted=tint(b,"glass","d0e6e8",.136)
	frosted.albedo_color.a=.022
	frosted.metallic=.0
	frosted.metallic_specular=.103
	frosted.cull_mode=BaseMaterial3D.CULL_DISABLED
	exit_green=b.mat("!0c664c").duplicate()
	exit_green.emission_energy_multiplier=.626
	running=b.mat("!f1fff8").duplicate()
	running.emission_energy_multiplier=.811
	runway=_lamp(b,"ffcd87",.446)
	runway.albedo_color=Color("7f6953")
	b.set_meta("guide_light",runway)
	_panorama(b)
	_stage(b)
	_wings(b)
	for tier in 3:
		_floor(b,tier)
		_boxes(b,tier)
	_entry(b)
	preload("res://rooms/foyer.gd").new().line(b,self)
	_stairs(b)
	_gallery(b)
	_upper_stairs(b)
	_booth(b)
	_walls(b)
	_canopy(b)
	_proscenium(b)
	_cast(b)
	Seating.new().build(b)
	var tech=Theatre.new()
	_presets(b,tech)
	tech.monitors=live
	tech.make_controls(b,screen)
	var first_stage=_ambient(b)
	var end_stage=_lighting(b)
	_work_lights(b)
	tech.mount(b,first_stage,end_stage)
	finish(b)

func _notice(b,p:Vector3,yaw:float,title:String,width:float,height:=.361):
	var face=b.group(p,yaw)
	face.box(Vector3.ZERO,Vector3(width,height,.086),shadow,0,false,.027)
	face.box(Vector3(0,-height*.5+.014,.044),Vector3(width-.067,.014,.018),honey)
	face.letters(Vector3(0,.01,.044),title,height*.343,width-.17,pearl_light,0,.079)
	return face

func _evac(b,p:Vector3,yaw:float,dir:=0.0):
	# Compact directional chevrons and a separate lit running figure.
	var f=b.group(p,yaw)
	f.box(Vector3.ZERO,Vector3(1.419,.412,.105),nickel,0,false,.017)
	f.box(Vector3(0,0,.047),Vector3(1.366,.36,.04),exit_green,0,false,.014)
	f.letters(Vector3(.031,.002,.069),"EXIT",.186,.662,running,0,.096)
	var c:=Vector3(-.487,-.017,.082)
	f.box(c+Vector3(.006,.021,-.012),Vector3(.21,.288,.01),running)
	f.box(c+Vector3(.01,.013,0),Vector3(.16,.263,.013),exit_green)
	f.ball(c+Vector3(.054,.103,.016),Vector3(.046,.046,.018),running)
	for n in [[-.006,.008,.019,.072],[.018,.072,-.037,.058],[-.037,.058,-.057,.017],[.011,.064,.057,.021],[.057,.021,.107,.021],[-.009,.019,.06,-.029],[.06,-.029,.036,-.095],[-.008,.01,-.045,-.052],[-.046,-.052,-.106,-.051]]:
		f.beam(c+Vector3(n[0],n[1],.019),c+Vector3(n[2],n[3],.019),.012,running)
	var symbol=f.group(Vector3(.503,0,.081))
	var d:=Vector3(dir,0,0) if dir!=0 else Vector3.DOWN
	var r:=Vector3(-d.y,d.x,0)
	for s:float in [-1.0,1.0]:
		symbol.beam(r*.078*s,d*.091,.016,running)
	symbol.beam(-d*.098,d*.086,.016,running)

func _entry(b):
	# Three parallel flights share a broad central stair. Two ground-level
	# salons now flank it, instead of filling the whole width with risers.
	const N:=24
	const X:=P.FOYER_HALF
	var run:=P.FOOT-P.DOWN
	var depth:=run/N
	for j in N:
		var z:=P.FOOT-(j+.5)*depth
		var y:=.012+(P.DECK-.012)*(j+1)/N
		b.box(Vector3(0,y-.085,z),Vector3(2.*X,.17,depth),limestone)
		b.box(Vector3(0,y-.029,z+depth*.5),Vector3(2.*X,.057,.027),pewter)
		if j%4==0:b.box(Vector3(0,y-.082,z+depth*.5),Vector3(2.*X-.24,.027,.015),honey)
	_inlay(b,Vector3(0,.008,P.FOOT+.032),Vector3(0,.008,49.723))
	for s:float in LEFT_RIGHT:
		# The embedded nosing and handrail follow the same pitch as the tread.
		for edge:float in [2.192,X-.037]:
			var a:=Vector3(edge*s,.116,P.FOOT-.022)
			var c:=Vector3(edge*s,DECK+.108,P.DOWN-.052)
			_railing(b,a,c)
			if edge>5.:
				_railing(b,c,Vector3(c.x,c.y,33.311))
				for item in [[1.014,.058,nickel],[.951,.033,honey]]:
					_bar(b,a+Vector3.UP*item[0],c+Vector3.UP*item[0],.115,item[1],item[2])
			else:
				# A rounded toe protects each rail where it meets the foyer.
				b.cyl(a+Vector3.UP*.446,.066,1.135,pewter,true,18)
				b.ball(a+Vector3.UP*1.011,Vector3.ONE*.134,pewter)
		var cheek=b.group(Vector3(s*(X+.013),0,P.FOOT),s*HALF)
		var h:=DECK+.089
		for j in N:
			var hh:=.061+(h-.061)*(j+1)/N
			cheek.box(Vector3((j+.5)*depth*s,hh*.5,-.049),Vector3(depth,hh,.109),band,0,true)
		cheek.box(Vector3(s*(run+.419),h*.5,-.049),Vector3(.84,h,.109),band,0,true)
		for item in [[.092,.024,champagne],[.051,.027,pearl_light]]:
			_bar(cheek,Vector3(0,item[0],.023),Vector3(s*run,h+item[0]-.056,.023),.047,item[1],item[2])
		# Continuous stone floor and perimeter coves at the lower level.
		var end=b.group(Vector3(s*33.743,0,41.682),-s*HALF)
		end.box(Vector3(0,4.953,-.13),Vector3(16.287,9.905,.266),band,0,true)
		for j in range(-3,4):
			var x:float=j*2.176
			end.box(Vector3(x,4.778,.034),Vector3(.066,9.521,.083),pewter)
			end.box(Vector3(x,4.816,.082),Vector3(.027,9.369,.031),honey)
		end.box(Vector3(0,4.955,.183),Vector3(9.352,3.522,.292),pearl,0,false,.082)
		end.letters(Vector3(0,5.592,.334),"Keynote Hall",.433,7.494,shadow,0,.171)
		end.letters(Vector3(0,4.581,.334),"Stalls    •    Circles",.216,6.227,bronze)
		var rear=b.group(Vector3(s*18.443,0,49.731),PI)
		rear.box(Vector3(0,4.882,-.066),Vector3(30.882,9.764,.146),limestone,0,true)
		for i in 10:
			var x:float=-14.019+i*3.117
			rear.box(Vector3(x,4.782,.029),Vector3(.047,9.565,.052),pewter)
			rear.box(Vector3(x,4.782,.064),Vector3(.018,9.448,.023),honey)
			_bezel(rear,Vector3(x,9.618,.401),.092)
		var screen_mount=b.group(Vector3(s*10.8,2.47,49.20),PI)
		screen_mount.box(Vector3(0,0,-.337),Vector3(7.039,4.291,.311),pearl,0,false,.109)
		screen_mount.box(Vector3(0,0,-.122),Vector3(6.166,3.536,.232),dark,0,false,.071)
		screen_mount.quad(Vector3.ZERO,6.,3.375,live)
		screen_mount.box(Vector3(0,-2.093,-.124),Vector3(7.046,.044,.166),champagne)
		screen_mount.box(Vector3(0,2.015,-.144),Vector3(7.012,.091,.124),honey)
		_concourse(b,s)
		for j in 4:
			var x:float=s*(3.32+j*8.72)
			_practical(b,Vector3(x,4.332,45.199),2.209,10.714)
			b.spot(Vector3(x,9.372,39.168),Vector3(x,2.408,37.278),Color("ffedd0"),4.253,12.211,48.0)
		b.box(Vector3(s*2.943,1.692,49.651),Vector3(.19,3.384,.255),nickel)
		b.box(Vector3(s*2.882,1.678,49.491),Vector3(.062,3.314,.064),honey)
	b.box(Vector3(0,6.648,49.757),Vector3(6.041,6.497,.218),limestone)
	b.box(Vector3(0,9.945,41.674),Vector3(67.841,.427,16.411),ceiling)
	for z:float in [36.784,41.667,46.681]:
		for s:float in LEFT_RIGHT:
			b.box(Vector3(s*16.435,9.639,z),Vector3(32.91,.197,.821),pearl)
			b.box(Vector3(s*16.435,9.525,z-.323),Vector3(32.91,.031,.048),lumens)
			b.box(Vector3(s*16.435,9.611,z+.417),Vector3(32.91,.053,.051),champagne)
			for j in 8:_bezel(b,Vector3(s*(j*4.145+2.072),9.527,z),.116)
	_evac(b,Vector3(0,3.783,49.545),PI)

func _concourse(b,s:float):
	# Two service islands, one for admissions and one for coats. The
	# transverse promenade stays completely clear between the two bays.
	var center:=s*14.36
	var f=b.group(Vector3(center,.014,37.515))
	var label:="Tickets" if s>0 else "Cloakroom"
	var dark_wash=tint(b,"bronze","7c7066",.458)
	b.box(Vector3(s*(33.78+P.FOYER_HALF)*.5,-.069,41.58),Vector3(33.78-P.FOYER_HALF,.166,16.302),limestone,0,true)
	b.box(Vector3(s*(33.78+P.FOYER_HALF)*.5,1.982,33.348),Vector3(33.78-P.FOYER_HALF,4.003,.208),band,0,true)
	b.box(Vector3(s*(33.78+P.FOYER_HALF)*.5,.151,33.478),Vector3(33.78-P.FOYER_HALF,.302,.082),pewter)
	f.box(Vector3(0,2.116,-3.914),Vector3(10.77,4.188,.408),band,0,true,.091)
	f.box(Vector3(0,3.211,-3.675),Vector3(10.271,1.803,.099),pearl,0,false,.044)
	f.letters(Vector3(0,3.231,-3.612),label,.327,6.119,shadow,0,.179)
	f.box(Vector3(0,4.371,-1.543),Vector3(11.474,.333,4.858),porcelain,0,false,.161)
	f.box(Vector3(0,4.386,.869),Vector3(10.894,.041,.063),champagne)
	f.box(Vector3(0,4.238,.601),Vector3(10.722,.081,.146),pearl_light)
	for j in range(-2,3):
		var x:float=j*1.963
		_bezel(f,Vector3(x,4.175,-2.947),.085)
		_bezel(f,Vector3(x,4.175,-.304),.071)
		f.box(Vector3(x,.498,-3.312),Vector3(1.931,.996,.647),pearl,0,true,.041)
		f.box(Vector3(x,1.021,-3.309),Vector3(1.97,.081,.674),pewter,0,false,.03)
		for q:float in LEFT_RIGHT:
			f.box(Vector3(x+q*.481,.524,-2.966),Vector3(.933,.764,.084),band,0,false,.019)
			f.box(Vector3(x+q*.481,.741,-2.92),Vector3(.264,.022,.051),champagne)
		if s<0.:
			f.beam(Vector3(x-.91,2.108,-3.169),Vector3(x+.91,2.108,-3.169),.024,pewter)
			for edge:float in LEFT_RIGHT:
				f.beam(Vector3(x+edge*.91,2.108,-3.169),Vector3(x+edge*.91,2.108,-3.631),.022,pewter)
			for k in 8:
				var m:=Vector3(x+(k-3.5)*.207,1.971,-3.169)
				f.beam(m,m+Vector3.UP*.14,.009,pewter)
				for hand:float in LEFT_RIGHT:
					f.beam(m,m+Vector3(0,-.104,hand*.211),.013,bronze)
				f.beam(m+Vector3(0,-.104,-.211),m+Vector3(0,-.104,.211),.011,bronze)
				if k%3==2:
					f.box(m-Vector3.UP*.502,Vector3(.181,.869,.417),cashmere if j%2 else acoustic,0,false,.09)
		else:
			# Recessed programme display and ticket stock in fitted trays.
			for i in 3:
				for k in 3:
					f.box(Vector3(x+(i-1)*.512,1.088+.061*k,-3.361),Vector3(.394,.048,.467),pearl if k!=1 else dark_wash)
			if j==0:
				f.box(Vector3(x,1.677,-3.612),Vector3(1.849,.921,.111),dark,0,false,.052)
				f.quad(Vector3(x,1.677,-3.551),1.544,.8685,live)
			else:
				var d:=[["Stalls","01 – 36"],["Dress circle","37 – 54"],[],["Upper circle","55 – 68"],["Boxes","69 – 72"]]
				f.box(Vector3(x,1.704,-3.631),Vector3(1.811,.926,.127),pearl,0,false,.047)
				f.letters(Vector3(x,1.836,-3.561),d[j+2][0],.103,1.537,shadow,0,.128)
				f.letters(Vector3(x,1.545,-3.561),d[j+2][1],.091,1.318,bronze,0,.132)
	for q:float in LEFT_RIGHT:
		f.box(Vector3(q*5.182,2.119,-3.481),Vector3(.396,4.239,.764),pewter,0,true,.088)
		f.box(Vector3(q*5.182,2.119,-3.084),Vector3(.083,4.142,.05),lumens)
		_practical(f,Vector3(q*2.637,3.321,-1.311),2.587,5.926)
	# A rounded, backlit counter with a solid worktop, brass shadow gap
	# and two staff positions either side of an accessible centre reader.
	for item in [[.092,.184,8.233,.793,pewter],[.192,.046,8.27,.811,honey],[.548,.712,8.402,.884,pearl],
		[.886,.094,8.412,.902,champagne],[.933,.057,8.429,.932,pearl_light],[1.003,.105,8.567,1.013,limestone]]:
		f.box(Vector3(0,item[0],0),Vector3(item[2],item[1],item[3]),item[4],0,item[1]>.44,minf(item[1]*.452,.228))
	for i in range(-7,8):
		f.box(Vector3(i*.506,.531,.443),Vector3(.012,.604,.016),pewter)
	for q:float in LEFT_RIGHT:
		var panel=f.group(Vector3(q*2.542,1.055,.063),PI)
		panel.box(Vector3(0,.025,0),Vector3(.348,.05,.211),pewter,0,false,.025)
		panel.box(Vector3(0,.219,-.031),Vector3(.133,.438,.044),pewter)
		panel.box(Vector3(0,.362,.014),Vector3(.736,.436,.055),pewter,0,false,.024)
		var face=Vector3(0,.362,.046)
		panel.quad(face,.691,.389,console_face)
		panel.root.terminals.append([panel.xf.translated_local(face),3,"desk",Vector2(.691,.389)])
		_tablet(f,Vector3(q*1.647,1.056,.167),.0)
		f.box(Vector3(q*3.418,1.121,-.016),Vector3(.442,.133,.388),dark,0,false,.047)
		f.box(Vector3(q*3.418,1.187,.016),Vector3(.383,.063,.283),pearl,0,false,.027)
		f.box(Vector3(q*3.418,1.221,.099),Vector3(.268,.011,.019),shadow)
	_tablet(f,Vector3(0,1.055,.166),.0)
	# An oval lantern above standing tables marks the end of the salon.
	var kiosk=b.group(Vector3(s*26.452,.014,41.681))
	for j in 9:
		var a:=j*TAU/9.
		var v:=Vector3(sin(a),0,cos(a))
		kiosk.cyl(v*3.13+Vector3.UP*7.851,.015,3.721,bronze,false,9)
	for slot in [[3.136,6.056,.119,pewter],[3.096,5.939,.106,lumens],[2.862,6.198,.027,champagne],[2.818,6.242,.058,honey]]:
		kiosk.ring(Vector3.UP*slot[1],slot[0],slot[2],slot[3])
	kiosk.cyl(Vector3.UP*6.132,3.123,.149,porcelain,false,88)
	for i in 4:
		var at:=i*HALF+.7854
		var g=kiosk.group(Vector3(sin(at),0,cos(at))*3.923)
		g.cyl(Vector3.UP*.043,.39,.086,pewter,true)
		g.cyl(Vector3.UP*.577,.108,1.071,pewter,true,20,.153)
		g.cyl(Vector3.UP*.106,.247,.042,bronze,false,36,.154)
		g.cyl(Vector3.UP*1.069,.682,.054,bronze,false,48)
		g.cyl(Vector3.UP*1.119,.674,.064,pearl,true,48)
		# A low porcelain bud vase with a turned brass lip.
		g.cyl(Vector3.UP*1.18,.077,.064,bronze,false,24,.1)
		g.cyl(Vector3.UP*1.266,.099,.111,porcelain,false,24,.042)
		g.cyl(Vector3.UP*1.34,.043,.045,bronze,false,24)
		for j in 3:
			var x:float=(j-1)*.078
			var stem=Vector3(x,1.484+x,x*.46)
			g.beam(Vector3(0,1.3,0),stem,.004,"#62735f")
			g.ellipsoid(stem-Vector3(.021,.039,.009),Vector3(.059,.086,.032),"#6c8065",Vector3(.2,0,.74))
			for petal in 5:
				var bud=g.group(stem,petal*TAU/5.)
				bud.ellipsoid(Vector3(.022,.016,.012),Vector3(.037,.076,.031),porcelain,Vector3(.18,0,-.57))
			g.ball(stem+Vector3.UP*.031,Vector3(.026,.029,.026),champagne)
	_practical(kiosk,Vector3(0,4.972,0),2.731,8.4)


func _stair_cheek(b,s:float,x:float,h:float,width:float,run:float,rise:float):
	var z:=P.WALK-width*.5-.025
	var low:=Vector3(s*x,h+.011,z)
	var high:=low+Vector3(s*run,rise,0)
	var strip:=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot:=DECK-.01
	_quad(strip,Vector3(low.x,foot,z),low,high,Vector3(high.x,foot,z),Vector3.FORWARD,Vector3.FORWARD)
	b._place(strip.commit(),shell,Basis.IDENTITY,Vector3.ZERO)
	for row in [[-.312,.081,nickel],[-.214,.046,honey],[-.127,.092,champagne]]:
		var dx:=maxf((DECK-h-row[0]+.063)/rise,.0)
		var d:=Vector3(0,row[0],-.037)
		_bar(b,low.lerp(high,dx)+d,high+d,.042,row[1],row[2])
	for j in 5:
		var p:=low.lerp(high,(j+.5)*.2)
		var span:=maxf(p.y-DECK-.474,0)
		if span>0:b.box(Vector3(p.x,DECK+span*.5,z-.007),Vector3(.012,span,.021),nickel)

func _stairs(b):
	var mid:=(HIGH+DECK)*.5
	var rise:=mid-DECK
	var run:=P.REST_FROM-P.START
	var width:=2.903
	for s:float in LEFT_RIGHT:
		var face:=s*HALF
		for item in [[P.START,DECK],[P.REST_TO,mid]]:
			var x:float=item[0]
			var h:float=item[1]
			_ramp(b,Vector3(s*x,h,P.WALK),width,rise,run,P.FLIGHT_STEPS,"tile",face,false)
			_stair_cheek(b,s,x,h,width,run,rise)
			if h>DECK:
				b.box(Vector3((x+run*.5)*s,(h+DECK)*.5,P.WALK),Vector3(run,h-DECK,width-.036),limestone,0,true)
			for z:float in [-1.0,1.0]:
				var p:=Vector3(s*x,h+.094,P.WALK+z*(width*.5-.074))
				_railing(b,p,p+Vector3(s*run,rise,0))
			# The stair flank follows both slopes even under the landings.
			for j in range(2,13):
				var p:=Vector3(s*(x+(j-.5)*run/12),h+rise*(j-1.1)/24,P.WALK)
				b.collider(p,Vector3(run/12,rise*(j-1.1)/12,width-.093))
		var rest:=P.REST_TO-P.REST_FROM
		var xmid:=(P.REST_TO+P.REST_FROM)*.5*s
		b.box(Vector3(xmid,(mid+DECK)*.5,P.WALK),Vector3(rest,mid-DECK,width),"stone",0,true)
		for t:float in [-1.0,1.0]:
			var p:=Vector3(P.REST_FROM*s,mid+.094,P.WALK+t*(width*.5-.074))
			_railing(b,p,p+Vector3(rest*s,0,0))
		var end:=30.361
		var landing:=(P.END+end)*.5
		b.box(Vector3(s*landing,(HIGH+DECK-.084)*.5,P.WALK),Vector3(end-P.END,HIGH-DECK-.084,width),limestone,0,true)
		b.box(Vector3(s*landing,HIGH-.042,P.WALK),Vector3(end-P.END,.084,width),warm_carpet,0,true)
		b.box(Vector3(s*30.469,12.012,P.WALK),Vector3(.214,23.882,width+.13),band,0,true)
		_notice(b,Vector3(s*30.291,HIGH+1.451,P.WALK),-face,"Rows 37–54",2.415)
		b.box(Vector3(s*19.158,6.749,33.064),Vector3(29.166,6.119,.231),finish_set[STONE],0,true)
		b.box(Vector3(s*19.158,6.701,33.249),Vector3(29.168,6.01,.125),shell)
		# Warm stone returned into the door pockets, uninterrupted over both flights.
		for i in 8:
			var joint:=s*(5.317+i*3.47)
			b.box(Vector3(joint,6.741,32.918),Vector3(.046,6.063,.092),finish_set[SATIN])
		b.box(Vector3(s*19.158,9.513,32.891),Vector3(29.166,.387,.124),finish_set[BONE])
		b.box(Vector3(s*19.158,9.318,32.859),Vector3(29.166,.058,.074),finish_set[TAPE])
		for j in 7:
			var x:=s*(10.951+j*3.416)
			b.box(Vector3(x,6.729,33.395),Vector3(2.966,6.041,.156),band)
			b.box(Vector3(x,9.363,33.475),Vector3(2.905,.039,.053),pearl_light)
			b.spot(Vector3(x,9.32,34.496),Vector3(x,5.928,33.18),Color("ffe6c7"),2.342,6.573,42.)
		# The wall and head of the entrance carry all the directions. No
		# suspended signs or wires pass through the stair or the treads.
		var face_panel:=Vector3(s*6.931,6.856,33.403)
		b.box(face_panel,Vector3(4.731,5.964,.187),pearl)
		b.letters(face_panel+Vector3(0,.291,.103),"Dress circle" if s<0. else "Upper circle",.248,3.937,shadow,0,.146)
		b.letters(face_panel+Vector3(0,-.293,.103),"Rows 37–54" if s<0. else "Rows 55–68",.153,3.584,bronze,0,.148)
		b.box(face_panel+Vector3(0,-.023,.109),Vector3(1.212,.02,.029),champagne)
		b.spot(face_panel+Vector3(0,2.541,1.936),face_panel,Color("ffebcb"),3.207,7.534,39.)
		var post:=Vector3(s*4.609,6.752,33.184)
		b.box(post,Vector3(.174,6.139,.709),nickel)
		b.box(post+Vector3(.129*s,0,.007),Vector3(.097,6.117,.653),champagne)
		b.box(post+Vector3(.038*s,0,.381),Vector3(.041,6.035,.062),lumens)
		b.box(post+Vector3(-.09*s,0,0),Vector3(.028,6.039,.037),pearl_light)
	b.box(Vector3(0,9.973,33.569),Vector3(67.923,.508,.433),limestone)
	b.box(Vector3(0,9.812,33.813),Vector3(67.817,.054,.062),champagne)
	b.box(Vector3(0,9.729,33.805),Vector3(67.842,.062,.061),lumens)
	b.box(Vector3(0,9.012,33.151),Vector3(9.149,1.664,.781),pearl)
	b.box(Vector3(0,8.196,33.546),Vector3(9.156,.065,.074),pewter)
	b.box(Vector3(0,8.169,33.523),Vector3(9.154,.024,.088),honey)
	b.letters(Vector3(0,9.151,33.558),"Stalls",.336,5.791,shadow,0,.186)
	b.letters(Vector3(0,8.619,33.558),"Rows 01–36   •   69–72",.178,4.549,bronze,0,.155)
	b.letters(Vector3(0,8.919,32.745),"Foyer",.248,5.112,shadow,PI,.171)
	_evac(b,Vector3(0,8.445,32.699),PI)


func _gallery(b):
	for s:float in LEFT_RIGHT:
		b.box(Vector3(s*((30.361+P.END)*.5),HIGH-.266,29.987),Vector3(30.361-P.END,.532,.06),warm_carpet,0,true)
		b.box(Vector3(s*((4.512+P.END)*.5),HIGH-.359,29.973),Vector3(P.END-4.512,.706,.231),limestone)
		b.box(Vector3(s*((4.512+P.END)*.5),HIGH-.431,30.108),Vector3(P.END-4.512,.071,.065),champagne)
		b.box(Vector3(s*((4.512+P.END)*.5),HIGH-.337,30.095),Vector3(P.END-4.512,.051,.072),honey)
		_railing(b,Vector3(s*4.512,HIGH,29.846),Vector3(s*(P.END+.055),HIGH,29.846))
		_railing(b,Vector3(s*(P.END+.055),HIGH,29.846),Vector3(s*P.END,HIGH+.094,P.WALK-1.3775))

		for x:float in [1.182,4.479,8.287,12.186,16.155,20.438,22.851,26.825]:
			_bezel(b,Vector3(x*s,HIGH-.565,27.793),.104)


func _booth(b):
	const WIDTH:=9.035
	b.box(Vector3(0,HIGH-.359,31.5),Vector3(WIDTH,.63,3.042),finish_set[LINER],0,true)
	b.box(Vector3(0,HIGH-.696,31.495),Vector3(WIDTH,.061,3.04),finish_set[BONE])
	for side:float in LEFT_RIGHT:
		b.box(Vector3(side*4.409,HIGH-.732,31.495),Vector3(.108,.014,3.04),finish_set[TAPE])
		for z:float in [30.501,32.232]:
			_bezel(b,Vector3(side*2.872,HIGH-.732,z),.076)
	b.box(Vector3(0,HIGH-.508,33.018),Vector3(WIDTH,.046,.045),honey)
	# Raise the operator's eyes over row 50. The two side entries leave
	# the balcony cross aisle clear. Both climb onto a full-width landing.
	var rise:=P.BOOTH_RISE
	var seam:=(P.BOOTH_TOP+33.008)*.5
	var depth:=33.008-P.BOOTH_TOP
	b.box(Vector3(0,HIGH+rise*.5-.026,seam),Vector3(WIDTH,rise-.052,depth),limestone,0,true)
	b.box(Vector3(0,HIGH+rise-.026,seam),Vector3(WIDTH,.052,depth),warm_carpet,0,true)
	var threshold:=27.814
	var half:=(threshold+P.BOOTH_TOP)*.5
	b.box(Vector3(0,HIGH+rise*.5,half),Vector3(4.69,rise,P.BOOTH_TOP-threshold),limestone,0,true)
	for s:float in LEFT_RIGHT:
		b.box(Vector3(s*4.186,HIGH+rise*.5,half),Vector3(.676,rise,P.BOOTH_TOP-threshold),limestone,0,true)
		var axis:=s*P.BOOTH_DOOR
		_ramp(b,Vector3(axis,HIGH,P.BOOTH_FOOT),1.503,rise,P.BOOTH_TOP-P.BOOTH_FOOT,6,"stone",0.,false)
		for q:float in LEFT_RIGHT:
			var p:=Vector3(axis+q*.74,HIGH+.113,P.BOOTH_FOOT)
			var t:=Vector3(p.x,HIGH+rise+.113,P.BOOTH_TOP)
			_bar(b,p+Vector3.UP*.867,t+Vector3.UP*.867,.056,.058,nickel)
			_bar(b,p+Vector3.UP*.827,t+Vector3.UP*.827,.031,.026,pearl_light)
			for i in 3:
				b.cyl(p.lerp(t,i*.5)+Vector3.UP*.414,.019,.873,nickel,false,14)
		b.box(Vector3(s*4.451,HIGH+rise*.5,28.536),Vector3(.164,rise,1.406),shell)
		b.box(Vector3(s*4.541,HIGH+rise*.5,28.536),Vector3(.046,.035,1.386),nickel)
	_crew_room(b.group(Vector3.UP*rise),WIDTH)


func _crew_room(b,width:float):
	b.box(Vector3(0,HIGH+1.576,32.968),Vector3(width,3.151,.113),shadow,0,true)
	b.box(Vector3(0,HIGH+1.678,32.892),Vector3(6.882,2.358,.061),limestone)
	b.box(Vector3(0,HIGH+1.682,32.769),Vector3(3.341,1.923,.128),dark,0,false,.048)
	b.quad(Vector3(0,HIGH+1.682,32.697),3.208,1.8045,live,Vector3(0,PI,0))
	for s:float in LEFT_RIGHT:
		var g=b.group(Vector3(s*4.433,HIGH,30.374),-s*HALF)
		g.box(Vector3.ZERO+Vector3.UP*.516,Vector3(5.117,1.032,.151),limestone,0,true)
		g.quad(Vector3(0,1.978,0),5.119,1.827,frosted)
		g.collider(Vector3(0,1.978,0),Vector3(5.119,1.827,.024))
		g.box(Vector3(0,.851,.088),Vector3(5.086,.035,.035),champagne)
		g.box(Vector3(0,1.051,0),Vector3(5.117,.071,.154),nickel)
		for j in range(4):
			g.box(Vector3(j*1.677-2.523,1.974,0),Vector3(.046,1.886,.046),nickel)
		b.box(Vector3(s*4.185,HIGH+1.47,27.904),Vector3(.598,2.94,.181),shell,0,true)
		for x:float in [2.293,3.911]:
			b.box(Vector3(s*x,HIGH+1.451,27.894),Vector3(.098,2.908,.244),nickel,0,true)
			b.box(Vector3(s*x,HIGH+1.422,27.764),Vector3(.023,2.821,.026),honey)
		b.box(Vector3(s*3.104,HIGH+2.761,27.884),Vector3(1.591,.383,.226),pearl)
		b.box(Vector3(s*3.104,HIGH+2.599,27.762),Vector3(1.548,.036,.047),honey)
	b.box(Vector3(0,HIGH+.485,27.886),Vector3(4.548,.973,.134),limestone,0,true)
	b.box(Vector3(0,HIGH+.887,27.808),Vector3(4.513,.056,.047),champagne)
	b.box(Vector3(0,HIGH+.947,27.809),Vector3(4.543,.044,.037),honey)
	b.quad(Vector3(0,HIGH+1.929,27.905),4.573,1.924,frosted)
	b.collider(Vector3(0,HIGH+1.929,27.905),Vector3(4.573,1.924,.019))
	for x:float in [-1.019,1.019]:
		b.box(Vector3(x,HIGH+1.911,27.899),Vector3(.031,1.874,.044),nickel)
	b.box(Vector3(0,HIGH+3.214,30.38),Vector3(9.349,.655,5.534),shell,0,true)
	b.box(Vector3(0,HIGH+2.932,27.657),Vector3(9.215,.035,.14),pearl_light)
	b.box(Vector3(0,HIGH+3.626,30.427),Vector3(8.732,.177,5.201),nickel)
	b.letters(Vector3(0,HIGH+3.228,27.608),"Technical balcony",.236,5.985,shadow,PI,.166)
	for i in range(-3,4):
		_bezel(b,Vector3(i*1.209,HIGH+2.881,29.275),.062)
		_bezel(b,Vector3(i*1.209,HIGH+2.881,31.525),.062)
	# Wing video matrices and rack-mounted broadcast channels.
	for s:float in LEFT_RIGHT:
		var rack=b.group(Vector3(s*3.873,HIGH,31.728),-s*HALF)
		rack.box(Vector3(0,.715,0),Vector3(1.723,1.417,.69),dark,0,true,.043)
		for j in range(3):
			var x:float=(j-1)*.546
			for k in range(11):
				var p:=Vector3(x,.131+.112*k,.349)
				rack.box(p,Vector3(.518,.098,.034),shadow)
				rack.box(p+Vector3(-.041,0,.02),Vector3(.351,.059,.009),dark)
				rack.box(p+Vector3(.182,0,.027),Vector3(.024,.026,.014),pearl_light if k%3==1 else "#6ea2aa")
				rack.box(p+Vector3(.21,0,.027),Vector3(.018,.026,.014),honey)


func _upper_stairs(b):
	# The two flights fold inward behind the technical balcony. Both have
	# full-width level landings and rails parallel to their walking planes.
	const RUN:=P.SKY_LOWER-P.SKY_START
	const RISE:=(P.SKY_DECK-P.UPPER)*.5
	const TREAD_WIDTH:=2.867
	const BREAK:=P.SKY_START-P.SKY_END
	const MID:=P.SKY_STAIR
	const FRONT:=MID-TREAD_WIDTH*.5
	const REAR_WALL:=MID+TREAD_WIDTH*.5
	const TOP:=P.SKY_DECK
	const THICK:=.39
	var seam:=(REAR_WALL+29.957)*.5
	b.box(Vector3(0,TOP-THICK*.5-.015,seam),Vector3(P.SKY_UPPER*2.,THICK-.03,REAR_WALL-29.957),finish_set[LINER],0,true)
	b.box(Vector3(0,TOP-.015,seam),Vector3(P.SKY_UPPER*2.,.03,REAR_WALL-29.957),bowl_floor,0,true)
	for side:float in LEFT_RIGHT:
		b.box(Vector3(side*(P.SKY_UPPER-.079),TOP-THICK-.023,seam),Vector3(.116,.053,REAR_WALL-29.957),finish_set[TAPE])
	b.box(Vector3(0,20.24,REAR_WALL+.094),Vector3(60.886,21.17,.191),finish_set[STONE],0,true)
	b.box(Vector3(0,30.478,33.62),Vector3(60.812,.261,7.392),finish_set[BONE])
	b.box(Vector3(0,26.571,30.164),Vector3(7.609,7.624,.347),finish_set[FINS],0,true)
	b.box(Vector3(0,25.894,29.956),Vector3(7.412,.045,.103),finish_set[SATIN])
	b.letters(Vector3(0,25.241,29.966),"Upper circle",.293,5.424,pearl_light,PI,.186)
	b.letters(Vector3(0,24.672,29.966),"Rows 55–68",.128,4.299,pearl,PI,.164)
	for s:float in LEFT_RIGHT:
		var left:float=P.SKY_UPPER
		var right:float=30.388
		var x:float=(left+right)*.5*s
		b.box(Vector3(x,26.803,30.127),Vector3(right-left,8.06,.342),finish_set[FINS],0,true)
		b.box(Vector3(x,24.421,29.877),Vector3(right-left,3.326,.181),finish_set[STONE])
		for y:float in [23.068,26.123,29.934]:
			b.box(Vector3(x,y,29.731),Vector3(right-left,.062,.109),finish_set[SATIN])
			b.box(Vector3(x,y+.052,29.756),Vector3(right-left,.035,.086),finish_set[TAPE])
		b.box(Vector3(x,22.439,30.072),Vector3(right-left,.677,.226),finish_set[BONE])
		b.box(Vector3(x,22.142,30.205),Vector3(right-left,.036,.057),finish_set[TAPE])
		# Enclose the top of the lower flight with a lined return into the
		# upper wall. This was an uncovered strip above the stair void.
		b.box(Vector3(s*(P.SKY_UPPER+right)*.5,TOP-.371,31.795),Vector3(right-P.SKY_UPPER,.526,3.14),finish_set[LINER])
		b.box(Vector3(s*(P.SKY_UPPER+right)*.5,TOP-.649,31.712),Vector3(right-P.SKY_UPPER,.051,.151),finish_set[TAPE])
		var top:=Vector3(s*left,TOP,FRONT)
		_railing(b,Vector3(s*left,TOP,30.294),top)
		_evac(b,Vector3(s*P.SKY_PASS,25.584,29.976),PI,s)
		for edge:float in [3.806,P.SKY_UPPER]:
			b.box(Vector3(edge*s,24.315,29.931),Vector3(.134,3.134,.214),pearl)
			b.box(Vector3(edge*s,24.288,29.778),Vector3(.045,3.074,.112),lumens)
		b.box(Vector3(s*P.SKY_PASS,28.277,30.137),Vector3(2.632,4.648,.359),finish_set[STONE],0,true)
		var foot:=Vector3(s*P.SKY_LOWER,HIGH,MID)
		var from:=Vector3(s*P.SKY_END,HIGH+RISE,MID)
		var y:=HIGH+RISE
		b.box(Vector3(s*(P.SKY_END+BREAK*.5),y-.173,MID),Vector3(BREAK,.346,TREAD_WIDTH),band,0,true)
		var landing:=right-P.SKY_LOWER
		b.box(Vector3(s*(right-landing*.5),HIGH-.235,(32.918+REAR_WALL)*.5),Vector3(landing,.47,REAR_WALL-32.91),finish_set[LINER],0,true)
		b.box(Vector3(s*30.471,21.781,34.908),Vector3(.221,17.542,4.11),finish_set[STONE],0,true)
		for a:Vector3 in [foot,from]:
			var dir:=Vector3(-s*RUN,RISE,0)
			_ramp(b,a,TREAD_WIDTH,RISE,RUN,27,warm_carpet,-s*HALF,false)
			_bar(b,a-Vector3.UP*.136,a+dir-Vector3.UP*.136,TREAD_WIDTH,.274,pearl)
			for hand:float in LEFT_RIGHT:
				var p:=a+Vector3(0,.067,hand*(TREAD_WIDTH*.5-.075))
				_railing(b,p,p+dir)
				if a==from:_railing(b,p,p+Vector3(s*BREAK,0,0))
		for j in 5:
			var spot:=Vector3(s*(4.771+j*5.322),23.662-j*1.748,MID)
			b.light(spot+Vector3.UP*1.781,Color("ffe2c9"),2.51,7.18)
			_bezel(b,Vector3(spot.x,30.33,MID),.12)
		_notice(b,Vector3(s*P.CLEAR,HIGH+1.633,REAR_WALL-.062),PI,"Upper circle   /   55–68",3.513,.467)
		_inlay(b,Vector3(s*P.CLEAR,HIGH,P.WALK+.012),Vector3(s*P.CLEAR,HIGH,MID))
		_inlay(b,foot+Vector3(s*.019,0,0),Vector3(s*P.CLEAR,HIGH,MID))
		_inlay(b,Vector3(s*P.SKY_PASS,TOP,MID),Vector3(s*(P.SKY_UPPER-.021),TOP,MID))
	# Continue the wall between lower and upper flights, leaving both turns
	# completely open. Players can look back through the glass into the bowl.
	b.box(Vector3(0,16.187,33.307),Vector3(47.331,12.561,.172),finish_set[STONE],0,true)
	b.box(Vector3(0,20.782,33.201),Vector3(47.291,.089,.087),finish_set[SATIN])
	b.box(Vector3(0,20.704,33.176),Vector3(47.294,.054,.053),finish_set[TAPE])
	for s:float in LEFT_RIGHT:
		b.box(Vector3(s*27.013,19.491,33.293),Vector3(6.688,4.995,.19),finish_set[STONE],0,true)
		b.box(Vector3(s*27.013,12.043,33.293),Vector3(6.688,4.101,.19),finish_set[STONE],0,true)
		b.box(Vector3(s*27.013,17.012,33.107),Vector3(6.688,.073,.24),finish_set[TAPE])


func _walls(b):
	# Three openings on each side serve a continuous return corridor, behind
	# the assembly walls. The corridor and stalls share the same floor mesh.
	for s:float in LEFT_RIGHT:
		b.box(Vector3(s*WING,16.284,-28.141),Vector3(.349,32.568,7.7),finish_set[0],0,true)
		b.box(Vector3(s*WING,14.615,-40.903),Vector3(.349,18.638,17.845),finish_set[0],0,true)
		var current:float=-24.291
		for j in range(4):
			var z:float=P.SIDE_PORTS[j] if j<3 else 30.018
			var to:float=z-1.601 if j<3 else z
			if to>current+.008:
				b.box(Vector3(s*WING,16.284,(current+to)*.5),Vector3(.349,32.568,to-current),finish_set[FINS],0,true)
			if j==3:break
			var y:=P.floor_y(WING,z)
			var portal=b.group(Vector3(s*WING,y,z),-s*HALF)
			portal.box(Vector3(0,17.811-y*.5,0),Vector3(3.204,29.478-y,.349),finish_set[FINS],0,true)
			portal.box(Vector3(0,3.109,0),Vector3(3.285,.164,.574),champagne)
			portal.box(Vector3(0,3.051,.287),Vector3(3.278,.043,.055),honey)
			for q:float in LEFT_RIGHT:
				portal.box(Vector3(q*1.585,1.487,0),Vector3(.108,3.225,.536),nickel,0,true)
				portal.box(Vector3(q*1.555,1.479,.262),Vector3(.028,3.129,.046),pearl_light)
			_evac(portal,Vector3(0,3.539,.307),0)
			# A single sign faces the audience, the return passage points to the lobby.
			current=z+1.601
		_return_lane(b,s)
		# A large, smooth travertine cheek rounds the return at the front.
		var pivot:=Vector3(s*26.562,13.672,-25.537)
		b.arc(pivot,3.621,3.808,27.334,HALF if s>0. else PI,PI if s>0. else PI+HALF,finish_set[STONE],true)
		b.arc(Vector3(pivot.x,.212,pivot.z),3.574,3.631,.384,HALF if s>0. else PI,PI if s>0. else PI+HALF,finish_set[SATIN])
		# Light fittings share a bay centreline through all four levels.
		# Fit only the free wall between the rake and the soffit, leaving
		# landings, open portals and the first row of each gallery clear.
		for j in 10:
			var z:float=-18.76+5.29*j
			for tier in 4:
				var y:=P.floor_y(WING,z)
				var soffit:=P.FRONT_BOX-DROP if z<8.98 else P.floor_y(WING,z,true)-DROP
				if tier==0 and (absf(z+.3)<2.05 or absf(z-25.6)<2.05):continue
				if tier>0:
					if tier==1 and z>=P.FRONT_STEP-.46:continue
					if z>=P.BOX_TOP-.348 and z<P.box_foot(tier-1)+.194:continue
					if z<P.BOX_TOP:y=P.rear_box(tier-1)
					else:y=P._side_y(tier-1,WING,z)
					soffit=_ceiling_level(WING,z)-.208 if tier==3 else P._side_y(tier,WING,z)-DROP
				var clear:=soffit-y
				if clear<2.312:continue
				var centre:=y+clampf(clear*.508,1.198,2.288)
				var h:=minf((centre-y)*.947,1.761)
				var c:=Vector3(s*(WING-.193),centre,z)
				var g=b.group(c,-s*HALF)
				g.box(Vector3.ZERO,Vector3(.296,h,.071),finish_set[DARK_GOLD],0,false,.027)
				for edge:float in LEFT_RIGHT:
					g.box(Vector3(edge*.103,0,.057),Vector3(.024,h-.068,.051),finish_set[SATIN])
					g.box(Vector3(0,edge*(h*.5-.071),.084),Vector3(.203,.077,.075),finish_set[SATIN])
				g.box(Vector3(0,0,.091),Vector3(.106,h-.216,.103),finish_set[TAPE],0,false,.047)
		for tier in 3:
			for i in 4:
				var z:float=-18.69+i*6.936
				var y:=P.ledge(tier)+2.032
				b.light(Vector3(s*26.837,y,z),Color("ffdfa8"),1.51,7.812)
		for j in 5:
			var z:float=7.002+j*4.6
			var y:=P.upper_y(WING,z)
			b.light(Vector3(s*25.488,y+2.174,z),Color("ffe2c3"),1.178,7.844)


func _recess(g,j:int):
	# The circulation zone is 2.26 m clear even where the cabinet projects.
	# Productive recesses interrupt the acoustic reliefs on both corridors.
	g.box(Vector3(0,1.748,.129),Vector3(3.841,2.116,.111),pearl,0,false,.046)
	g.box(Vector3(0,.781,.356),Vector3(3.664,.343,.442),band,0,false,.064)
	g.box(Vector3(0,.976,.381),Vector3(3.736,.081,.495),pewter,0,true,.039)
	g.box(Vector3(0,.91,.584),Vector3(3.548,.038,.048),honey)
	g.box(Vector3(0,2.634,.227),Vector3(3.512,.074,.165),pewter)
	g.box(Vector3(0,2.607,.312),Vector3(3.413,.046,.052),lumens)
	if j in [2,7]:
		# Drinking water alcove with two taps, drip trays and nested cups.
		g.letters(Vector3(0,2.201,.19),"Water",.136,2.871,shadow,0,.167)
		for s:float in LEFT_RIGHT:
			var tap=g.group(Vector3(s*.851,1.022,.233))
			tap.box(Vector3(0,.377,.017),Vector3(.871,.742,.061),pewter,0,false,.023)
			tap.box(Vector3(0,.365,.057),Vector3(.741,.619,.031),dark,0,false,.015)
			tap.box(Vector3(0,.63,.176),Vector3(.672,.137,.287),pewter,0,false,.059)
			tap.cyl(Vector3(0,.528,.208),.044,.067,pewter,false,12)
			tap.box(Vector3(0,.038,.161),Vector3(.673,.059,.326),louver)
			for i in range(-7,8):
				tap.box(Vector3(i*.039,.069,.178),Vector3(.018,.016,.253),pewter)
			tap.box(Vector3(s*.122,.645,.321),Vector3(.098,.024,.015),pearl_light)
			for k in 4:
				for n in 8:
					tap.cyl(Vector3(s*.634+(k%2-.5)*.122,.057+n*.019,.133+.115*floori(k/2.)),.033,.109,porcelain,false,14,.046)
	else:
		g.letters(Vector3(0,2.233,.188),"Programmes",.136,2.879,shadow,0,.167)
		for i in range(-3,4):
			var tray=g.group(Vector3(.487*i,1.023,.204))
			for k in 4:
				tray.box(Vector3(0,.029+.071*k,.182),Vector3(.394,.061,.314),pearl if k%2 else band)
			tray.block(Vector3(0,.621,.135),Vector3(.379,.529,.074),dark,Vector3(-.318,0,0))
			# _status takes the pitch from horizontal. This stand is upright.
			_status(tray,Vector3(0,.634,.175),.326,.472,HALF-.318)

func _return_lane(b,s:float):
	var x:=s*P.LANE
	var hall=b.group(Vector3(x,0,2.774))
	hall.box(Vector3(0,7.794,0),Vector3(3.286,.212,54.495),ceiling,0,true)
	hall.box(Vector3(1.591*s,3.85,0),Vector3(.16,7.696,54.499),limestone,0,true)
	for edge:float in LEFT_RIGHT:
		hall.box(Vector3(edge*1.277,7.639,0),Vector3(.38,.115,54.258),band)
		hall.box(Vector3(edge*1.277,7.571,0),Vector3(.093,.062,54.164),lumens)
	for j in range(12):
		var z:float=j*4.546-25.021
		hall.box(Vector3(0,7.591,z),Vector3(2.921,.156,.23),pewter)
		hall.box(Vector3(0,7.485,z),Vector3(2.644,.057,.116),pearl_light)
		hall.box(Vector3(s*1.467,3.819,z),Vector3(.151,7.632,.188),pearl)
		hall.box(Vector3(s*1.367,3.83,z),Vector3(.048,7.616,.044),honey)
		hall.light(Vector3(0,3.039+P.floor_y(x,z+2.774),z),Color("fff0dc"),1.878,6.006)
	for z:float in [-24.324,29.731]:
		b.box(Vector3(x,5.372,z),Vector3(3.388,10.745,.157),limestone,0,true)
	_notice(b,Vector3(x,DECK+1.657,29.593),PI,("Foyer    ›" if s>0 else "‹    Foyer"),2.411,.452)
	_notice(b,Vector3(x,P.floor_y(x,-24.324)+1.861,-24.166),0.,"Stage    •    Stalls",2.614,.421)
	var active:=ShaderMaterial.new()
	active.shader=preload("res://rooms/halls_fins.gdshader")
	# Each bay contains an instrument that reacts as one walks past.
	# The central bays repeat the live stage feed during a presentation.
	for j in range(10):
		var z:float=-19.979+j*4.546
		var y:float=P.floor_y(x,z)
		var g=b.group(Vector3(s*33.775,y,z),-s*HALF)
		var a:=Vector3(x,y+.004,z)
		var c:=Vector3(x,P.floor_y(x,z+4.546),z+4.546)
		if j==0:_inlay(b,Vector3(x,P.floor_y(x,-22.64),-22.64),a)
		_inlay(b,a,c)
		g.box(Vector3(0,1.773,.037),Vector3(4.012,2.318,.09),pewter,0,false,.04)
		g.box(Vector3(0,1.773,.086),Vector3(3.863,2.207,.026),acoustic)
		for h:float in [.545,3.006]:
			g.box(Vector3(0,h,.092),Vector3(4.13,.069,.21),nickel)
			g.box(Vector3(0,h,.211),Vector3(4.074,.021,.053),lumens)
		if j in [1,5,8]:
			g.box(Vector3(0,1.799,.153),Vector3(3.349,1.939,.084),dark,0,false,.034)
			g.quad(Vector3(0,1.799,.202),3.232,1.818,live)
		elif j in [2,3,6,7]:
			_recess(g,j)
		else:
			g.box(Vector3(0,1.714,.11),Vector3(3.744,1.984,.032),pearl_light)
			for i in 24:
				var h:=1.206+.294*cos(i*.574+j*1.03)+.354*sin(i*.253+j*.452)
				var off:=(i-11.5)*.153
				var centre:=1.763+.161*sin(i*.299+j*.912)
				g.box(Vector3(off,centre,.221),Vector3(.146,h,.021),active)


func _ambient(b) -> int:
	for s:float in LEFT_RIGHT:
		for j in 6:
			var z:float=-19.677+j*9.112
			var y:float=P.floor_y(13.901,z)+4.377
			b.light(Vector3(s*13.706,y,z),Color("ffe4c4"),1.368,12.987)
			b.spot(Vector3(s*25.877,y+1.417,z),Vector3(s*30.395,y-.821,z),Color("ffdbad"),3.805,9.358,48)
		for j in 3:
			b.light(Vector3(s*12.812,HIGH+2.856,8.996+j*9.04),Color("fff1d5"),1.99,12.212)
	for j in range(5):
		var z:float=-17.552+j*9.827
		var y:float=P.floor_y(0,z)+4.775
		b.light(Vector3(.0,y,z),Color("ffefd9"),1.71,13.45)
	for z:float in [14.21,20.24,26.27]:
		for x:float in [-16.28,-8.14,0.,8.14,16.28]:
			b.light(Vector3(x,P.upper_y(x,z)+3.582,z),Color("ffe4be"),1.642,10.331)
	return b.fixtures.size()

func _lighting(b) -> int:
	# The fixtures themselves and their lenses share the same moving
	# axis. No independent, invisible spotlights are left in the hall.
	var system=preload("res://rooms/halls_lanterns.gd").new()
	system.install(b,actual_circuit,dark,nickel,champagne)
	return b.fixtures.size()


func _work_lights(b):
	b.light(Vector3(0,P.BOOTH.y+2.312,29.606),Color("ffebd5"),1.908,5.456)
	for s:float in LEFT_RIGHT:
		for i in range(3):
			var x:float=(6.1+i*8.796)*s
			var y:=9.48+i*3.911
			b.light(Vector3(x,y,30.942),Color("ffdfa9"),2.382,7.895)
