extends RefCounted
## West organ, common arch, curtains, rostrum, and the eastern niche.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const Organ=preload("res://rooms/goetheanum_organ.gd")
const ROSTRUM=preload("res://art/goetheanum_rostrum.res")
const OPENING=preload("res://art/goetheanum_opening.res")
const NICHE=preload("res://art/goetheanum_niche.res")
const CLOTH=preload("res://rooms/goetheanum_drape.gdshader")
const SIDES=[-1,1]
const DESK=Vector3(0,-1.32,-52.96)
var m

static func leave_rostrum(local:Vector3):
	var p=local-DESK
	if absf(p.x)>1.91 or p.z>-.16 or p.z<-1.21 or p.y<-.10:return []
	var side=-1. if p.x<0. else 1.
	var path=[]
	if absf(p.x)<.62:path.append(DESK+Vector3(side*.62,.75,-.68))
	if absf(p.x)<1.78:path.append(DESK+Vector3(side*1.78,0.,-.68))
	path.append(DESK+Vector3(side*2.25,0.,-.68))
	return path

func build(b,materials,level):
	m=materials
	Organ.new().build(b.group(Vector3(0,0,-26.65),PI),m)
	_crossing(b.group(Vector3(0,0,-51.86)))
	_pulpit(b.group(DESK))
	_east(b.group(Vector3(0,level,-71.26)))
	for side in SIDES:
		b.spot(Vector3(4.87*side,9.657,-53.385),Vector3(0,level,-61.23),Color("fff0de"),6.78,22.9,31.)
		b.spot(Vector3(3.81*side,7.14,-26.48),Vector3(0,level,-49.9),Color("ffe4c1"),6.22,33.,14.)
		b.spot(Vector3(4.27*side,.15,-46.6),Vector3(6.71*side,11.21,-51.25),Color("ffbf80"),4.99,17.2,14.)
		b.spot(Vector3(5.1*side,-.641,-63.21),Vector3(0,6.14,-71.),Color("ffdaba"),3.89,16.45,22.)
	b.light(Vector3(0,5.69,-56.19),Color("fff1dc"),4.17,14.)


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
	# Photograph of the right-hand half of the proscenium. The inner edge
	# of each curtain is under tension. The folds converge on the back of
	# the last column, then drop to the deck in a tight vertical gather.
	var fabric=Surface.new()
	fabric.has_uv=true
	var n=18*12
	var rows=49
	var lower=2.812-.087*side
	for i in rows+1:
		var up=clampf((i-10.)/(rows-10.),0.,1.)
		var tail=clampf(1.-i/10.,0.,1.)
		var slack=up*(1.-up)
		var y=lerpf(lower,DESK.y-.014,tail)
		var inside=lerpf(7.182,.116+.051*side,up)+.788*slack-.192*tail*tail
		var outside=lerpf(8.136,7.261,up)+.317*tail*tail
		for j in n+1:
			var t=j/float(n)
			# Fold frequency is higher near the hem. Continuous tips and valleys
			# keep a smooth, cloth-like contour at both the arch and the foot.
			var a=t-.031*sin(TAU*t)+.015*sin(14.*t)*sin(t*PI)+.010*sin(26.*t)*sin(t*PI)
			var x=lerpf(inside,outside,a)
			var phase=TAU*(18.*t+.046*sin(48.23*t+side)+.029*sin(t*18.+y)+.054*sin(up*7.+t*16.))
			var crest=sin(phase)
			var fold=.855*crest+.112*cos(2.*phase+.51)+.046*sin(3.*phase-.83)
			var deep=(.044+.074*up+.069*tail*tail)*(1.-.21*cos(TAU*t))
			# Fabric crosses the beam a little above the underside. It stays
			# clear of the upper flare of the jamb and tucks behind the post.
			var top=13.936-.02*x-.158*pow(maxf(0.,x-4.33),2.)
			var head=smoothstep(.797,.95,up)
			var z=lerpf(-.982+.443*up+.146*slack+.056*sin(t*PI)-.276*tail-.076*pow(tail,5.)+deep*fold,-.422,head)
			var point=Vector3(x*side,lerpf(y,top,up)-slack*.151*sin(PI*t),z)
			var k=fabric.vertex(point,1.,Vector2(phase,point.y))
			if i and j:fabric.band(k,n+1,side<0)
	# The exposed edge of each panel folds round a reinforced hem, seen
	# end-on from the stage. Share the first position with the main pleat.
	for i in rows+1:
		var hem=fabric.vertices[i*(n+1)]
		var uv=fabric.texcoords[i*(n+1)]
		var width=.014+.005*smoothstep(2.9,9.5,hem.y)
		for j in 9:
			var a=(PI+.236)*j/8.
			var point=hem+Vector3(-side*sin(a),0.,cos(a)-1.)*width
			var k=fabric.vertex(point,1.,uv-Vector2(.18*a,0.))
			if i and j:fabric.band(k,9,side>0)
	_tieback(g,fabric,side,lower,n+1)
	g._place(fabric.mesh(),m.drape,Basis.IDENTITY,Vector3.ZERO)
	g.collider(Vector3(side*7.671,.742,-1.13),Vector3(1.358,4.16,.521))

# The diagonal fan is kept under tension by a discreet woven tie behind
# the last shaft. Its attachment is an inference from the visible gather.
func _tieback(g,fabric,side,lower,stride):
	var y=lower-.095
	# Wrap the band around the convex outline of the actual pleats.
	# Two slices account for their taper over the width of the band.
	var profile=[]
	for i in stride:
		var p=fabric.vertices[10*stride+i]
		var q=fabric.vertices[9*stride+i]
		for v in [.032,.159]:
			var point=p.lerp(q,v/(p.y-q.y))
			profile.append(Vector2(point.x,point.z))
			if i==0:
				profile.append(Vector2(point.x-.016*side,point.z-.014))
				profile.append(Vector2(point.x,point.z-.028))
	var border=[]
	var n=116
	for i in n+1:
		var a=TAU*(i%n)/n
		var dir=Vector2(sin(a),cos(a))
		var support=profile[0]
		var reach=support.dot(dir)
		for point in profile:
			var d=point.dot(dir)
			if d>reach:
				support=point
				reach=d
		border.append([support,dir])
	var lip=[Vector2(-.039,.004),Vector2(-.044,.009),Vector2(-.043,.014),
		Vector2(-.037,.019),Vector2(-.03,.014),Vector2(-.015,.013),
		Vector2(.015,.012),Vector2(.03,.014),Vector2(.037,.019),
		Vector2(.043,.014),Vector2(.044,.009),Vector2(.039,.004)]
	for j in lip.size():
		for i in n+1:
			var q=border[i][0]+border[i][1]*lip[j].y
			var pos=Vector3(q.x,y+lip[j].x+.011*(q.x-7.652*side)-.033*(q.y+.962),q.y)
			var k=fabric.vertex(pos,1.,Vector2(-.76+.131*border[i][1].x,pos.y))
			if i and j:fabric.band(k,n+1,true)
	var eye=Vector3(side*7.59,y+.026,.488)
	g.ring(eye,.054,.011,m.edge,Vector3(0.,0.,PI*.5))
	g.beam(eye+Vector3.BACK*.04,eye+Vector3.BACK*.195,.017,m.dark)
	for j in SIDES:
		var from=eye+Vector3(0,.011*j,-.053)
		var to=Vector3(7.66*side+.09*j,y,-.902)
		var a=from
		for i in range(1,7):
			var t=i/6.
			var p=from.lerp(to,t)-Vector3.UP*(sin(t*PI)*.026)
			g.beam(a,p,.012,m.mid)
			a=p

func _pedestal(g):
	# Archival front view GA 288, illustration 66. A low, straight-sided
	# polygon projects beyond the last riser and carries the lighter elm.
	var plan=[Vector2(-1.493,-.063),Vector2(-1.493,.291),Vector2(-1.236,.687),
		Vector2(-.898,.924),Vector2(-.403,1.048),Vector2(.403,1.048),
		Vector2(.898,.924),Vector2(1.236,.687),Vector2(1.493,.291),Vector2(1.493,-.063)]
	var body=Surface.new()
	body.has_uv=true
	var levels=[Vector2(-.948,.983),Vector2(-.633,.992),Vector2(-.043,.992),Vector2(-.036,1.),Vector2(.006,1.)]
	for j in plan.size()-1:
		var p=plan[j]
		var q=plan[j+1]
		var normal=Vector3(p.y-q.y,0.,q.x-p.x).normalized()
		var across=p.distance_to(q)
		for i in levels.size():
			var h=levels[i].x
			var light=[.57,.745,.94,.76,.835][i]
			for k in 2:
				var v=p.lerp(q,float(k))*levels[i].y
				var id=body.vertex(Vector3(v.x,h,v.y),light,Vector2(.247*j+across*k,h*.71))
				body.colours[id]*=Color("bb946e")
				if i and k:body.band(id,2)
			# Sharp vertical joints follow the flat boards of the apron.
			body.normals[-1]=normal
			body.normals[-2]=normal
	g._place(body.mesh(),m.relief,Basis.IDENTITY,Vector3.ZERO)

func _pulpit(g):
	# Fäth pp. 151–152, full-size elm replica. Four steps on each side
	# enter a recessed platform behind the carved speaking shelf.
	_pedestal(g)
	g._place(ROSTRUM,m.rostrum,Basis.IDENTITY,Vector3.ZERO)
	g.collider(Vector3(0,.315,-.62),Vector3(1.263,.87,.88))
	g.collider(Vector3(0,.916,.562),Vector3(1.72,1.85,.823))
	var tilt=atan(.75/1.16)
	for side in SIDES:
		g.collider(Vector3(side*1.209,1.046,.153),Vector3(.816,2.149,.593))
		g.collider(Vector3(side*.91,.863,.534),Vector3(.645,1.741,.407),Vector3(0,.57*side,0))
		var surface=Vector3(side*1.20,.375,-.645)
		var center=surface-Vector3(side*sin(tilt),cos(tilt),0.)*.08
		g.collider(center,Vector3(1.381,.16,.886),Vector3(0,0,-tilt*side))
		g.spot(Vector3(2.82*side,3.27,2.645),Vector3(.213*side,1.132,.261),Color("ffe6cb"),1.6,6.84,30.)
	g.spot(Vector3(.62,4.208,-1.41),Vector3(-.235,1.237,-.379),Color("fff1d9"),1.3,5.53,29.)


func _east(g):
	# Rear shell only. The group and its pedestal have their own clearance.
	g.box(Vector3(0,5.835,-.721),Vector3(6.276,11.674,.563),m.beech)
	var screen=m.archwood.duplicate()
	screen.set_shader_parameter("reflected",preload("res://art/goetheanum_recess.res"))
	g._place(NICHE,screen,Basis.IDENTITY,Vector3.ZERO)
