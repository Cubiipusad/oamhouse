extends "res://rooms/ritual_form.gd"
## L05 • Hall of the Foundation Stone, with the double-height H16 antechamber.
## See Toepell, Der sich durchdringende Grundstein, figs. 3 & 6, for the
## soldered 1913 object, as distinct from the interpenetrating drawing.
const COPPER=preload("res://rooms/ritual_copper.gdshader")
const CENTRE=Vector3(1.2,0,0)
const RISE=.274
const GALLERY=Vector3(-8.6625,0,-4.685)
const HIGH=9.65
const LO=4.60
var copper:ShaderMaterial
var caramel:StandardMaterial3D

func build(b,_id:String="foundation"):
	_prepare_room(b)
	copper=ShaderMaterial.new()
	copper.shader=COPPER
	caramel=tint(b,"fabric","b48368",.71)
	_shell(b)
	_gallery(b)
	_linings(b)
	var hall=b.group(CENTRE)
	_room(hall)
	_crown(hall)
	_dais(hall,2.92,RISE,2,.493,rose,vellum)
	_pedestal(hall.group(Vector3(0,RISE,0),-HALF))
	_rostrum(hall.group(Vector3(1.017,RISE,-1.486),.999))
	finish(b)

func _shell(b):
	# Only the northwest 7.425 by 10.63 m bay cuts through the upper level.
	# Each face of the void and the low ceiling terminates at the same edge.
	b.box(Vector3(3.7125,LO+.08,0),Vector3(17.325,.16,20.),"plaster",0,true)
	b.box(Vector3(-8.6625,LO+.08,5.315),Vector3(7.425,.16,9.37),"plaster",0,true)
	b.box(GALLERY+Vector3.UP*(HIGH+.07),Vector3(7.425,.14,10.63),"plaster",0,true)
	var wall=b.group(Vector3(0,0,-10))
	_wall(wall,24.75,LO,-11.25,1.84,2.93)
	_surround(wall.group(Vector3(-11.25,0,0)),1.84,2.93,satin,.12)
	_wall(b.group(Vector3(0,0,10),PI),24.75,LO)
	for side:float in [-1.,1.]:
		_wall(b.group(Vector3(side*12.375,0,0),-side*HALF),20.,LO)
	for spec in [[0.,-5.315,0.,7.425],[3.7125,0.,-HALF,10.63],[0.,5.315,PI,7.425],[-3.7125,0.,HALF,10.63]]:
		var upper=b.group(GALLERY+Vector3(spec[0],LO,spec[1]),spec[2])
		_wall(upper,spec[3],HIGH-LO)
		_panels(upper,spec[3],HIGH-LO,5 if spec[3]<8 else 7,0.,0.,0.,limestone)
		_ledge(upper,spec[3],HIGH-LO,0.,0.,.617)
		upper.box(Vector3(0,.121,.072),Vector3(spec[3],.25,.16),cream)
		upper.box(Vector3(0,.233,.156),Vector3(spec[3],.023,.022),rose)
		upper.box(Vector3(0,.273,.131),Vector3(spec[3],.053,.027),amber)

func _gallery(b):
	# A cascade of hand-cut, asymmetrical glass vanes establishes the scale of
	# the high bay and marks the turn from the public gallery into the hall.
	var g=b.group(GALLERY)
	var lens=_lamp(b,"ffe8c7",.614)
	lens.metallic=.217
	lens.roughness=.214
	g.cyl(Vector3(0,HIGH-.059,0),2.784,.12,cream,false,96)
	for r:float in [2.67,2.335,1.64,.817]:
		g.ring(Vector3(0,HIGH-.131,0),r,.025,satin)
		g.ring(Vector3(0,HIGH-.119,0),r-.074,.026,edge_light)
	for band in 3:
		var count:int=[12,21,33][band]
		var r:float=[.78,1.605,2.31][band]
		for i in count:
			var t:=float(i)/count
			var a:=t*TAU+band*.235
			var y:=4.83+band*.71+.386*sin(a*2.+band*1.2)+.272*cos(a)
			var p:=_circle(r,a,y)
			var l:=.898+.276*cos(a*3.+band)
			g.beam(p+Vector3.UP*l*.81,_circle(r,a,HIGH-.12),.0052,bronze_dark)
			var prism=g.group(p,a+.55)
			prism.cyl(Vector3(0,l*.828,0),.051,.14,rose,false,10,.027)
			prism.cyl(Vector3(0,l*.395,0),.108,l*.761,lens,false,5,.047)
			prism.cyl(Vector3(0,-l*.111,0),.007,l*.258,amber,false,5,.106)
			prism.beam(Vector3(0,.009,.112),Vector3(0,l*.779,.047),.0061,satin)
			prism.beam(Vector3(-.111,.012,.032),Vector3(-.046,l*.777,.014),.0061,edge_light)
			prism.cyl(Vector3(0,.01,0),.111,.037,satin,false,5)
	# The suspended fitting has a corresponding inset in the stone floor.
	for r:float in [2.301,2.367,2.56]:
		g.ring(Vector3(0,.002,0),r,.009,rose if r<2.4 else satin)
	g.light(Vector3(0,6.314,0),Color("ffe5c0"),4.68,7.13)
	g.light(Vector3(0,3.028,0),Color("fff1df"),2.553,6.602)
	var west=b.group(Vector3(-12.375,0,-4.685),HALF)
	_panels(west,10.63,LO,7,0,0,0,limestone)
	for x:float in [-3.86,-2.92,2.92,3.86]:
		west.box(Vector3(x,4.433,.128),Vector3(.113,8.866,.211),vellum,0,false,.049)
		west.box(Vector3(x,4.433,.236),Vector3(.022,8.866,.018),satin)
		west.box(Vector3(x+.066,4.433,.155),Vector3(.013,8.866,.053),hearth)
	west.box(Vector3(0,3.969,.141),Vector3(4.775,7.93,.182),cream,0,false,.071)
	for i in 12:
		west.box(Vector3(0,3.575+i*.107,.239),Vector3(4.764,.045,.055),vellum)
	west.logo(Vector3(0,2.359,.246),.823)
	west.letters(Vector3(0,1.65,.242),"FOUNDATION STONE",.145,3.59,bronze_dark,0,.25)
	west.spot(Vector3(0,4.38,1.311),Vector3(0,2.03,.25),Color("ffe9d0"),4.24,4.76,36)
	var north=b.group(Vector3(-7.592,0,-10))
	_panels(north,5.303,LO,4)
	for i in 4:
		var x:=(i-1.5)*1.27
		north.box(Vector3(x,3.33,.103),Vector3(.022,5.85,.075),satin)

func _linings(b):
	for side:float in [-1.,1.]:
		var rear:=side>0
		var w:=24.75 if rear else 17.325
		var wall=b.group(Vector3(0 if rear else 3.7125,0,side*10.),PI if rear else 0.)
		_panels(wall,w,LO,14 if rear else 10)
		_ledge(wall,w,LO)
		var n:=7 if rear else 5
		var pitch:=w/n
		for j in n:
			var point=wall.group(Vector3(pitch*(j+.5-.5*n),0,0))
			_lamp_bay(point,pitch,j%2==1)
	var west=b.group(Vector3(-12.375,0,5.315),HALF)
	_panels(west,9.37,LO,6)
	_ledge(west,9.37,LO)
	for j in 3:
		_lamp_bay(west.group(Vector3((j-1)*3.123,0,0)),3.123,j!=1)
	var east=b.group(Vector3(12.375,0,0),-HALF)
	_panels(east,20,LO,12)
	_ledge(east,20,LO)
	for side:float in [-1.,1.]:
		_lamp_bay(east.group(Vector3(7.571*side,0,0)),4.5,true)
	_installation(east)

func _lamp_bay(g,pitch:float,lit:bool):
	for side:float in [-1.,1.]:
		var x:=side*(pitch*.5-.071)
		g.box(Vector3(x,1.962,.123),Vector3(.135,3.924,.12),cream,0,false,.022)
		g.box(Vector3(x-side*.048,1.962,.186),Vector3(.012,3.924,.015),satin)
		_bend(g,Vector3(x,3.923,.181),.137,.503,.088,cream)
	if lit:
		var span:=pitch-.573
		g.box(Vector3(0,2.228,.092),Vector3(span,3.286,.054),opal,0,false,.026)
		for n in 12:
			g.box(Vector3(0,.511+.079*n,.165),Vector3(span+.25,.048,.153),vellum,0,false,.016)
		for side:float in [-1.,1.]:
			var x:=side*(.5*span+.027)
			g.box(Vector3(x,2.212,.121),Vector3(.052,3.323,.072),satin)
		g.box(Vector3(0,1.448,.145),Vector3(span+.23,.031,.061),hearth)
		g.spot(Vector3(0,4.083,1.17),Vector3(0,1.739,.094),Color("ffebcf"),2.053,4.685,37)
	else:
		for s:float in [-1.,1.]:
			var x:=s*.088
			g.cyl(Vector3(x,2.452,.225),.055,1.593,satin,false,12)
			g.cyl(Vector3(x,2.517,.23),.058,1.317,edge_light,false,12)
			for y:float in [1.695,3.222]:
				g.box(Vector3(x,y,.135),Vector3(.059,.044,.172),satin)
		g.spot(Vector3(0,3.872,.753),Vector3(0,2.22,.182),Color("ffeacd"),1.536,3.791,42)

func _installation(g):
	# The copper lining is an architectural relief of five folded leaves on
	# either side. Concealed light grazes the face of each successive fold.
	for side:float in [-1.,1.]:
		for i in 6:
			var x:=side*(.377+i*.802)
			var r:=.22+.057*i
			var a:=side*(.471-.054*i)
			var y:=1.99
			g.box(Vector3(x,y,r),Vector3(.921,3.978,.089),opal if i%2==0 else cream,a,false,.023)
			var fin=g.group(Vector3(x,y,r),a)
			fin.box(Vector3(side*.412,0,.068),Vector3(.097,3.974,.059),rose,0,false,.018)
			fin.box(Vector3(side*.361,0,.073),Vector3(.014,3.97,.033),hearth)
		g.spot(Vector3(side*2.16,3.979,1.776),Vector3(side*2.14,1.94,.377),Color("ffead0"),3.085,4.451,41)
	g.box(Vector3(0,.576,.752),Vector3(10.02,1.152,1.401),vellum,0,true,.133)
	for j in 8:
		g.box(Vector3(0,.299+j*.081,1.456),Vector3(9.724,.046,.06),cream)
	g.box(Vector3(0,1.124,.747),Vector3(10.094,.057,1.516),rose,0,false,.027)
	g.box(Vector3(0,1.19,.747),Vector3(10.136,.083,1.527),cream,0,false,.039)
	g.box(Vector3(0,1.089,1.483),Vector3(9.853,.024,.022),hearth)
	# A single raised, house-supplied mark with an opaque backing, fixed to the spine.
	var seal=g.group(Vector3(0,2.611,.452))
	for row in [[.315,1.079,.293,cream],[.468,1.061,.028,satin],[.497,1.006,.079,opal]]:
		seal._place(g._tube(84,1.0),row[3],Basis(Vector3.RIGHT,HALF).scaled_local(Vector3(row[1],row[2],row[1])),Vector3(0,0,row[0]))
	seal.logo(Vector3(0,0,.538),1.176)
	g.spot(Vector3(0,3.873,2.24),Vector3(0,2.414,.989),Color("fff3de"),3.58,3.76,34)

func _room(g):
	# Clear north/south and east/west aisles, with a second set of diagonal
	# aisles between banks. No risers at the rows, for unimpeded standing.
	g.cyl(Vector3(0,.002,0),7.822,.006,tint(g,"carpet","ded5c9",.778),false,144)
	g.cyl(Vector3(0,.006,0),4.916,.006,"tile",false,144)
	for radius:float in [4.145,4.207,4.91,7.802,7.863]:
		g.ring(Vector3(0,.008,0),radius,.009,rose if radius<5. else satin)
	for i in 8:
		var a:=TAU*(i+.5)/8.
		_stalls(g,5.489,a,1.021,3,cashmere,cream,rose)
		_stalls(g,6.954,a,.967,4,hide,cream,satin)
		for row in [[.083,.155,bronze_dark,7.448],[.328,.362,vellum,7.577],[.522,.033,rose,7.601],[.566,.052,cream,7.622]]:
			g.arc(Vector3(0,row[0],0),7.39,row[3],row[1],a-.277,a+.277,row[2])
		_bench_back(g,a)
		var loc:=_circle(5.78,a,3.367)
		g.light(loc,Color("fff1dd"),1.949,6.425)
	g.light(Vector3(.533,3.357,.427),Color("ffead6"),2.462,6.86)
	g.spot(Vector3(-1.006,3.791,-1.471),Vector3(0,1.537,0),Color("fff2da"),6.838,4.774,32).light_specular=.66
	g.spot(Vector3(1.332,3.841,.943),Vector3(0,1.655,0),Color("ffdaac"),4.415,4.771,31).light_specular=.61

func _bench_back(g,a:float):
	for i in 5:
		var t:=a+.112*(i-2)
		g.collider(_circle(7.507,t,.29),Vector3(.848,.577,.191),Vector3(0,t,0))

func _crown(g):
	# Layered, stepped reflector. The overhead profile is shallow and does
	# not intrude into the level above. Every shadow gap has a return.
	for row in [[.034,1.976,4.485,.216,cream],[1.989,2.044,4.358,.156,rose],[2.059,2.147,4.447,.258,edge_light],[2.16,2.266,4.342,.184,satin],[2.27,3.601,4.468,.252,vellum],[3.599,3.719,4.369,.231,rose],[3.789,3.859,4.52,.128,hearth],[3.87,4.322,4.402,.373,cream],[4.242,4.314,4.216,.051,satin],[4.387,5.849,4.518,.137,cream]]:
		g.arc(Vector3(0,row[2],0),row[0],row[1],row[3],0,TAU,row[4])
	g.cyl(Vector3(0,4.399,0),.739,.097,opal,false,84)
	g.ring(Vector3(0,4.357,0),.74,.028,rose)
	for i in 20:
		var t:=TAU*i/20
		g.downlight(_circle(3.237,t,4.339),.085)
		if i%2==0:g.downlight(_circle(1.65,t,4.374),.079)
	for i in 8:
		var a:=(i+.5)*TAU/8.
		for j in 5:g.downlight(_circle(5.753,a+.118*(j-2),4.444),.073)
	g.ring(Vector3(0,4.413,0),5.918,.046,hearth)
	g.ring(Vector3(0,4.423,0),6.018,.052,rose)

func _pedestal(g):
	# The oval stand is in three pieces: turned stone shoe, a copper-ribbed
	# waisted shaft and a slim velvet bed with individual saddles.
	g.collider(Vector3(0,.523,0),Vector3(1.517,1.064,.796))
	g.shade(Vector3.ZERO,1.936,1.152)
	_ellipse(g,1.066,.622,.047,.094,bronze_dark)
	_ellipse(g,1.063,.619,.107,.034,rose)
	_ellipse(g,1.012,.579,.156,.074,vellum)
	_ellipse(g,.933,.534,.199,.03,hearth)
	var curve=[]
	for i in 25:
		var t:=i/24.
		var weight:=pow(absf(2.*t-1.),2.317)
		curve.append([.564+.284*weight,.921-.708*t,.305+.173*weight])
	_turned(g,curve,opal,84)
	for i in 20:
		var a:=TAU*i/20.
		var odd:=i%2==1
		for j in 12:
			var u:Array=curve[j*2]
			var v:Array=curve[j*2+2]
			g.beam(Vector3(u[0]*sin(a),u[1],u[2]*cos(a)),Vector3(v[0]*sin(a),v[1],v[2]*cos(a)),.0086 if odd else .0141,rose)
	_ellipse(g,.876,.481,.917,.044,rose)
	_ellipse(g,.893,.51,.947,.022,amber)
	_ellipse(g,.949,.56,.991,.077,vellum)
	_ellipse(g,.948,.559,1.043,.029,rose)
	_ellipse(g,.866,.489,1.061,.016,tint(g,"fabric","453830",.744))
	_ellipse(g,.691,.346,1.076,.017,bronze_dark)
	# The transverse face plane lies slightly off the pedestal's centre.
	# Radii are circumradii, hence total length ~.9695 m along the common axis.
	var ratio:=sqrt((5.+2.*sqrt(5.))/15.)
	var seam:=Vector3(-(.34-.27)*ratio,1.431,0.)
	for s:float in [-1.,1.]:
		var radius:=.34 if s>0 else .27
		var p:=seam+Vector3.RIGHT*(s*ratio*radius)
		_dodecahedron(g,p,s,radius,ratio)
		var centre:=p.x-s*.18759247*radius
		var delta:=p.y-.98224695*radius-1.084
		g.cyl(Vector3(centre,1.084+.5*delta,0),.067,delta,rose,false,24,.042)
		g.cyl(Vector3(centre,1.087+delta,0),.051,.018,bronze_dark,false,24)
		for j:float in [-1.,1.]:
			var corner:=p+Vector3(s*.18759247,-.79465447,j*.57735027)*radius
			var base:=Vector3(corner.x,1.084,corner.z)
			g.beam(base,corner,.013,satin)
			g.ball(corner,Vector3.ONE*.033,bronze_dark)
	g.collider(Vector3(0,1.34,0),Vector3(1.035,.582,.557))

func _dodecahedron(g,p:Vector3,sign_x:float,r:float,k:float):
	# Four regular rings perpendicular to the common axis. Their relative
	# offsets give twelve true planar pentagons and thirty equal edges.
	var rings=[]
	for j in 4:
		var x:float=[-k,-.187592474,.187592474,k][j]
		var d:=sqrt(1.-x*x)
		var row=PackedVector3Array()
		for i in 5:
			var a:=TAU*i/5.+(.0 if j<2 else PI/5.)
			row.append(p+r*Vector3(sign_x*x,-d*cos(a),d*sin(a)))
		rings.append(row)
	if sign_x>0.:
		_facet(g,rings[0],p)
	_facet(g,rings[3],p)
	for i in 5:
		var n:=(i+1)%5
		_facet(g,[rings[0][i],rings[0][n],rings[1][n],rings[2][i],rings[1][i]],p)
		_facet(g,[rings[3][i],rings[3][n],rings[2][n],rings[1][n],rings[2][i]],p)

func _facet(g,points,centre:Vector3):
	var xf:Transform3D=g.xf
	var mid:=Vector3.ZERO
	for point in points:mid+=point*.2
	var n:=(mid-centre).normalized()
	var normal:=xf.basis*n
	var copperware:=_pieces(g,copper)
	var bevel:=_pieces(g,rose)
	for j in 5:
		var a:Vector3=points[j]
		var c:Vector3=points[(j+1)%5]
		if (a-mid).cross(c-mid).dot(n)>0.:
			var swap:=a
			a=c
			c=swap
		var aa:=a.lerp(mid,.024)+n*.0017
		var cc:=c.lerp(mid,.024)+n*.0017
		for point:Vector3 in [mid,aa,cc]:
			copperware.set_normal(normal)
			copperware.set_uv(Vector2(point.x+point.z,point.y))
			copperware.add_vertex(xf*point)
		var edge:=xf.basis*(n+((a+c)*.5-mid).normalized()*.475).normalized()
		_quad(bevel,xf*a,xf*aa,xf*cc,xf*c,edge,edge)

func _rostrum(g):
	g.shade(Vector3.ZERO,.738,.605)
	g.collider(Vector3(0,.52,0),Vector3(.59,1.042,.476))
	_ellipse(g,.404,.28,.026,.052,bronze_dark,48)
	_ellipse(g,.399,.277,.063,.022,rose,48)
	_turned(g,[[.381,1.029,.239],[.361,.996,.231],[.23,.791,.127],[.175,.511,.115],[.222,.189,.151],[.368,.072,.234]],cream,56)
	for s:float in [-1.,1.]:
		g.beam(Vector3(s*.178,.074,-.13),Vector3(s*.108,.512,-.094),.013,rose)
		g.beam(Vector3(s*.108,.512,-.094),Vector3(s*.222,1.017,-.176),.013,rose)
	_ellipse(g,.417,.276,1.041,.037,rose,56)
	_ellipse(g,.408,.27,1.072,.027,slate,56)
	_microphone(g,Vector3(-.244,1.088,-.109),.343,true)
	_tablet(g,Vector3(.039,1.087,.05),0.)
