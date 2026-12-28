extends RefCounted
## West organ, common arch, curtains, rostrum, and the empty eastern niche.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const ROSTRUM=preload("res://art/goetheanum_rostrum.res")
const OPENING=preload("res://art/goetheanum_opening.res")
const NICHE=preload("res://art/goetheanum_niche.res")
const SIDES=[-1,1]
var m

func build(b,materials,level):
	m=materials
	_organ(b.group(Vector3(0,0,-26.65),PI))
	_crossing(b.group(Vector3(0,0,-51.86)))
	_pulpit(b.group(Vector3(0,-2.327,-50.27)))
	_east(b.group(Vector3(0,level,-71.26)))
	for side in SIDES:
		b.spot(Vector3(5.23*side,9.71,-50.52),Vector3(0,level,-60.71),Color("fff0de"),7.89,24.,27.)
		b.spot(Vector3(3.81*side,7.14,-26.48),Vector3(0,level,-49.9),Color("ffe4c1"),6.22,33.,14.)
		b.spot(Vector3(4.27*side,.15,-46.6),Vector3(6.71*side,11.21,-51.25),Color("ffbf80"),4.99,17.2,14.)
		b.spot(Vector3(5.1*side,-.641,-63.21),Vector3(0,6.14,-71.),Color("ffdaba"),3.89,16.45,22.)
	b.light(Vector3(0,5.69,-56.19),Color("fff1dc"),4.17,14.)

func _ribbon(g,knots,colour,stretch=1.34):
	var points=[]
	var widths=[]
	for v in Surface.curve(knots,5):
		points.append(Vector3(v.x,v.y,v.z))
		widths.append(maxf(.012,v.w))
	var s=Surface.new()
	s.moulding(points,widths,stretch,Vector3.BACK,10)
	g._place(s.mesh(),colour,Basis.IDENTITY,Vector3.ZERO)

func _crossing(g):
	# One carved connection under both dome rims, including the underside
	# visible from the lectern. Its two ends spring from the Venus capitals.
	g._place(OPENING,m.archwood,Basis.IDENTITY,Vector3.ZERO)
	for side in SIDES:
		_curtain(g,side)
		g.spot(Vector3(3.31*side,8.16,4.117),Vector3(2.46*side,13.01,1.097),Color("ffead6"),3.87,10.72,34.)
		g.spot(Vector3(3.763*side,7.21,-7.269),Vector3(2.813*side,11.52,-3.169),Color("ffe7ce"),2.85,9.33,47.)
		# The narrow jamb remains flush at shoulder height, then fans out to
		# support the two rings. Its footprint leaves the stage steps clear.
		var wall=g.group(Vector3(side*7.742,0,-2.692),-.037*side)
		wall.collider(Vector3(0,5.056,-.205),Vector3(3.271,13.28,.413))
		_jamb(wall,side)

func _jamb(g,side):
	var skin=Surface.new()
	skin.has_uv=true
	var n=72
	var profile=[
		Vector4(-1.36,1.666,.305,-.166),
		Vector4(-1.14,1.679,.334,-.167),
		Vector4(-.911,1.616,.246,-.177),
		Vector4(-.13,1.642,.265,-.192),
		Vector4(.139,1.677,.373,-.191),
		Vector4(.293,1.631,.276,-.175),
		Vector4(2.03,1.633,.251,-.196),
		Vector4(4.788,1.642,.273,-.183),
		Vector4(6.042,1.665,.369,-.177),
		Vector4(7.942,1.861,.982,-.19),
		Vector4(8.868,2.031,1.596,.12),
		Vector4(9.831,2.166,1.876,.349),
		Vector4(11.481,2.129,2.553,.527),
		Vector4(12.176,1.833,2.394,.432)
	]
	var curve=Surface.curve(profile,7)
	for i in curve.size():
		var p:Vector4=curve[i]
		var flare=smoothstep(5.44,10.2,p.x)
		var inflect=sin((p.x-8.954)*1.762)
		for j in n+1:
			var a=TAU*j/n
			var ridge=cos(6.*a+.45*inflect*flare)
			var x=p.y*pow(absf(sin(a)),.624)*signf(sin(a))
			var z=p.z*pow(absf(cos(a)),.712)*signf(cos(a))
			var bloom=1.+flare*(.058*ridge-.036*sin(10.*a+.79*inflect))
			var flute=.026*sin(10*a)+.078*flare*ridge
			var depth=p.w+z*bloom+flute
			# Keep the gathered fabric entirely in front of the jamb.
			if depth>1.518:depth=1.518+.458*tanh((depth-1.518)/.458)
			var pos=Vector3(side*(x*bloom-.137*flare),p.x,depth)
			var tint=.835+.041*cos(10.*a)+.103*ridge+.044*flare
			var k=skin.vertex(pos,tint,Vector2(1.28*a+.106*flute,.373*p.x))
			skin.colours[k]*=Color("edc29d")
			if i and j:skin.band(k,n+1,side<0)
	g._place(skin.mesh(),m.relief,Basis.IDENTITY,Vector3.ZERO)

func _curtain(g,side):
	# The light-coloured fabric gathers at the sides. The high hem follows
	# the underside of the joined arches, with a narrow parting at the top.
	var hem=Surface.curve([
		Vector2(-2.346,4.784),Vector2(-1.36,5.073),Vector2(.7,5.441),
		Vector2(2.719,5.644),Vector2(3.491,5.786),Vector2(4.49,5.588),
		Vector2(7.55,5.17),Vector2(9.74,4.428),Vector2(11.47,3.383),
		Vector2(12.687,2.228),Vector2(13.195,1.328),Vector2(13.56,.278)
	],7)
	var fabric=Surface.new()
	var cord=Surface.new()
	var points=[]
	var widths=[]
	var n=96
	for i in hem.size():
		var y=hem[i].x
		var x0=hem[i].y
		var gather=exp(-pow((y-3.492)/1.247,2.))
		for j in n+1:
			var t=j/float(n)
			var x=lerpf(x0,7.223,t)
			var phi=TAU*(t*8.132+.031*cos(y*.532)+.017*cos(y*.72+t*8.))+.163*sin(t*9.37)
			var fold=.852*sin(phi)+.161*sin(phi*2.1+.162)
			var z=-.311+(.194+.054*cos(y*.535)-.096*gather)*fold+.141*sin(t*PI)+minf(0.,(y-3.)*.15)
			var a=smoothstep(9.936,13.56,y)
			var cap=13.798-.238*exp(-x*x*.26)-.135*pow(maxf(0.,x-3.14),2.)
			var p=Vector3(x*side,y+a*(cap-13.56),lerpf(z,-.316,a*.953))
			var k=fabric.vertex(p,clampf(.847+.164*fold+.019*sin(y*.67-t)+.066*cos(phi),.592,1.))
			if i and j:fabric.band(k,n+1,side<0)
			if j==0:
				points.append(p)
				widths.append(.024)
	cord.moulding(points,widths,1.28,Vector3.BACK,8)
	g._place(cord.mesh(),m.mid,Basis.IDENTITY,Vector3.ZERO)
	g._place(fabric.mesh(),m.drape,Basis.IDENTITY,Vector3.ZERO)
	g.collider(Vector3(side*6.07,1.51,-.624),Vector3(1.31,6.,.518))
	# Woven holdback around the gathered folds. The two edge cords meet
	# behind the bundle and hang together at its inner corner.
	var strap=Surface.new()
	for j in 6:
		for k in 49:
			var phi=k*TAU/48.
			var r=.024*sin(j*PI/5.)
			var point=Vector3(side*(6.482+(.842+r)*cos(phi)),3.456+.031*j+.119*cos(phi),-.231+(.357+r)*sin(phi))
			var idx=strap.vertex(point,.82+.155*sin(j*PI/5.))
			if j and k:strap.band(idx,49,side>0)
	g._place(strap.mesh(),m.mid,Basis.IDENTITY,Vector3.ZERO)
	var join=Vector3(side*5.692,3.411,-.063)
	for i in 2:
		var end=join+Vector3(side*(-.152+.121*i),-.52-.22*i,.059)
		g.beam(join,end,.019,m.ash)
		g.cyl(end-Vector3.UP*.144,.071,.302,m.mid,false,16,.019)
		g.cyl(end,.052,.067,m.ash,false,16)

func _pulpit(g):
	# Fäth pp. 151–152, full-size elm replica. Four steps on each side
	# enter a recessed platform behind the carved speaking shelf.
	g._place(ROSTRUM,m.rostrum,Basis.IDENTITY,Vector3.ZERO)
	g.collider(Vector3(0,.315,-.62),Vector3(1.263,.87,.88))
	g.collider(Vector3(0,.916,.562),Vector3(1.72,1.85,.823))
	g.quad(Vector3(0,.025,0),5.25,3.267,m.shadow,Vector3(-PI*.5-atan(.1),0,0))
	var tilt=atan(.864/1.177)
	for side in SIDES:
		g.collider(Vector3(side*1.209,1.046,.153),Vector3(.816,2.149,.593))
		g.collider(Vector3(side*.91,.863,.534),Vector3(.645,1.741,.407),Vector3(0,.57*side,0))
		var surface=Vector3(side*1.21,.318,-.645)
		var center=surface-Vector3(side*sin(tilt),cos(tilt),0.)*.08
		g.collider(center,Vector3(1.465,.16,.886),Vector3(0,0,-tilt*side))
		g.spot(Vector3(2.82*side,3.27,2.645),Vector3(.213*side,1.132,.261),Color("ffe6cb"),1.6,6.84,30.)
	g.spot(Vector3(.62,4.208,-1.41),Vector3(-.235,1.237,-.379),Color("fff1d9"),1.3,5.53,29.)

func _organ(g):
	# Central façade, two receding shoulders, and the two projecting towers.
	g.box(Vector3(0,3.813,-.391),Vector3(5.82,.591,2.713),m.mid)
	g.box(Vector3(0,6.611,-1.473),Vector3(6.396,5.652,1.547),m.dark)
	g.box(Vector3(0,3.519,-.31),Vector3(5.59,.267,2.51),m.edge,0.,false,.083)
	g.box(Vector3(0,4.112,-.143),Vector3(5.674,.124,2.31),m.ash,0.,false,.051)
	g.spot(Vector3(0,9.97,1.29),Vector3(0,4.261,.114),Color("ffe8cb"),3.28,11.4,27.)
	for bay in range(-2,3):
		var frame=g.group(Vector3(bay*1.008,4.272,.317 if abs(bay)==2 else -.034),-.305*signi(bay) if abs(bay)==2 else 0.)
		var n=7 if abs(bay)!=1 else 9
		var high=5.58 if bay==0 else (4.96 if abs(bay)==2 else 3.84)
		for i in n:
			var t=(i+.5)/n-.5
			var length=high-abs(t)*2.211
			if abs(bay)==1:length+=signi(bay)*t*.722
			var r=.45/n
			var x=t*.981
			var z=.423*(1.-t*t)
			frame.cyl(Vector3(x,length*.546,z),r,length*.913,m.keys,false,14)
			frame.cyl(Vector3(x,length*.051,z),r*.305,length*.093,m.keys,false,14,r)
			frame.box(Vector3(x,length*.191,z+r-.003),Vector3(r*1.145,.05,.009),m.dark)
			frame.cyl(Vector3(x,length*.207,z),r*1.025,.052,m.keys,false,14)
		frame.box(Vector3(0,.095,.364),Vector3(1.151,.143,.571),m.ash,0.,false,.061)
		for side in SIDES:
			frame.box(Vector3(.51*side,high*.437,.254),Vector3(.086,high*.874,.38),m.mid)
	for j in 3:
		var points=[Vector4(-2.69,8.341,.459,.167),Vector4(-2.19,9.412,.314,.166),Vector4(-1.41,8.447,.288,.144),Vector4(-.937,8.314,.273,.119),Vector4(0,10.137,.307,.133),Vector4(.937,8.314,.273,.119),Vector4(1.41,8.447,.288,.144),Vector4(2.19,9.412,.314,.166),Vector4(2.69,8.341,.459,.167)]
		for k in points.size():
			points[k].y+=j*.219
			points[k].z+=j*.113
		_ribbon(g,points,m.mid if j==1 else m.ash)

func _east(g):
	# Eastern wood recess left intentionally empty.
	g.cyl(Vector3(0,.105,1.35),1.61,.21,m.edge,true,46)
	g.cyl(Vector3(0,.251,1.35),1.483,.092,m.ash,true,46)
	g.box(Vector3(0,5.835,-.721),Vector3(6.276,11.674,.563),m.beech)
	g._place(NICHE,m.archwood,Basis.IDENTITY,Vector3.ZERO)
	for side in SIDES:
		g.spot(Vector3(3.46*side,4.61,2.632),Vector3(1.46*side,7.55,1.062),Color("ffebd4"),2.16,9.687,32.)
	g.spot(Vector3(0,9.316,1.696),Vector3(0,.18,1.486),Color("fff3d5"),4.108,13.,13.)
