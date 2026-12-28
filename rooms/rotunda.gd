extends RefCounted
const I=preload("res://interior.gd")
const P=preload("res://plan.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const WARM=Color(1,.876,.682)
const PEARL=Color(1,.954,.874)
const TURN=Vector3(PI*.5,0,0)
const Rail=preload("res://rooms/handrail.gd")
const R=10.0
const TOP=6.24
const D=preload("res://detail.gd")
const F=6.52
static func polar(r,a,y=0.0):
	return Vector3(r*sin(a),y,r*cos(a))

func entry(b):
	# The outer doors, circular security portal and reception share a single centreline.
	b.box(Vector3(0,-.144,18.9),Vector3(14,.28,18.78),"tile",0,true)
	b.box(Vector3(0,6.78,23.1),Vector3(14.25,.24,10.8),"plaster",0,true)
	b.box(Vector3(0,5.43,28.18),Vector3(14.17,2.54,.207),"stone",0,true)
	b.box(Vector3(0,4.095,28.18),Vector3(14.21,.151,.386),"bronze")
	b.letters(Vector3(0,4.756,28.076),"Main exit",.189,3.857,"sign",PI)
	for side in [-1,1]:
		var q=b.group(Vector3(side*7,0,23.1),-side*PI/2)
		q.h=6.71
		I.wall(q,10.36,"stone",3.6)
		if side>0:
			q.letters(Vector3(0,3.953,.002),"Security office",.178,3.8)
			q.plant(Vector3(3.57,0,.83),1.968)
		else:
			q.letters(Vector3(0,3.953,.002),"Visitor information",.178,4.146)
			q.plant(Vector3(-3.57,0,.83),2.05)
		for a in [-1,1]:
			q.spot(Vector3(a*1.18,5.3,1),Vector3(a*.96,2.4,.08),PEARL,5.6,5,27)
			q.box(Vector3(a*2.456,2.319,.064),Vector3(.044,3.169,.117),"brass")
		# Sidelights continue through the facade. Door leaves disappear behind their metal frames.
		b.box(Vector3(side*4.667,2.024,28.28),Vector3(4.668,4.048,.063),"glass",0,true)
		for k in 3:
			var x=side*(2.31+2.305*k)
			b.box(Vector3(x,2.032,28.232),Vector3(.126,4.064,.21),"bronze")
			b.box(Vector3(x,2.033,28.099),Vector3(.038,4.061,.068),"brass")
		for y in [.115,1.137,3.186]:
			b.box(Vector3(side*4.683,y,28.28),Vector3(4.64,.091 if y!=1.137 else .024,.102),"bronze")
		b.box(Vector3(side*4.526,3.33,18.0),Vector3(4.965,6.66,.36),"stone",0,true)
		for dx in [4.57,4.714,6.751]:
			b.box(Vector3(side*dx,3.33,18.19),Vector3(.041,6.67,.034),"bronze")
		b.box(Vector3(side*5.708,2.066,18.213),Vector3(1.806,2.608,.057),"plaster",0,false,.021)
		b.spot(Vector3(side*5.7,4.63,19.214),Vector3(side*5.7,1.764,18.138),WARM,4.227,4.68,28)
		for y in [.195,3.47]:
			b.box(Vector3(side*5.741,y,18.228),Vector3(1.921,.05,.188),"brass")
		b.letters(Vector3(side*5.7,2.56,18.242),"01" if side<0 else "02",.22,.802,"bronze")
		b.letters(Vector3(side*5.7,2.06,18.242),"Enter the circle" if side<0 else "Wait for green",.083,1.652,"sign",0,.127)
		b.letters(Vector3(side*5.7,1.77,18.242),"Stand in the centre" if side<0 else "Proceed to reception",.061,1.668,"sign",0,.103)
	b.box(Vector3(0,5.344,18),Vector3(4.097,2.654,.36),"stone",0,true)
	# A true 6.5 m brushed-metal ring set into the travertine wall.
	for row in [[3.431,.204,.116,"stone"],[3.309,.077,.287,"brass"],[3.225,.043,.297,"glow"],[3.134,.052,.271,"bronze"]]:
		b.ring(Vector3(0,2.847,18.175+row[2]),row[0],row[1],row[3],TURN)
	for s in [-1,1]:
		b.box(Vector3(s*2.033,2.016,18.1),Vector3(.118,4.032,.274),"bronze")
		b.box(Vector3(s*2.038,2.009,18.251),Vector3(.033,4.009,.044),"brass")
		# Floor-mounted presence sensors stand just outside the clear passage.
		b.box(Vector3(s*1.734,.038,18.866),Vector3(.356,.076,.42),"bronze",0,false,.03)
		b.box(Vector3(s*1.734,.358,18.866),Vector3(.177,.59,.205),"chrome",0,true,.054)
		b.box(Vector3(s*1.734,.626,18.866),Vector3(.241,.058,.3),"brass",0,false,.027)
		b.box(Vector3(s*1.734,1.19,18.866),Vector3(.232,1.185,.294),"bronze",0,true,.074)
		b.block(Vector3(s*1.734,1.795,18.883),Vector3(.225,.042,.338),"ink",Vector3(.398,0,0))
		for j in range(3):
			b.block(Vector3(s*1.734,1.802+j*.022,18.926-j*.049),Vector3(.101,.026,.012),"cyan",Vector3(.398,0,0))
	b.box(Vector3(0,4.082,18.191),Vector3(4.07,.127,.119),"bronze")
	b.letters(Vector3(0,4.751,18.181),"Security",.223,3.542)
	b.letters(Vector3(0,4.33,18.181),"Walk-through screening",.111,3.641,"sign",0,.125)
	b.logo(Vector3(0,5.413,18.234),.761)
	b.arc(Y*6.405+Z*23.125,2.83,3.239,.302,0,TAU,"stone")
	b.arc(Y*6.251+Z*23.125,2.964,3.08,.044,0,TAU,"glow")
	b.ring(Vector3(0,6.225,23.125),3.184,.035,"brass")
	for k in 12:b.downlight(polar(3.718,k*TAU/12,6.658)+Z*23.125,.129)
	b.light(Vector3(0,4.54,23.47),I.WARM,3.91,10)
	b.spot(Vector3(0,5.99,20.3),Vector3(0,4.92,18),PEARL,2.506,4,42)
	b.box(Vector3(0,4.143,13.79),Vector3(7.16,.218,8.41),"plaster",0,true)
	for s in [-1,1]:
		var g=b.group(Vector3(3.344*s,0,13.74),-s*PI*.5)
		g.box(Vector3(0,2.03,-.19),Vector3(8.46,4.07,.38),"stone",0,true)
		g.box(Vector3(0,2.013,.03),Vector3(8.2,1.94,.06),D.backed_glass(b,Color("849ca4")))
		for k in 6:g.box(Vector3(0,.236+k*.082,.049),Vector3(8.25,.051,.084),"stone")
		for y in [.096,.931,3.001,3.89]:g.box(Vector3(0,y,.05),Vector3(8.24,.044,.084),"glow" if y in [.931,3.89] else "bronze")
		for offset in [-1.884,1.884]:
			var inward=offset*s>0
			g.letters(Vector3(offset,2.189,.063),"01" if inward else "02",.217,.771,"ivory")
			g.box(Vector3(offset,1.957,.068),Vector3(1.672,.012,.011),"chrome")
			g.letters(Vector3(offset,1.734,.063),"Stand on the circle" if inward else "Wait for green",.081,2.605,"ivory")
		b.box(Vector3(s*2.563,1.97,9.75),Vector3(1.57,3.94,.25),"stone",0,true)
		b.box(Vector3(s*1.814,1.72,9.872),Vector3(.132,3.44,.132),"bronze")
		D.run(b,Vector3(s*D.ARRIVAL,0,sqrt(D.GUIDE*D.GUIDE-D.ARRIVAL*D.ARRIVAL)),Vector3(s*D.ARRIVAL,0,28.334),"brass")
	for z in [10.284,13.764,17.248]:
		var g=b.group(Vector3(0,0,z))
		D.surround(g,6.054,3.778,.701,.239,.301,"plaster",-.028,true)
		D.surround(g,6.02,3.761,.684,.023,.318,"chrome",-.011,true)
		g.box(Y*3.811,Vector3(3.516,.032,.356),"bronze")
		g.box(Y*3.76,Vector3(3.438,.028,.099),"glow")
		g.light(Y*3.11,PEARL,1.17,4.39)
	b.box(Vector3(0,3.634,9.75),Vector3(3.82,.671,.259),"navy",0,true)
	b.letters(Vector3(0,3.701,9.882),"Security scan",.068,2.512,"sign_light")
	D.circle(b,Z*13.764,1.179)
	for s in [-1,1]:b.box(Vector3(2.96*s,3.122,9.599),Vector3(.679,6.244,.16),"stone",0,true)
	b.box(Vector3(0,5.051,9.55),Vector3(6.1,2.519,.24),"stone",0,true)

func reception(b):
	b.cyl(Vector3(0,-.122,0),10.14,.244,"tile",true,128)
	b.cyl(Vector3(0,TOP+.08,0),10.16,.16,"plaster",true,128)
	# Four broad openings cut through a continuous drum.
	var edge=asin(.30)
	for section in 4:
		var a=section*PI/2.
		var start=a+edge
		var end=a+PI/2.-edge
		var mid=(start+end)*.5
		b.arc(Y*TOP*.5,10,10.31,TOP,start,end,"stone",true)
		for row in [[.066,9.88,.132,"bronze"],[1.095,9.92,.036,"brass"],[3.59,9.78,.18,"stone"],[3.5,9.765,.035,"goldlight"]]:
			b.arc(Y*row[0],row[1],10.01,row[2],start,end,row[3])
		for j in 12:
			b.arc(Y*(.192+.073*j),9.928,10.015,.041,start,end,"stone")
		for j in 9:
			var t=lerpf(start,end,(j+.5)/9)
			b.box(polar(9.993,t,2.289),Vector3(.009,2.353,.016),"#ac9677",t)
		# Tangent display bays with fluted pilasters.
		var g=b.group(polar(9.515,mid),mid+PI)
		g.box(Vector3(0,1.803,-.077),Vector3(5.19,3.5,.268),"oak")
		g.box(Vector3(0,1.989,.088),Vector3(4.817,2.632,.14),"plaster")
		g.box(Vector3(0,.544,.171),Vector3(5.02,1.015,.326),"oak",0,true,.033)
		g.box(Vector3(0,.156,.335),Vector3(5.018,.137,.029),"veneer")
		for k in range(-2,3):g.box(Vector3(k*.956,.589,.336),Vector3(.009,.665,.012),"bronze")
		g.box(Vector3(0,1.045,.208),Vector3(5.122,.101,.49),"tile",0,false,.034)
		g.box(Vector3(0,.936,.341),Vector3(4.991,.017,.022),"goldlight")
		var text=["East wing","Directory","Collections","West wing"][section]
		g.letters(Vector3(0,3.042,.16),text,.104,3.411)
		if section in [1,2]:
			if section==1:
				g.panel(Vector3(0,2.031,.17),2.778,1.563,0,3)
				g.flowers(Vector3(1.839,1.101,.26))
			else:
				g.books(Vector3(-.701,1.097,.339),3.088,1.714)
				g.panel(Vector3(1.531,2.025,.17),1.115,.721)
				g.block(Vector3(1.531,1.243,.361),Vector3(.847,.042,.262),"chrome",Vector3(.371,0,0))
		else:
			g.art(Vector3(0,2.04,.17),3.82,1.532,0,2 if section==0 else 1)
		for s in [-1,1]:
			g.box(Vector3(2.526*s,1.756,.226),Vector3(.134,3.512,.344),"bronze")
			g.box(Vector3(2.526*s,1.741,.403),Vector3(.025,3.241,.023),"goldlight")
			if s==1:g.plant(Vector3(3.173*s,0,.733),1.6)
		for j in [-1,0,1]:
			g.downlight(Vector3(j*1.733,3.5,.321))
			g.spot(Vector3(j*1.733,3.408,.9),Vector3(j*1.733,1.71,.121),PEARL,1.57,3.11,29)
		var port=b.group(polar(9.539,a),PI+a)
		port.box(Vector3(0,4.917,0),Vector3(6.07,2.652,.185),"stone",0,true)
		for s in [-1,1]:
			port.box(Vector3(2.987*s,1.773,0),Vector3(.141,3.611,.364),"bronze")
			port.box(Vector3(2.922*s,1.773,.193),Vector3(.04,3.551,.025),"goldlight")
		port.box(Vector3(0,3.571,.157),Vector3(6.07,.112,.242),"brass")
		if section!=2:
			port.letters(Vector3(0,4.426,.093),["Circle entrance","East wing","","West wing"][section],.197,5.096)
		else:
			for k in 9:
				for s in [-1,1]:
					port.box(Vector3(2.015*s,4.019+k*.155,.293),Vector3(2.064,.047,.094),"oak")
			port.seal(Vector3(0,4.764,.076),1.831,"oam")
			port.letters(Vector3(0,3.905,.093),"Grand atrium",.139,3.542)
			port.spot(Vector3(0,5.711,1.893),Vector3(0,4.618,.56),PEARL,1.49,2.8,29)
	b.arc(Y*5.891,8.588,10.06,.657,0,TAU,"stone")
	b.arc(Y*5.569,8.596,8.729,.053,0,TAU,"glow")
	b.arc(Y*5.525,8.571,8.758,.024,0,TAU,"brass")
	b.arc(Y*5.464,8.448,8.761,.068,0,TAU,"ivory")
	b.arc(Y*3.648,9.27,10.038,.173,0,TAU,"stone")
	b.arc(Y*3.544,9.284,9.356,.048,0,TAU,"brass")
	for j in 36:
		var a=j*TAU/36
		b.downlight(polar(7.991,a,TOP),.112)
		if j%3==0:b.light(polar(7.24,a,4.312),PEARL,1.603,5.873)
	for i in 2:
		b.arc(Y*(6.051-i*.092),4.64-.246*i,4.741-.246*i,.231,0,TAU,"stone" if i==0 else "glow")
	b.cyl(Y*6.169,4.52,.079,"!c7bfb1",false,96)
	for i in 16:
		var v=polar(1,i*PI/8.)
		b.beam(v*2.646+Y*6.111,v*4.348+Y*6.111,.012,"brass")
	for i in 4:
		var a=i*PI/2+PI/4
		b.beam(polar(2.62,a,6.193),polar(2.62,a,4.663),.016,"chrome")
	b.arc(Y*4.651,2.417,2.759,.222,0,TAU,"brass")
	b.arc(Y*4.538,2.461,2.708,.036,0,TAU,"glow")
	b.ring(Y*4.486,2.396,.018,"brass")
	b.light(Y*3.581,PEARL,3.452,7.6)
	D.circle(b,Vector3.ZERO,D.GUIDE)
	D.circle(b,Vector3.ZERO,3.547)
	for s in [-1,1]:
		var foot=sqrt(D.GUIDE*D.GUIDE-D.LANE*D.LANE)
		for k in [-1,1]:D.run(b,Vector3(s*foot,0,k*D.LANE),Vector3(s*9.503,0,k*D.LANE),"brass")
		D.run(b,Vector3(s*D.LANE,0,-foot),Vector3(s*D.LANE,0,-9.829),"brass")
	b.cyl(Y*.009,3.45,.013,"ivory",false,112)
	for i in 16: b.cyl(polar(3.054,i*PI/8,.023),.115,.015,"glow",false,24)
	# Illuminated horseshoe desk, rear opening and two staff stations.
	b.arc(Y*.104,1.33,2.126,.18,-2.707,2.707,"bronze")
	b.arc(Y*.542,1.311,2.182,.879,-2.704,2.704,"plaster",true)
	b.arc(Y*.205,2.179,2.198,.063,-2.704,2.704,"glow")
	b.arc(Y*.951,1.206,2.255,.099,-2.712,2.712,"brass")
	b.arc(Y*1.029,1.16,2.301,.102,-2.712,2.712,"tile")
	b.arc(Y*.895,2.162,2.198,.028,-2.693,2.693,"glow")
	for s in [-1,1]:
		for k in 13:
			b.arc(Y*(.222+k*.053),2.183,2.216,.042,.976*s,2.698*s,"veneer")
		var a=s*.578
		b.monitor(polar(1.671,a,1.085),a+PI,0)
		b.chair(polar(.875,a,0),a,"leather")
		b.light(polar(2.449,s*.579,.953),WARM,.336,1.459)
	b.flowers(Vector3(-1.516,1.086,1.146))
	b.letters(Vector3(0,1.191,2.104),"Reception",.057,.867)
	b.box(Vector3(0,1.182,2.058),Vector3(.989,.204,.091),"ivory",0,false,.03)
	b.box(Vector3(0,1.097,2.058),Vector3(1.016,.039,.158),"bronze",0,false,.009)
	b.light(Vector3(0,.431,2.752),Color(1,.958,.845),.346,2.355)

func _vault(b,z:float,span:float,depth:float,finish,band=.11):
	# Continuous soffits terminate against the column faces, including the gallery side.
	var spring=9.077
	var r=1.984 if depth>3 else (1.688 if depth>.5 else 1.801)
	var reach=6.813
	for s in [-1,1]:
		var g=D.face(b,Vector3(s*reach,spring,z))
		g.arc(Vector3.ZERO,r,r+band,depth,0,s*PI*.5,finish)
	b.box(Vector3(0,spring+r+band*.5,z),Vector3(2*reach,band,depth),finish)

func _pier(b,x:float,z:float):
	# A single folded metal liner runs from the foot of each pier into the rolled ceiling.
	var g=b.group(Vector3(x,0,z))
	var s=signf(x)
	g.box(Y*4.54,Vector3(.868,9.08,1.061),"stone",0,true,.113)
	g.box(Y*.084,Vector3(.917,.164,1.118),"bronze",0,false,.046)
	g.shade(Vector3.ZERO,1.274,1.487)
	for t in [-1,1]:
		var edge=g.group(Z*t*.515,PI if t<0 else 0.0)
		edge.box(Y*4.598,Vector3(.213,8.846,.066),"bronze",0,false,.023)
		edge.box(Y*4.599+Z*.036,Vector3(.132,8.823,.047),"brass",0,false,.021)
		edge.box(Y*4.599+Z*.065,Vector3(.036,8.764,.017),"!fff0d5")
		for k in [-1,1]:
			edge.box(Vector3(k*.284,4.613,.017),Vector3(.019,8.952,.028),"chrome")
	g.box(Vector3(s*.426,4.609,0),Vector3(.047,8.955,.566),"ivory",0,false,.017)
	g.box(Vector3(s*.451,4.589,0),Vector3(.019,8.912,.028),"brass")
	# No dropped beams or caps at eye height on the upper walk.
	g.box(Y*10.206,Vector3(.887,2.263,1.065),"stone",0,false,.045)
	var turn=D.face(b,Vector3(s*10.505,9.077,z))
	turn.arc(Vector3.ZERO,1.137,1.424,.902,0,-s*PI*.5,"stone")
	turn.arc(-Y*.077,1.096,1.133,.217,0,-s*PI*.5,"brass")
	b.box(Vector3(s*12.263,10.3575,z),Vector3(3.521,.284,.902),"stone")
	b.box(Vector3(s*12.263,10.1915,z+.077),Vector3(3.521,.038,.217),"brass")

func _lantern(b,z:float):
	var g=b.group(Vector3(0,0,z))
	g.cyl(Y*11.047,3.138,.166,"stone",false,96)
	g.cyl(Y*10.948,2.759,.037,"ivory",false,96)
	g.arc(Y*10.961,2.681,2.756,.088,0,TAU,"glow")
	g.ring(Y*10.951,2.969,.026,"brass")
	for k in 4:
		var a=(k+.5)*TAU/4
		g.beam(polar(1.984,a,10.937),polar(1.984,a,9.628),.013,"chrome")
	g.arc(Y*9.557,1.848,2.096,.21,0,TAU,"brass")
	g.arc(Y*9.434,1.881,2.046,.052,0,TAU,"glow")
	g.ring(Y*9.419,1.85,.019,"chrome")
	g.light(Y*8.642,Color(1,.932,.837),4.06,11.16)
	g.light(Y*3.741,PEARL,1.539,5.396)

func _spandrel(b,w:float,r:float):
	# The limestone between the curved liner and the squared-off masonry is
	# a solid return all the way to the glazing pocket, including the sill.
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const B=preload("res://build.gd")
	var cut=r+.289
	var forward=Z*.311
	var behind=-Z*.299
	for sx in [-1.,1.]:
		for sy in [-1.,1.]:
			var centre=Vector3(sx*(w*.5-.376-r),9.879-r if sy>0 else 1.017+r,0)
			var corner=Vector3(sx*(r+.434),sy*(r+.407),0)
			for k in 16:
				var t=k*PI/32.
				var u=(k+1)*PI/32.
				var a=Vector3(sx*sin(t),sy*cos(t),0)
				var d=Vector3(sx*sin(u),sy*cos(u),0)
				var inner=centre+a*cut
				var edge=centre+d*cut
				var outer=centre+corner/maxf(absf(a.x),absf(a.y))*a.abs()
				var next=centre+corner/maxf(absf(d.x),absf(d.y))*d.abs()
				B._quad(mesh,inner+forward,edge+forward,next+forward,outer+forward,Z,Z)
				B._quad(mesh,inner+behind,edge+behind,next+behind,outer+behind,-Z,-Z)
				B._quad(mesh,inner+forward,inner+behind,edge+behind,edge+forward,-a,-d)
	mesh.index()
	b._place(mesh.commit(),"stone",Basis.IDENTITY,Vector3.ZERO)

func _window_bay(b):
	# The north wall is the only external elevation on this double-height room.
	var back=b.group(Vector3(0,0,-36.63))
	back.quad(Y*5.71-Z*.309,28.11,11.42,Rail.glass(b,Color(.84,.939,1.,.065)))
	back.collider(Y*5.71-Z*.05,Vector3(28.11,11.42,.538))
	back.box(Y*.337,Vector3(28.16,.674,.923),"stone",0,true)
	back.box(Y*10.821,Vector3(28.16,1.197,.927),"stone",0,true)
	for s in [-1,1]:
		for k in [8.5,13.91]:
			back.box(Vector3(s*k,5.606,0),Vector3(.943,11.212,.922),"stone",0,true,.064)
			back.box(Vector3(s*k,5.577,.479),Vector3(.061,9.996,.058),"bronze")
			back.spot(Vector3(s*k,9.48,2.517),Vector3(s*k,4.719,.439),WARM,5.33,8.49,22)
	for spec in [[0.,16.121,1.324,9],[11.205,4.521,.774,3],[-11.205,4.521,.774,3]]:
		var bay=back.group(Vector3(spec[0],0,0))
		var w=spec[1]
		var r=spec[2]
		var n=spec[3]
		_spandrel(bay,w,r)
		for row in [[0.0,.142,.633,.01,"bronze"],[.142,.036,.126,.269,"brass"],[.178,.165,.553,.123,"stone"],[.342,.037,.111,.378,"!fce3bc"]]:
			var t=row[0]
			D.surround(bay.group(Z*row[3]),w-.752+2*t,9.879+t,r+t,row[1],row[2],row[4],1.017-t,true)
		for j in range(1,n):
			var x=w*(float(j)/n-.5)
			var heavy=j%3==0 or n==3
			bay.box(Vector3(x,5.433,-.174),Vector3(.089 if heavy else .041,9.622,.161),"bronze")
			if heavy:bay.box(Vector3(x,5.433,-.076),Vector3(.044,9.619,.049),"chrome")
		for yy in [3.431,6.412,8.912]:
			bay.box(Y*yy-Z*.191,Vector3(w,.056,.113),"bronze")
		bay.box(Y*.789+Z*.427,Vector3(w-.06,.117,.291),"ivory",0,false,.041)
		bay.box(Y*.758+Z*.579,Vector3(w-.06,.027,.037),"brass")

func _above_stairs(b,s:float):
	# A softly raked wash across solid party walls. Slim flutes continue the
	# datum used in reception without cutting fictitious windows over offices.
	var band=b.group(Vector3(0,F+.273,.023))
	band.box(Y*3.205,Vector3(26.703,.788,.071),"ivory")
	band.box(Y*2.826+Z*.047,Vector3(26.714,.061,.092),"bronze")
	band.box(Y*2.779+Z*.059,Vector3(26.717,.033,.088),"goldlight")
	for k in range(-1,3):
		var x=s*(6.383-k*6.838)
		band.box(Vector3(x,1.385,.02),Vector3(.233,2.77,.141),"stone",0,false,.034)
		band.box(Vector3(x,1.385,.096),Vector3(.035,2.74,.02),"brass")
	for i in range(4):
		var xi=s*(9.783-i*6.838)
		band.spot(Vector3(xi,3.372,.894),Vector3(xi,1.291,.033),PEARL,2.48,4.01,32)
		for k in range(8):
			band.box(Vector3(xi,.138+.076*k,.019),Vector3(6.644,.044,.079),"stone",0,false,.008)
		if i in [0,2]:
			band.box(Vector3(xi,1.615,.043),Vector3(.094,1.352,.068),"bronze",0,false,.032)
			band.box(Vector3(xi,1.615,.079),Vector3(.031,1.242,.049),"goldlight",0,false,.014)

func atrium(b):
	_gallery_return(b)
	b.box(Vector3(0,-.124,-23.265),Vector3(28.13,.24,27.47),"tile",0,true)
	b.box(Vector3(0,11.471,-23.287),Vector3(28.22,.226,27.51),"plaster",0,true)
	for s in [-1,1]:
		b.box(Vector3(s*8.5,5.69,-9.912),Vector3(11.01,11.38,.258),"stone",0,true)
		b.box(Vector3(s*2.927,1.774,-9.807),Vector3(.16,3.54,.721),"chrome",0,true)
		b.box(Vector3(s*3.012,7.486,-9.868),Vector3(.616,7.756,.305),"stone",0,true)
		b.box(Vector3(s*1.404,5.027,-9.87),Vector3(2.82,2.94,.291),"stone",0,true)
		if s==1:b.box(Vector3(0,10.645,-9.87),Vector3(5.692,2.04,.291),"stone",0,true)
		b.box(Vector3(s*2.811,F+2.32,-6.439),Vector3(.215,4.66,6.592),"stone",0,true)
		D.run(b,Vector3(s*D.LANE,F,-3.12),Vector3(s*D.LANE,F,-10.635))
		var u=b.group(Vector3(14*s,0,-23.489),-s*PI*.5)
		if s==-1:
			I.wall(u,27.04,"stone",6,6.211)
			u.letters(Vector3(6.211,3.974,.004),"Bookshop",.211,4.43)
			u.box(Vector3(6.211,-.098,-.138),Vector3(6,.188,.325),"tile",0,true)
		else:
			I.wall(u,27.04,"stone",6.,6.599)
			u.box(Vector3(6.599,-.098,-.138),Vector3(6,.188,.325),"tile",0,true)
			u.letters(Vector3(6.599,3.974,.004),"Atrium café",.211,4.43)
		_above_stairs(u,s)
		for i in 4:
			var z=-13.706-i*6.838
			var x=s*8.937
			_pier(b,x,z)
			b.spot(Vector3(x-s*1.596,8.395,z),Vector3(x,3.691,z),WARM,5.813,8,24)
			b.spot(Vector3(x-s*.843,.187,z+.839),Vector3(x,4.112,z),WARM,2.106,5.759,21)
		b.box(Vector3(s*11.617,10.512,-23.287),Vector3(4.989,.292,27.51),"plaster",0,false,.077)
		b.box(Vector3(s*13.508,10.322,-23.287),Vector3(.071,.059,27.51),"glow")
		b.box(Vector3(s*8.945,10.258,-23.287),Vector3(.873,2.363,27.51),"stone")
		for i in 6:
			b.downlight(Vector3(s*11.748,10.367,-11.962-i*4.4),.126)
		# The upper landing and both flights have the same broad sightline across the rotunda.
		b.box(Vector3(s*11.182,F-.174,-17.201),Vector3(5.616,.348,6.412),"tile",0,true)
		b.box(Vector3(s*8.396,F-.193,-17.144),Vector3(.113,.283,6.49),"bronze")
		b.box(Vector3(s*8.396,F-.318,-17.144),Vector3(.119,.043,6.49),"glow")
		Rail.run(b,Vector3(s*8.399,F,-14.014),Vector3(s*8.399,F,-20.389),"bronze",false,false,true)
		Rail.run(b,Vector3(s*12.874,F,-20.389),Vector3(s*14,F,-20.389),"bronze",false,false,true)
		Rail.run(b,Vector3(s*8.399,F,-20.389),Vector3(s*9.122,F,-20.389),"bronze",false,false,false)
		var total=10.83
		var x=s*10.998
		for j in 37:
			var y=F*(j+1)/37.0
			var z=-31.219+total*(j+.5)/37.0
			b.box(Vector3(x,y-.175,z),Vector3(3.776,.35,total/37+.003),"stone")
			b.box(Vector3(x,y-.022,z-total/74.0),Vector3(3.749,.033,.024),"bronze")
			if j%2==0:b.box(Vector3(x,y-.067,z-.154),Vector3(3.564,.019,.021),"glow")
		var a=atan2(F,total)
		b.block(Vector3(x,F*.5-.245,-25.803),Vector3(3.74,.256,sqrt(total*total+F*F)),"plaster",Vector3(-a,0,0))
		b.collider(Vector3(x,F*.5-.08,-25.803),Vector3(3.781,.156,sqrt(total*total+F*F)),Vector3(-a,0,0))
		for k in [-1,1]:
			var dx=x+k*1.876
			Rail.run(b,Vector3(dx,0,-31.219),Vector3(dx,F,-20.389),"bronze",true)
			b.beam(Vector3(dx,.03,-31.219),Vector3(dx,F+.03,-20.389),.049,"bronze")
		for j in range(1,10):
			var height=F*j*.553/total-.271
			b.box(Vector3(x,height/2,-31.219+(j+.5)*.553),Vector3(3.677,height,.555),"stone",0,true)
		b.box(Vector3(x,1.471,-25.691),Vector3(3.691,2.942,.127),"stone",0,true)
		b.box(Vector3(x,.126,-25.598),Vector3(3.72,.254,.138),"bronze")
		b.box(Vector3(x,2.739,-25.598),Vector3(3.72,.046,.138),"glow")
		b.plant(Vector3(x,0,-24.828),1.966)
		for z in [-17.071,-25.681]:
			var set=b.group(Vector3(5.691*s,0,z),-s*PI/2)
			set.box(Vector3(0,.002,0),Vector3(5.667,.012,4.751),"carpet",0,false,.005)
			for k in [-1,1]:
				set.sofa(Vector3(k*1.954,0,0),3.44,-k*PI*.5)
			set.sofa(Vector3(0,0,-1.778),2.693)
			set.shade(Vector3(0,0,.22),1.234,1.234)
			set.cyl(Vector3(0,.222,.22),.479,.419,"veneer",true,36,.274)
			set.cyl(Vector3(0,.448,.22),.788,.071,"ivory",false,48)
			set.ring(Vector3(0,.433,.22),.782,.019,"bronze")
			if z<-20:
				set.flowers(Vector3(0,.486,.22))
			else:
				for j in 3:
					set.box(Vector3(-.119+j*.052,.517+.045*j,.171),Vector3(.342,.043,.242),["leather","ivory","teal"][j],.173*j,false,.009)
			if z<-20:set.plant(Vector3(2.411,0,-1.947),1.675)
			set.light(Vector3(0,3.569,.034),PEARL,2.026,7.495)
		b.light(Vector3(s*10.875,3.417,-16.219),PEARL,2.35,7)
		b.light(Vector3(s*9.949,7.491,-26.518),PEARL,3.588,9.679)
		b.light(Vector3(s*5.726,7.891,-34.19),I.COOL,4.265,11.349)
		D.run(b,Vector3(s*D.LANE,0,-9.829),Vector3(s*D.LANE,0,-32.436+sqrt(3.113*3.113-D.LANE*D.LANE)),"brass")
	D.circle(b,Z*(-32.436),3.113)
	b.box(Vector3(0,F-.097,-6.57),Vector3(5.476,.194,7.172),"tile",0,true)
	b.box(Vector3(0,F+4.49,-6.388),Vector3(5.617,.115,6.569),"plaster",0,true)
	_link(b)
	b.box(Vector3(0,F-.192,-11.875),Vector3(27.997,.384,4.26),"tile",0,true)
	b.box(Vector3(0,F-.214,-14.02),Vector3(16.836,.319,.065),"stone")
	b.box(Vector3(0,F-.331,-14.062),Vector3(16.831,.036,.04),"glow")
	Rail.run(b,Vector3(-8.399,F,-14.014),Vector3(8.399,F,-14.014))
	b.light(Vector3(0,3.804,-12.357),PEARL,2.441,7)
	b.light(Vector3(0,F+3.442,-12.655),PEARL,3.417,8.889)
	_window_bay(b)
	preload("res://rooms/spring.gd").build(b.group(Vector3(0,0,-32.436)))
	_vault(b,-23.476,18,26.877,"plaster",.183)
	for j in 4:
		var z=-13.706-j*6.838
		_vault(b,z,18,.937,"stone",.421)
		for s in [-1,1]:
			_vault(b,z+s*.501,18,.049,"goldlight",.341)
			_vault(b,z+s*.581,18,.053,"bronze",.233)
			b.box(Vector3(s*6.036,10.821,z),Vector3(.477,.177,.969),"oak",0,false,.052)
		for k in range(-3,4):
			b.downlight(Vector3(k*1.474,10.764,z),.106)
	for s in [-1,1]:
		b.box(Vector3(s*5.647,10.991,-23.522),Vector3(.412,.279,26.588),"stone",0,false,.072)
		b.box(Vector3(s*5.416,10.961,-23.522),Vector3(.051,.174,26.528),"glow")
		b.box(Vector3(s*5.819,10.841,-23.522),Vector3(.046,.042,26.508),"veneer")
	for j in 3:_lantern(b,-17.116-j*6.838)

# Short gallery between the atrium's vault and the working floor. The two
# reveals use the same section and share a continuous rolled ceiling.
func _link(b):
	var g=b.group(Vector3(0,F,-6.449))
	for s in [-1.,1.]:
		var side=g.group(X*2.697*s,-s*PI*.5)
		side.box(Vector3(0,.464,.025),Vector3(6.61,.918,.082),"stone")
		side.box(Vector3(0,.094,.079),Vector3(6.61,.181,.028),"bronze")
		for j in 6:side.box(Vector3(0,.251+j*.102,.084),Vector3(6.61,.043,.044),"ivory")
		side.box(Vector3(0,.882,.082),Vector3(6.603,.038,.087),"brass")
		side.box(Vector3(0,.923,.066),Vector3(6.603,.034,.053),"glow")
		side.box(Vector3(0,.977,.084),Vector3(6.603,.073,.112),"ivory",0,false,.012)
		for j in [-1.,1.]:
			side.box(Vector3(j*1.869,1.978,.013),Vector3(.023,1.937,.043),"bronze")
		# Satin directory, flush to a shallow bronze shadow line.
		side.box(Vector3(0,2.017,.03),Vector3(3.018,1.492,.081),"bronze",0,false,.039)
		side.box(Vector3(0,2.017,.075),Vector3(2.986,1.455,.063),"ivory",0,false,.03)
		side.letters(Vector3(-s*.956,2.029,.107),"1",.646,.539,"bronze")
		side.box(Vector3(-s*.639,2.017,.111),Vector3(.014,.981,.011),"brass")
		side.letters(Vector3(s*.344,2.324,.107),"East wing" if s>0 else "West wing",.121,1.524,"sign",0.,.228)
		side.box(Vector3(s*.344,2.114,.111),Vector3(1.493,.011,.013),"brass")
		var labels=["Public affairs","Offices"] if s>0 else ["Meeting rooms","Staff training"]
		for j in 2:side.letters(Vector3(s*.344,1.926-j*.248,.107),labels[j],.078,1.583,"sign")
		side.spot(Vector3(0,3.458,1.22),Vector3(0,2.021,.03),PEARL,1.01,2.89,38.)
		var c=D.face(g,Vector3(s*2.036,2.91,0))
		c.arc(Vector3.ZERO,.641,.822,6.603,0.,s*PI*.5,"ivory")
		g.box(Vector3(s*1.842,3.601,0),Vector3(.406,.101,6.588),"ivory")
		g.box(Vector3(s*1.618,3.577,0),Vector3(.062,.081,6.57),"bronze")
		g.box(Vector3(s*1.56,3.587,0),Vector3(.071,.034,6.576),"goldlight")
		g.box(Vector3(s*1.447,3.731,0),Vector3(.17,.334,6.575),"stone")
		g.box(Vector3(s*1.313,3.812,0),Vector3(.123,.161,6.563),"glow")
	g.box(Y*3.919,Vector3(2.782,.193,6.619),"ivory")
	for z in [-3.176,3.176]:
		var end=g.group(Z*z)
		D.surround(end,5.071,3.218,.441,.206,.247,"ivory")
		D.surround(end,5.057,3.211,.434,.026,.255,"brass")
		end.box(Y*3.729,Vector3(5.253,.695,.199),"ivory")
		end.box(Y*3.491,Vector3(4.35,.055,.214),"bronze")
	for z in [-1.845,0.,1.845]:
		for side in [-1,1]:g.downlight(Vector3(side*.662,3.821,z),.084)
		g.light(Vector3(0,3.045,z),PEARL,.874,4.671)

func _gallery_return(b):
	var g=b.group(Vector3(0,0,-10.096),PI)
	var leaf=g.group(Z*.083)
	D.surround(leaf,5.811,3.64,.344,.178,.251,"bronze")
	D.surround(leaf.group(Z*.052),6.207,3.838,.542,.027,.221,"goldlight")
	D.surround(leaf.group(Z*.027),6.292,3.881,.585,.173,.211,"stone")
	g.letters(Vector3(0,4.684,-.08),"Reception",.213,4.312)
	var upper=g.group(Y*F+Z*.056)
	D.surround(upper,5.368,3.121,.306,.154,.223,"bronze")
	D.surround(upper,5.68,3.277,.462,.034,.219,"glow")
	upper.box(Y*3.79-Z*.052,Vector3(5.321,.774,.193),"ivory",0,false,.059)
	upper.box(Y*3.428+Z*.061,Vector3(4.943,.017,.028),"brass")
	upper.letters(Y*3.803+Z*.046,"Gallery and training",.163,4.49,"sign",0.,.212)
	for i in [-1,1]:
		upper.spot(Vector3(i*1.477,4.124,1.682),Vector3(i*1.391,3.79,.054),PEARL,.813,3.14,42.)
	for s in [-1,1]:
		var niche=g.group(X*5.827*s)
		niche.box(Y*2.834,Vector3(4.282,5.659,.193),"ivory",0,false,.084)
		niche.box(Y*.531+Z*.121,Vector3(4.29,1.02,.272),"stone",0,false,.036)
		niche.box(Y*1.059+Z*.211,Vector3(4.383,.071,.466),"bronze",0,false,.024)
		niche.art(Y*2.872+Z*.111,3.496,1.826,0,4 if s<0 else 3)
		for k in [-1,1]:
			niche.box(Vector3(2.165*k,2.904,.128),Vector3(.052,5.793,.081),"brass")
			niche.spot(Vector3(k*.988,5.916,1.256),Vector3(k*.853,2.676,.12),WARM,3.914,5.991,26)
		for j in 9:
			niche.box(Vector3(0,.166+j*.078,.251),Vector3(4.081,.037,.041),"ivory")
		for j in 3:
			upper.box(Vector3((3.518+j*1.461)*s,2.187,.006),Vector3(.017,4.187,.029),"bronze")
	for j in range(-3,4):g.downlight(Vector3(j*2.268,F-.387,2.129),.107)
	for j in range(-1,2):g.spot(Vector3(j*1.749,F-.579,1.118),Vector3(j*1.697,4.278,.073),WARM,1.442,3.794,33)
