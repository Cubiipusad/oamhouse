extends RefCounted
## Three folded suits and a fourth bay for the original companions.
const Mirror=preload("res://rooms/wardrobe_mirror.gd")
const Actor=preload("res://rooms/wardrobe_actor.gd")
const WARM=Color(1,.918,.806)
const LINING="8b7b67"
const EDGE="6d6253"
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

func build(b,_id):
	var mirror=Mirror.new()
	mirror.install(b)
	_looking_glass(b,mirror)
	_ceiling(b)
	_fittings(b)
	for s in [-1,1]:
		var flank=b.group(X*4.483*s,-s*PI*.5)
		_stands(flank)
		for i in 2:
			_bay(flank.group(X*(i-.5)*2.285),mirror,i if s<0 else i+2)
	mirror._show_selection()

func _looking_glass(b,mirror):
	var g=b.group(Vector3(0,0,-3.448))
	g.box(Vector3(0,1.708,.098),Vector3(5.285,3.416,.329),"stone",0,true,.146)
	g.box(Vector3(0,1.594,.255),Vector3(4.605,3.188,.121),"bronze",0,true,.059)
	g.box(Vector3(0,1.559,.307),Vector3(4.399,3.098,.061),"ivory",0,false,.029)
	g.box(Vector3(0,1.516,.339),Vector3(4.255,2.949,.021),EDGE)
	g.box(Vector3(0,.051,.345),Vector3(4.836,.087,.092),"brass",0,false,.019)
	for s in [-1,1]:
		g.box(Vector3(2.122*s,1.503,.356),Vector3(.038,2.845,.035),"brass",0,false,.012)
		g.box(Vector3(2.182*s,1.518,.349),Vector3(.052,2.911,.034),"glow",0,false,.015)
		g.box(Vector3(2.377*s,1.655,.276),Vector3(.039,3.185,.071),"bronze",0,false,.016)
		for j in 4:g.box(Vector3((2.424+j*.051)*s,1.645,.237),Vector3(.031,3.214,.107),"stone",0,false,.013)
		g.light(Vector3(2.035*s,1.794,.752),WARM,.92,3.276)
		g.box(Vector3(3.465*s,1.877,.087),Vector3(1.566,3.753,.192),"ivory",0,true,.085)
		g.box(Vector3(3.465*s,1.799,.174),Vector3(1.331,3.421,.066),"stone",0,false,.031)
		g.box(Vector3(3.465*s,.53,.407),Vector3(1.584,.861,.699),"ivory",0,true,.072)
		g.box(Vector3(3.465*s,.118,.386),Vector3(1.414,.194,.661),"bronze",0,false,.019)
		g.box(Vector3(3.465*s,.967,.419),Vector3(1.62,.082,.761),"stone",0,false,.036)
		g.box(Vector3(3.465*s,.889,.754),Vector3(1.379,.022,.039),"glow")
		for k in 2:
			g.box(Vector3(3.465*s,.386+k*.312,.765),Vector3(1.385,.293,.036),"plaster",0,false,.014)
			g.box(Vector3(3.465*s,.461+k*.312,.799),Vector3(.426,.026,.047),"brass",0,false,.01)
		g.box(Vector3(3.465*s,3.526,.198),Vector3(1.257,.026,.026),"glow")
		g.spot(Vector3(3.465*s,3.705,1.084),Vector3(3.465*s,2.15,.121),WARM,1.632,4.59,38.)
	var fill=g.light(Vector3(0,2.081,-.196),Color("ffefd6"),.569,3.827)
	fill.light_specular=.149
	g.box(Vector3(0,2.948,.356),Vector3(4.286,.035,.034),"brass",0,false,.014)
	g.box(Vector3(0,3.012,.344),Vector3(4.412,.039,.036),"glow",0,false,.017)
	g.box(Vector3(0,3.395,.257),Vector3(5.476,.175,.882),"ivory",0,false,.079)
	g.box(Vector3(0,3.297,.628),Vector3(5.235,.023,.059),"glow")
	g.box(Vector3(0,3.536,.254),Vector3(5.228,.113,.541),"bronze",0,false,.04)
	g.box(Vector3(0,3.59,.253),Vector3(5.137,.038,.468),"glow")
	g.letters(Vector3(0,3.977,.015),"Mirror room",.168,3.329,"sign",0,.17)
	g.logo(Vector3(-3.465,2.354,.215),.652)
	g.letters(Vector3(-3.465,1.832,.213),"The house",.081,1.119,"sign",0,.174)
	for i in 3:
		g.box(Vector3(-3.465,1.058+i*.073,.486),Vector3(.619,.067,.39),["#5b676a","brass","ivory"][i],.04*i,false,.026)
	g.letters(Vector3(3.465,2.655,.214),"Selection",.084,1.105,"sign",0,.164)
	g.box(Vector3(3.465,2.263,.228),Vector3(1.171,.354,.071),"bronze",0,false,.034)
	g.box(Vector3(3.465,2.263,.269),Vector3(1.126,.311,.03),"#313636",0,false,.014)
	var selected=Label3D.new()
	selected.font=b.sign_face(.103,487)
	selected.font_size=92
	selected.pixel_size=.00128
	selected.outline_size=0
	selected.modulate=Color("ffeed8")
	selected.position=Vector3(3.465,2.267,-3.151)
	b.add_child(selected)
	mirror.nameplate=selected
	for i in 4:
		var x=3.465+(i-1.5)*.266
		g.box(Vector3(x,1.768,.246),Vector3(.222,.386,.056),"brass",0,false,.027)
		g.box(Vector3(x,1.768,.278),Vector3(.201,.356,.027),Mirror.TONES[i],0,false,.012)
		var beacon=b.mat("brass").duplicate()
		mirror.swatches.append(beacon)
		g.box(Vector3(x,1.512,.264),Vector3(.209,.019,.036),beacon,0,false,.009)
	g.lamp(Vector3(3.465,1.009,.443))

func _ceiling(b):
	# A continuous luminous ceiling ring follows the central carpet.
	b.cyl(Vector3(0,4.524,-.314),2.732,.134,"stone",false,80)
	b.cyl(Vector3(0,4.428,-.314),2.683,.066,"glow",false,80)
	b.cyl(Vector3(0,4.316,-.314),2.624,.168,"ivory",false,80)
	b.ring(Vector3(0,4.236,-.314),2.563,.014,"brass")
	b.ring(Vector3(0,4.227,-.314),2.078,.033,"glow")
	b.ring(Vector3(0,4.223,-.314),2.122,.009,"bronze")
	for j in 12:
		var point=Vector3(sin(j*TAU/12.),0,cos(j*TAU/12.))
		b.downlight(Vector3(0,4.218,-.314)+point*1.848,.074)
	for s in [-1,1]:
		b.box(Vector3(3.046*s,4.569,0),Vector3(.092,.067,6.987),"bronze")
		b.box(Vector3(3.046*s,4.529,0),Vector3(.049,.017,6.964),"glow")
		for z in [-2.65,0,2.65]:b.downlight(Vector3(s*3.644,4.599,z),.095)
	b.light(Vector3(0,3.837,-.314),WARM,2.137,5.657)
	b.spot(Vector3(0,4.087,-2.415),Vector3(0,1.372,-1.427),Color("ffeddb"),2.271,5.878,53.)
	b.spot(Vector3(0,4.267,-1.564),Vector3(0,3.941,-3.492),WARM,2.923,4.361,46.)

func _fittings(b):
	b.cyl(Vector3(0,.006,-.314),2.101,.012,"carpet",false,88)
	for r in [1.986,2.034]:b.ring(Vector3(0,.011,-.314),r,.006,"brass")
	for side in [-1,1]:
		var g=b.group(Vector3(3.056*side,0,2.863),PI)
		g.shade(Vector3.ZERO,1.997,.834)
		g.box(Vector3(0,.072,0),Vector3(1.844,.139,.643),"bronze",0,false,.053)
		g.box(Vector3(0,.251,0),Vector3(2.071,.247,.767),"ivory",0,true,.071)
		g.box(Vector3(0,.159,.366),Vector3(1.93,.027,.036),"glow",0,false,.012)
		for i in 2:
			var x=(i-.5)*1.011
			g.cushion(Vector3(x,.404,.045),Vector3(1.001,.215,.765),b.textile("c5b6a2"))
			g.cushion(Vector3(x,.782,-.363),Vector3(.992,.878,.184),b.textile("c5b6a2"),Vector3(-.097,0,0))
			g.seat(Vector3(x,0,.096))
		g.box(Vector3(0,2.178,-.513),Vector3(1.975,1.483,.126),"ivory",0,false,.059)
		g.art(Vector3(0,2.178,-.448),1.824,1.317,0,3 if side>0 else 2)
		g.spot(Vector3(0,4.347,.696),Vector3(0,2.118,-.461),WARM,1.769,5.381,31.)

func _stands(g):
	g.collider(Vector3(0,1.649,.521),Vector3(4.764,3.212,.992))
	g.box(Vector3(0,1.811,.146),Vector3(4.716,3.622,.278),"stone",0,false,.11)
	g.box(Vector3(0,.293,.388),Vector3(4.684,.584,.766),"ivory",0,false,.082)
	g.box(Vector3(0,.076,.388),Vector3(4.528,.139,.733),"bronze",0,false,.031)
	g.box(Vector3(0,.587,.369),Vector3(4.673,.039,.755),"brass",0,false,.013)
	g.box(Vector3(0,3.357,.409),Vector3(4.796,.178,.877),"ivory",0,false,.077)
	g.box(Vector3(0,3.262,.696),Vector3(4.63,.039,.086),"glow")
	for i in [-1,0,1]:
		g.box(Vector3(i*2.285,1.946,.419),Vector3(.114,2.687,.683),"ivory",0,false,.048)
		g.box(Vector3(i*2.285,1.947,.766),Vector3(.064,2.596,.021),"bronze")
		g.box(Vector3(i*2.285,1.947,.781),Vector3(.024,2.562,.013),"glow")

func _bay(g,mirror,i):
	var backing=g.textile("74675b")
	g.box(Vector3(0,1.946,.278),Vector3(2.179,2.689,.071),backing,0,false,.033)
	var center=Vector3(0,.006,.824)
	var rim=mirror.swatches[i]
	g.cyl(center+Y*.569,.488,1.082,"stone",true,48,.548)
	g.cyl(center+Y*.154,.539,.189,"bronze",false,48,.514)
	g.cyl(center+Y*.054,.542,.108,EDGE,false,48)
	g.ring(center+Y*.093,.541,.008,"brass")
	g.cyl(center+Y*1.099,.591,.066,"bronze",false,48)
	g.cyl(center+Y*1.141,.589,.026,rim,false,48)
	g.cyl(center+Y*1.185,.613,.067,"ivory",false,48)
	g.cyl(center+Y*1.232,.513,.026,"brass",false,48)
	g.cyl(center+Y*1.253,.492,.021,"#444949",false,48)
	g.ring(center+Y*1.267,.362,.009,"glow")
	g.ring(center+Y*1.267,.405,.006,"brass")
	g.box(Vector3(0,2.996,.394),Vector3(2.151,.346,.339),"stone",0,false,.042)
	g.letters(Vector3(0,2.997,.573),Mirror.BAY_NAMES[i],.114,1.541,"sign",0,.158)
	g.box(Vector3(0,2.786,.444),Vector3(1.803,.028,.048),rim)
	g.cyl(center+Y*3.212,.509,.103,"bronze",false,48)
	g.cyl(center+Y*3.149,.458,.035,"glow",false,48)
	for j in [-1,1]:
		g.box(Vector3(.851*j,1.787,.327),Vector3(.021,1.553,.023),"brass")
		g.box(Vector3(.851*j,1.787,.342),Vector3(.011,.528,.013),rim)
	g.spot(Vector3(.193,3.052,1.646),Vector3(0,1.882,.861),WARM,1.193,3.51,39.)
	var specimen=Actor.new()
	specimen.name=Mirror.BAY_NAMES[i]
	g.add_child(specimen)
	specimen.position=Vector3(0,1.5,.981)
	specimen.preview(0.,Mirror.BAYS[i],false)
	mirror.previews.append(specimen)
