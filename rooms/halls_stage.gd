extends "res://rooms/halls_backstage.gd"
## The proscenium is a swept stepped casting with two radiused corners.
## The inner and outer edge are both returned, including on the wing side.
const PORT:=21.26
const HEAD:=19.836
const DEPTH:=-29.354
const BEND:=2.147
const WIDTH:=P.STAIR_WIDTH
const BUILD=preload("res://build.gd")


func _panorama(b):
	var centre:=Vector3(0,LED_Y,LED_Z)
	screen=ShaderMaterial.new()
	screen.shader=PRESENT
	live=screen.duplicate()
	live.set_shader_parameter("display_aspect",16./9.)
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 112:
		var u0:=float(j)/112.0
		var u1:=float(j+1)/112.0
		for uv in [Vector2(u0,0),Vector2(u1,0),Vector2(u1,1),Vector2(u0,0),Vector2(u1,1),Vector2(u0,1)]:
			var a:=lerpf(PI+SPAN,PI-SPAN,uv.x)
			var normal:=-_circle(1,a)
			surface.set_normal(normal)
			surface.set_uv(uv)
			surface.add_vertex(-normal*LED_R+Vector3(0,(.5-uv.y)*LED_H,0))
	surface.index()
	b._place(surface.commit(),screen,Basis.IDENTITY,centre)
	b.root.terminals.append([b.xf*Transform3D(Basis.IDENTITY,centre-Vector3.BACK*LED_R),3,"panorama",Vector2(2*SPAN*LED_R,LED_H),screen])
	var start:=PI-SPAN
	var end:=PI+SPAN
	b.arc(centre,LED_R+.018,LED_R+.327,LED_H+.159,start-.001,end+.001,finish_set[MASK],true)
	b.arc(Vector3(0,1.211,LED_Z),LED_R-.082,LED_R+.416,.387,start-.001,end+.001,finish_set[MASK],true)
	# Carry the sightblock all the way to the raised bridge level.
	var mask_bottom:=LED_Y+LED_H*.5-.104
	var mask_top:=HEAD+1.226
	b.arc(Vector3(0,(mask_bottom+mask_top)*.5,LED_Z),LED_R+.148,LED_R+.281,mask_top-mask_bottom,start-.04,end+.04,finish_set[MASK])
	b.box(Vector3(0,HEAD+.239,-45.623),Vector3(43.12,.584,3.382),finish_set[MASK])
	b.box(Vector3(0,HEAD-3.149,-47.106),Vector3(44.021,7.143,.375),finish_set[MASK])
	for s:float in LEFT_RIGHT:
		b.arc(centre+Vector3(0,s*(LED_H*.5+.026),0),LED_R-.026,LED_R+.066,.053,start,end,finish_set[MASK])
		var g=b.group(Vector3(0,0,LED_Z)+_circle(LED_R,PI+s*SPAN),s*SPAN)
		g.box(Vector3(-s*1.372,10.132,-.107),Vector3(2.742,20.21,.157),finish_set[MASK],0,true)
		g.box(Vector3(-s*.028,7.434,.029),Vector3(.056,12.127,.087),finish_set[DARK_GOLD],0,true)
		for j in 9:
			g.cyl(Vector3(-s*(.225+.307*j),8.197,.017+.036*sin(j*2.7)),.172,16.376,finish_set[MASK],false,16)


func _proscenium(b):
	var frames:=[]
	for s:float in [1.,-1.]:
		var spine:=Vector3(s*(PORT-BEND),HEAD-BEND,DEPTH)
		var lower:=Transform3D(Basis(Vector3.RIGHT*s,Vector3.BACK,Vector3.UP*s),Vector3(s*PORT,.02,DEPTH))
		if s==1.:frames.append(lower)
		for j in 37:
			var t:=HALF*(j/36. if s==1. else 1.-j/36.)
			var dir:=Vector3(s*cos(t),sin(t),0)
			var n:=-dir.cross(Vector3.BACK)
			var p:=spine+dir*BEND
			frames.append(Transform3D(Basis(dir,Vector3.BACK,n),p))
			if j>0:
				var o:Vector3=frames[-2].origin
				var edge:=Vector3(s*PORT,HEAD,DEPTH)
				var h:=Vector3(0,0,.035)
				_face(finish_set[STONE],o-h,edge-h,p-h,p-h,Vector3.BACK)
		if s<0.:frames.append(lower)
	_profile(frames,[
		[0.,-.595,MASK],[0.,-.212,DARK_GOLD],[.052,-.213,SATIN],[.064,-.138,BONE],
		[.089,.034,GRAZE],[.117,.169,SATIN],[.157,.189,SATIN],[.216,.189,TAPE],
		[.231,.146,GRAZE],[.44,.146,DARK_GOLD],[.452,.182,STONE],[.474,.245,STONE],
		[.527,.285,STONE],[.606,.296,STONE],[.739,.296,DARK_GOLD],[.762,.274,DARK_GOLD],
		[.762,.207,STONE],[.927,.208,STONE],[.948,.311,STONE],[.991,.373,STONE],
		[1.05,.404,STONE],[1.32,.404,STONE],[1.358,.375,DARK_GOLD],[1.376,.308,STONE],
		[1.541,.308,STONE],[1.551,.414,STONE],[1.615,.461,STONE],[1.725,.474,STONE],
		[1.969,.474,STONE],[2.031,.442,STONE],[2.065,.398,STONE],[2.087,.212,STONE],
		[2.092,-.175,MASK],[2.092,-.591,MASK]])
	# The limestone above the head and the wide returns on either side
	# project past the back of the casting. No daylight in the spandrels.
	b.box(Vector3(0,HEAD+6.012,DEPTH-.312),Vector3(2.*PORT,12.024,.557),finish_set[STONE])
	b.box(Vector3(0,HEAD+.119,-37.212),Vector3(43.28,.366,14.71),finish_set[MASK])
	for s:float in LEFT_RIGHT:
		var side=b.group(Vector3((PORT+4.675)*s,0,DEPTH-.035))
		side.box(Vector3(0,13.274,-.283),Vector3(9.35,26.54,.564),finish_set[STONE],0,true)
		side.box(Vector3(-4.559*s,7.31,-.297),Vector3(.286,14.59,.703),finish_set[MASK],0,true)
		# A floor-to-grid line array concealed behind a burnished fret.
		var g=side.group(Vector3(-1.15*s,7.836,.008))
		g.box(Vector3(0,0,.018),Vector3(1.115,7.903,.043),finish_set[DARK_GOLD])
		g.box(Vector3(0,0,.054),Vector3(.961,7.741,.057),finish_set[FRET])
		for hand:float in LEFT_RIGHT:
			g.box(Vector3(.538*hand,0,.061),Vector3(.046,7.886,.066),finish_set[SATIN])
			g.box(Vector3(0,3.927*hand,.061),Vector3(1.072,.054,.066),finish_set[SATIN])
		for i in 6:g.box(Vector3(0,(i-2.5)*1.11,.079),Vector3(.973,.023,.037),finish_set[DARK_GOLD])
		b.box(Vector3(s*21.386,2.551,-29.846),Vector3(.291,2.79,.311),finish_set[MASK],0,true)
	# Two hidden electric bridges. Their focus motors move with the desk.
	for j in 2:
		var z:float=-30.739-j*4.267
		b.box(Vector3(0,HEAD-.218,z),Vector3(42.609,.248,.942),finish_set[CHANNEL])
		for i in 8:
			var x:float=(i-3.5)*4.794
			actual_circuit.append([Vector3(x,HEAD-.285,z),Vector3.DOWN,1 if j else 2,.338])
			for s:float in LEFT_RIGHT:
				_bezel(b,Vector3(x+1.227*s,HEAD-.35,z),.083)


func _stage(b):
	# One continuous deck. The two stair heads are chords cut through the
	# bow of the apron. Every tread has a continuous warm undercut.
	var top:=P.front(P.RISER)-.112
	var a0:=asin((P.RISER-WIDTH*.5)/P.LIP)
	var outer:=P.RISER+WIDTH*.5
	var centre:=Vector3(0,0,P.THRUST-P.LIP)
	var base:=SurfaceTool.new()
	base.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=ceili(2.*a0*P.LIP*3.4)
	for i in count:
		var p:=centre+_circle(P.LIP,lerpf(-a0,a0,float(i)/count))
		var q:=centre+_circle(P.LIP,lerpf(-a0,a0,float(i+1)/count))
		var u:=Vector3.UP*STAGE
		_quad(base,Vector3(p.x,STAGE,-49.731),p+u,q+u,Vector3(q.x,STAGE,-49.731),Vector3.UP,Vector3.UP)
	for item in [[-.287,-.097,.08,.16,MASK],[-.207,-.012,.598,.976,DARK_GOLD],
		[-.142,.01,1.052,.059,SATIN],[-.142,-.007,1.089,.036,TAPE],[-.162,.021,1.135,.08,SATIN]]:
		b.arc(centre+Vector3.UP*item[2],P.LIP+item[0],P.LIP+item[1],item[3],-a0,a0,finish_set[item[4]],item[4]==DARK_GOLD)
	for s:float in LEFT_RIGHT:
		# The projecting tongue returns to the wall at each stair shoulder.
		# The two side passages continue behind it at working deck height.
		var last:=Vector3(s*outer,STAGE,top)
		var track:=[]
		for j in 20:
			var t:=j/19.
			var a:=t*HALF
			var right:=Vector3(s*(outer+P.APRON_CURVE*sin(a)),STAGE,top-P.APRON_DEPTH*(1.-cos(a)))
			var out:=Vector3(s*sin(a),0,cos(a))
			var dir:=Vector3(s*cos(a),0,-sin(a))
			track.append(Transform3D(Basis(out,Vector3.UP,dir),right))
			if j>0:
				_quad(base,Vector3(last.x,STAGE,-49.731),last,right,Vector3(right.x,STAGE,-49.731),Vector3.UP,Vector3.UP)
				if j%2==1:
					var start:Vector3=track[maxi(j-2,0)].origin
					var d:=right-start
					b.collider((right+start)*.5-Vector3.UP*.583,Vector3(.134,1.134,d.length()+.011),Vector3(0,atan2(d.x,d.z),0))
			last=right
		_profile(track,[[-.253,-1.158,MASK],[-.097,-1.158,MASK],[-.097,-1.017,DARK_GOLD],
			[-.012,-1.017,DARK_GOLD],[-.012,-.116,SATIN],[.01,-.116,SATIN],[.01,-.087,TAPE],
			[.01,-.069,SATIN],[.019,-.068,SATIN],[.022,-.006,SATIN],[-.168,-.006,MASK]])
		var end:=Vector3(P.EDGE*s,STAGE,last.z)
		_quad(base,Vector3(last.x,STAGE,-49.731),last,end,Vector3(end.x,STAGE,-49.731),Vector3.UP,Vector3.UP)
		var x:float=s*P.RISER
		var u:=Vector3(x-WIDTH*.5,STAGE,top)
		var v:=Vector3(x+WIDTH*.5,STAGE,top)
		_quad(base,Vector3(u.x,STAGE,-49.731),u,v,Vector3(v.x,STAGE,-49.731),Vector3.UP,Vector3.UP)
		var g=b.group(Vector3(x,.021,top+P.TREAD),PI)
		var rise:=STAGE-.021
		var pitch:=atan2(rise,P.TREAD)
		var d:=P.TREAD/7.
		for i in 7:
			var h:=rise*(i+1)/7.
			var z:=d*(i+.5)
			g.box(Vector3(0,h*.5-.026,z),Vector3(WIDTH-.022,h-.058,d),finish_set[DARK_GOLD])
			g.box(Vector3(0,h-.038,z),Vector3(WIDTH,.076,d),finish_set[STONE])
			g.box(Vector3(0,h-.064,z-.5*d-.009),Vector3(WIDTH,.041,.019),finish_set[TAPE])
			g.box(Vector3(0,h-.017,z-.5*d-.014),Vector3(WIDTH,.032,.031),finish_set[SATIN])
		g.collider(Vector3(0,rise*.5-cos(pitch)*.087,P.TREAD*.5+sin(pitch)*.087),Vector3(WIDTH,.174,Vector2(P.TREAD,rise).length()),Vector3(-pitch,0,0))
		var corner:=x-s*WIDTH*.5
		var seam:=P.front(corner)
		b.box(Vector3(corner,.611,(seam+top)*.5),Vector3(.039,1.122,absf(seam-top)+.047),finish_set[DARK_GOLD])
		b.box(Vector3(s*(P.EDGE-.069),.58,-39.452),Vector3(.134,1.158,20.48),limestone,0,true)
	base.index()
	var deck:=base.commit()
	b._place(deck,apron,Basis.IDENTITY,Vector3.ZERO)
	_collision(b,deck)


func _wings(b):
	# Enclosed, low, quiet working aisles behind the return of the proscenium.
	# Three separate openings per side give direct access to the apron, the
	# upstage crossing and the dimmer gallery even with both drops shut.
	for s:float in LEFT_RIGHT:
		var g=b.group(Vector3(s*27.779,STAGE,-39.161),-s*HALF)
		_backstage_portal(g,s)
		_company_bays(b,s)
		_wing_controls(b,s)
		_wing_arch(b,s)
		# Continuous lid and returns. No scattered masking legs or spill
		# from the open fly tower into the occupied part of the wing.
		b.box(Vector3(s*24.932,5.841,-36.579),Vector3(5.92,.284,13.928),porcelain)
		b.box(Vector3(s*22.077,12.508,-36.871),Vector3(.321,13.642,13.891),finish_set[MASK])
		b.box(Vector3(s*24.638,5.417,-44.202),Vector3(6.474,.763,1.811),band)
		b.box(Vector3(s*24.638,5.021,-44.219),Vector3(6.474,.066,1.721),pearl)
		b.box(Vector3(s*25.013,5.052,-43.996),Vector3(5.392,.176,.154),honey)
		for i in 6:
			var z:float=-31.136-i*2.139
			for q:float in LEFT_RIGHT:
				var p:=Vector3(s*(25.071+1.822*q),5.653,z)
				b.box(p,Vector3(.312,.155,1.341),pewter,0,false,.039)
				b.box(p-Vector3.UP*.084,Vector3(.163,.029,1.164),lumens,0,false,.014)
			if i%2==0:_practical(b,Vector3(s*24.991,4.793,z-.877),2.489,5.481)
		# Roll cases nest below a recessed equipment niche off the clear lane.
		for i in 3:
			var x:float=s*[-1.956,3.742,5.355][i]
			_case(g.group(Vector3(x,0,.892)),1.282 if i==1 else .838)
		for wall in [[4.552,3.223],[-1.844,1.631]]:
			var unit=g.group(Vector3(s*wall[0],0,.241))
			var w:float=wall[1]
			unit.box(Vector3(0,2.561,-.11),Vector3(w,1.552,.129),band)
			for j in [-1,1]:
				unit.box(Vector3(j*(w*.5-.031),2.57,-.01),Vector3(.042,1.53,.064),pewter)
				unit.box(Vector3(0,2.57+j*.747,-.01),Vector3(w,.044,.063),champagne)
			unit.letters(Vector3(0,2.714,-.038),"PRODUCTION" if w>2. else "COMMS",.133,w-.188,shadow,0,.173)
			unit.letters(Vector3(0,2.348,-.038),"01    /    STAGE" if w>2. else "A   •   B",.083,w-.34,bronze,0,.146)
	_crossover(b)



func _speaker(b):
	var g=b.group(Vector3(7.242,0,-32.96),-.12)
	_race(g,Vector3(0,.031,0),1.019,.626,.062,finish_set[DARK_GOLD])
	_race(g,Vector3(0,.079,0),.981,.598,.034,finish_set[SATIN])
	_formed(g,Vector3(0,.097,0),Vector2(.917,1.042),.957,.513,-.062,-.026,finish_set[STONE],.209,48)
	g.collider(Vector3(0,.578,0),Vector3(.955,1.123,.581))
	for s:float in LEFT_RIGHT:
		g.beam(Vector3(.326*s,.089,.235),Vector3(.387*s,1.061,.259),.019,champagne)
		g.beam(Vector3(.343*s,.093,.228),Vector3(.404*s,1.059,.252),.011,finish_set[TAPE])
	_race(g,Vector3(0,1.041,.012),1.12,.637,.046,finish_set[DARK_GOLD])
	_race(g,Vector3(0,1.08,.012),1.182,.697,.068,finish_set[SATIN])
	_race(g,Vector3(0,1.126,.012),1.179,.692,.032,porcelain)
	g.block(Vector3(0,1.184,-.049),Vector3(.517,.027,.317),dark,Vector3(-.182,0,0))
	g.block(Vector3(0,1.201,-.053),Vector3(.482,.017,.294),console_face,Vector3(-.182,0,0))
	# The public face of the lectern points downstage. The touch display
	# faces its speaker and moves with the wheeled preset.
	var panel=Transform3D(Basis.from_euler(Vector3(.182-PI*.5,PI,0)),Vector3(0,1.211,-.055))
	b.set_meta("speaker_display",g.xf*panel)
	for hand:float in LEFT_RIGHT:
		var base:=Vector3(hand*.326,1.149,.104)
		g.cyl(base,.042,.016,finish_set[MASK],false,16)
		var bend:=base+Vector3(0,.178,-.056)
		var mouth:=bend+Vector3(-hand*.149,.122,-.177)
		g.beam(base,bend,.0076,dark)
		g.beam(bend,mouth,.008,dark)
		g.beam(mouth,mouth+Vector3(0,.009,-.046),.014,finish_set[MASK])


func _armchair(g):
	var fabric=tint(g,"fabric","d8cebd",.94)
	g.cyl(Vector3(0,.064,0),.397,.118,finish_set[DARK_GOLD],true,40)
	g.cyl(Vector3(0,.124,0),.382,.021,finish_set[SATIN],false,40)
	_formed(g,Vector3(0,.129,0),Vector2(.782,.91),.266,.867,.0,.0,fabric,.462,44)
	_formed(g,Vector3(0,.344,.052),Vector2(.776,.761),.156,.723,.0,.0,cashmere,.441,40)
	_formed(g,Vector3(0,.279,-.365),Vector2(.947,.905),.812,.184,.166,.085,fabric,.401,48)
	_formed(g,Vector3(0,.474,-.298),Vector2(.716,.659),.521,.161,.087,.062,cashmere,.512,40)
	for s:float in LEFT_RIGHT:
		_formed(g,Vector3(.409*s,.209,.031),Vector2(.099,.144),.493,.733,.01,.072,fabric,.412,38)
	g.collider(Vector3(0,.405,0),Vector3(.896,.561,.856))


func _panel(g):
	for j in range(-2,3):
		var section=g.group(Vector3(1.798*j,0,-32.661-.048*j*j),.053*j)
		_race(section,Vector3(0,.036,0),1.461,.592,.072,finish_set[DARK_GOLD])
		_formed(section,Vector3(0,.047,.083),Vector2(1.302,1.539),.687,.29,-.072,.119,finish_set[STONE],.177,40)
		_race(section,Vector3(0,.734,0),1.728,.745,.056,finish_set[SATIN])
		_race(section,Vector3(0,.782,0),1.731,.742,.052,porcelain)
		section.collider(Vector3(0,.408,0),Vector3(1.691,.811,.719))
		_microphone(section,Vector3(.153,.813,.139),PI)
		_folio(section,Vector3(-.122,.808,-.019),PI)
		section.cyl(Vector3(.391,.908,0),.043,.201,frosted,false,24)
		section.cyl(Vector3(.391,.844,0),.041,.073,louver,false,24)
		_armchair(section.group(Vector3(0,0,-.926)))


func _interview(g):
	for s:float in LEFT_RIGHT:_armchair(g.group(Vector3(s*1.559,0,-33.229),-s*.628))
	g.cyl(Vector3(0,.038,-33.114),.389,.063,finish_set[DARK_GOLD],false,48)
	g.cyl(Vector3(0,.284,-33.114),.117,.513,finish_set[SATIN],false,36,.089)
	g.cyl(Vector3(0,.528,-33.114),.63,.039,finish_set[SATIN],false,60)
	g.cyl(Vector3(0,.556,-33.114),.626,.024,porcelain,false,60)
	g.collider(Vector3(0,.275,-33.114),Vector3(1.06,.58,1.06))
	for s:float in LEFT_RIGHT:
		g.cyl(Vector3(s*.339,.653,-33.021),.043,.159,frosted,false,24)
		g.cyl(Vector3(s*.339,.603,-33.021),.041,.069,louver,false,24)
	_microphone(g,Vector3(0,.57,-33.311),0.)


func _presets(b,desk):
	# Each preset owns both its draw batches and collision body. Nothing
	# from a parked arrangement blocks the clear deck or any other layout.
	for item in [_speaker,_panel,_interview]:
		var cart=BUILD.new()
		b.add_child(cart)
		cart.init(52.,18.,4.)
		cart.name=desk.STAGINGS[desk.scenery.size()+1]
		cart.position=Vector3.UP*STAGE
		item.call(cart)
		cart.finish()
		desk.scenery.append(cart)
