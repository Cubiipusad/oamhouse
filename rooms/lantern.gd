extends "res://rooms/wing.gd"
## The Lantern is a public room. No restricted names appear on the promenade.
## The two shelving walls slide aside on the staff side of the end bays.
const BOTTLES=["#30453d","#6e3631","#344c49","#906349","#473734","#8e6a45","#555744"]
const ICEBLUE="!9ccbdf"
const INKBLUE="#273438"
const VELVET="#623f32"

func furnish(b,id):
	if id=="lantern":_public_house(b)
	else:_special_affairs(b)

func _decanter(q,x,y,z,i,beer=false):
	var scale=.76+.08*posmod(i*3,5) if beer else .81+.111*posmod(i*5,4)
	var col=BOTTLES[posmod(i,7)]
	var p=v(x,y,z)
	q.cyl(p+U*.141*scale,.063,.281*scale,col,false,16)
	q.cyl(p+U*.305*scale,.063,.054*scale,col,false,16,.024)
	q.cyl(p+U*.378*scale,.023,.108*scale,col,false,16)
	q.cyl(p+U*.422*scale,.027,.051*scale,"brass" if i%2 else "bronze",false,16)
	q.cyl(p+U*.161*scale,.064,.107*scale,["ivory","brass","leather"][posmod(i,3)],false,16)

func _backbar(g,x,width,count):
	var q=g.group(v(x,0,0))
	q.box(v(0,2.227,.066),v(width,2.493,.128),GRASS,0,false,.052)
	q.box(v(0,2.225,.134),v(width-.117,2.381,.057),"#213633",0,false,.026)
	for s in SIDES:
		q.box(v((width-.051)*.5*s,2.177,.23),v(.075,2.519,.469),"veneer",0,false,.017)
		q.box(v((width-.051)*.5*s,2.177,.482),v(.026,2.446,.042),"brass")
	for i in 4:
		var y=1.027+.599*i
		q.box(v(0,y,.266),v(width,.072,.494),"oak",0,false,.013)
		q.box(v(0,y+.021,.517),v(width-.056,.025,.031),"brass")
		q.box(v(0,y-.042,.4),v(width-.133,.021,.071),HONEY)
		for j in count:
			if posmod(i*7+j*11,13)==0:continue
			_decanter(q,((j+.5)/count-.5)*(width-.112),y+.039,.304,j+i*2)
	q.box(v(0,3.466,.262),v(width+.015,.114,.54),"ivory",0,false,.029)
	q.box(v(0,3.39,.399),v(width-.063,.024,.086),HONEY)

func _stool(g,p):
	var q=g.group(p)
	q.cyl(U*.044,.239,.061,"bronze",false,24,.216)
	q.cyl(U*.379,.048,.66,"brass",false,16)
	q.ring(U*.293,.202,.018,"bronze")
	for s in SIDES:q.beam(v(s*.038,.302,0),v(.199*s,.302,0),.012,"brass")
	q.cyl(U*.682,.213,.109,"bronze",false,24,.278)
	q.cyl(U*.759,.277,.085,"brass",false,36)
	q.cushion(U*.814,v(.568,.156,.565),q.textile("477069"))
	q.cushion(v(0,.957,-.242),v(.503,.363,.126),q.textile("3c5d58"),v(-.132,0,0))
	q.seat(v(0,.368,.012))

func _house_bar(b,q):
	# A bowed marble counter, reeded mosaic front, brass foot rail and four taps.
	for s in SIDES:
		_backbar(q,s*3.526,3.334,15)
		_cred(q,v(s*3.452,0,.506),3.58,0,"ivory","veneer")
		pier(q,s*5.433,.148)
	_cred(q,v(0,0,.371),3.183,0,"ivory","oak")
	q.box(v(0,2.36,.064),v(3.546,2.882,.135),"ivory",0,false,.068)
	q.letters(v(0,2.446,.156),"The Lantern",.248,3.196,"sign",0,.155)
	q.letters(v(0,1.96,.151),"Public house",.073,1.943,"bronze",0,.22)
	q.box(v(0,1.739,.151),v(1.26,.012,.018),"brass")
	wash(q,0,3.2,.22)
	var r=10.485
	var a=.558
	var center=v(0,0,4.231-r)
	for row in [[.081,.142,-.154,.123,"bronze"],[.186,.049,-.123,.101,HONEY],[.594,.795,-.448,.03,GRASS],
			[.995,.081,-.538,.14,"brass"],[1.053,.065,-.655,.214,"ivory"],[1.122,.096,-.742,.218,"tile"]]:
		q.arc(center+U*row[0],r+row[2],r+row[3],row[1],-a,a,row[4],row[0]==.594)
	for j in 87:
		var theta=lerpf(-a,a,(j+.5)/87.)
		var u=v(sin(theta),0,cos(theta))
		q.box(center+u*(r+.038)+U*.587,v(.109,.763,.04),["#415f57","#45655e","#50736c"][j%3],theta,false,.016)
		if j%8==0:q.beam(center+u*r+U*.29,center+u*(r+.322)+U*.29,.024,"brass")
	q.arc(center+U*.29,r+.288,r+.329,.04,-a,a,"brass")
	for s in SIDES:
		for j in 4:
			var theta=s*(.114+j*.122)
			var u=v(sin(theta),0,cos(theta))
			var f=q.group(center+u*(r+.761),theta+PI)
			_stool(f,Vector3.ZERO)
			if j in [2,3]:_cup(q,center+u*(r-.086)+U*1.176)
		var banks=q.group(v(s*2.147,1.175,3.411),.213*s)
		banks.box(Vector3.ZERO,v(1.465,.046,.408),"bronze",0,false,.019)
		for i in range(-3,4):
			banks.box(v(.187*i,.031,0),v(.017,.021,.357),"chrome")
		for i in [-1,1]:
			var tap=banks.group(v(.315*i,0,-.06))
			tap.cyl(U*.206,.046,.403,"brass")
			tap.cyl(U*.075,.093,.126,"chrome",false,24,.042)
			tap.beam(v(0,.35,.005),v(0,.35,.19),.036,"brass")
			tap.beam(v(0,.35,.19),v(0,.27,.209),.024,"chrome")
			tap.cyl(U*.463,.024,.167,"chrome")
			tap.ball(U*.558,v(.095,.125,.095),VELVET)
			tap.ball(U*.326+v(0,0,.064),v(.155,.155,.058),"ivory")
	for j in range(-3,4):
		var theta=j*.151
		var u=v(sin(theta),0,cos(theta))
		var at=center+u*(r-.115)+U*4.528
		_pendant(q,at,1.525-.232*cos(theta*7.))
	q.light(v(0,3.12,1.616),AMBER,1.511,7.354)
	b.set_meta("bar",v(0,0,1.261))

func _public_house(b):
	shell(b,"oak",{"N":[[0,5.32]],"E":[[.93,2.15,2.88,"hidden"]],"W":[[.93,2.15,2.88,"hidden"]]})
	var g=world(b)
	_house_bar(b,g.group(v(0,0,17.357),PI))
	for s in SIDES:
		var w=g.group(v(11.955*s,0,11.3),-s*HALF)
		gate(v(11.954*s,6.52,11.30),-s*HALF,2.15,2.881,"hidden","Private study",true)
		# Shelves project 348 mm beyond the sliding leaves. Leave a real
		# pocket inside each return, including clearance for the brass lip.
		for i in SIDES:
			w.box(v(1.722*i,1.445,.438),v(1.312,2.89,.124),"veneer",0,true)
			w.box(v(2.302*i,1.445,.167),v(.152,2.89,.43),"veneer",0,true)
			w.box(v(1.713*i,1.444,.527),v(.963,2.194,.07),GRASS,0,false,.027)
			for a in SIDES:w.box(v(1.713*i+a*.493,1.444,.559),v(.022,2.228,.029),"brass")
			w.box(v(1.713*i,1.4,.586),v(.147,.414,.105),"bronze",0,false,.024)
			w.cyl(v(1.713*i,1.68,.666),.065,.655,HONEY,false,18,.052)
			w.cyl(v(1.713*i,2.021,.666),.065,.074,"brass",false,20)
			w.box(v(1.713*i,.095,.508),v(1.294,.189,.038),"bronze")
			w.box(v(1.713*i,.205,.508),v(1.294,.017,.038),"brass")
		w.box(v(0,3.264,.226),v(4.873,.749,.65),"ivory",0,true,.047)
		w.box(v(0,2.919,.559),v(4.649,.032,.034),"brass")
		w.box(v(0,2.888,.442),v(2.139,.021,.066),HONEY)
		w.spot(v(0,3.744,1.19),v(0,1.135,.33),AMBER,2.381,4.58,34.)
		# Deep leather settles along the entrance wall and the back corners.
		for i in 2:
			var x=(4.27+4.71*i)*s
			_rug(g,x,5.719,4.258,3.676,"carpet")
			g.sofa(v(x,.012,4.039),3.082,0,"leather")
			g.art(v(x,2.129,3.285),3.144,1.476,0,(i+1+2*int(s>0))%6)
			_low_table(g,v(x,.025,5.443),.539,"tile")
			_cup(g,v(x-.24,.46,5.665))
			for k in SIDES:
				_club(g,v(x+k*1.204,.027,5.875),-k*1.983,g.textile("555e52"))
			scallop(g,x,5.468,1.129,4.575,.548)
		var booth=g.group(v(8.829*s,0,15.066),PI-.529*s)
		_rug(booth,0,0,4.52,3.812)
		_round_meeting(booth,v(0,.013,0),1.026,5,"oak",false)
		_canopy(booth,0,0,3.855,3.783)
		_pendant(booth,v(0,4.107,0),1.696)
		g.plant(v(11.06*s,0,16.508),1.859)
		g.plant(v(11.21*s,0,4.45),1.833)
		pier(g,s*6.417,4.054)
		# Standing-height tables leave the central avenue and both secret access lanes free.
		for n in 2:
			var x=s*(2.451+3.346*n)
			var z=9.876+.537*n
			var stand=g.group(v(x,0,z))
			stand.cyl(U*.073,.347,.124,"bronze",false,32,.241)
			stand.cyl(U*.554,.089,1.01,"brass",true)
			stand.cyl(U*1.025,.735,.084,"bronze",false,48)
			stand.cyl(U*1.082,.754,.092,"tile",true,48)
			_decanter(stand,0,1.135,0,3,true)
			for j in SIDES:_cup(stand,v(j*.393,1.131,.129*j))
			for j in SIDES:_stool(stand.group(v(j*1.082,0,0),-j*HALF),Vector3.ZERO)
		g.light(v(s*8.636,3.098,11.635),AMBER,1.354,5.59)
		g.light(v(s*4.033,3.09,14.124),MILK,1.336,5.32)
	for i in range(-1,2):
		scallop(g,4.142*i,9.85,1.67,4.42,.75)
		for j in 18:
			var a=TAU*j/18.
			var q=g.group(v(4.142*i+1.57*sin(a),3.57,9.85+1.57*cos(a)),a)
			q.cyl(U*.148,.037,.717,HONEY,false,12)
			q.cyl(U*.548,.046,.081,"brass",false,12)
			q.cyl(U*-.232,.046,.067,"brass",false,12)
		g.light(v(i*4.142,3.173,9.854),AMBER,1.287,5.236)
	light_grid(b,b.w,b.d,4,2,Vector3.ZERO,.966,AMBER)

func _special_affairs(b):
	var g=world(b)
	var entry=-18.5
	slab(g,entry,8,-12,13.75,"carpet")
	slab(g,-17.5,13.75,-12,17.5,"carpet")
	slab(g,12,8,16.5,17.5,"carpet")
	face(g,"W",entry,8,13.75)
	face(g,"W",-17.5,13.75,17.5)
	face(g,"W",-16.5,17.5,28.75)
	face(g,"S",13.75,entry,-17.5)
	face(g,"S",17.50,-17.5,-16.50)
	face(g,"N",8,entry,-12)
	face(g,"N",8,12,16.5)
	face(g,"E",16.5,8,28.75)
	for s in SIDES:
		var x=14.25*s
		var margin=6.5 if s<0 else 4.5
		face(g,"W" if s>0 else "E",12.146*s,8,17.64,[[11.30,2.15,2.88,"hidden"]])
		# Give the common wall its real depth. Its north face stays in
		# The Lantern while the darker lining only shows in the offices.
		face(g,"N",17.64,-12.146 if s<0 else 7.17,-7.17 if s<0 else 12.146,[],[],INKBLUE)
		_cove(g,-15.25 if s<0 else x,10.828,margin,5.66,.136,.301)
		_cove(g,-14.75 if s<0 else x,15.636,5.5 if s<0 else 4.47,3.734,.173,.309)
		# The hidden passage turns through a series of satin metal rings.
		for j in 3:
			var z=13.848+j*1.624
			var arch=g.group(v(-14.75 if s<0 else x,0,z))
			_frame(arch,2.351 if s<0 else 1.87,3.823,.652,.214)
			arch.downlight(v(0,4.48,.479),.063)
			arch.box(v(0,.013,.0),v(4.372 if s<0 else 3.565,.017,.056),"bronze")
		var recess=g.group(v(-15.25 if s<0 else x,0,8.056))
		_lining(recess,0,.01,margin-.458,.019,4.053,INKBLUE)
		_screen(recess,v(0,2.238,.131),margin*.612,margin*.344,3 if s<0 else 2)
		_cred(recess,v(0,0,.429),margin-.62,0,"ivory","oak")
		recess.box(v(0,3.596,.101),v(2.226,.253,.039),INKBLUE)
		recess.letters(v(0,3.596,.121),"OIO    /    WEST" if s<0 else "OIO    /    EAST",.101,3.269,"ivory")
		recess.light(v(0,3.059,2.789),COOL,1.521,6.221)
		g.light(v(x,2.839,15.574),WARM,1.591,5.193)
		var study=g.group(v(12.146*s,0,11.30),HALF*s)
		for side in SIDES:
			study.box(v(1.064*side,1.447,.063),v(.079,2.894,.054),"bronze")
			study.box(v(1.104*side,1.447,.092),v(.022,2.894,.017),"brass")
		study.box(v(0,2.902,.069),v(2.235,.082,.061),"bronze")
		study.box(v(0,2.883,.105),v(2.071,.019,.019),HONEY)
		study.box(v(0,.004,.041),v(2.11,.009,.095),"bronze")
		study.letters(v(0,3.202,.006),"The Lantern",.119,2.247)
		study.box(v(1.326,1.464,.039),v(.129,.284,.077),"chrome",0,false,.018)
		study.box(v(1.327,1.502,.09),v(.082,.023,.031),"glow")
		var casework=g.group(v(16.452*s,0,22.613),-s*HALF)
		_cred(casework,v(0,0,.433),9.267,0,INKBLUE,"ivory")
		# East side is a station for briefings, west side is a document library.
		if s<0:
			for j in range(-1,2):
				var cabinet=casework.group(v(j*3.046,0,.373))
				cabinet.box(v(0,1.988,.0),v(2.943,2.307,.485),"#3c4446",0,false,.048)
				for r in range(4):
					for c in range(5):
						var x0=(c-2)*.573
						var y0=1.181+.538*r
						cabinet.box(v(x0,y0,.269),v(.549,.517,.072),"#c2bcb0",0,false,.022)
						cabinet.box(v(x0,y0+.033,.306),v(.142,.061,.017),"bronze")
						cabinet.box(v(x0,y0-.071,.329),v(.156,.024,.041),"chrome")
				cabinet.box(v(0,3.185,.031),v(2.988,.116,.68),"ivory",0,false,.017)
				cabinet.box(v(0,3.126,.326),v(2.846,.022,.036),ICEBLUE)
		else:
			for j in 3:
				var q=casework.group(v((j-1)*3.113,0,.062))
				_screen(q,v(0,2.259,.081),2.971,1.671,j+1)
				q.letters(v(0,3.419,.02),["Correspondence","Review","Field reports"][j],.104,2.764)
				q.monitor(v(.06,.86,.617),0,(j+2)%4)
		var bay=g.group(v(s*11.905,0,25.654))
		_round_meeting(bay,v(0,0,.391),.956,4,"ivory",s>0,true)
		_meeting_camera(bay,v(0,.783,.391))
		_canopy(bay,0,.234,4.35,4.19)
		scallop(bay,0,.391,1.056,4.136,.364)
		g.light(v(s*11.923,3.154,26.172),MILK,1.541,6.81)
		var office=g.group(v(s*10.644,0,19.846),0)
		office.desk(Vector3.ZERO,3.822,1.041,0,"ivory")
		for j in SIDES:
			office.chair(v(j*.93,0,.936),PI,"fabric")
			office.monitor(v(j*.93,.767,-.161),0,1 if s<0 else 3)
		_lamp(office,v(0,.772,-.051),.707)
		g.light(v(11.909*s,3.064,19.779),WARM,1.422,6.394)
		_ramp_to_map(g,s)
		var a=7.*s
		var wing=g.group(v(a,0,0))
		for p in [[17.627,21.705],[24.175,28.75]]:
			wing.box(v(0,2.30,(p[1]+p[0])*.5),v(.34,4.60,p[1]-p[0]),INKBLUE,0,true)
			wing.box(v(s*.181,2.332,(p[1]+p[0])*.5),v(.056,4.11,.053),ICEBLUE)
		wing.box(v(0,4.154,22.94),v(.34,.893,2.475),INKBLUE,0,true)
		_frame(g.group(v(s*7.079,.54,22.94),-s*HALF),1.216,3.104,.341,.378)
		if s>0:
			slab(g,7.0,17.50,16.5,28.75,"carpet")
			face(g,"S",28.75,7.,16.5)
		else:
			slab(g,-16.5,17.50,-7.,28.75,"carpet")
			face(g,"S",28.75,-16.5,-7.)
		_cove(g,s*11.75,23.125,9.5,11.25,.157,.275)
	# Central secure briefing floor, fitting over the lobby crown.
	slab(g,-7.,18.318,7.,28.52,"tile","plaster",.54)
	var raised=g.group(v(0,.54,0))
	raised.h=4.06
	face(raised,"N",18.318,-7,7,[],[],INKBLUE)
	face(raised,"S",28.52,-7,7,[],[],INKBLUE)
	_cove(raised,0,23.419,13.746,10.21,.169,.301,"plaster",4.055)
	var north=raised.group(v(0,0,18.388))
	north.box(v(0,3.119,-.028),v(3.759,.59,.122),INKBLUE)
	north.letters(v(0,3.248,.034),"OIO",.221,3.433,"brass",0,.485)
	north.letters(v(0,2.948,.034),"External special affairs",.112,3.693,"ivory")
	_cred(north,v(0,0,.438),9.747,0,LAKE,"ivory")
	var brief=preload("res://rooms/coherence_brief.gd").new()
	brief.name="City links"
	b.add_child(brief)
	for j in [-1,0,1]:
		brief.panel(north,v(j*3.236,1.888,.056),3.138,1.759,1+j)
		if j:pier(north,j*4.953,.087,4.06)
		north.light(v(4.263*j,2.913,2.131),COOL,1.113,5.761)
	var table=raised.group(v(0,0,25.792),PI)
	_map_table(table)
	var lamp=raised.group(v(0,0,25.131))
	lamp.h=4.06
	_canopy(lamp,0,0,7.12,3.503,3.563,LAKE)
	for x in [-2.104,0.,2.104]:
		lamp.downlight(v(x,3.562,0))
		lamp.spot(v(x,3.503,0),v(.93*x,.96,0),COOL,1.233,4.165,31.)
	for s in SIDES:
		var p=raised.group(v(5.141*s,0,25.886),PI)
		_club(p,v(.0,0,.04),.48*s,"leather")
		_lamp(p,v(-.68*s,0,-.505))
		raised.light(v(s*4.223,2.759,26.511),MILK,1.721,5.017)
		raised.art(v(s*3.137,2.01,28.439),4.699,1.981,PI,1 if s<0 else 3)
	b.set_meta("briefing",local(0,22.91,.54))

func _ramp_to_map(g,s):
	# Locate the walking surface on the floor junction, then offset the
	# *centre* of each part along its own normal. A centred slab leaves
	# a narrow slot at its raised end when it is tilted about its centre.
	var axis=v(8.97*s,.27,22.94)
	var angle=v(0,0,-s*atan2(.54,3.94))
	var normal=Basis.from_euler(angle).y
	var length=Vector2(3.94,.54).length()
	g.block(axis-normal*.081,v(length,.162,2.41),"tile",angle)
	g.collider(axis-normal*.081,v(length+.016,.162,2.41),angle)
	for j in SIDES:
		# Both rail bases meet the carpet all the way to the frame.
		var base=axis+v(0,0,1.218*j)
		g.box(v(8.97*s,.264,base.z),v(3.924,.528,.097),"ivory",0,true)
		g.box(v(8.97*s,.047,base.z),v(3.928,.094,.119),"bronze")
		g.block(base+normal*.265,v(length,.867,.098),"ivory",angle,true)
		g.block(base+normal*.713,v(length,.044,.109),"brass",angle)
		g.block(base+normal*.645-v(0,0,.062*j),v(length,.031,.044),ICEBLUE,angle)
		g.block(base+normal*.006-v(0,0,.067*j),v(length,.012,.04),"brass",angle)
