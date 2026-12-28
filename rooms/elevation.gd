extends RefCounted
## The stone skin is cut from the same measured sill, head and jamb positions
## as each occupied room. Horizontal coordinates are genuine world metres.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WARM=Color(1.,.85,.664)
const HALF=PI*.5
const PIERS="#dcd1bf"
const ANODIZED="#685c49"
const EDGE="!ffdfaf"
const SHADE="#665d50"
const REVEAL="#968269"
const G=preload("res://rooms/garden.gd")
var film=ShaderMaterial.new()
var garden=G.new()
var stone
var pearl
var brass
var graphite
var base

static func v(x,y,z):return Vector3(x,y,z)

func start(b):
	base=b
	film.shader=preload("res://rooms/dayglass.gdshader")
	stone=b.mat("stone").duplicate()
	stone.roughness=.61
	stone.albedo_color=Color(1.025,1.011,1.)
	stone.uv1_scale=Vector3(.219,.344,.219)
	pearl=b.mat("ivory").duplicate()
	pearl.albedo_color=Color("e9e3d7")
	pearl.roughness=.45
	brass=b.mat("brass").duplicate()
	brass.albedo_color=Color("c7aa79")
	brass.roughness=.293
	graphite=b.mat("bronze").duplicate()
	graphite.albedo_color=Color("584e41")
	graphite.roughness=.36

func face(dir,axis,a=0.):
	var horizontal=dir in ["N","S"]
	var origin=v(a,0,axis) if horizontal else v(axis,0,a)
	return base.group(origin,{"S":0.,"W":-HALF,"N":PI,"E":HALF}[dir])

func _stone(g,x0,y0,x1,y1,d=.323):
	var w=x1-x0
	var h=y1-y0
	if w<=.003 or h<=.003:return
	g.box(v((x0+x1)*.5,(y0+y1)*.5,.094+d*.5),v(w,h,d),stone)

func _sash(g,p,y,w,h,depth=.0,mullions=true):
	# A low step in the bronze reveal conceals the shims between the
	# internal window and the weather face. No hidden opaque picture.
	var q=g.group(v(p,y,0))
	q.quad(Z*.216,w-.015,h-.014,film)
	for s in [-1.,1.]:
		q.box(v((w*.5+.025)*s,0,.265-depth*.5),v(.061,h+.069,.455+depth),graphite)
		q.box(v((w*.5+.09)*s,0,.435),v(.123,h+.288,.284),pearl,0,false,.022)
		q.box(v((w*.5+.025)*s,0,.579),v(.023,h+.158,.036),brass)
		q.box(v(0,s*(h*.5+.018),.239-depth*.5),v(w+.08,.057,.406+depth),graphite)
		q.box(v(0,s*(h*.5+.097),.482),v(w+.38,.168,.416),pearl,0,false,.028)
	q.box(v(0,h*.5+.158,.582),v(w+.551,.095,.466),stone,0,false,.041)
	q.box(v(0,h*.5+.106,.767),v(w+.429,.032,.051),brass)
	q.box(v(0,h*.5+.018,.524),v(w-.099,.014,.066),EDGE)
	if mullions:
		var n=maxi(2,roundi(w/1.683))
		for j in range(1,n):
			var x=(float(j)/n-.5)*(w-.113)
			q.box(v(x,0,.203),v(.049,h,.116),graphite)
			q.box(v(x,0,.267),v(.027,h,.018),brass)

func wall(dir,axis,a,b,y0,y1,openings=[],joints=0.,reach=.0):
	var centre=(a+b)*.5
	var factor=1. if dir in ["S","W"] else -1.
	var g=face(dir,axis,centre)
	var pieces=[Rect2((a-b)*.5,y0,b-a,y1-y0)]
	# Subtract each cut using non-overlapping rectangular reveals. This
	# permits columns of windows at different offsets on consecutive floors.
	var cuts=[]
	for light in openings:
		var x=(light[0]-centre)*factor
		var y=light[1]
		var w=light[2]
		var h=light[3]
		var hole=Rect2(x-w*.5,y-h*.5,w,h)
		var next=[]
		for tile in pieces:
			if not tile.intersects(hole):
				next.append(tile)
				continue
			var c=tile.intersection(hole)
			next.append(Rect2(tile.position.x,tile.position.y,tile.size.x,c.position.y-tile.position.y))
			next.append(Rect2(tile.position.x,c.end.y,tile.size.x,tile.end.y-c.end.y))
			next.append(Rect2(tile.position.x,c.position.y,c.position.x-tile.position.x,c.size.y))
			next.append(Rect2(c.end.x,c.position.y,tile.end.x-c.end.x,c.size.y))
		pieces=next
		cuts.append(hole)
		if light.size()<5 or light[4]!="void":_sash(g,x,y,w,h,reach,light.size()<5)
	for part in pieces:
		_stone(g,part.position.x,part.position.y,part.end.x,part.end.y)
	if joints>0:
		var n=maxi(1,roundi((b-a)/joints))
		for j in range(1,n):
			var x=(float(j)/n-.5)*(b-a)
			var gaps=[Vector2(y0,y1)]
			for cut in cuts:
				if absf(x-cut.get_center().x)>cut.size.x*.5+.203:continue
				var next=[]
				for gap in gaps:
					if gap.x<cut.position.y-.187:next.append(Vector2(gap.x,minf(cut.position.y-.187,gap.y)))
					if gap.y>cut.end.y+.187:next.append(Vector2(maxf(cut.end.y+.187,gap.x),gap.y))
				gaps=next
			for gap in gaps:
				if gap.y-gap.x<.119:continue
				g.box(v(x,(gap.x+gap.y)*.5,.418),v(.015,gap.y-gap.x,.009),REVEAL)
	if y0<.21:
		# No door is hidden inside a run of masonry. Access openings split
		# the wall at the jamb before this routine is called.
		g.collider(v(0,1.83,.251),v(b-a,3.94,.34))
		g.box(v(0,.186,.395),v(b-a,.442,.324),graphite)
		g.box(v(0,.441,.421),v(b-a,.088,.359),pearl,0,false,.018)
	return g

func band(dir,axis,a,b,y,cap=false,projection=.812):
	var g=face(dir,axis,(a+b)*.5)
	var d=projection
	var w=b-a
	g.box(v(0,y-.052,.451),v(w,.383,.392),graphite)
	g.box(v(0,y,.488),v(w+.008,.247,d),pearl,0,false,.042)
	g.box(v(0,y+.09,.452+d*.5),v(w,.054,.074),brass)
	g.box(v(0,y-.164,.583),v(w-.056,.041,.051),EDGE)
	if cap:
		g.box(v(0,y+.268,.09),v(w+.02,.338,.977),stone,0,false,.027)
		g.box(v(0,y+.467,.157),v(w+.084,.122,1.348),pearl,0,false,.046)
		g.box(v(0,y+.536,.283),v(w+.039,.024,1.015),graphite)
	return g

func pier(g,x,foot,head,w=.685,d=.655,lit=true):
	var h=head-foot
	var q=g.group(v(x,foot,.243))
	q.box(v(0,h*.5,d*.5),v(w,h,d),stone,0,false,.061)
	q.box(v(0,h*.5,d+.004),v(w*.406,h-.152,.062),graphite,0,false,.025)
	for s in [-1,1]:
		q.box(v(s*w*.158,h*.5,d+.042),v(.041,h-.23,.042),brass)
	if lit:
		q.box(v(0,h*.5,d+.047),v(.048,h-.725,.044),EDGE,0,false,.012)
	for y in [.123,h-.152]:
		q.box(v(0,y,.5*d+.011),v(w+.088,.222,d+.126),pearl,0,false,.037)
		q.box(v(0,y+.069,.5*d+.019),v(w+.106,.028,d+.133),brass)
	if foot<.18:q.collider(v(0,h*.5,d*.5),v(w,h,d))
	return q

func blades(g,x,y,width,h,count,signum=1.,mat=null):
	var screen=g.group(v(x,y,.449))
	var surface=mat if mat else pearl
	for i in count:
		var t=(i+.5)/count
		var angle=signum*(.217+.221*sin(t*PI))
		var p=screen.group(v((t-.5)*width,0,.143),angle)
		p.box(Vector3.ZERO,v(.113,h,.466),surface,0,false,.036)
		p.box(Z*.231,v(.047,h-.064,.024),brass)
	for s in [-1,1]:screen.box(v(0,s*(h*.5+.018),.183),v(width+.062,.083,.447),graphite)

func soffit(x0,z0,x1,z1,y,lighting=true):
	var w=x1-x0
	var d=z1-z0
	var q=base.group(v((x0+x1)*.5,y,(z0+z1)*.5))
	q.box(v(0,.305,0),v(w,.446,d),stone)
	q.box(v(0,.063,0),v(w-.021,.121,d-.016),pearl)
	if not lighting:return q
	for signum in [-1.,1.]:
		q.box(v(0,-.006,signum*(d*.5-.567)),v(w-1.044,.059,.11),graphite)
		q.box(v(0,-.04,signum*(d*.5-.567)),v(w-1.166,.031,.052),EDGE)
		q.box(v(signum*(w*.5-.567),-.008,0),v(.11,.055,d-1.242),graphite)
		q.box(v(signum*(w*.5-.567),-.04,0),v(.052,.027,d-1.222),EDGE)
	var count=maxi(1,roundi(w/3.016))
	for j in count:
		var x=((j+.5)/count-.5)*w
		for s in [-1,1]:q.downlight(v(x,-.01,d*s*.215),.101)
	return q

func column(x,z,h,r=.417):
	var q=base.group(v(x,0,z))
	q.cyl(U*h*.5,r,h,stone,true,36,r+.038)
	for t in [[.119,r+.119,.244,graphite],[.291,r+.062,.088,brass],[.386,r+.023,.035,pearl],[h-.819,r+.071,.079,graphite],[h-.51,r+.169,.559,stone],[h-.22,r+.174,.062,EDGE],[h-.095,r+.233,.154,pearl]]:
		q.cyl(U*t[0],t[1],t[2],t[3],false,36)
	for i in 6:
		var normal=v(sin(i*TAU/6.),0,cos(i*TAU/6.))
		q.beam(normal*r+U*.419,normal*(r+.04)+U*(h-.824),.023,graphite)
		q.beam(normal*(r+.019)+U*.426,normal*(r+.061)+U*(h-.829),.012,brass)
	return q

func cap(x0,z0,x1,z1,ht):
	var w=x1-x0
	var d=z1-z0
	var g=base.group(v((x0+x1)*.5,ht,(z0+z1)*.5))
	g.box(U*.133,v(w,.266,d),stone)
	g.box(U*.287,v(w-.222,.045,d-.222),"#918678")
	for s in [-1,1]:
		g.box(v(s*(w*.5-.094),.342,0),v(.201,.178,d),pearl)
		g.box(v(0,.343,s*(d*.5-.093)),v(w-.394,.177,.193),pearl)
	return g
