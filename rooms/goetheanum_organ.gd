extends RefCounted
## West organ, chamber and singers' gallery. The gallery bows out between
## the first columns. The central pipe field rises above the four flanks.
## GA 288 plates 29–30, and the installed case in Fäth p. 136.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const SIDES=[-1.,1.]
var wood=Surface.new()
var metal=Surface.new()
var m

func build(g,materials):
	m=materials
	wood.has_uv=true
	_loft()
	_screen(g)
	for side in SIDES:_carving(side)
	_instrument(g)
	g._place(wood.mesh(),m.relief,Basis.IDENTITY,Vector3.ZERO)
	var alloy=ShaderMaterial.new()
	alloy.shader=preload("res://rooms/goetheanum_pipe.gdshader")
	g._place(metal.mesh(),alloy,Basis.IDENTITY,Vector3.ZERO)
	g.spot(Vector3(-1.411,8.671,3.514),Vector3(.833,6.294,.121),Color("ffe4c2"),2.622,8.44,29.)
	g.spot(Vector3(1.41,5.359,3.408),Vector3(-.524,8.991,.361),Color("ffeede"),2.192,8.122,33.)

func _timber(p:Vector3,tint:float,tone:Color=Color("c99970"),grain:Vector2=Vector2.INF):
	if grain==Vector2.INF:grain=Vector2(p.x+p.z*.733,p.y)
	var i=wood.vertex(p,tint,grain*Vector2(.963,.622))
	wood.colours[i]*=tone
	return i

# Sections sweep uninterrupted under the aperture, around the cantilever
# and over the balcony rail. Small steps in the profile catch the light.
func _loft():
	var n=92
	var grid=[]
	for k in n+1:
		var u=2.*k/n-1.
		var a=absf(u)
		var h=3.218+.179*a*a
		var top=4.353+.224*a*a+.142*smoothstep(.74,1.,a)
		var z=1.798-.344*a*a
		var row=[
			Vector3(-2.532,3.315,.728),
			Vector3(-.561,h,.76),Vector3(.731,h,.721),
			Vector3(z-.629,h+.066,.791),Vector3(z-.402,h+.146,.858),
			Vector3(z-.206,h+.321,.964),Vector3(z-.171,h+.38,.927),
			Vector3(z-.168,h+.412,.771),Vector3(z-.204,h+.448,.829),
			Vector3(z-.234,top-.568,.806),Vector3(z-.174,top-.431,.96),
			Vector3(z-.103,top-.354,.997),Vector3(z-.019,top-.192,1.079),
			Vector3(z,top-.136,.956),Vector3(z+.018,top-.094,.987),
			Vector3(z+.011,top-.024,1.048),Vector3(z-.026,top,1.053),
			Vector3(z-.148,top,.99),Vector3(z-.186,top-.042,.939),
			Vector3(z-.257,top-.439,.814),Vector3(-2.532,3.857,.81)
		]
		grid.append(row)
	for j in grid[0].size():
		for k in n+1:
			var x=(2.*k/n-1.)*2.954
			var v=grid[k][j]
			var p=Vector3(x,v.y,v.x)
			var index=_timber(p,v.z,Color("bd936e"),Vector2(v.y+.71*v.x,x))
			if j and k:wood.band(index,n+1)
	for side in SIDES:
		var x=side*2.954
		var section=grid[0 if side<0 else n]
		var loop=PackedVector2Array()
		var start=wood.vertices.size()
		for v in section:
			loop.append(Vector2(v.y,v.x))
			_timber(Vector3(x,v.y,v.x),v.z,Color("bd936e"))
		var faces=Geometry2D.triangulate_polygon(loop)
		for j in range(0,faces.size(),3):
			var a=start+faces[j]
			var b=start+faces[j+1]
			var c=start+faces[j+2]
			if side>0:wood.triangle(a,c,b)
			else:wood.triangle(a,b,c)

# Faceted section for carved members. The profile rolls into a bevel and
# drops sharply behind the front ridge. Width varies along the path.
func _mould(knots:Array,side:float=1.,tone=Color("d7af85"),depth:=1.):
	# A shallow bowed rail spans the whole width. Both sides share a
	# common section through its middle. Keep the canopy apex sharp.
	if knots[0].x==0. and knots[0].y<5.5:
		if side<0.:return
		var full=[]
		for k in range(knots.size()-1,0,-1):
			var knot=knots[k]
			knot.x=-knot.x
			full.append(knot)
		full.append_array(knots)
		knots=full
	var points=Surface.curve(knots,7)
	var section=[Vector3(1.,-.764,.75),Vector3(1.,-.024,.899),Vector3(.977,.098,.974),
		Vector3(.883,.171,1.026),Vector3(.096,.572,1.038),Vector3(.031,.59,1.034),
		Vector3(-.021,.576,.993),Vector3(-.869,.139,.925),Vector3(-.969,.076,.885),
		Vector3(-1.,-.046,.816),Vector3(-1.,-.773,.682),
		Vector3(1.,-.764,.75)]
	var along=0.
	var prev=Vector3.ZERO
	var base=wood.vertices.size()
	for i in points.size():
		var v=points[i]
		var a=points[maxi(i-1,0)]
		var b=points[mini(i+1,points.size()-1)]
		var p=Vector3(v.x*side,v.y,v.z)
		var tangent=Vector3((b.x-a.x)*side,b.y-a.y,b.z-a.z).normalized()
		var right=Vector3.BACK.cross(tangent).normalized()
		var normal=tangent.cross(right)
		if i:along+=prev.distance_to(p)
		prev=p
		for j in section.size():
			var c=section[j]
			var q=p+v.w*(right*c.x+normal*c.y*depth)
			var index=_timber(q,c.z,tone,Vector2(c.x*v.w+.25*v.z,along))
			if j and i:wood.band(index,section.size())
	# Close exposed cut ends. The opposite cap normally enters a rail.
	for sign in SIDES:
		var first=base if sign<0 else base+(points.size()-1)*section.size()
		var start=wood.vertices.size()
		for j in section.size()-1:
			var k=first+j
			_timber(wood.vertices[k],.887,tone)
		for j in range(1,section.size()-2):
			if sign<0:wood.triangle(start,start+j,start+j+1)
			else:wood.triangle(start,start+j+1,start+j)

func _screen(g):
	# The splayed top continues behind the two leaves and disappears into
	# the western beam. Recessed dark stock makes the pipe mouths legible.
	# Return the hall lining over the back of the beech foyer wall.
	# Its face sits 25 mm proud of that partition, beneath the drum.
	g.box(Vector3(0.,6.802,-2.317),Vector3(6.632,7.024,.112),m.wall)
	g.box(Vector3(0.,6.241,-1.593),Vector3(5.608,5.062,1.772),m.wall)
	g.box(Vector3(0.,6.277,-.458),Vector3(5.223,4.654,.632),m.dark)
	var n=112
	for j in 8:
		for i in n+1:
			var u=2.*i/n-1.
			var v=absf(u)
			var x=u*2.834
			var h=8.719-.227*v-.589*pow(v,2.)-.162*sin(2.08*PI*v)
			var peak=9.723+.098*v-.547*pow(v,5.)
			var y=[h-.284,h-.067,h,h+.164,h+.341,peak-.203,peak,peak+.053][j]
			var z=[-.626,.026,.481,.573,.457,.129,-.447,-1.887][j]
			z+=(.208-.135*v)*cos(1.078*PI*v)
			var p=Vector3(x,y,z)
			var index=_timber(p,[.63,.713,.929,1.048,.954,.96,.824,.743][j],Color("bd936e"),Vector2(y+z*.84,x))
			if i and j:wood.band(index,n+1)
	for side in SIDES:
		# Flank each bank with a solid return, closing the splayed case right
		# up to the front rails even in the view along a side aisle.
		g.box(Vector3(2.523*side,5.883,.036),Vector3(.173,4.112,.781),m.mid)
		# Dark, closely spaced reed shutters behind the forward bow.
		g.box(Vector3(1.548*side,4.211,.133),Vector3(1.918,.876,.117),m.edge)
		for k in 46:
			var x=.663+.041*k
			g.box(Vector3(x*side,4.256,.213),Vector3(.023,.779,.052),m.mid)

func _carving(side):
	var deep=Color("ad7754")
	var cut=Color("d2a781")
	var high=Color("dfb890")
	_mould([Vector4(0.,9.473,.117,.176),Vector4(.496,9.367,.129,.169),
		Vector4(1.379,9.074,.226,.174),Vector4(2.087,8.557,.288,.187),
		Vector4(2.551,7.963,.348,.208)],side,deep,1.27)
	_mould([Vector4(.003,9.587,.588,.14),Vector4(.368,9.253,.716,.221),
		Vector4(1.049,8.867,.664,.242),Vector4(1.756,8.631,.567,.195),
		Vector4(2.207,8.364,.496,.118),Vector4(2.557,7.929,.382,.057)],side,cut,1.19)
	_mould([Vector4(.003,9.062,.762,.165),Vector4(.201,8.837,.773,.186),
		Vector4(.601,8.635,.752,.167),Vector4(1.025,8.456,.722,.091),
		Vector4(1.351,8.271,.681,.081)],side,high,1.39)
	# The pair of curved returns folds around the recess above the short pipes.
	_mould([Vector4(.621,8.593,.702,.084),Vector4(.799,8.377,.689,.065),
		Vector4(1.027,8.036,.662,.058),Vector4(1.203,7.937,.636,.063),
		Vector4(1.311,8.096,.619,.071),Vector4(1.349,8.303,.616,.04)],side,cut)
	_mould([Vector4(.615,3.951,.754,.086),Vector4(.618,4.923,.774,.086),
		Vector4(.617,7.849,.771,.088),Vector4(.612,8.381,.762,.101),
		Vector4(.556,8.655,.729,.108)],side,high,1.163)
	_mould([Vector4(1.354,3.952,.623,.085),Vector4(1.366,4.635,.629,.09),
		Vector4(1.373,7.682,.632,.094),Vector4(1.344,8.282,.618,.105),
		Vector4(1.359,8.538,.637,.142),Vector4(1.562,8.744,.616,.086)],side,cut,1.34)
	_mould([Vector4(2.463,3.842,.422,.134),Vector4(2.458,4.558,.441,.126),
		Vector4(2.461,7.33,.438,.141),Vector4(2.412,7.884,.478,.161),
		Vector4(1.953,8.228,.468,.106),Vector4(1.676,8.442,.518,.029)],side,cut,1.59)
	_mould([Vector4(0.,4.966,.721,.133),Vector4(.597,4.952,.724,.116),
		Vector4(.79,4.786,.698,.096),Vector4(1.178,4.598,.677,.088),
		Vector4(1.493,4.558,.641,.083),Vector4(2.431,4.568,.337,.086)],side,high,1.776)
	# In the surviving scale model each pair of uprights springs into
	# a small curved hood over the lower grille.
	_mould([Vector4(1.379,3.936,.299,.067),Vector4(1.404,4.288,.302,.051),
		Vector4(1.517,4.431,.314,.056),Vector4(1.854,4.49,.319,.061),
		Vector4(2.178,4.452,.313,.046),Vector4(2.348,4.306,.32,.049),
		Vector4(2.367,3.935,.337,.073)],side,cut,1.13)
	_mould([Vector4(.652,4.034,.388,.055),Vector4(.698,4.438,.394,.044),
		Vector4(.782,4.647,.412,.057),Vector4(1.199,4.436,.339,.053),
		Vector4(1.272,4.312,.308,.044),Vector4(1.288,3.944,.312,.07)],side,cut,1.21)
	_gallery_return(side,high)

func _gallery_return(side,tone):
	_mould([Vector4(0.,4.201,1.814,.076),Vector4(.911,4.223,1.787,.081),
		Vector4(1.622,4.273,1.731,.092),Vector4(2.228,4.339,1.651,.104),
		Vector4(2.561,4.457,1.538,.117)],side,tone)
	_mould([Vector4(0.,3.589,1.621,.044),Vector4(.878,3.608,1.599,.044),
		Vector4(1.622,3.658,1.541,.046),Vector4(2.218,3.721,1.448,.042),
		Vector4(2.545,3.754,1.408,.033)],side,Color("976b4d"))

func _pipe(x,z,bottom,tip,r):
	var n=20
	var lip=bottom+.672
	# Tapered foot, short collar, cut-up lip, resonator and rolled top rim.
	var profile=[Vector3(bottom,r*.199,.612),Vector3(bottom+.117,r*.45,.868),
		Vector3(lip-.128,r*.924,.975),Vector3(lip-.109,r,1.022),Vector3(lip-.098,r,.893),
		Vector3(lip-.08,r,.832),Vector3(lip-.035,r,.77),Vector3(lip-.013,r,1.064),
		Vector3(lip,r,1.013),Vector3(lip+.084,r,.937),Vector3(tip-.026,r,.881),
		Vector3(tip-.009,r*1.011,.969),Vector3(tip,r*1.009,.997),
		Vector3(tip,r*.884,.853),Vector3(tip-.573,r*.876,.33)]
	var start=metal.vertices.size()
	for i in profile.size():
		var p=profile[i]
		for j in n+1:
			var a=TAU*(j/float(n)-.5)
			var front=absf(a)<.765
			var neck=1.
			var tone=p.z*(.921+.069*cos(a))
			if front:
				if i==3:neck=1.049
				if i in [4,5]:
					neck=.698
					tone=.083
				if i==6:neck=.786
			var q=Vector3(x+sin(a)*p.y,p.x,z+cos(a)*p.y*neck)
			var k=metal.vertex(q,tone)
			if j and i:metal.band(k,n+1)
	# Close the dark interior below the rim.
	var last=start+(n+1)*(profile.size()-1)
	for i in range(1,n-1):metal.triangle(last,last+i+1,last+i)

func _instrument(g):
	for bay in range(-2,3):
		var b=absi(bay)
		var count=[11,7,9][b]
		var pitch=[1.06,.563,.903][b]/count
		for i in count:
			var t=(i+.5)/count
			var x=t-.5
			var h=0.
			var foot=0.
			var z=0.
			if b==0:
				x*=1.059
				foot=5.027
				h=8.53-.62*absf(x)
				z=.645-.119*x*x
			elif b==1:
				x=signi(bay)*(.71+.568*t)
				foot=4.929-.396*t
				h=7.968-.674*t
				z=.58-.11*t
			else:
				x=signi(bay)*(1.457+.909*t)
				foot=4.578
				h=8.151-1.441*t
				z=.458-.178*t
			_pipe(x,z,foot,h,pitch*.439)
	_console(g)

# Recessed console behind the rail. The size and position are inferred
# from the case model. No close photograph of the keys is known here.
func _console(g):
	g.box(Vector3(0,4.238,.881),Vector3(1.082,.673,.283),m.mid)
	g.box(Vector3(0,4.653,.842),Vector3(1.133,.213,.236),m.mid)
	g.block(Vector3(0,4.824,.866),Vector3(.803,.164,.026),m.edge,Vector3(-.292,0,0))
	g.box(Vector3(0,4.766,.916),Vector3(.841,.017,.104),m.ash)
	var naturals=m.keys.duplicate()
	naturals.albedo_color=Color("e3dbc9")
	naturals.metallic=.091
	naturals.roughness=.41
	var sharps=naturals.duplicate()
	sharps.albedo_color=Color("261b17")
	for i in 2:
		var y=4.573+i*.076
		var z=1.182-i*.127
		g.box(Vector3(0,y-.028,z),Vector3(.841,.036,.178),m.edge)
		for j in 33:
			var x=(j-16)*.0234
			g.box(Vector3(x,y,z),Vector3(.0221,.021,.148),naturals)
			if j<32 and j%7 in [0,1,3,4,5]:
				g.box(Vector3(x+.0117,y+.019,z-.032),Vector3(.0129,.018,.089),sharps)
	for side in SIDES:
		g.box(Vector3(.486*side,4.645,1.013),Vector3(.134,.265,.126),m.mid,0.,false,.012)
		g.box(Vector3(.451*side,4.178,1.037),Vector3(.072,.582,.133),m.edge)
		for row in 4:
			for j in 2:
				var x=(.457+.054*j)*side
				var y=4.754-.051*row
				var z=1.097+.006*row
				g.box(Vector3(x,y,z),Vector3(.03,.03,.058),m.dark,0.,false,.007)
				g.box(Vector3(x,y,z+.036),Vector3(.035,.034,.018),naturals,0.,false,.008)
		g.box(Vector3(.349*side,4.153,1.424),Vector3(.047,.574,.218),m.mid)
	g.box(Vector3(0,4.437,1.428),Vector3(.871,.056,.236),m.ash,0.,false,.019)
	for j in 16:
		var x=(j-7.5)*.048
		g.box(Vector3(x,3.981,1.241),Vector3(.036,.047,.423),m.light)
		if j<15 and j%7 in [0,1,3,4,5]:
			g.box(Vector3(x+.024,4.007,1.143),Vector3(.024,.043,.183),m.dark)
