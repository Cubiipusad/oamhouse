extends RefCounted
## The south entrance stands in a planted motor court. The canopy shelters a
## clear path through two sets of doors into the circular check-in chamber.
const D=preload("res://detail.gd")
const Garden=preload("res://rooms/garden.gd")
const Y=Vector3.UP
const Z=Vector3.BACK
const HALF=PI*.5
const WARM=Color(1,.844,.642)
const H=16.82
const WALL=30.73
const FAR=58.33
const SIDE=27.09

func build(b):
	var garden=Garden.new()
	# Align the structural break with the middle of the automatic sliding doors.
	b.box(Vector3(0,-.167,43.384),Vector3(54.78,.32,30.264),"tile",0,true)
	b.box(Vector3(0,-.062,28.217),Vector3(14.45,.12,.455),"bronze",0,true)
	b.box(Vector3(0,-.059,28.235),Vector3(4.49,.127,.244),"chrome")
	for s in [-1,1]:
		var g=b.group(Vector3(s*7.44,0,29.541))
		g.box(Y*5.256,Vector3(.801,10.512,2.744),"stone",0,true,.093)
		g.box(Vector3(-.365*s,5.271,.897),Vector3(.144,10.473,.14),"bronze")
		g.box(Vector3(-.459*s,4.671,.897),Vector3(.043,9.335,.045),"glow")
		for i in 5:
			g.box(Vector3(-.421*s,3.187,-1.045+i*.442),Vector3(.071,6.291,.034),"brass")
		D.run(b,Vector3(D.ARRIVAL*s,0,28.334),Vector3(D.ARRIVAL*s,0,47.926),"brass")
		b.box(Vector3(2.931*s,-.001,39.173),Vector3(.116,.018,21.63),"bronze")
		b.box(Vector3(3.041*s,-.001,39.173),Vector3(.039,.018,21.63),"ivory")
	b.box(Vector3(0,5.318,28.349),Vector3(14.144,2.328,.156),"stone",0,false,.034)
	b.letters(Vector3(0,5.161,28.428),"OAM House",.362,6.136,"sign",0,.24)
	b.letters(Vector3(0,4.557,28.428),"Visitor entrance",.123,5.761,"sign",0,.206)
	for j in range(-3,4):b.downlight(Vector3(j*1.78,6.587,29.35),.109)
	b.box(Vector3(0,6.69,29.632),Vector3(14.211,.213,2.827),"ivory")
	b.box(Vector3(0,8.763,29.426),Vector3(15.428,3.927,2.44),"stone")
	_canopy(b)
	# Raised blank spandrels identify the lift and service volume. The only
	# glass on this elevation is fitted to an opening in an occupied room.
	for s in [-1,1]:
		_wing(b,garden,s)
	_gallery(b,garden)
	_landscape(b,garden)
	preload("res://rooms/range.gd").plant(b,125.,1.)

func _cut(g,width,bottom,top,z,axis,y,w,h):
	# Cladding around an actual clear opening in the room behind this wall.
	var a=y-h*.5
	var b=y+h*.5
	var left=axis-w*.5
	var right=axis+w*.5
	g.box(Vector3(0,(a+bottom)*.5,z),Vector3(width,a-bottom,.236),"stone")
	g.box(Vector3(0,(b+top)*.5,z),Vector3(width,top-b,.236),"stone")
	g.box(Vector3((left-width*.5)*.5,y,z),Vector3(width*.5+left,h,.236),"stone")
	g.box(Vector3((right+width*.5)*.5,y,z),Vector3(width*.5-right,h,.236),"stone")
	for s in [-1,1]:
		g.box(Vector3(axis+s*(w*.5+.038),y,z),Vector3(.138,h+.196,.511),"bronze")
		g.box(Vector3(axis,y+s*(h*.5+.038),z+.12),Vector3(w+.275,.141,.632),"ivory",0,false,.039)
	g.box(Vector3(axis,b+.106,z+.417),Vector3(w+.321,.034,.077),"brass")

func _gallery(b,garden):
	# The two upper stories step back behind planted terraces. The dining
	# gallery is glazed. A vertical sun screen conceals the service elevation.
	var deck=b.group(Vector3(0,0,31.24))
	_cut(deck,25.198,11.615,16.862,.265,-6.396,14.157,7.521,2.367)
	for s in [-1,1]:
		deck.box(Vector3(s*14.871,14.107,-.34),Vector3(4.584,5.469,1.401),"stone")
		deck.box(Vector3(s*12.672,13.976,.572),Vector3(.518,5.847,.563),"ivory",0,false,.084)
		deck.box(Vector3(s*12.683,14.031,.883),Vector3(.061,5.829,.081),"bronze")
		deck.box(Vector3(s*8.894,12.202,1.222),Vector3(8.11,.416,1.545),"stone",0,false,.143)
		for j in 11:
			garden._foliage(deck,"jasmine" if j%2==0 else "grass",Vector3(s*(5.508+j*.662),12.379,1.337),Vector3(1.028,.671,1.265),j*1.052)
		for j in 5:
			deck.box(Vector3(s*(13.417+j*.824),14.229,.588),Vector3(.267,4.947,.831),"stone",0,false,.092)
	# A single sunshade folds across the centreline, open at the dining view.
	for j in range(-17,18):
		var x=.691*j
		if x< -1.863 and j%3!=0:continue
		var depth=.182+.353*pow(cos(x*.251),2.0)
		deck.box(Vector3(x,14.305,1.231),Vector3(.113,4.268,depth),"bronze",-.229,false,.042)
		deck.box(Vector3(x-.018,14.305,1.21+depth*.5),Vector3(.056,4.259,.073),"brass",-.229)
	for y in [11.789,16.627]:
		deck.box(Vector3(0,y,.698),Vector3(35.366,.514,3.911),"stone",0,false,.202)
		deck.box(Vector3(0,y-.251,2.383),Vector3(34.978,.061,.335),"bronze",0,false,.019)
		deck.box(Vector3(0,y-.284,2.29),Vector3(34.309,.037,.067),"glow")
	deck.box(Vector3(0,17.011,.163),Vector3(35.731,.273,4.982),"ivory",0,false,.119)
	# Deep recess for the OAM casting. The canopy is carried below the lettering.
	deck.box(Vector3(0,9.109,.879),Vector3(16.936,4.774,3.981),"stone",0,false,.114)
	deck.box(Vector3(0,11.577,2.738),Vector3(17.089,.344,1.033),"ivory",0,false,.13)
	deck.box(Vector3(0,11.394,3.125),Vector3(16.998,.032,.158),"goldlight")
	for k in range(-4,5):
		for s in [-1,1]:
			deck.box(Vector3(s*4.979,9.721+k*.203,2.895),Vector3(6.126,.071,.221),"ivory",0,false,.033)
	D.face(deck,Vector3(0,10.027,2.962)).cyl(Vector3.ZERO,1.29,.35,"ivory",false,92)
	deck.ring(Vector3(0,10.027,3.14),1.199,.027,"brass",Vector3(HALF,0,0))
	deck.logo(Vector3(0,10.027,3.141),1.909)
	deck.spot(Vector3(0,11.239,4.661),Vector3(0,10.012,3.149),WARM,5.258,4.61,33)

func _canopy(b):
	# Broad, racetrack-profile porte-cochère with integrated lobby lighting.
	var deck=b.group(Vector3(0,0,33.163))
	for f in [[6.329,.174,4.073,"bronze"],[6.509,.209,4.137,"stone"],[6.664,.102,4.21,"ivory"],[6.756,.079,4.15,"bronze"]]:
		var r=f[2]
		deck.box(Y*f[0],Vector3(10.84,f[1],2*r),f[3])
		for s in [-1,1]:deck.arc(Vector3(5.42*s,f[0],0),.002,r,f[1],0,s*PI,f[3])
	deck.box(Y*6.222,Vector3(10.847,.044,7.191),"ivory")
	for s in [-1,1]:
		deck.arc(Vector3(5.42*s,6.222,0),.002,3.594,.044,0,s*PI,"ivory")
		deck.arc(Vector3(5.42*s,6.194,0),3.545,3.631,.056,0,s*PI,"glow")
		deck.box(Vector3(0,6.194,3.587*s),Vector3(10.841,.056,.086),"glow")
		deck.box(Vector3(0,6.162,3.731*s),Vector3(10.841,.059,.072),"brass")
		var col=deck.group(Vector3(s*6.498,0,1.426))
		col.cyl(Y*3.097,.481,6.194,"stone",true,48,.546)
		for f in [[.119,.549,.228,"bronze"],[.276,.538,.091,"brass"],[5.822,.555,.067,"chrome"],[5.949,.628,.164,"stone"],[6.05,.677,.038,"glow"],[6.131,.759,.136,"bronze"]]:
			col.cyl(Y*f[0],f[1],f[2],f[3],false,48)
		for j in 8:
			var p=Vector3(sin(TAU*j/8),0,cos(TAU*j/8))
			col.beam(p*.482+Y*.299,p*.552+Y*5.822,.014,"brass")
		deck.spot(Vector3(s*6.341,5.571,2.696),Vector3(s*6.468,2.478,1.897),WARM,3.8,7.17,29)
	for j in range(-2,3):
		for k in [-1,1]:
			deck.downlight(Vector3(j*2.119,6.203,2.581*k),.108)
	for r in [1.798,1.916,2.106]:
		deck.ring(Y*6.168,r,.039,"glow" if r==1.916 else "brass")
	for x in [-4.521,0,4.521]:
		deck.light(Vector3(x,5.01,0),WARM,3.227,8.2)
		deck.spot(Vector3(x*.206,6.079,-1.673),Vector3(x*.457,4.772,-4.847),WARM,2.209,5.233,37)

func _wing(b,garden,s):
	# At grade a deep loggia runs between the salons and the outer court.
	# It remains open through two planted colonnades under the cantilever.
	var wall=b.group(Vector3(s*26.,0,21.24))
	_cut(wall,16.153,0.,5.895,.272,3.956,2.291,4.167,2.329)
	b.box(Vector3(s*38.61,2.774,21.496),Vector3(9.266,5.794,.314),"stone")
	b.box(Vector3(s*17.469,2.774,21.496),Vector3(1.13,5.794,.314),"stone")
	b.box(Vector3(12.417*s,5.66,29.966),Vector3(9.422,11.32,1.455),"stone",0,true,.103)
	b.box(Vector3(16.928*s,2.894,25.86),Vector3(.345,5.789,9.472),"stone")
	b.box(Vector3(12.386*s,5.594,30.622),Vector3(9.318,11.219,.394),"ivory",0,false,.079)
	for j in 10:
		var x=(8.077+j*.945)*s
		b.box(Vector3(x,5.749,30.921),Vector3(.154,11.153,.621),"stone",s*.297,false,.066)
		b.box(Vector3(x+.074*s,5.761,31.192),Vector3(.077,11.157,.181),"bronze",s*.297)
	for y in [1.233,6.287,11.241]:
		b.box(Vector3(12.348*s,y,31.134),Vector3(9.563,.277,1.244),"stone",0,false,.081)
		b.box(Vector3(12.348*s,y-.146,31.614),Vector3(9.505,.053,.151),"goldlight")
	b.box(Vector3(30.022*s,5.994,28.18),Vector3(26.122,.694,13.742),"stone")
	b.box(Vector3(30.122*s,5.655,28.252),Vector3(26.204,.114,13.724),"ivory")
	b.box(Vector3(30.118*s,5.571,33.82),Vector3(26.2,.065,.158),"glow")
	# The garden is in view from the visitor-facing window and from the court.
	b.box(Vector3(30.046*s,-.109,29.293),Vector3(26.414,.199,15.93),"stone")
	var water=ShaderMaterial.new()
	water.shader=preload("res://rooms/collection_water.gdshader")
	b.box(Vector3(30.266*s,.168,26.643),Vector3(22.162,.351,4.588),"ivory",0,false,.139)
	b.box(Vector3(30.266*s,.351,26.643),Vector3(21.731,.039,4.151),water)
	for i in range(5):
		var x=s*(17.356+i*6.27)
		var p=Vector3(x,0,32.386)
		b.box(p+Y*2.852,Vector3(.583,5.73,1.209),"stone",0,true,.115)
		for k in [-1,1]:
			b.box(p+Vector3(.178*k,2.836,.621),Vector3(.063,5.612,.101),"bronze")
		b.downlight(p+Vector3(1.351*s,5.592,-2.315),.113)
		var offset=2.763 if s>0 and i==2 else 0.
		b.box(Vector3(x,11.713+offset,34.931),Vector3(.647,11.907-offset*2.,1.073),"stone",0,false,.112)
		b.box(Vector3(x,11.731+offset,35.471),Vector3(.316,11.744-offset*2.,.119),"bronze",0,false,.049)
		b.box(Vector3(x,11.71+offset,35.541),Vector3(.047,11.732-offset*2.,.036),"goldlight")
		if i<4:
			var q=Vector3(x+3.107*s,0,26.503)
			b.cyl(q+Y*.413,.904,.257,"stone",false,36)
			garden.tree(b,q+Y*.557,3.846 if i%2 else 3.513,2 if i%2 else 1)
			b.spot(q+Vector3(-1.11,.492,.738),q+Y*2.579,WARM,3.164,4.14,36)
	# Continuous planter encloses the public path without an invisible wall.
	b.box(Vector3(s*22.033,.346,31.58),Vector3(10.267,.721,1.957),"stone",0,true,.094)
	b.box(Vector3(s*22.033,.704,31.58),Vector3(10.303,.118,2.018),"ivory",0,false,.056)
	b.collider(Vector3(s*22.033,1.106,31.53),Vector3(10.068,.943,1.743))
	for i in 4:garden._foliage(b,"hedge",Vector3(s*(18.254+i*2.476),.733,31.478),Vector3(2.56,.803,1.77),0)
	for i in range(12):
		garden._foliage(b,"azalea" if i%3 else "grass",Vector3(s*(17.511+i*.816),1.29,31.59),Vector3(1.094,.629,1.37),i)
	var upper=b.group(Vector3(s*30.,0.,34.24))
	if s<0:
		for k in [-1.,1.]:
			_cut(upper.group(Vector3(6.533*k,0,0)),13.066,6.209,17.362,.281,3.357*k+.125,11.215,3.051,6.99)
		upper.box(Vector3(0,17.611,.15),Vector3(26.15,.347,2.414),"stone",0,false,.124)
		return
	_cut(upper,26.147,6.209,11.387,.299,0.,8.813,4.091,2.264)
	upper.box(Vector3(0,14.256,.046),Vector3(26.174,6.129,.661),"stone")
	for k in range(4):
		var x=(k-1.5)*6.27
		for y in [6.361,11.413,17.321]:
			upper.box(Vector3(x,y,.766),Vector3(6.431,.343,1.016),"ivory",0,false,.117)
			upper.box(Vector3(x,y-.165,.779),Vector3(6.342,.072,.541),"bronze")
		for n in range(10):
			var x0=x+(n-4.5)*.529
			var short=s>0 and absf(x0)<2.354
			upper.box(Vector3(x0,14.361 if short else 11.828,.76),Vector3(.121,5.453 if short else 10.522,.747),"ivory",.443*s,false,.054)
		for i in range(6):garden._foliage(upper,"jasmine",Vector3(x+(i-2.5)*.959,11.593,1.052),Vector3(1.097,.814,.74),i*1.127)
	upper.box(Vector3(0,17.611,.15),Vector3(26.15,.347,2.414),"stone",0,false,.124)
	# Conceal the side return behind the end pier and tie it into the crown.
	upper.box(Vector3(-12.857*s,11.917,-1.718),Vector3(.284,11.436,4.563),"stone")
	# The east edge abuts the actual auditorium and the west edge the lodge.
	if s<0:return
	var side=b.group(Vector3(43.5,0,54.9),-s*HALF)
	var height=35.3 if s>0 else 10.493
	side.box(Y*height*.5,Vector3(100.,height,.424),"stone")
	for i in 14:
		var x=(i-6.5)*7.137
		side.box(Vector3(x,height*.5,.376),Vector3(.546,height,.654),"ivory",0,false,.119)
		side.box(Vector3(x,height*.5,.716),Vector3(.115,height,.105),"bronze")
	side.box(Y*height,Vector3(101.17,.528,1.68),"ivory",0,false,.132)
	for i in range(7):
		var p=Vector3(35.594*s,0,44.196+4.43*i)
		garden._foliage(b,"thicket",p,Vector3(11.491,9.512+3.3*sin(i*.924),10.784),i*1.94)

func _landscape(b,garden):
	# A step-free paved loop with tree courts and two shallow reflecting basins.
	var water=ShaderMaterial.new()
	water.shader=preload("res://rooms/collection_water.gdshader")
	for s in [-1,1]:
		var terrace=b.group(Vector3(10.777*s,0,40.953))
		terrace.box(Y*.214,Vector3(11.285,.453,7.617),"stone",0,true,.217)
		terrace.box(Y*.463,Vector3(11.307,.099,7.645),"ivory",0,false,.049)
		terrace.box(Y*.515,Vector3(10.767,.027,7.099),water)
		for k in [-1,0,1]:
			var island=terrace.group(Vector3(3.712*k,0,0))
			island.cyl(Y*.714,.976,.466,"stone",true,44,.89)
			island.cyl(Y*.917,.849,.098,"#657346",false,48)
			island.ring(Y*.718,.943,.029,"glow")
			garden.tree(island,Y*.931,5.782 if k==0 else 3.697,1 if k!=0 else 0)
			terrace.spot(Vector3(3.624*k,.597,.878),Vector3(3.712*k,4.148,0),WARM,5.774,6.494,38)
		for i in 2:
			var x=s*(10.247+4.116*i)
			b.box(Vector3(x,.264,32.551),Vector3(4.071,.541,1.798),"stone",0,true,.129)
			garden._foliage(b,"hedge",Vector3(x,.519,32.551),Vector3(3.859,.332,1.607),0.)
			for j in 5:garden._foliage(b,"snowbell" if i else "grass",Vector3(x+(j-2)*.721,.758,33.036),Vector3(.945,.48,.81),j*1.312)
			garden.tree(b,Vector3(x,.677,32.551),4.637+i*.632,3 if i%3 else 1)
		for z in [34.549,38.083,43.186,47.928]:
			var p=Vector3(s*3.649,0,z)
			b.cyl(p+Y*.336,.117,.684,"bronze",true,24)
			b.cyl(p+Y*.642,.122,.056,"brass",false,24)
			b.cyl(p+Y*.718,.113,.119,"glow",false,24)
			b.cyl(p+Y*.804,.121,.047,"bronze",false,24)
			b.light(p+Y*.945,WARM,1.407,3.664)
		for x in [8.091,13.677]:
			var bench=b.group(Vector3(x*s,0,45.691))
			bench.box(Y*.443,Vector3(4.029,.152,.617),"stone",0,true,.071)
			for k in [-1,1]:
				bench.box(Vector3(1.622*k,.179,0),Vector3(.194,.371,.531),"bronze",0,true,.053)
			bench.box(Y*.359+Z*.226,Vector3(3.197,.033,.076),"glow")
			for j in 5:bench.seat(Vector3((j-2)*.729,0,0))
		# Planting behind the terraces hides the return of the east and west wings.
		b.box(Vector3(s*SIDE,1.187,44.112),Vector3(.697,2.418,30.651),"stone",0,true)
		b.box(Vector3(s*SIDE,2.422,44.112),Vector3(.839,.126,30.651),"ivory")
		for j in range(8):
			var p=Vector3(s*24.89,0,40.45+j*2.844)
			garden.tree(b,p,6.382+absf(sin(j*19.471))*4.62,j+3)
			garden._foliage(b,"hedge",p+Y*.339,Vector3(3.331,.622,3.283),0)
			for k in 3:garden._foliage(b,"snowbell" if k==1 else "grass",p+Vector3(-1.11*s,.721,k-1),Vector3(1.,.613,.999),k)
			b.box(p+Y*.165,Vector3(3.819,.368,3.196),"stone",0,true,.061)
			b.spot(p+Vector3(-1.756*s,.197,0),p+Y*5.511,WARM,5.269,7.692,26)
		b.collider(Vector3(s*SIDE,2.147,43.321),Vector3(.427,4.575,31.84))
	b.box(Vector3(0,-.319,73.331),Vector3(178.,.431,72.528),garden._material("lawn"))
	# Stop the grove at the auditorium wall, including the crowns.
	for j in range(-8,5):
		garden._foliage(b,"thicket",Vector3(j*8.771,-.23,64.5+2.24*cos(j)),Vector3(14.15,12.283+sin(j*1.555)*3.344,14.11),j*2.161)
	b.box(Vector3(0,1.035,FAR),Vector3(55.726,2.097,.326),"stone",0,true)
	b.box(Vector3(0,2.164,FAR),Vector3(55.726,.133,.519),"ivory")
	b.collider(Vector3(0,.606,56.572),Vector3(54.77,1.211,2.897))
	for j in range(-6,7):garden._foliage(b,"hedge",Vector3(j*4.207,-.09,56.641),Vector3(4.291,1.4,2.95),0.)
	for j in range(-6,7):
		garden.tree(b,Vector3(j*4.207,.93,56.479),6.782+2.176*sin(j*2.471),j+4)
	# Arrival marker and the transverse inlay at the end of the drop-off walk.
	b.box(Vector3(0,.008,47.953),Vector3(46.391,.013,.102),"bronze")
	b.box(Vector3(0,.009,48.039),Vector3(46.391,.013,.038),"brass")
	b.box(Vector3(0,.009,51.124),Vector3(46.38,.013,5.493),"#b2a89a")
	for j in range(-13,14):
		b.box(Vector3(j*1.739,.018,51.124),Vector3(.012,.008,5.461),"bronze")
