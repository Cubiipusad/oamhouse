extends RefCounted
## Public hospitality and the staffed side of the access chamber.
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WARM=Color(1.,.88,.689)
const Rail=preload("res://rooms/handrail.gd")
const TEAS=["Sencha","Darjeeling","White peony","Jasmine"]
const TINT=["#637b58","#b58b5c","#e8dac3","#8e7161"]
static func v(x,y,z):return Vector3(x,y,z)
static func windows(id):
	if id=="guard":return [["right",-1.405,2.251,2.382,2.447]]
	if id=="tea":return [["left",2.151,2.28,5.57,2.77]]
	return []
func build(b,id):
	if id=="tea":_tea(b)
	else:_watchroom(b)

func _suspended(b,p,w):
	var g=b.group(p)
	for s in [-1,1]:
		var h=b.h-p.y
		g.beam(X*s*w*.386,X*s*w*.386+Y*h,.009,"chrome")
	g.box(Y*.025,v(w,.09,.154),"bronze",0,false,.029)
	g.box(-Y*.027,v(w-.053,.036,.122),"glow",0,false,.017)

func _watchroom(b):
	preload("res://rooms/collection_windows.gd").fit(b,windows("guard"))
	var pale=b.textile("c8bfb4")
	for s in [-1,1]:
		for z in [-2.074,-.011,2.052]:
			b.downlight(v(s*3.372,4.599,z))
		b.box(v(2.915*s,4.503,-.038),v(.126,.193,6.964),"bronze")
		b.box(v(2.915*s,4.403,-.038),v(.072,.018,6.943),"glow")
	# Twin stations face the live camera wall.
	b.box(v(0,.016,-.547),v(5.323,.029,4.125),"carpet",0,false,.013)
	_suspended(b,v(0,3.424,-.759),4.381)
	b.desk(v(0,.011,-.498),4.693,1.317,0,"ivory")
	b.box(v(0,.456,-1.052),v(4.423,.491,.114),"bronze",0,false,.025)
	b.box(v(0,.834,-.492),v(.064,.149,1.029),"chrome")
	for s in [-1,1]:
		var x=s*1.106
		b.chair(v(x,.024,.496),PI,pale)
		b.monitor(v(x,.772,-.634),0,3 if s==1 else 0)
		b.monitor(v(1.818*s,.772,-.539),-.269*s,1)
		for i in 3:
			b.box(v(x*.439,.795+i*.047,-.287),v(.315,.041,.211),"ivory" if i==2 else "teal",-.14*i,false,.012)
		b.box(v(s*3.631,2.194,-3.491),v(1.304,4.377,.194),"ivory",0,false,.039)
		for i in range(5):
			b.box(v(s*3.631,i*.754+.551,-3.349),v(1.195,.709,.097),"stone",0,false,.017)
			b.box(v(s*3.239,i*.754+.537,-3.27),v(.025,.31,.069),"bronze",0,false,.006)
		b.box(v(s*2.861,2.216,-3.469),v(.055,4.401,.079),"bronze")
		b.box(v(s*2.811,2.216,-3.459),v(.031,4.393,.096),"glow")
	b.letters(v(0,3.917,-3.597),"Access control",.183,3.146)
	b.box(v(0,2.351,-3.427),v(4.48,2.447,.202),"chrome",0,false,.055)
	b.box(v(0,2.351,-3.311),v(4.398,2.364,.045),"#1c2426",0,false,.019)
	b.box(v(0,.414,-3.119),v(5.517,.829,.854),"stone",0,true,.021)
	b.box(v(0,.872,-3.103),v(5.586,.097,.931),"ivory",0,false,.033)
	b.box(v(0,.763,-2.681),v(5.416,.031,.046),"glow")
	for x in range(-2,3):
		b.box(v(x*1.056,.434,-2.678),v(1.021,.587,.043),"ivory",0,false,.018)
		b.box(v(x*1.056,.563,-2.641),v(.399,.023,.053),"bronze")
	b.set_meta("camera_panel",v(0,2.351,-3.283))
	b.set_meta("console",v(0,0,.706))
	b.letters(v(-4.485,3.683,-2.12),"Support",.117,1.901,"sign",PI*.5)
	b.sofa(v(-3.795,0,1.266),2.937,PI*.5,"ivory")
	b.art(v(-4.451,2.231,1.266),2.574,1.114,PI*.5,3)
	b.box(v(4.281,.591,1.194),v(.416,1.183,2.17),"stone",0,true)
	b.box(v(4.231,1.21,1.194),v(.513,.06,2.226),"chrome",0,false,.017)
	b.panel(v(4.462,2.258,1.194),1.904,1.071,-PI*.5,2)
	for i in 5:
		var k=i*.282
		b.box(v(4.21,1.279,.564+k),v(.226,.074,.176),"ivory",0,false,.016)
		b.box(v(4.203,1.316,.564+k),v(.154,.012,.097),"sign")
		b.box(v(4.179,1.325,.561+k),v(.063,.005,.061),"chrome")
	b.letters(v(4.49,3.238,1.194),"Visitor cards",.112,2.21,"sign",-PI*.5)
	b.spot(v(0,4.42,-1.923),v(0,3.898,-3.564),WARM,2.936,3.416,46.)

func _cup(b,p,material="ivory",contents="#91582e"):
	var g=b.group(p)
	g.cyl(Y*.008,.112,.014,"ivory",false,24,.124)
	g.ring(Y*.017,.121,.003,"brass")
	g.cyl(Y*.062,.053,.094,material,false,24,.082)
	g.cyl(Y*.111,.074,.004,contents,false,24)
	g.ring(Y*.11,.079,.003,"brass")
	g.ring(v(.08,.069,0),.03,.007,material,v(PI*.5,0,0))

func _tin(g,p,i):
	g.cyl(p+Y*.141,.101,.282,TINT[i],false,20)
	g.cyl(p+Y*.291,.104,.023,"brass",false,20)
	g.cyl(p+Y*.026,.104,.012,"bronze",false,20)
	g.box(p+v(0,.149,.101),v(.099,.12,.005),"ivory")
	g.box(p+v(0,.149,.104),v(.064,.008,.004),"bronze")

func _kettle(b,p):
	var g=b.group(p)
	g.cyl(Y*.022,.164,.048,"bronze")
	g.cyl(Y*.158,.112,.267,"ivory",false,32,.176)
	g.cyl(Y*.309,.178,.021,"chrome")
	g.cyl(Y*.334,.161,.043,"ivory",false,32,.057)
	g.ball(Y*.381,v(.058,.051,.058),"brass")
	g.beam(v(.109,.114,0),v(.242,.295,0),.029,"ivory")
	g.ring(v(-.134,.173,0),.095,.012,"bronze",v(PI*.5,0,0))

func _pastry(g,p,tone):
	g.cyl(p+Y*.01,.255,.024,"ivory",false,28)
	for j in range(4):
		var q=p+v(.101*(1 if j%2==0 else -1),.048,.101*(1 if j<2 else -1))
		g.cyl(q,.083,.049,tone,false,20,.079)
		g.cyl(q+Y*.031,.072,.018,"#f6d9ad",false,18)
		g.cyl(q+Y*.049,.079,.025,tone,false,20,.069)
		g.ball(q+Y*.074,v(.041,.032,.041),"#933932")
		g.ball(q+Y*.077+X*.029,v(.028,.029,.028),"#614655")

func _tea(b):
	b.set_meta("bar",v(0,0,-.434))
	var view=b.group(v(-5.5,0,2.151),PI*.5)
	view.quad(v(0,2.28,-.082),5.56,2.76,Rail.glass(b))
	for x in [-2.77,-.91,.91,2.77]:
		view.box(v(x,2.28,-.027),v(.066,2.782,.158),"chrome")
	for y in [.91,3.034,3.649]:view.box(v(0,y,-.034),v(5.596,.054,.158),"bronze")
	view.box(v(0,.901,.018),v(5.712,.128,.443),"ivory",0,false,.027)
	# Service canopy, satin shelves, rows of lidded tins.
	var back=b.group(v(0,0,-5.798))
	back.box(v(0,2.22,.064),v(7.944,4.421,.117),"ivory")
	back.box(v(0,2.419,.163),v(7.557,3.786,.142),"stone")
	back.letters(v(0,3.547,.236),"Tea and coffee",.19,3.123)
	for i in [-1,1]:
		back.box(v(i*3.772,2.287,.249),v(.118,4.235,.181),"bronze")
		back.box(v(i*3.692,2.287,.273),v(.044,4.235,.132),"goldlight")
	for j in 4:
		var x=(j-1.5)*1.711
		back.letters(v(x,2.886,.237),TEAS[j],.092,1.362,"sign",0,.117)
		for k in range(5):_tin(back,v(x+(k-2)*.264,2.359,.471),j)
	for y in [2.302,3.119]:
		back.box(v(0,y,.372),v(7.321,.099,.642),"bronze",0,false,.026)
		back.box(v(0,y-.048,.627),v(7.13,.033,.055),"glow")
	back.box(v(0,.537,.599),v(7.295,1.074,1.044),"stone",0,true)
	back.box(v(0,1.115,.604),v(7.388,.1,1.11),"ivory",0,false,.034)
	for j in 8:
		var x=(j-3.5)*.894
		back.box(v(x,.558,1.141),v(.866,.928,.059),"#d3c3a9",0,false,.018)
		back.box(v(x,.854,1.185),v(.269,.027,.054),"bronze")
		if j<3:_kettle(back,v(x,1.168,.751))
		elif j>5:
			for k in 3:_cup(back,v(x-.268+k*.269,1.168,.879))
	for k in 3:
		var x=.032+.386*k
		back.cyl(v(x,1.856,.497),.157,.467,"chrome")
		back.cyl(v(x,2.095,.497),.168,.059,"bronze")
		back.cyl(v(x,1.641,.516),.069,.171,"ink")
		back.box(v(x,1.49,.693),v(.034,.052,.299),"chrome")
	back.box(v(.41,1.471,.467),v(1.393,.608,.381),"sign",0,false,.069)
	back.box(v(.41,1.22,.718),v(1.435,.091,.691),"chrome",0,false,.026)
	back.box(v(.41,1.657,.694),v(1.382,.214,.131),"ivory",0,false,.037)
	for j in range(3):_cup(back,v(.047+j*.372,1.266,.922))

	var island=b.group(v(0,0,-1.789))
	island.shade(Vector3.ZERO,7.89,1.474)
	island.box(Y*.494,v(7.24,.947,1.344),"stone",0,true,.124)
	island.box(Y*.065,v(7.29,.13,1.37),"bronze",0,false,.059)
	island.box(Y*.917,v(7.315,.049,1.417),"glow",0,false,.021)
	island.box(Y*.981,v(7.547,.107,1.591),"tile",0,false,.052)
	island.box(v(0,.553,.684),v(6.869,.654,.047),"ivory",0,false,.023)
	for i in [-1,1]:
		island.box(v(2.063*i,.541,.727),v(.029,.635,.019),"brass")
	island.letters(v(0,.564,.711),"Atrium café",.136,3.716)
	island.monitor(v(-2.884,1.046,.113),PI,2)
	for i in 4:_tin(island,v(-1.363+.262*i,1.041,.411),i)
	_kettle(island,v(-.173,1.041,.394))
	_cup(island,v(.249,1.04,.376))
	# Low clear pastry case, glazed once between each pair of uprights.
	var pastry=island.group(v(2.113,1.039,.094))
	for i in [0,1]:
		pastry.box(v(0,i*.346+.039,0),v(2.383,.032,.724),"chrome",0,false,.012)
		for j in 4:_pastry(pastry,v((j-1.5)*.554,i*.346+.061,.058),"#be783b" if (i+j)%2==0 else "#76472b")
	pastry.box(Y*.72,v(2.411,.088,.749),"ivory",0,false,.033)
	pastry.box(v(0,.681,.245),v(2.346,.023,.065),"glow")
	pastry.quad(v(0,.389,.364),2.344,.647,Rail.glass(b))
	for s in [-1,1]:
		for k in [-1,1]:pastry.box(v(s*1.164,.369,k*.337),v(.038,.713,.036),"bronze")
		pastry.quad(v(s*1.168,.379,0),.683,.661,Rail.glass(b),v(0,s*PI*.5,0))
	# The continuous soffit follows the counter with recessed lights over each tea.
	b.box(v(0,4.361,-2.462),v(8.573,.434,3.813),"stone",0,false,.182)
	b.box(v(0,4.153,-2.462),v(8.231,.153,3.457),"ivory",0,false,.068)
	for i in range(-3,4):
		b.downlight(v(1.133*i,4.062,-3.598),.091)
		if i%2!=0:
			var x=(1.38 if abs(i)==1 else 3.167)*signf(i)
			b.beam(v(x,2.534,-1.746),v(x,4.123,-1.746),.013,"bronze")
			b.cyl(v(x,2.792,-1.746),.141,.216,"bronze",false,26,.071)
			b.ball(v(x,2.554,-1.746),v(.416,.413,.416),"!ffe9c0")
			b.ring(v(x,2.53,-1.746),.212,.008,"brass")
			b.spot(v(x,2.39,-1.783),v(x,.941,-1.838),WARM,1.51,2.611,37)
	for x in [-2.515,0,2.515]:
		b.spot(v(x,4.33,-4.112),v(x,2.051,-5.425),WARM,2.83,3.685,34.)
	for s in [-1,1]:
		var booth=b.group(v(s*4.967,0,2.383),-s*PI*.5)
		booth.sofa(v(0,0,.111),4.449,0,b.textile("baa691"))
		for i in [-1,1]:
			var table=booth.group(v(1.146*i,0,1.166))
			table.shade(Vector3.ZERO,1.06,1.06)
			table.cyl(Y*.034,.301,.065,"bronze")
			table.cyl(Y*.357,.051,.623,"chrome")
			table.cyl(Y*.698,.508,.073,"ivory",true,48)
			table.ring(Y*.683,.503,.011,"brass")
			_cup(table,v(-.183,.739,.11))
			_cup(table,v(.154,.739,-.128))
			table.chair(v(-.034,0,.973),PI+i*.07,b.textile("d3cabb"))
			booth.downlight(v(i*1.14,4.579,1.153))
		if s>0:booth.art(v(0,2.446,-.481),3.942,1.689,0,1)
		b.light(v(s*3.051,2.316,2.374),WARM,1.318,4.413)
		b.plant(v(s*4.706,0,-4.631),2.166)
	_suspended(b,v(0,3.677,2.814),4.863)
