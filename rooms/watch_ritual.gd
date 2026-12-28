extends "res://rooms/ritual_form.gd"
## W06 • The Watch. The floor-level east ambulatorium continues behind the
## right officer's platform to the concealed passage. All five niches have
## standing space, with a stepped public edge and a walkable ramp collision.
const RELIC=preload("res://rooms/ritual_rapier.gd")
const LOUNGE=preload("res://rooms/ritual_regalia.gd")
const H=8.80
const D=12.88
const W=14.50
const LEVEL=.408
const SIDE=.266
var enamel:StandardMaterial3D
var silk:StandardMaterial3D
var parchment:StandardMaterial3D
var grey:StandardMaterial3D

func build(b,id:String):
	if id=="regalia":
		LOUNGE.new().build(b)
		return
	_prepare_room(b)
	enamel=tint(b,"ivory","ece8de",.337)
	silk=tint(b,"fabric","5b5551",.619)
	grey=tint(b,"tile","a59e95",.243)
	parchment=tint(b,"stone","dbc8ad",.312)
	_envelope(b)
	_daises(b)
	_stalls_and_inlays(b)
	_vault(b)
	RELIC.new().mount(b,self)
	finish(b)

func _envelope(b):
	b.box(Vector3(0,H+.092,0),Vector3(2.*W,.184,2.*D),"plaster",0,true)
	var front=b.group(Vector3(0,0,-D))
	_wall(front,2.*W,H,0.,4.8,3.14)
	_surround(front,4.80,3.14,satin,.21)
	front.box(Vector3(0,3.944,.08),Vector3(5.346,1.143,.16),vellum)
	front.box(Vector3(0,3.419,.158),Vector3(5.346,.042,.027),edge_light)
	front.box(Vector3(0,3.933,.154),Vector3(4.6,.421,.08),cream)
	front.letters(Vector3(0,3.939,.196),"THE WATCH",.197,3.32,bronze_dark,0.,.30)
	_ledge(front,W*2.,H,0.,0.,.754)
	for s:float in [-1.,1.]:
		_panels(front,11.84,7.92,7,s*8.58)
		for i in 3:
			var x:=s*(4.356+i*3.993)
			_flute(front.group(Vector3(x,0,0)),7.968)
			front.spot(Vector3(x,7.143,1.574),Vector3(x,3.496,.207),Color("fff1d7"),3.612,6.34,26)
	front.box(Vector3(0,6.244,.024),Vector3(5.318,3.461,.135),cream)
	for k in 11:
		front.box(Vector3(0,5.428+.154*k,.122),Vector3(5.246,.063,.086),vellum)
	# A closed wall on the east, where the adjoining private wing is built.
	var east=b.group(Vector3(W,0,0),-HALF)
	_wall(east,2.*D,H)
	_panels(east,2.*D,7.958,14)
	_ledge(east,D*2.,H,0.,0.,.711)
	# The clerestories are openings in both the inner wall and the shell.
	var west=b.group(Vector3(-W,0,0),HALF)
	_window_wall(west,2.*D,[-10.,-6.,-2.,2.,6.,10.],2.58,5.91,7.82)
	_panels(west,2.*D,5.723,12)
	_ledge(west,2.*D,H,0.,0.,.711)
	for wall in [west,east]:
		for i in 6:
			var x:=i*4.-10.
			_flute(wall.group(Vector3(x,0,0)),5.716)
		for i in 5:
			var x:=4.*i-8.
			wall.box(Vector3(x,3.749,.179),Vector3(.555,7.497,.314),vellum,0,false,.068)
			wall.box(Vector3(x,3.772,.346),Vector3(.119,7.529,.032),satin,0,false,.014)
			_bend(wall,Vector3(x,7.498,.332),.554,1.136,.236,cream)
			_bend(wall,Vector3(x,7.532,.361),.119,1.092,.029,satin)
		for x in [-8.64,0.,8.64]:
			wall.spot(Vector3(x,6.967,1.845),Vector3(x,2.614,.133),Color("fff2dc"),3.58,6.71,34)
	var rear=b.group(Vector3(0,0,D),PI)
	_window_wall(rear,2.*W,[-11.61,11.61],2.46,4.72,7.82,true)
	_ledge(rear,2.*W,H,0.,0.,.649)
	for side:float in [-1.,1.]:
		if side<0:
			_panels(rear,1.83,4.697,1,-13.585)
			_panels(rear,2.24,1.874,1,-11.55,2.83)
			_panels(rear,.55,4.697,1,-10.155)
		else:
			_panels(rear,4.125,4.697,3,side*12.42)
			_flute(rear.group(Vector3(side*11.622,0,0)),4.64)
		rear.spot(Vector3(side*11.433,5.516,2.151),Vector3(side*11.595,1.61,.151),Color("fff0d1"),3.39,6.18,29)
	# Diagonal returns at the entry shift the room from rectangular to octagonal.
	for side:float in [-1.,1.]:
		var slope=b.group(Vector3(side*(W-1.319),0,-D+1.319),-side*PI*.25)
		slope.box(Vector3(0,H*.5,-.257),Vector3(3.731,H,.52),vellum,0,true)
		_panels(slope,3.73,7.863,4)
		_ledge(slope,3.732,H,0.,0.,.791)
		for j in 7:
			var x:=(j-3)*.451
			slope.box(Vector3(x,3.281,.127),Vector3(.264,5.725,.186),cream,0,false,.055)
			slope.box(Vector3(x,3.294,.222),Vector3(.012,5.32,.014),satin)
		slope.spot(Vector3(0,7.12,1.95),Vector3(0,3.713,.21),Color("ffe4bc"),4.153,6.363,28)

func _window_wall(g,w:float,centres:Array,opening:float,sill:float,top:float,southern:=false):
	_wall(g,w,sill,-11.55 if southern else 0.,2.24 if southern else 0.,2.83)
	g.box(Vector3(0,(H+top)*.5,-.079),Vector3(w,H-top,.158),"stone",0,true)
	var left:=-w*.5
	var h:=top-sill
	for x:float in centres:
		var start:=x-opening*.5
		g.box(Vector3((start+left)*.5,sill+h*.5,-.079),Vector3(start-left,h,.158),"stone",0,true)
		left=start+opening
		var p:=Vector3(x,(sill+top)*.5,-.041)
		g.quad(p,opening-.047,h-.038,"glass")
		g.collider(p,Vector3(opening,h,.045))
		for s:float in [-1.,1.]:
			g.box(p+Vector3(s*(opening*.5-.041),0,0),Vector3(.096,h,.207),satin)
			g.box(p+Vector3(0,s*(h*.5-.041),0),Vector3(opening,.088,.207),satin)
			g.box(p+Vector3(0,s*(h*.5+.026),.066),Vector3(opening+.221,.11,.248),cream)
			g.box(p+Vector3(s*(opening*.5+.042),0,.08),Vector3(.086,h,.238),cream)
		g.box(p+Vector3(0,h*.5-.307,.019),Vector3(opening,.032,.127),nickel)
		g.box(p+Vector3(0,-h*.5-.034,.161),Vector3(opening+.292,.071,.171),vellum)
		g.box(p+Vector3(0,-h*.5-.072,.165),Vector3(opening+.217,.017,.084),edge_light)
		for s:float in [-1.,1.]:
			g.box(p+Vector3(s*(opening*.5-.268),0,.012),Vector3(.029,h,.128),nickel)
	g.box(Vector3((w*.5+left)*.5,sill+h*.5,-.079),Vector3(w*.5-left,h,.158),"stone",0,true)

func _flute(g,h:float):
	var ht:=h-.914
	g.box(Vector3(0,h*.5,.096),Vector3(1.676,ht,.101),vellum,0,false,.042)
	for j in 5:
		var x:=(j-2)*.294
		var t:=ht-.163-.344*absf(j-2)
		g.box(Vector3(x,h*.5,.183),Vector3(.212,t,.177),cream,0,false,.056)
		g.box(Vector3(x+.101,h*.5,.193),Vector3(.014,t-.167,.103),amber if j%2==0 else satin)

func _daises(b):
	var far=b.group(Vector3(0,0,D),PI)
	_steps(far,19.76,3.439,3,LEVEL)
	var rear=far.group(Vector3(0,LEVEL,0))
	# The presentation wall is one assembly. The three offsets sit behind
	# the same front datum. Each jamb and soffit is contiguous with the field.
	_recess(rear,7.43,8.175,2.167,4.26,5.954,true)
	for side:float in [-1.,1.]:
		var bay_wall=rear.group(Vector3(side*6.7975,0,0))
		_recess(bay_wall,6.165,8.175,2.167,2.738,4.138,false)
		for j in 8:
			bay_wall.box(Vector3(0,5.698+.102*j,2.192),Vector3(4.282,.048,.071),enamel,0,false,.018)
		bay_wall.spot(Vector3(0,7.591,3.789),Vector3(0,5.526,2.221),Color("fff1de"),2.475,4.562,39)
		# In a true side wall 1.94 m thick, with a discreet passage behind.
		var g=b.group(Vector3(side*11.764,0,1.921),-side*HALF)
		_steps(g,6.635,2.595,2,SIDE)
		var side_wall=g.group(Vector3(0,SIDE,0))
		_recess(side_wall,6.635,6.362,1.871,3.081,4.24,false)
		_cornice(side_wall,6.635,6.362,1.871,false)
		for j in 7:
			side_wall.box(Vector3(0,5.229+.082*j,1.893),Vector3(4.168,.043,.069),enamel,0,false,.019)
		for s:float in [-1.,1.]:
			var x:=s*2.966
			var y:=6.346
			var r:=2.049
			_bend(side_wall,Vector3(x,y,1.974),.366,r,.344,enamel)
			_bend(side_wall,Vector3(x,y,1.997),.066,r-.022,.024,satin)
			side_wall.box(Vector3(x,8.45,4.136),Vector3(.366,.13,.253),cream)
		var back=side_wall.group(Vector3(0,0,-.129),PI)
		_panels(back,6.604,6.354,5)
		for j in 7:
			back.box(Vector3(0,1.1+j*.074,.074),Vector3(6.483,.046,.092),enamel)
		back.light(Vector3(0,3.52,1.641),Color("ffe9ce"),1.654,4.037)
		g.light(Vector3(0,4.513,4.398),Color("fff2de"),2.416,7.531)
	_cornice(rear,19.76,8.175,2.167,true)

func _cornice(g,w:float,h:float,d:float,main:bool):
	for row in [[h-.379,.527,.139,vellum],[h-.657,.048,.164,satin],[h-.703,.041,.136,hearth],[h-.762,.062,.106,nickel]]:
		g.box(Vector3(0,row[0],d+row[2]*.5),Vector3(w,row[1],row[2]),row[3])
	for x:float in [-1.,1.]:
		g.box(Vector3(x*(w*.5-.044),h*.5,d*.5-.035),Vector3(.092,h,d+.266),enamel,0,false,.041)
		g.box(Vector3(x*(w*.5-.214),h*.442,d+.015),Vector3(.085,h*.884,.039),nickel)
		g.box(Vector3(x*(w*.5-.33),h*.441,d+.028),Vector3(.026,h*.882,.064),hearth)
		if main:
			g.box(Vector3(x*3.711,h*.449,d+.081),Vector3(.459,h*.898,.218),enamel,0,false,.048)
			g.box(Vector3(x*3.711,h*.449,d+.197),Vector3(.07,h*.898,.033),satin)
			g.box(Vector3(x*3.711,h*.449,d+.212),Vector3(.021,h*.898,.024),hearth)
			g.box(Vector3(x*8.977,h*.449,d+.028),Vector3(.026,h*.898,.071),satin)
			g.box(Vector3(x*4.363,h*.449,d+.028),Vector3(.026,h*.898,.071),satin)
	# Close both exposed ends and the full head of the masonry return.
	g.box(Vector3(0,h-.055,d*.5),Vector3(w,.112,d),vellum)

func _steps(g,w:float,d:float,n:int,h:float):
	var run:=n*.478
	# Square behind the bays; stepped front edges return into the stone side
	# cheeks. The ramp begins flush with the floor and ends on the upper slab.
	g.box(Vector3(0,h*.5,d*.5),Vector3(w,h,d),"tile",0,true,.03)
	for j in n:
		var step:=run*(j+.5)/n
		var rise:=h*(1.-float(j)/n)
		var width:=w+.166*(j+1)
		g.box(Vector3(0,rise*.5-.004,d+step),Vector3(width,rise-.008,run/n),vellum,0,false,.023)
		g.box(Vector3(0,rise-.027,d+step),Vector3(width+.021,.054,run/n+.012),"tile",0,false,.017)
		g.box(Vector3(0,rise-.061,d+step+run/n*.5+.004),Vector3(width-.048,.028,.024),satin,0,false,.009)
		g.box(Vector3(0,rise-.087,d+step+run/n*.5+.005),Vector3(width-.092,.017,.012),edge_light)
		g.box(Vector3(0,rise+.001,d+step+run/n*.5-.065),Vector3(width-.135,.004,.019),satin)
	var angle:=atan2(h,run)
	g.collider(Vector3(0,h*.5-cos(angle)*.06,d+run*.5-sin(angle)*.06),Vector3(w+.16*n,.12,Vector2(run,h).length()+.012),Vector3(angle,0,0))
	for j in 2:g.box(Vector3(0,h+.001,d-.202-.047*j),Vector3(w-.125,.004,.015),satin)

# A large flat crown over splayed shoulders, with a slight inflection half
# way up each jamb. The shape is repeated concentrically *into* the wall.
func _outline(w:float,h:float,z:float)->PackedVector3Array:
	var pts=[]
	for node in [[-.5,0.],[-.5,.471],[-.466,.537],[-.466,.819],[-.307,.967],[-.143,1.0],[.143,1.0],[.307,.967],[.466,.819],[.466,.537],[.5,.471],[.5,0.]]:
		pts.append(Vector3(node[0]*w,node[1]*h,z))
	var result:=PackedVector3Array([pts.front()])
	for i in range(1,pts.size()-1):
		var p:Vector3=pts[i]
		var left:=p.lerp(pts[i-1],.083)
		var right:=p.lerp(pts[i+1],.083)
		for j in 6:
			var a:=j/5.
			result.append(left.lerp(p,a).lerp(p.lerp(right,a),a))
	result.append(pts.back())
	return result

func _cut_face(g,outline:PackedVector3Array,width:float,h:float,depth:float):
	# A genuinely concave cut-out. Nothing in the clear aperture is a front-
	# facing panel. The material and grain run continuously out to the piers.
	var loop=PackedVector2Array([Vector2(-width*.5,0)])
	for pt in outline:loop.append(Vector2(pt.x,pt.y))
	loop.append_array(PackedVector2Array([Vector2(width*.5,0),Vector2(width*.5,h),Vector2(-width*.5,h)]))
	var order=Geometry2D.triangulate_polygon(loop)
	var tool:=_pieces(g,vellum)
	var xf:Transform3D=g.xf
	for i in range(0,order.size(),3):
		var a:Vector2=loop[order[i]]
		var b:Vector2=loop[order[i+1]]
		var c:Vector2=loop[order[i+2]]
		for p in ([a,c,b] if (b-a).cross(c-a)>0 else [a,b,c]):
			tool.set_normal(xf.basis.z)
			tool.set_uv(p)
			tool.add_vertex(xf*Vector3(p.x,p.y,depth))

func _recess(g,bay_width:float,top:float,depth:float,w:float,h:float,principal:bool):
	var upper:=.691
	var outline:=_outline(w+upper*2.,h+upper,depth)
	_cut_face(g,outline,bay_width,top,depth)
	# Back, shoulders and lintel are solid. Thin reveals are part of the
	# sculpted return and do not obstruct a moving officer.
	g.box(Vector3(0,top*.5,.023),Vector3(bay_width,top,.193),enamel,0,true)
	var under:=h+.014
	g.collider(Vector3(0,(top+under)*.5,depth*.5),Vector3(bay_width,top-under,depth))
	for s:float in [-1.,1.]:
		var gap:=(bay_width-w)*.5-.088
		g.collider(Vector3(s*(bay_width*.5-gap*.5),under*.5,depth*.5),Vector3(gap,under,depth))
	var profile=[
		[.017,.189,parchment],[.057,.23,edge_light],[.094,.267,nickel],
		[.111,.327,enamel],[.141,.383,satin],[.166,.406,bronze_dark],
		[.198,.474,hearth],[.239,depth*.487,enamel],[.263,depth*.555,parchment],
		[.291,depth*.603,nickel],[.313,depth*.649,cream],[.347,depth*.773,cream],
		[.369,depth*.816,satin],[.377,depth*.847,edge_light],[.43,depth*.876,nickel],
		[.529,depth-.099,enamel],[.587,depth-.048,enamel],[.608,depth-.04,satin],
		[.621,depth-.036,bronze_dark],[.643,depth-.024,nickel],[.691,depth,cream]]
	var prev:=_outline(w,h,.116)
	for row in profile:
		var path:=_outline(w+row[0]*2.,h+row[0],row[1])
		_skin(g,prev,path,row[2],-1.)
		prev=path
	var lining:=_outline(w+.023,h+.01,.139)
	var tool:=_pieces(g,opal if principal else parchment)
	var xf:Transform3D=g.xf
	for i in int(lining.size()*.5)-1:
		_quad(tool,xf*lining[i],xf*lining[i+1],xf*lining[-i-2],xf*lining[-i-1],xf.basis.z,xf.basis.z)
	for i in 12:
		var x:=float(i-5.5)*w*.069
		var ht:=h*(.941-.231*pow(absf(i-5.5)/5.5,1.918))
		g.box(Vector3(x,ht*.5,.15),Vector3(.012,ht,.024),satin)
	if principal:
		for row in [[1.192,.227,.086,cream],[1.123,.282,.042,satin],[1.092,.333,.109,opal]]:
			g._place(g._tube(80,1.),row[3],Basis(Vector3.RIGHT,HALF).scaled_local(Vector3(row[0],row[2],row[0])),Vector3(0,4.073,row[1]))
		g.logo(Vector3(0,4.073,.398),1.372)
		g.spot(Vector3(0,5.667,2.045),Vector3(0,4.111,.467),Color("fff1de"),3.776,4.392,35)
	for s:float in [-1.,1.]:
		g.box(Vector3(s*w*.334,.181,.165),Vector3(w*.194,.342,.06),enamel)
		g.box(Vector3(s*w*.334,.357,.187),Vector3(w*.194,.021,.046),satin)
	# A thin, flush standing mark in the stage. It is not a seat or a podium.
	_race(g,Vector3(0,.004,depth*.621),1.655,1.012,.016,satin)
	_race(g,Vector3(0,.011,depth*.621),1.586,.943,.017,grey)
	g.spot(Vector3(0,h-.182,depth-.283),Vector3(0,.166,depth*.681),Color("ffefd6"),4.382,h+1.46,30)
	g.light(Vector3(0,h*.511,depth+.021),Color("ffebcf"),1.527,depth+2.418)

func _stalls_and_inlays(b):
	b.cyl(Vector3(0,.003,0),9.122,.007,tint(b,"carpet","cfc4b6",.834),false,144)
	b.cyl(Vector3(0,.009,0),5.636,.008,"tile",false,144)
	for row in [[9.119,satin],[9.206,bronze_dark],[5.634,nickel],[5.521,satin],[3.226,satin],[3.155,bronze_dark],[2.871,satin]]:
		b.ring(Vector3(0,.013,0),row[0],.011,row[1])
	# Four banks leave the route to every station and the axial procession open.
	# A 1.90 m pitch leaves 0.89 m between the shared rail and next cushion.
	for s:float in [-1.,1.]:
		for spec in [[6.209,2.248,.984,5],[8.109,2.248,.968,7],[5.517,.74,.946,4],[7.417,.825,.949,5]]:
			var angle:float=s*spec[1]
			var r:float=spec[0]
			var count:int=spec[3]
			var span:float=.5*spec[2]*count/r
			_stalls(b,r,angle,spec[2],count,silk if r<6.45 else hide,cream,satin)
			for row in [[.078,.158,bronze_dark,.653],[.326,.388,vellum,.657],[.545,.046,satin,.668],[.591,.057,cream,.675]]:
				b.arc(Vector3(0,row[0],0),r+.47,r+row[3],row[1],angle-span,angle+span,row[2])
			for j in count:
				var a:=angle+span*(2.*(j+.5)/count-1.)
				b.collider(_circle(r+.563,a,.303),Vector3(spec[2]*1.081,.591,.173),Vector3(0,a,0))
		# Inset stone paths keep the feet of both the officers and main stage clear.
		for x in [4.521,7.19]:
			b.light(Vector3(s*x,4.613,-5.73 if x<6 else 3.851),Color("fff3df"),2.816,9.071)

func _vault(g):
	# An oval central reflector set into successive milled bands. Each
	# curved rib has a lit return. No lighting gear hangs below the cove.
	_ellipse(g,3.883,3.412,8.719,.155,opal,128)
	for row in [
		[3.85,8.638,3.38, 3.995,8.519,3.519,satin],
		[3.995,8.519,3.519, 4.011,8.434,3.534,edge_light],
		[4.011,8.434,3.534, 4.81,7.938,4.274,cream],
		[4.81,7.938,4.274, 5.063,7.911,4.481,vellum],
		[5.063,7.911,4.481, 5.074,8.146,4.493,satin],
		[5.074,8.146,4.493, 5.238,8.231,4.646,hearth],
		[5.238,8.231,4.646, 7.924,7.516,6.985,cream],
		[7.924,7.516,6.985, 8.18,7.489,7.178,vellum],
		[8.18,7.489,7.178, 8.226,7.557,7.215,satin],
		[8.226,7.557,7.215, 8.257,7.721,7.237,edge_light],
		[8.257,7.721,7.237, 9.482,8.086,8.437,vellum],
		[9.482,8.086,8.437, 9.604,8.148,8.514,satin],
		[9.604,8.148,8.514, 9.642,8.219,8.556,hearth],
		[9.642,8.219,8.556, 10.115,8.733,9.114,cream],
		[10.115,8.733,9.114, 10.192,8.809,9.186,satin]]:
		_turned(g,[[row[3],row[4],row[5]],[row[0],row[1],row[2]]],row[6],144)
	for i in 24:
		var start:=i*TAU/24.
		var mid:=start+TAU/48.
		var a:=Vector3(sin(start)*5.286,8.21,cos(start)*4.721)
		var c:=Vector3(sin(start)*7.899,7.482,cos(start)*6.962)
		g.beam(a,c,.037,satin)
		g.beam(a+Vector3.DOWN*.028,c+Vector3.DOWN*.028,.016,hearth)
		g.downlight(Vector3(6.991*sin(mid),7.671,6.171*cos(mid)),.114)
	# Shallow, continuous luminescent lens over the central case.
	_turned(g,[[3.797,8.636,3.32],[3.778,8.119,3.301],[3.674,8.062,3.224]],cream,128)
	_turned(g,[[3.674,8.062,3.224],[3.624,8.066,3.174],[3.623,8.291,3.169]],satin,128)
	_turned(g,[[3.623,8.291,3.169],[3.07,8.375,2.673],[2.062,8.274,1.826],[.004,8.152,.004]],opal,128)
	g.spot(Vector3(0,7.766,.097),Vector3(0,.843,0),Color("fff0d8"),8.672,9.239,34)
	g.light(Vector3(0,5.371,0),Color("ffe7ca"),3.413,11.104)
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			g.light(Vector3(s*8.761,5.671,t*7.231),Color("fff0dd"),2.176,8.021)
