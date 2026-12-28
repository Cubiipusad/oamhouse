extends "res://rooms/ritual_form.gd"
## L05 • Hall of the Foundation Stone. The low gallery in the north is the
## underside of the Watch level. The main auditorium opens out to 9.68 m.
## Toepell, Der sich durchdringende Grundstein, figs. 3 & 6, records the
## soldered 1913 copper object, as distinct from the interpenetrating drawing.
const COPPER=preload("res://rooms/ritual_copper.gdshader")
const HIGH=9.68
const LO=4.60
const W=12.375
const RISE=.548
const SPAN=1.633
const ROW=2.656
const RAKING=.136
const BACK=ROW-5.5*SPAN
var copper:ShaderMaterial
var ash:StandardMaterial3D
var canvas:StandardMaterial3D
var enamel:StandardMaterial3D
var saddle:StandardMaterial3D

func build(b,_id:String="foundation"):
	_prepare_room(b)
	copper=ShaderMaterial.new()
	copper.shader=COPPER
	# The window controller supplies both the local dimmer and outdoor light.
	glazings["reflected light • copper"]=copper
	ash=tint(b,"fabric","bca58e",.734)
	canvas=tint(b,"stone","d9c9b2",.422)
	enamel=tint(b,"ivory","f8f0e2",.286)
	saddle=tint(b,"brass","af6949",.189)
	_envelope(b)
	_balcony(b)
	var wall=b.group(Vector3(0,0,10.),PI)
	_front(wall)
	_platform(wall)
	_pedestal(b.group(Vector3(0,RISE,7.17),PI))
	_rostrum(b.group(Vector3(2.947,RISE,6.927),-.117))
	for side:float in [-1.,1.]:
		_banks(b,side)
		_sides(b.group(Vector3(W*side,0,0),-HALF*side),side)
	_lantern(b)
	finish(b)

func _envelope(b):
	# A continuous low entrance lobby conceals the asymmetrical structural
	# overhang. The room-facing return starts exactly over the last rows.
	# Seat the bulkhead on a rebate. The horizontal slab used to run
	# through the upstand, leaving coincident faces at the change of height.
	b.box(Vector3(0,LO+.089,-7.142),Vector3(2.*W,.178,5.716),"plaster",0,true)
	b.box(Vector3(0,HIGH+.082,2.93),Vector3(2.*W,.164,14.14),"plaster",0,true)
	var north=b.group(Vector3(0,0,-10))
	_wall(north,W*2.,LO,-11.25,1.84,2.93)
	_surround(north.group(Vector3(-11.25,0,0)),1.84,2.93,satin,.12)
	_panels(north,22.521,LO,15,1.109)
	_ledge(north,2.*W,LO)
	for side:float in [-1.,1.]:
		_wall(b.group(Vector3(W*side,0,-7.07),-side*HALF),5.86,LO)
		_wall(b.group(Vector3(W*side,0,2.93),-side*HALF),14.14,HIGH)
		var wing=north.group(Vector3(side*5.455,0,.069))
		for j in 11:
			wing.box(Vector3(0,1.417+j*.104,.046),Vector3(5.616,.061,.072),enamel,0,false,.019)
		for x in [-2.942,2.942]:
			wing.box(Vector3(x,1.927,.089),Vector3(.17,3.833,.123),enamel,0,false,.044)
			wing.box(Vector3(x,1.927,.153),Vector3(.022,3.672,.018),satin)
	north.box(Vector3(0,2.197,.151),Vector3(4.462,2.911,.184),enamel,0,false,.073)
	north.letters(Vector3(0,2.261,.25),"FOUNDATION STONE",.164,3.955,bronze_dark,0.,.212)
	north.box(Vector3(0,1.919,.244),Vector3(1.148,.014,.012),rose)
	north.spot(Vector3(0,3.848,.896),Vector3(0,2.163,.26),Color("ffe8cd"),1.749,3.687,44)

func _balcony(b):
	# The head of the hall is a fluted stone fascia, with light reflected
	# across the angled upper panels and a continuous edge over the lobby.
	var high=b.group(Vector3(0,LO,-4.14))
	_wall(high,2.*W,HIGH-LO)
	_panels(high,2.*W,HIGH-LO,15,0.,0.,0.,canvas)
	_ledge(high,2.*W,HIGH-LO,0.,0.,.797)
	high.box(Vector3(0,.209,.139),Vector3(2.*W,.536,.658),vellum,0,false,.067)
	high.box(Vector3(0,-.066,.138),Vector3(2.*W-.151,.036,.478),satin)
	high.box(Vector3(0,-.087,.138),Vector3(2.*W-.174,.027,.174),hearth)
	high.box(Vector3(0,.477,.419),Vector3(2.*W,.052,.126),satin)
	high.box(Vector3(0,.524,.334),Vector3(2.*W,.052,.195),hearth)
	for j in 13:
		var x:=(j-6)*1.825
		high.box(Vector3(x,2.267,.213),Vector3(.167,3.418,.262),enamel,0,false,.04)
		high.box(Vector3(x,2.234,.349),Vector3(.041,3.349,.038),satin,0,false,.017)
		_bend(high,Vector3(x,3.973,.344),.167,.904,.135,enamel)
	for i in 7:
		var x:=(i-3)*3.399
		var p:=Vector3(x,4.443,-7.093)
		b.box(p,Vector3(3.018,.252,4.648),vellum,0,false,.095)
		b.box(p-Vector3.UP*.128,Vector3(2.963,.041,4.59),satin,0,false,.018)
		b.box(p-Vector3.UP*.156,Vector3(2.866,.033,4.473),hearth,0,false,.015)
		b.box(p-Vector3.UP*.218,Vector3(2.681,.134,4.309),enamel,0,false,.061)
		for z:float in [-1.648,1.648]:
			for s:float in [-1.,1.]:b.downlight(p+Vector3(.852*s,-.284,z),.072)
		b.light(p-Vector3.UP*1.176,Color("ffeddb"),1.229,4.868)
		if i%2==1:high.spot(Vector3(x,4.246,1.013),Vector3(x,1.274,.124),Color("fff2da"),2.823,5.179,37.)

func _sides(g,side:float):
	var tall=g.group(Vector3(2.93*side,0,0))
	_panels(tall,14.132,HIGH,8)
	_ledge(tall,14.128,HIGH,0.,0.,.891)
	for n in 4:
		var f=tall.group(Vector3((n-1.5)*3.516,0,0))
		f.box(Vector3(0,4.88,.102),Vector3(2.631,6.115,.065),opal,0,false,.027)
		for i in 14:
			f.box(Vector3(0,.493+.093*i,.131),Vector3(2.725,.047,.137),enamel,0,false,.021)
		for s:float in [-1.,1.]:
			f.box(Vector3(1.351*s,4.871,.109),Vector3(.059,6.267,.09),satin,0,false,.021)
			f.box(Vector3(1.673*s,4.148,.229),Vector3(.165,8.296,.347),vellum,0,false,.052)
			_bend(f,Vector3(1.673*s,8.296,.401),.173,1.178,.181,enamel)
			f.box(Vector3(1.562*s,4.054,.214),Vector3(.019,8.107,.144),amber)
		for row in [[1.776,satin],[7.978,enamel],[8.049,satin]]:
			f.box(Vector3(0,row[0],.131),Vector3(2.812,.061,.13),row[1])
		f.spot(Vector3(0,7.767,1.133),Vector3(0,3.647,.153),Color("ffedcf"),2.969,6.465,26)
		f.light(Vector3(0,3.517,1.576),Color("fff2e4"),1.46,5.097)
	var low=g.group(Vector3(-7.07*side,0,0))
	_panels(low,5.829,LO,4)
	_ledge(low,5.83,LO)
	for s:float in [-1.,1.]:
		low.cyl(Vector3(s*1.224,2.163,.176),.071,1.271,satin)
		low.cyl(Vector3(s*1.224,2.163,.176),.074,1.166,edge_light)
		for y:float in [1.547,2.784]:low.box(Vector3(s*1.224,y,.087),Vector3(.096,.049,.175),satin)

func _front(g):
	# Real south glazing each side of the emblem wall. The metal reveal has
	# a full-depth sill and narrow transoms, with clear glass between.
	g.box(Vector3(0,HIGH*.5,-.079),Vector3(16.72,HIGH,.158),vellum,0,true)
	_ledge(g,W*2.,HIGH,0.,0.,.866)
	for side:float in [-1.,1.]:
		var x:=9.89*side
		g.box(Vector3(x,.6,-.079),Vector3(3.06,1.2,.158),vellum,0,true)
		g.box(Vector3(x,8.935,-.079),Vector3(3.06,1.49,.158),vellum,0,true)
		g.box(Vector3(side*11.8975,HIGH*.5,-.079),Vector3(.955,HIGH,.158),vellum,0,true)
		g.quad(Vector3(x,4.695,-.029),3.06,6.99,"glass")
		g.collider(Vector3(x,4.695,-.029),Vector3(3.06,6.99,.076))
		for s:float in [-1.,1.]:
			g.box(Vector3(x+s*1.518,4.695,.004),Vector3(.087,7.231,.241),nickel)
			g.box(Vector3(x+s*1.611,4.161,.052),Vector3(.133,8.322,.336),enamel)
			g.box(Vector3(x+s*1.236,4.695,.016),Vector3(.038,6.999,.148),satin)
		for y:float in [1.232,3.029,7.202,8.134]:
			g.box(Vector3(x,y,.034),Vector3(3.042,.071,.174),nickel)
		g.box(Vector3(x,1.154,.063),Vector3(3.263,.127,.395),enamel)
		g.box(Vector3(x,4.658,.049),Vector3(.061,7.005,.15),nickel)
		# Wings of pale stone step behind the bright copper-edged folds.
		for j in 4:
			var xx:=side*(5.357+.714*j)
			g.box(Vector3(xx,4.057,.274),Vector3(.691,8.116,.563),vellum,side*.173,false,.051)
			g.box(Vector3(xx-side*.296,4.053,.579),Vector3(.047,8.106,.074),satin)
		g.light(Vector3(x,4.86,1.937),Color("cbe2ed"),2.183,7.326)
	_installation(g)

func _installation(g):
	# A scaled version of the original fluted OAM elevation and disc. The
	# high crest leaves the foundation stone visible against unbroken light.
	for side:float in [-1.,1.]:
		for i in 6:
			var x:=side*(.377+i*.802)
			var r:=.22+.057*i
			var a:=side*(.471-.054*i)
			g.box(Vector3(x,4.187,r),Vector3(.921,8.368,.089),opal if i%2==0 else enamel,a,false,.023)
			var fin=g.group(Vector3(x,4.187,r),a)
			fin.box(Vector3(side*.412,0,.068),Vector3(.097,8.366,.059),saddle,0,false,.018)
			fin.box(Vector3(side*.361,0,.073),Vector3(.014,8.362,.033),hearth)
		g.spot(Vector3(side*2.167,8.265,2.109),Vector3(side*2.14,3.066,.377),Color("ffead0"),4.648,7.879,28)
	g.box(Vector3(0,1.026,.531),Vector3(10.02,1.361,1.014),vellum,0,true,.097)
	for j in 8:
		g.box(Vector3(0,.858+j*.081,1.038),Vector3(9.724,.046,.06),enamel)
	g.box(Vector3(0,1.676,.536),Vector3(10.094,.057,1.067),saddle,0,false,.027)
	g.box(Vector3(0,1.744,.536),Vector3(10.136,.083,1.109),enamel,0,false,.039)
	g.box(Vector3(0,1.641,1.057),Vector3(9.853,.024,.022),hearth)
	var seal=g.group(Vector3(0,4.927,.413))
	for row in [[.315,1.788,.339,enamel],[.496,1.732,.086,satin],[.568,1.655,.081,opal]]:
		seal._place(g._tube(104,1.0),row[3],Basis(Vector3.RIGHT,HALF).scaled_local(Vector3(row[1],row[2],row[1])),Vector3(0,0,row[0]))
	seal.logo(Vector3(0,0,.616),1.946)
	g.spot(Vector3(0,7.869,3.203),Vector3(0,4.751,.989),Color("fff3de"),5.783,6.12,34)

func _platform(g):
	g.box(Vector3(0,RISE*.5,2.068),Vector3(15.834,RISE,4.136),"tile",0,true,.029)
	var run:=1.677
	var pitch:=atan2(RISE,run)
	for j in 4:
		var h:=RISE*(4.-j)/4.
		var w:=15.973+.221*j
		var z:=4.136+run*(j+.5)*.25
		g.box(Vector3(0,h*.5-.024,z),Vector3(w-.008,h-.048,run*.25),vellum,0,false,.023)
		g.box(Vector3(0,h-.029,z),Vector3(w+.008,.058,run*.25+.009),"tile",0,false,.018)
		g.box(Vector3(0,h-.024,z+.214),Vector3(w-.043,.044,.024),satin)
		g.box(Vector3(0,h-.081,z+.211),Vector3(w-.039,.021,.009),hearth)
	g.collider(Vector3(0,RISE*.5-cos(pitch)*.073,4.136+run*.5-sin(pitch)*.073),Vector3(16.544,.146,Vector2(run,RISE).length()+.016),Vector3(pitch,0,0))
	for z in [3.828,3.914]:g.box(Vector3(0,RISE+.001,z),Vector3(15.534,.004,.018),saddle)
	for s:float in [-1.,1.]:
		g.spot(Vector3(s*1.303,5.397,4.611),Vector3(0,1.761,2.717),Color("ffefdb"),6.761,6.19,24.).light_specular=.83

func _banks(b,s:float):
	# A level 3.12 m processional path between two raked seating banks.
	# Parallel stepped aisles on both sides of each bank lead down to the
	# cross-aisle and up from the entrance. All collision pitches <= .325.
	var deck=tint(b,"carpet","d0c7b8",.863)
	var mid:=6.152*s
	for j in 6:
		var z:=ROW-SPAN*j
		var y:=.014+j*RAKING
		var h:=y+.019
		b.box(Vector3(mid,y-h*.5,z),Vector3(6.896,h,SPAN),deck,0,true)
		b.box(Vector3(mid,y-.036,z+SPAN*.5),Vector3(6.902,.062,.024),satin)
		for k in 7:
			var x:=mid+.955*(k-3)
			_stall(b,Vector3(x,y,z),0.,cashmere if j%2==0 else hide,enamel,satin)
		# The back rail conceals the stepped upstands under the chairs.
		b.box(Vector3(mid,y+.191,z-.421),Vector3(6.865,.389,.083),canvas,0,false,.039)
		b.box(Vector3(mid,y+.387,z-.421),Vector3(6.887,.033,.097),satin,0,false,.016)
	var height:=.014+5.*RAKING
	for x:float in [2.131,10.181]:
		for j in 6:
			var z:=ROW-SPAN*j
			var y:=.014+j*RAKING
			# The enamel takes the full top face. Recess the stone substrate
			# on every tread, including the five short steps at the back.
			b.box(Vector3(x*s,y*.5-.031,z),Vector3(1.134,y+.016,SPAN-.006),vellum)
			b.box(Vector3(x*s,y-.019,z),Vector3(1.144,.038,SPAN),enamel)
			if j==0:continue
			b.box(Vector3(x*s,y-.023,z-SPAN*.5+.021),Vector3(1.134,.032,.051),satin)
			b.box(Vector3(x*s,y-.069,z-SPAN*.5+.003),Vector3(1.06,.018,.013),hearth)
			b.box(Vector3(x*s,y-.038,z+SPAN*.5),Vector3(1.142,.024,.015),satin)
			for q:float in [-1.,1.]:
				b.box(Vector3(x*s+q*.398,y-.076,z+SPAN*.5),Vector3(.289,.016,.019),edge_light)
		var slope:=atan2(RAKING,SPAN)
		var run:=5.*SPAN
		b.collider(Vector3(x*s,(height+.014)*.5-.08*cos(slope),ROW-.5*run-.08*sin(slope)),Vector3(1.15,.16,Vector2(run,height-.014).length()+.012),Vector3(slope,0,0))
		b.collider(Vector3(x*s,height-.079,BACK+SPAN*.25),Vector3(1.151,.158,SPAN*.5+.015))
		var rise:=height
		var climb:=2.153
		var rot:=atan2(rise,climb)
		for j in 5:
			var z:=BACK-climb*(j+.5)/5.
			var y:=rise*(5-j)/5.
			b.box(Vector3(x*s,(y-.037)*.5,z),Vector3(1.139,y-.037,.427),vellum)
			b.box(Vector3(x*s,y-.022,z),Vector3(1.153,.044,.433),enamel,0,false,.011)
			b.box(Vector3(x*s,y-.052,z-.219),Vector3(1.137,.016,.021),hearth)
		b.collider(Vector3(x*s,rise*.5-.064*cos(rot),BACK-climb*.5+.064*sin(rot)),Vector3(1.151,.128,Vector2(climb,rise).length()+.012),Vector3(-rot,0,0))
	# Solid fascias finish the raked banks against the reception lobby.
	b.box(Vector3(mid,.754,BACK-.119),Vector3(6.93,1.503,.251),vellum,0,true,.068)
	for k in 8:
		b.box(Vector3(mid,.314+k*.094,BACK-.244),Vector3(6.667,.041,.079),enamel,0,false,.018)
	b.box(Vector3(mid,1.477,BACK-.116),Vector3(6.972,.046,.311),satin,0,false,.021)
	b.box(Vector3(mid,1.529,BACK-.116),Vector3(6.986,.077,.347),enamel,0,false,.032)
	for x:float in [1.438,1.496]:
		b.box(Vector3(s*x,.002,-2.027),Vector3(.016,.005,12.472),satin)
	b.box(Vector3(s*1.467,.002,-8.273),Vector3(.079,.005,.051),satin)

func _vault_wing(b,side:float):
	# The transverse slots follow the pitch of the stone soffit. Their
	# bezels and the diffuser occupy separate recesses in the same plane.
	var wing=b.group(Vector3(side*6.576,9.067,2.93))
	wing.rotation.z=-side*.082
	wing.xf=b.xf*wing.transform
	for j in 6:
		var z:=(j-2.5)*2.107
		wing.box(Vector3(0,.123,z),Vector3(8.977,.246,2.084),enamel,0,false,.043)
		var trim=wing.group(Vector3(0,0,z))
		trim.box(Vector3(0,-.006,0),Vector3(7.72,.043,.238),satin,0,false,.02)
		trim.box(Vector3(0,-.029,0),Vector3(7.622,.019,.164),bronze_dark,0,false,.008)
		trim.box(Vector3(0,-.042,0),Vector3(7.553,.021,.116),edge_light,0,false,.008)
	for x:float in [-4.477,4.477]:
		wing.box(Vector3(x,.083,0),Vector3(.048,.239,12.648),satin)
	# A continuous rail catches the springing of the lateral pilasters.
	b.box(Vector3(side*11.196,8.998,2.93),Vector3(.382,.701,12.64),vellum,0,false,.057)
	b.box(Vector3(side*11.019,8.632,2.93),Vector3(.113,.044,12.637),satin)
	b.box(Vector3(side*11.226,8.658,2.93),Vector3(.241,.063,12.632),hearth)

func _lantern(b):
	# Three concentric opal fittings mark the centre aisle, with a
	# stepped reveal between the lower spine and each sloping wing.
	b.box(Vector3(0,9.36,2.93),Vector3(4.351,.526,12.786),vellum,0,false,.077)
	b.box(Vector3(0,9.091,2.93),Vector3(4.193,.067,12.686),satin,0,false,.031)
	b.box(Vector3(0,9.044,2.93),Vector3(4.061,.087,12.579),cream,0,false,.041)
	for side:float in [-1.,1.]:
		_vault_wing(b,side)
		b.box(Vector3(side*2.17,9.23,2.93),Vector3(.044,.084,12.585),hearth)
		for z in [-1.83,3.839,7.476]:
			b.light(Vector3(side*5.858,5.949,z),Color("fff0dc"),4.263,9.06)
	for j in range(-1,2):
		var lum=b.group(Vector3(0,9.,2.93+4.13*j))
		lum.cyl(Vector3.UP*.016,1.438,.081,satin,false,80)
		lum.cyl(-Vector3.UP*.027,1.393,.037,opal,false,80)
		lum.cyl(-Vector3.UP*.08,1.304,.109,enamel,false,80,1.355)
		lum.ring(-Vector3.UP*.126,1.292,.021,satin)
		lum.cyl(-Vector3.UP*.14,1.221,.029,edge_light,false,80)
		lum.cyl(-Vector3.UP*.176,.271,.073,satin,false,56)
		lum.cyl(-Vector3.UP*.219,.218,.027,cream,false,56)
	b.light(Vector3(0,4.686,2.453),Color("fff4e5"),2.976,8.972)
	b.light(Vector3(0,6.263,-1.686),Color("fff0d6"),3.013,8.913)

func _pedestal(g):
	# A luminous oval drum, champagne-metal lip and two discrete copper
	# cradles. Each cup supports the low vertex and the two adjacent faces.
	g.collider(Vector3(0,.565,0),Vector3(1.847,1.131,.908))
	g.shade(Vector3.ZERO,2.349,1.274)
	for row in [[1.161,.651,.052,.104,bronze_dark],[1.146,.636,.121,.037,satin],
			[1.09,.593,.172,.074,enamel],[.939,.51,.22,.028,hearth]]:
		_ellipse(g,row[0],row[1],row[2],row[3],row[4])
	_turned(g,[[1.032,1.062,.57],[.937,.994,.506],[.853,.889,.454],[.773,.463,.407],[.795,.331,.421],[.914,.231,.509]],opal,112)
	for i in 6:
		var rx:=.794+.008*i
		_turned(g,[[rx,.343-.017*i,.428+.005*i],[rx-.006,.337-.017*i,.424+.005*i]],satin)
	for row in [[1.027,.549,1.051,.036,hearth],[1.099,.604,1.083,.041,saddle],
			[1.118,.615,1.14,.077,enamel],[1.069,.591,1.185,.021,satin],[.993,.533,1.208,.029,slate]]:
		_ellipse(g,row[0],row[1],row[2],row[3],row[4])
	for i in 2:
		var r:=.888-.047*i
		_turned(g,[[r,1.224,r*.51],[r+.009,1.224,(r+.009)*.51]],satin)
	var ratio:=sqrt((5.+2.*sqrt(5.))/15.)
	var seam:=Vector3(-(.34-.27)*ratio,1.636,0.)
	for s:float in [-1.,1.]:
		var radius:=.34 if s>0 else .27
		var p:=seam+Vector3.RIGHT*(s*ratio*radius)
		_dodecahedron(g,p,s,radius,ratio)
		var x:=p.x-s*.18759247*radius
		var delta:=p.y-.98224695*radius-1.224
		g.cyl(Vector3(x,1.235,0),radius*.586,.026,saddle,false,56,radius*.495)
		g.cyl(Vector3(x,1.254,0),radius*.461,.017,satin,false,56)
		g.cyl(Vector3(x,1.239+.5*delta,0),.083,delta-.031,saddle,false,36,.034)
		g.cyl(Vector3(x,1.226+delta,0),.038,.013,bronze_dark,false,24)
		for j:float in [-1.,1.]:
			var corner:=p+Vector3(s*.18759247,-.79465447,j*.57735027)*radius
			var base:=Vector3(x,1.254,.041*j)
			g.beam(base,corner,.011,satin)
			g.ball(corner,Vector3.ONE*.029,bronze_dark)
	g.collider(Vector3(0,1.53,0),Vector3(1.035,.582,.557))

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
	g.shade(Vector3.ZERO,1.192,.788)
	g.collider(Vector3(0,.558,0),Vector3(.962,1.113,.587))
	for row in [[.621,.372,.043,.084,bronze_dark],[.611,.369,.097,.032,satin],[.583,.345,.128,.033,enamel],[.546,.321,.156,.026,hearth]]:
		_ellipse(g,row[0],row[1],row[2],row[3],row[4],64)
	_turned(g,[[.538,1.057,.284],[.498,.986,.259],[.412,.791,.214],[.381,.511,.198],[.392,.297,.209],[.483,.166,.276]],vellum,68)
	for s:float in [-1.,1.]:
		var wing=g.group(Vector3(.389*s,0,0))
		wing.block(Vector3(.036*s,.548,.016),Vector3(.081,.799,.321),satin,Vector3(-.037,0,.187*s))
		wing.block(Vector3(.068*s,.553,.016),Vector3(.051,.797,.285),enamel,Vector3(-.037,0,.187*s))
		wing.block(Vector3(.091*s,.558,.017),Vector3(.027,.796,.059),edge_light,Vector3(-.037,0,.187*s))
	for i in 9:
		var y:=.388+i*.048
		g.box(Vector3(0,y,-.203),Vector3(.571,.021,.061),enamel,0,false,.01)
	g.logo(Vector3(0,.852,-.238),.189,PI)
	for row in [[.561,.337,1.038,.051,satin],[.595,.349,1.079,.047,enamel],[.583,.336,1.109,.019,hearth],[.622,.372,1.136,.046,bronze_dark],[.61,.359,1.166,.024,slate]]:
		_ellipse(g,row[0],row[1],row[2],row[3],row[4],64)
	for s:float in [-1.,1.]:
		_microphone(g,Vector3(s*.336,1.181,-.167),-s*.511,true)
	_tablet(g,Vector3(0,1.178,.083),0.)
