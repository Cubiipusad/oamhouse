extends RefCounted
## Display-only ceremonial sword in W06, with a cut-crystal vitrine and two
## brass cradles. The hilt, pommel, edges and swept guard are modelled in 3D.
const LENS=preload("res://rooms/ritual_crystal.gdshader")
var a
var gilt:StandardMaterial3D
var steel:StandardMaterial3D
var cool:StandardMaterial3D
var enamel:StandardMaterial3D
var inlay:StandardMaterial3D

func mount(b,kit):
	a=kit
	gilt=a.tint(b,"brass","e3bd78",.226)
	steel=a.tint(b,"chrome","e5e8eb",.166)
	cool=a.tint(b,"chrome","bfb5a6",.269)
	enamel=a.tint(b,"chrome","65432b",.22)
	inlay=a.tint(b,"fabric","34332e",.831)
	steel.metallic=.588
	enamel.metallic=.433
	var g=b.group(Vector3(0,.014,0),PI)
	_stand(g)
	_cover(g)
	_sword(g)
	g.spot(Vector3(-.665,3.4,1.28),Vector3(.0,1.124,.03),Color("ffe7c0"),4.281,4.471,29).light_specular=.762
	g.spot(Vector3(.723,3.717,-1.993),Vector3(-.183,1.251,.0),Color("e1f0ff"),4.763,5.323,32).light_specular=.85
	a=null

func _stand(g):
	g.shade(Vector3.ZERO,3.317,1.744)
	g.collider(Vector3(0,.789,0),Vector3(2.904,1.59,1.277))
	for row in [
		[1.738,.818,.051,.10,a.slate],[1.707,.795,.113,.031,gilt],
		[1.629,.763,.154,.061,a.vellum],[1.623,.753,.195,.026,a.hearth],
		[1.598,.739,.229,.047,a.bronze_dark],[1.541,.674,.276,.061,a.satin]]:
		a._ellipse(g,row[0],row[1],row[2],row[3],row[4],96)
	a._turned(g,[[1.461,.773,.632],[1.239,.673,.533],[1.153,.589,.456],[1.182,.469,.465],[1.369,.284,.577]],a.cream,104)
	for s:float in [-1.,1.]:
		var arm=g.group(Vector3(1.162*s,0,0))
		arm.block(Vector3(.054*s,.542,0),Vector3(.242,.481,.496),a.satin,Vector3(0,0,s*.274))
		arm.block(Vector3(.107*s,.54,0),Vector3(.183,.468,.401),a.slate,Vector3(0,0,s*.274))
		arm.beam(Vector3(.245*s,.323,.103),Vector3(.139*s,.716,.103),.034,a.edge_light)
	for row in [
		[1.422,.641,.736,.043,a.bronze_dark],[1.422,.642,.762,.017,a.edge_light],
		[1.514,.688,.788,.042,gilt],[1.552,.698,.839,.075,a.slate],
		[1.543,.689,.885,.018,gilt],[1.493,.651,.905,.028,a.cream],
		[1.439,.604,.923,.026,inlay]]:
		a._ellipse(g,row[0],row[1],row[2],row[3],row[4],96)
	for s:float in [-1.,1.]:
		g.box(Vector3(0,.541,.433*s),Vector3(.917,.183,.097),gilt,0,false,.039)
		g.box(Vector3(0,.541,.473*s),Vector3(.891,.158,.049),a.slate,0,false,.021)
		g.letters(Vector3(0,.542,.501*s),"THE WATCH",.062,.705,a.satin,0 if s>0 else PI,.213)

func _cover(g):
	var glass:=ShaderMaterial.new()
	glass.shader=LENS
	# Single-surface panels keep the outline legible without doubled reflections.
	var path:=PackedVector3Array()
	for x in [Vector2(-.857,-.464),Vector2(-1.307,-.206),Vector2(-1.307,.206),Vector2(-.857,.464),Vector2( .857,.464),Vector2(1.307,.206),Vector2(1.307,-.206),Vector2( .857,-.464)]:
		path.append(Vector3(x.x,.947,x.y))
	var top:=PackedVector3Array()
	for i in path.size():top.append(path[i]*Vector3(.948,1.,.893)+Vector3.UP*.715)
	a._skin(g,path,top,glass,1.,true,true)
	var cover:SurfaceTool=a._pieces(g,glass)
	var xf:Transform3D=g.xf
	for i in path.size():
		var k:=(i+1)%path.size()
		g.beam(path[i],path[k],.013,a.satin)
		g.beam(top[i],top[k],.0073,steel)
		g.beam(path[i],top[i],.0047,cool)
		g.ball(top[i],Vector3.ONE*.018,steel)
		for v in [top[k],top[i],Vector3.UP*1.662]:
			cover.set_uv(Vector2(v.x,v.z))
			cover.set_normal(Vector3.UP)
			cover.add_vertex(xf*v)
		if i%2==0:
			g.beam(path[i].lerp(top[i],.013),path[i].lerp(top[i],.114),.014,gilt)
			g.beam(path[i].lerp(top[i],.94),top[i],.009,a.edge_light)

func _curve(g,points:Array,r:float,m,steps:=19):
	var prev:Vector3=points[0]
	for i in range(1,steps+1):
		var pos:Vector3=points[0].bezier_interpolate(points[1],points[2],points[3],float(i)/steps)
		g.beam(prev,pos,r,m)
		prev=pos

func _spindle(g,from:float,to:float,rx:float,ry:float,m):
	g._place(g._tube(24,ry/rx),m,Basis(Vector3.BACK,-PI*.5).scaled_local(Vector3(rx,to-from,rx)),Vector3((from+to)*.5,0,0))

func _sword(g):
	# The weapon has no gameplay state or collision. Its shallow displayed
	# diagonal leaves the view through to the unoccupied standing positions.
	var p:=Vector3(-.577,1.318,-.012)
	var m:=Basis(Vector3.BACK,-.161)*Basis(Vector3.RIGHT,-.381)
	var sword=g.group(p)
	sword.transform=Transform3D(m,p)
	sword.xf=g.xf*sword.transform
	for row in [[-.178,.043],[.757,.019]]:
		var tip:Vector3=p+m*Vector3(row[0],0,0)
		var base:=Vector3(tip.x,.939,tip.z)
		g.cyl(base+Vector3.UP*.021,.077,.042,gilt,false,24,.048)
		g.beam(base,tip-Vector3.UP*.024,.016,a.bronze_dark)
		g.beam(base,tip-Vector3.UP*.074,.018,gilt)
		for side:float in [-1.,1.]:
			var hook:=tip+Vector3(0,-.008,side*(row[1]+.014))
			g.beam(tip-Vector3.UP*.054,hook,.009,gilt)
			g.beam(hook,hook+Vector3.UP*.03,.007,gilt)
			g.ball(hook+Vector3.UP*.031,Vector3.ONE*.016,a.bronze_dark)
	_blade(sword)
	_hilt(sword)
	_guard(sword)

func _blade(g):
	var ring=[]
	var xf:Transform3D=g.xf
	for pair in [[.034,.045],[.147,.045],[.204,.036],[.563,.029],[1.094,.019],[1.413,.011],[1.539,.0004]]:
		var x:float=pair[0]
		var w:float=pair[1]
		var row:=[Vector3(x,w,0),Vector3(x,w*.764,w*.162),Vector3(x,0,w*.391),Vector3(x,-w*.764,w*.162),Vector3(x,-w,0),Vector3(x,-w*.764,-w*.162),Vector3(x,0,-w*.391),Vector3(x,w*.764,-w*.162)]
		if not ring.is_empty():
			for j in 8:
				var k:=(j+1)%8
				var mat=gilt if x<.219 and j%2==0 else steel if j in [0,1,3,4,6,7] else cool
				var n:Vector3=(row[j]-ring[j]).cross(row[k]-row[j]).normalized()
				if n.dot(row[j]-Vector3(x,0,0))<0.:n=-n
				a._quad(a._pieces(g,mat),xf*ring[j],xf*ring[k],xf*row[k],xf*row[j],xf.basis*n,xf.basis*n)
		ring=row
	for s:float in [-1.,1.]:
		g.beam(Vector3(.154,0,.017*s),Vector3(.553,0,.012*s),.002,gilt)
		for j in 6:
			var q:=Vector3(.214+j*.031,0,s*.0145)
			g.beam(q,q+Vector3(.016,.012,0),.0017,gilt)
			g.beam(q,q+Vector3(.016,-.012,0),.0017,gilt)

func _hilt(g):
	for row in [
		[-.419,-.39,.009,.038,gilt],[-.39,-.364,.038,.061,gilt],
		[-.364,-.323,.061,.067,enamel],[-.323,-.29,.067,.039,gilt],
		[-.29,-.272,.039,.035,a.bronze_dark],[-.272,-.245,.045,.042,gilt],
		[-.245,-.026,.039,.043,a.slate],[-.026,-.008,.048,.054,gilt],
		[-.008,.041,.055,.048,enamel],[.041,.069,.049,.039,gilt]]:
		_spindle(g,row[0],row[1],row[2],row[3],row[4])
	for j in 17:
		var x:=-.243+j*.0127
		g.ring(Vector3(x,0,0),.039+.000216*j,.0022,gilt if j in [0,1,8,15,16] else cool,Vector3(0,0,PI*.5))
	for j in 8:
		var v:=Vector3(0,cos(j*TAU/8.),sin(j*TAU/8.))
		_curve(g,[Vector3(-.402,0,0)+v*.028,Vector3(-.369,0,0)+v*.093,Vector3(-.316,0,0)+v*.069,Vector3(-.278,0,0)+v*.032],.0046,gilt,11)
	g.ellipsoid(Vector3(-.409,0,0),Vector3(.035,.056,.056),enamel,Vector3.ZERO)
	for s:float in [-1.,1.]:
		g.ball(Vector3(.005,0,.044*s),Vector3.ONE*.047,steel)
		g.ball(Vector3(.005,0,.059*s),Vector3.ONE*.034,enamel)

func _guard(g):
	# Swept arches and counter-curves, with an open basket rather than a disc.
	for s:float in [-1.,1.]:
		var fin:=Vector3(.093*s,s*.244,.021*s)
		_curve(g,[Vector3(.011,0,0),Vector3(-.037*s,.123*s,.047*s),Vector3(.091*s,.145*s,.0),fin],.013,gilt)
		g.ellipsoid(fin,Vector3(.043,.062,.044),gilt,Vector3(0,0,.28*s))
		g.ball(fin+Vector3(0,s*.021,0),Vector3.ONE*.034,enamel)
		_curve(g,[Vector3(.012,.078,.008*s),Vector3(.162,.234,.108*s),Vector3(.222,-.176,.153*s),Vector3(.033,-.121,.024*s)],.0094,gilt)
		_curve(g,[Vector3(.003,-.111,.004*s),Vector3(.019,-.083,.23*s),Vector3(.03,.088,.21*s),Vector3(-.011,.13,.033*s)],.008,steel)
		_curve(g,[Vector3(.112,-.113,.067*s),Vector3(.097,-.083,.206*s),Vector3(.139,.093,.195*s),Vector3(.086,.121,.067*s)],.006,gilt)
		_curve(g,[Vector3(-.302,.016,0),Vector3(-.294,.193,.011*s),Vector3(-.108,.266,.087*s),Vector3(.054,.171,.018*s)],.01,gilt)
		_curve(g,[Vector3(-.21,.162,.025*s),Vector3(-.12,.176,.117*s),Vector3(-.12,.043,.162*s),Vector3(0,0,.135*s)],.0065,steel)
