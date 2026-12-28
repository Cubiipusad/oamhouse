extends "res://rooms/wing.gd"
## W13 • board research gallery, joined to both rear board passages.
## All eight main monitors carry live data by default. Existing display hooks
## can substitute a local feed and restore the dashboard without rebuilding.
const Mould=preload("res://rooms/ritual_form.gd")
const Feed=preload("res://rooms/research_feed.gd")
const PLANET=preload("res://rooms/research_globe.gdshader")
const DIM=Vector2(18.25,9.25)
const LINK=2.21
var mould=Mould.new()
var stream=Feed.new()
var black:StandardMaterial3D
var pearl:StandardMaterial3D

func furnish(b,_id:String):
	mould._prepare_room(b,false)
	black=mould.tint(b,"chrome","414b50",.296)
	pearl=mould.tint(b,"ivory","efe9da",.287)
	var left:float=local(30.88,0).x
	var right:float=local(44.32,0).x
	shell(b,"tile",{"S":[[left,LINK,3.35,"BOARDROOM"],[right,LINK,3.35,"BOARDROOM"]]},
		{"N":[[-6.816,3.584,2.295,3.15],[6.816,3.584,2.295,3.15]]})
	for x in [left,right]:
		bridge(b,x,4.88,LINK,.51)
		var threshold=b.group(v(x,0,4.88),PI)
		threshold.box(v(0,3.318,0),v(1.862,.024,.138),"glow",0,false,.01)
	stream.bind(b,site)
	_walls(b)
	_islands(b)
	_roof(b)
	mould.finish(b)

func _walls(b):
	for s:float in [-1.,1.]:
		var north:=s<0.
		var wall=b.group(v(0,0,s*DIM.y*.5),0. if north else PI)
		var width:=9.543 if north else 10.415
		wall.box(v(0,1.959,.137),v(width,3.918,.162),mould.vellum,0,false,.076)
		for q:float in [-1.,1.]:
			var x:=q*(width*.5-.142)
			wall.box(v(x,1.978,.247),v(.199,3.943,.224),pearl,0,false,.052)
			wall.box(v(x,1.978,.363),v(.021,3.82,.013),mould.satin)
		_screen_frame(wall,v(0,2.083,.296),width-.798,0 if north else 1)
		var title:="BOARD RESEARCH" if north else "ESTATE PLANS"
		wall.letters(v(0,3.609,.231),title,.163,5.881,mould.bronze_dark,0.,.247)
		_flat_files(wall,width-.648)
		for t in 4:
			var x:=(t-1.5)*1.752
			wall.downlight(v(x,3.997,.601),.068)
		var end=b.group(v(s*DIM.x*.5,0,0),-s*HALF)
		end.box(v(0,1.853,.122),v(6.44,3.706,.174),mould.vellum,0,false,.037)
		_screen_frame(end,v(0,2.209,.295),5.387,2 if s<0 else 3)
		for q in [-1.,1.]:
			var x:float=q*2.969
			end.box(v(x,1.853,.243),v(.189,3.706,.148),pearl,0,false,.039)
			end.box(v(x,1.856,.315),v(.049,3.626,.027),mould.hearth)
		_flat_files(end,5.752)
		for q in [-1.,1.]:
			end.spot(v(q*3.7,3.716,1.005),v(q*3.715,1.726,.05),MILK,1.019,3.813,27.)
			end.downlight(v(q*3.664,4.412,.964),.074)

func _screen_frame(g,p:Vector3,w:float,section:int):
	var h:=w*(.26171875 if section<2 else .453125)
	g.box(p,v(w+.302,h+.302,.164),pearl,0,false,.07)
	g.box(p+Vector3.BACK*.073,v(w+.166,h+.166,.09),mould.nickel,0,false,.036)
	g.box(p+Vector3.BACK*.126,v(w+.052,h+.052,.036),black,0,false,.016)
	stream.panel(g,p+Vector3.BACK*.148,w,h,section,"wall")
	g.box(p+v(0.,-h*.5-.063,.128),v(.786,.051,.049),black,0,false,.018)
	g.box(p+v(.307,-h*.5-.061,.154),v(.061,.006,.008),mould.edge_light)

func _flat_files(g,width:float):
	g.box(v(0,.374,.478),v(width,.74,.633),mould.vellum,0,true,.058)
	g.box(v(0,.099,.482),v(width-.09,.173,.694),mould.bronze_dark)
	var n:=roundi(width/1.451)
	var dx:=width/n
	for j in n:
		var x:=dx*(j+.5-n*.5)
		for k in 3:
			var y:=.276+k*.174
			g.box(v(x,y,.799),v(dx-.017,.166,.071),pearl,0,false,.017)
			g.box(v(x,y+.026,.841),v(.428,.023,.041),mould.nickel,0,false,.009)
	g.box(v(0,.738,.486),v(width+.084,.034,.75),mould.satin,0,false,.014)
	g.box(v(0,.791,.489),v(width+.097,.087,.765),"tile",0,false,.034)

func _islands(b):
	# A straight 1.6 m clear cross-aisle aligns with both links. The hemisphere
	# and map tables sit north of it, leaving both wall monitors legible.
	var globe=b.group(v(3.961,0,-1.139))
	mould._ellipse(globe,2.161,1.993,.007,.014,mould.smoke)
	for r in [1.98,1.91,1.577]:globe.ring(v(0,.014,0),r,.008,mould.satin)
	_globe(globe)
	var group=b.group(v(-3.798,0,-1.213))
	_rug(group,0,0,4.562,3.891,"carpet","bronze")
	_console_table(group)
	for s:float in [-1.,1.]:
		var q=group.group(Vector3.ZERO,0. if s>0 else PI)
		for j:float in [-1.,1.]:
			var x:=.903*j
			mould._stall(q,v(x,.014,1.32),PI,mould.cashmere,pearl,mould.nickel)
			_terminal(q,v(x,.79,.231),2 if j*s<0 else 3)
			mould._folio(q,v(x+.526,.788,.431),PI)
		_globe_console(globe,s)

func _console_table(g):
	g.shade(Vector3.ZERO,4.034,1.561)
	g.collider(v(0,.383,0),v(3.798,.762,1.347))
	for s:float in [-1.,1.]:
		var x:=s*1.159
		_trim_column(g,x)
	for row in [[.611,.181,3.908,1.192,mould.vellum],[.712,.041,4.018,1.297,mould.nickel],[.753,.061,4.126,1.421,pearl]]:
		mould._race(g,v(0,row[0],0),row[2],row[3],row[1],row[4])
	g.box(v(0,.785,0),v(3.365,.018,.138),black,0,false,.009)

func _trim_column(g,x:float):
	g.cyl(v(x,.047,0),.349,.071,mould.bronze_dark,false,36)
	g.cyl(v(x,.106,0),.327,.052,mould.satin,false,36,.294)
	g.cyl(v(x,.386,0),.239,.529,mould.vellum,false,36,.297)

func _terminal(g,p:Vector3,section:int):
	var q=g.group(p)
	q.box(v(0,.013,0),v(.347,.029,.209),mould.nickel,0,false,.012)
	q.box(v(0,.167,-.027),v(.066,.334,.064),mould.nickel)
	q.box(v(0,.355,0),v(.817,.39,.056),mould.nickel,0,false,.023)
	q.box(v(0,.355,.031),v(.802,.374,.021),black,0,false,.01)
	stream.panel(q,v(0,.355,.044),.769,.349,section,"monitor")
	q.box(v(0,.013,.276),v(.516,.022,.158),mould.nickel,0,false,.008)
	for j in 4:
		for k in 14:
			q.box(v((k-6.5)*.034,.027,.226+.033*j),v(.029,.007,.027),pearl)
	q.ellipsoid(v(.314,.019,.27),v(.068,.044,.12),pearl,Vector3.ZERO)

func _globe_console(g,s:float):
	var station=g.group(Vector3.ZERO,0. if s>0 else PI)
	mould._tablet(station,v(0,.891,1.101),0.)

func _globe(g):
	g.shade(v(0,.014,0),2.791,2.729)
	g.cyl(v(0,.037,0),1.357,.048,black,false,96)
	g.cyl(v(0,.098,0),1.298,.094,mould.satin,false,96,1.147)
	g.cyl(v(0,.147,0),1.123,.038,mould.edge_light,false,96)
	g.cyl(v(0,.444,0),.961,.558,mould.vellum,false,96,1.094)
	for j in 7:g.ring(v(0,.264+.048*j,0),.997+.011*j,.018,pearl)
	g.cyl(v(0,.749,0),1.284,.097,mould.nickel,false,96,1.327)
	g.cyl(v(0,.831,0),1.334,.078,pearl,false,96)
	g.cyl(v(0,.859,0),1.171,.043,black,false,96)
	g.ring(v(0,.874,0),.983,.009,mould.edge_light)
	g.cyl(v(0,.881,0),.783,.064,mould.slate,false,96)
	var collider=CollisionShape3D.new()
	var shape=CylinderShape3D.new()
	shape.radius=1.301
	# Stop at the desktop so the two tilted touchscreens remain exposed.
	shape.height=.88
	collider.shape=shape
	collider.transform=g.xf*Transform3D(Basis.IDENTITY,U*(shape.height*.5))
	g.root.shell.add_child(collider)
	var pole:=v(0,1.933,0)
	var globe=SphereMesh.new()
	globe.radius=.834
	globe.height=1.668
	globe.radial_segments=96
	globe.rings=56
	var surface:=ShaderMaterial.new()
	surface.shader=PLANET
	surface.set_shader_parameter("districts",g.texture(EARTH))
	var inclination:=deg_to_rad(-23.44)
	var frame:=Basis(Vector3.BACK,inclination)
	g._place(globe,surface,frame,pole)
	g.beam(pole-frame.y*.944,pole+frame.y*.944,.024,mould.nickel)
	g.ring(pole,.92,.027,mould.satin,v(HALF,0,0))
	g.ring(pole,.893,.006,black,v(0,0,inclination))
	for j in 72:
		var a:=j*TAU/72.
		var normal:Vector3=v(sin(a),-cos(a),0)
		g.beam(pole+normal*.924,pole+normal*(.978 if j%3==0 else .959),.005,mould.nickel)
	g.cyl(v(0,.967,0),.139,.147,mould.satin,false,42,.087)
	g.cyl(v(0,1.018,0),.127,.026,mould.nickel,false,42)
	g.light(v(.249,2.472,.418),Color("8adce5"),.337,2.444)

func _roof(b):
	for x:float in [-3.798,3.961]:
		var unit=b.group(v(x,0,-1.184))
		mould._ellipse(unit,2.373,1.973,4.471,.241,pearl)
		mould._ellipse(unit,2.29,1.891,4.312,.084,mould.nickel)
		mould._ellipse(unit,2.219,1.816,4.27,.058,mould.hearth)
		mould._ellipse(unit,2.086,1.702,4.181,.14,pearl)
		for j in 12:
			var a:=TAU*j/12.
			unit.downlight(v(1.82*sin(a),4.103,1.434*cos(a)),.082)
		unit.light(v(0,3.423,.024),MILK,1.687,5.463)
	for s:float in [-1.,1.]:
		for z in [-2.813,2.423]:
			b.light(v(s*6.689,3.001,z),COOL if z<0 else MILK,1.377,5.741)
		b.light(v(s*2.083,3.388,2.516),MILK,1.164,5.261)
		for j in 9:
			b.downlight(v((j-4)*1.702,4.56,3.504*s),.076)
	b.box(v(0,4.456,2.046),v(16.431,.192,.61),pearl,0,false,.079)
	for x in [-5.448,0.,5.448]:
		b.box(v(x,4.357,2.046),v(5.327,.018,.094),mould.edge_light)
