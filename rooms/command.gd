extends "res://rooms/wing.gd"
## L04 sight lines and desk heights are based on a seated operator. The
## middle desk is connected to the camera matrix and the floor door circuits.
func furnish(b,id):
	if id=="estates":_estate_office(b)
	else:_operations(b)

func _estate_office(b):
	# Directly accessible from the east side of the control room.
	shell(b,"carpet",{"W":[[0,2.18,3.35,"Security control"]]},
		{"N":[[0,4.44,2.27,2.639]],"E":[[-2.38,3.713,2.32,2.617],[2.241,4.07,2.321,2.617]]})
	bridge(b,-3.25,0,2.18,.21,HALF,3.35,"carpet")
	gate(v(65.096,6.52,-13.5),HALF,2.173,3.343,"lock","Estates",true)
	_rug(b,.174,-2.604,4.985,4.474)
	var desk=b.group(v(.316,.014,-2.097))
	desk.desk(Vector3.ZERO,3.458,1.133,0,"ivory")
	desk.box(v(0,.425,.494),v(3.241,.53,.119),"stone",0,false,.044)
	desk.box(v(0,.203,.559),v(3.1,.034,.035),"brass")
	desk.box(v(0,.672,.559),v(3.141,.021,.033),HONEY)
	desk.monitor(v(-.67,.769,.118),PI,2)
	_paper(desk,v(.43,.778,-.086),-.103)
	_folio(desk,v(1.112,.762,.122),1)
	_lamp(desk,v(1.408,.761,-.158),.619)
	_club(desk,v(0,0,-1.297),0,"ivory")
	_canopy(b,.0,-2.614,4.261,3.731)
	_pendant(b,v(.223,4.107,-2.083),1.168)
	b.plant(v(-2.296,0,-4.688),1.83)
	b.books(v(-2.866,.073,-3.07),3.15,3.306,HALF)
	seat_set(b,2.406,2.442,-HALF,3.282)
	_club(b,v(-.874,0,1.659),1.112,"fabric")
	_club(b,v(-.944,0,3.221),1.822,"fabric")
	_cred(b,v(.036,0,5.089),4.928,PI,"ivory","oak")
	b.art(v(.0,2.261,5.471),4.114,1.854,PI,3)
	_armillary(b,v(-1.511,.873,4.982),.283)
	_files(b,v(-2.737,0,3.246),3.577,HALF,4)
	light_grid(b,b.w,b.d,1,2,Vector3.ZERO,2.059)
	scallop(b,.627,2.47,1.029,4.575,.581)

func _operations(b):
	shell(b,"carpet",{"S":[[0,4.04]],"E":[[-2.38,2.18,3.35,"Head of estates"]]},
		{"N":[[-10.01,3.777,2.343,2.632],[10.01,3.777,2.343,2.632]]})
	var dark="fabric"
	var fascia=b.mat("bronze").duplicate()
	fascia.albedo_color=Color("535757")
	var rear=b.group(v(0,0,-7.761))
	# The display surfaces share an insulated recess in the travertine.
	rear.box(v(0,2.205,.105),v(15.286,4.274,.327),fascia,0,true,.146)
	rear.box(v(0,2.181,.187),v(14.972,4.093,.244),LAKE,0,false,.112)
	rear.box(v(0,2.131,.268),v(14.822,3.528,.103),"#1f282a",0,false,.051)
	rear.box(v(0,3.998,.312),v(14.781,.032,.031),"glow")
	var panels=[]
	for j in 3:
		var x=(j-1)*4.84
		rear.box(v(x,2.218,.356),v(4.798,2.746,.086),"ink",0,false,.027)
		rear.box(v(x,2.218,.412),v(4.764,2.693,.032),"black",0,false,.018)
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture=load("res://art/lcd_%d.png"%j)
		panels.append(mat)
		rear.quad(v(x,2.218,.441),4.72,2.655,mat)
		rear.letters(v(x,3.746,.33),["WEST FEED","SELECTED CAMERA","EAST FEED"][j],.093,4.415,"ivory",0,.26)
		rear.cyl(v(x-2.252,.564,.372),.041,.102,"green")
		_cred(rear,v(x,0,.473),4.783,0,"#414747","ivory")
	b.set_meta("security_panels",panels)
	for s in SIDES:
		pier(rear,7.737*s,.29)
		b.plant(v(11.676*s,0,-6.774),1.933)
		_canopy(b,s*9.838,-3.518,3.811,6.126,4.077)
		# Three individually wired equipment housings at the end of each bank.
		var tech=b.group(v(s*9.106,0,1.157),PI*.5*-s)
		for i in 3:
			var x=(i-1)*.871
			tech.box(v(x,1.166,0),v(.853,2.324,.796),fascia,0,true,.056)
			for k in SIDES:
				tech.box(v(x,1.15,k*.403),v(.751,2.223,.057),"#212a2c",0,false,.027)
				for r in 9:
					var y=.246+r*.213
					tech.box(v(x,y,k*.439),v(.69,.154,.02),"ink")
					for j in 3:tech.box(v(x+(j-1)*.184,y,k*.46),v(.16,.062,.027),"#152023")
					tech.box(v(x+.277,y+.046,k*.466),v(.059,.019,.015),"!84bab6" if (r+i)%3 else "!d6ad7f")
			tech.box(v(x,2.335,0),v(.86,.048,.804),"chrome")
		for j in 4:
			var c=b.group(v(s*11.25,0,3.409+.889*j),-s*HALF)
			c.box(v(0,2.278,-1.329),v(.81,3.194,.204),"stone",0,false,.036)
			c.box(v(0,2.331,-1.203),v(.041,2.926,.049),"glow")
			if j%2==0:c.downlight(v(0,4.556,0))
		# Parallel briefing bays leave a cross-passage behind the work desks.
		seat_set(b,8.731*s,6.994,PI,4.421)
		b.art(v(8.731*s,2.419,7.851),4.523,1.622,PI,4 if s<0 else 1)
		scallop(b,s*8.731,5.439,1.47,4.592,.525)
		pier(b,s*5.685,6.95)
		# A wall of dispatch boxes, with a second operator near the director.
		var w=b.group(v(12.646*s,0,-.011),-s*HALF)
		_cred(w,v(1.412*s,0,.382),4.621,0,"ivory","oak")
		_screen(w,v(1.401*s,2.244,.046),3.663,2.061,3)
		if s<0:
			_files(w,v(4.207,0,.462),4.35,0,6)
			w.letters(v(4.119,3.343,.032),"Incident records",.112,4.031)
	# The visitor approaches an inhabited three-operator crescent.
	for j in range(-1,2):
		var angle=-j*.291
		var q=b.group(v(j*4.747,0,-1.297-.77*absf(j)),angle)
		_rug(q,0,.71,4.514,3.711,dark,"chrome")
		q.desk(v(0,.04,.011),4.463,1.309,0,"ivory")
		q.box(v(0,.41,-.562),v(4.513,.814,.196),fascia,0,true,.082)
		q.box(v(0,.661,-.507),v(4.409,.501,.317),"stone",0,false,.056)
		q.box(v(0,.941,-.576),v(4.479,.062,.286),"chrome",0,false,.016)
		q.box(v(0,.871,-.377),v(4.224,.018,.036),"glow")
		for i in range(-2,3):
			q.monitor(v(i*.71,.806,-.182+.088*i*i),-.171*i,posmod(i+j,4))
		_club(q,v(0,.031,1.127),PI,"fabric")
		_folio(q,v(1.93,.812,.16),1)
		_canopy(q,0,.0,4.595,4.437)
		for x in [-1.457,-.53,.53,1.457]:
			q.box(v(x,4.087,.01),v(.077,.021,2.818),"glow")
		q.light(v(0,3.277,0),WARM,1.164,5.453)
		# Flush identifier on the operator's front desk edge. Keep the knee
		# recess and chair clear of suspended text.
		q.box(v(-1.317,.738,.662),v(1.121,.112,.029),"bronze",0,false,.011)
		q.letters(v(-1.317,.739,.677),["Access","Camera matrix","Response"][j+1],.041,1.031,"ivory")
		if j!=0:continue
		for i in 9:
			q.box(v(-.443+.113*i,.831,.463),v(.097,.053,.122),"bronze",0,false,.009)
			q.box(v(-.443+.113*i,.865,.463),v(.064,.017,.075),"#408081" if i in [1,5,8] else "ivory",0,false,.008)
	b.set_meta("ops_point",v(0,0,1.447))
	for i in 3:
		var x=(i-1)*3.231
		b.box(v(x,4.521,-5.713),v(2.895,.107,.269),"bronze",0,false,.049)
		b.box(v(x,4.451,-5.713),v(2.757,.034,.19),"glow",0,false,.017)
	var door=b.group(v(0,0,7.808),PI)
	for i in SIDES:
		var x=i*3.658
		door.box(v(x,2.114,.063),v(2.321,4.177,.076),"ivory",0,false,.022)
		for j in SIDES:door.box(v(x+1.14*j,2.114,.112),v(.036,4.177,.032),"brass")
		door.logo(v(x,2.227,.102),.873)
		door.letters(v(x,1.41,.103),"The Watch",.102,2.022)
		wash(door,x,2.282)
	light_grid(b,24.5,15.54,4,3,Vector3.ZERO,1.178,Color(.978,.932,.881))
