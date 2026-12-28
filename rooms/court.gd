extends "res://rooms/elevation.gd"
## The arrival court continues directly under the west and east galleries.
## The round ceiling, fluted medallion and pairs of inset reveals repeat the
## architectural details found on the other side of the security vestibule.
const D=preload("res://detail.gd")

func build(b):
	start(b)
	_entry(b)
	_upper(b)
	_canopy(b)
	for side in [-1.,1.]:_garden_walk(b,side)
	_foundation(b)
	_council(b)
	_forecourt(b)
	preload("res://rooms/range.gd").plant(b,125.,1.)

func _entry(b):
	b.box(v(0,-.063,28.232),v(14.1,.118,.412),"bronze",0,true)
	b.box(v(0,-.059,28.249),v(4.491,.127,.239),"chrome")
	var entry=face("S",28.318)
	entry.box(v(0,5.312,.132),v(14.144,2.307,.249),stone)
	entry.box(v(0,5.058,.267),v(12.991,1.621,.153),pearl,0,false,.091)
	entry.box(v(0,4.257,.368),v(13.199,.089,.241),graphite)
	entry.box(v(0,4.293,.472),v(13.18,.035,.052),brass)
	entry.letters(v(0,5.096,.357),"OAM House",.411,6.236,"sign",0,.245)
	entry.letters(v(0,4.636,.357),"Visitor entrance",.127,4.951,"sign",0,.216)
	for s in [-1.,1.]:
		for k in range(-2,3):
			entry.box(v(s*4.843,5.041+k*.167,.374),v(2.693,.055,.102),stone,0,false,.019)
		for x in [2.321,4.619,6.921]:
			entry.box(v(s*x,2.011,.013),v(.096,4.066,.154),graphite)
			entry.box(v(s*x,2.021,.092),v(.042,4.057,.024),brass)
		for k in range(2):
			entry.quad(v(s*(3.47+2.31*k),2.016,.013),2.189,3.986,film)
		for x in [1.938,4.188]:entry.spot(v(s*x,5.964,1.124),v(1.526*s,4.462,.241),WARM,2.261,3.209,34.)
		entry.box(v(7.08*s,3.268,.144),v(.641,6.623,.748),stone,0,true,.085)
		entry.box(v(6.965*s,3.311,.543),v(.231,6.388,.078),graphite)
		entry.box(v(6.964*s,3.314,.582),v(.046,6.366,.021),EDGE)
		for j in [-1,1]:
			entry.box(v((6.966+.094*j)*s,3.287,.591),v(.026,6.537,.034),brass)
		var side=face("S",28.132,11.875*s)
		if s<0:
			wall("S",28.132,-16.821,-7.026,0.,6.814,[[-11.84,2.32,6.32,2.698]],2.493)
		else:
			wall("S",28.132,7.026,16.821,0.,6.814,[[12.245,2.251,2.382,2.447]],2.496,.639)
			blades(side,-2.351,2.433,2.481,3.51,8,.927,stone)
		band("S",28.132,minf(7.026*s,16.88*s),maxf(7.026*s,16.88*s),4.178,false,.918)
		var nameplate="Visitor information" if s<0 else "Security office"
		side.letters(v(0,4.967,.428),nameplate,.181,6.551,"sign",0,.218)
		wall("W" if s<0 else "E",s*16.688,21.134,28.353,-.06,6.506,[],2.236)
		column(16.221*s,30.881,6.121,.419)
		entry.box(v(s*7.616,5.771,.401),v(.574,1.151,.976),stone)
	# Weatherproof returns to the inward-pointing sidewalls of the foyer.
	for sx in [-7.308,7.09]:b.box(v(sx,3.152,28.261),v(.491,6.31,.327),stone,0,true)

func _upper(b):
	# The projection of the gallery turns in two curved corners beneath
	# the dining terrace. All masonry stays clear of the hidden briefing room.
	var g=face("S",28.93)
	g.box(v(0,8.899,1.322),v(33.186,5.773,2.719),stone)
	for side in [-1.,1.]:
		wall("W" if side<0 else "E",side*16.749,21.325,30.783,6.041,11.889,[],3.211)
		var q=g.group(X*side*14.33)
		q.arc(U*9.051+Z*1.923,.018,2.373,5.319,0.,side*HALF,stone)
		for j in 8:
			var a=(j+.5)*side*HALF/8.
			var vdir=v(sin(a),0,cos(a))
			q.box(U*8.991+Z*1.923+2.39*vdir,v(.09,5.076,.142),pearl,a,false,.034)
	# The bronze casting sits in front of a reeded curved stone wall.
	var faceplate=g.group(Z*(5.246-21.666))
	var angle=.677
	faceplate.arc(U*8.991,21.192,21.666,5.466,-angle,angle,stone)
	for row in [[6.414,.33,21.874,graphite],[6.682,.238,22.06,pearl],[6.83,.061,22.06,brass],
			[11.283,.052,21.96,EDGE],[11.53,.374,22.133,pearl],[11.795,.147,22.086,brass]]:
		faceplate.arc(U*row[0],21.347,row[2],row[1],-angle,angle,row[3])
	for signum in [-1.,1.]:
		for j in range(-5,6):
			var position=9.622+j*.208
			faceplate.arc(U*position,21.632,21.781,.076,.069*signum,.533*signum,pearl)
		for j in range(6):
			var a=signum*(.556+j*.026)
			var p=v(sin(a),0,cos(a))
			faceplate.box(p*21.723+U*9.118,v(.143,4.233,.294),pearl,a,false,.041)
			faceplate.box(p*21.874+U*9.118,v(.048,4.199,.033),brass,a)
	var medallion=faceplate.group(v(0,9.676,21.81))
	for f in [[1.467,.0,.354,graphite],[1.414,.175,.132,brass],[1.343,.251,.087,EDGE],[1.302,.316,.116,pearl]]:
		D.face(medallion,Z*f[1]).cyl(Vector3.ZERO,f[0],f[2],f[3],false,112)
	medallion.ring(Z*.373,1.222,.021,brass,v(HALF,0,0))
	medallion.logo(Z*.382,1.932)
	medallion.spot(v(-1.63,2.122,1.474),Z*.19,WARM,2.436,5.763,36.)
	medallion.spot(v(1.63,2.122,1.474),U*(-.564),WARM,2.436,5.763,36.)
	# A sheltered garden at the crown of the reception. The full glass of
	# the dining room is left clear across the front and in both returns.
	var dining=wall("S",31.339,-12.235,12.242,11.578,17.104,
		[[-6.396,14.157,7.521,2.367]],2.462,.124)
	band("S",31.339,-12.83,12.857,16.881,true,1.449)
	band("S",31.339,-12.736,12.75,11.847,false,1.214)
	for pair in [[-17.586,-12.176,-15.,4.10],[12.135,18.569,14.55,3.35]]:
		wall("S",29.343,pair[0],pair[1],11.36,17.108,[[pair[2],14.215,pair[3],3.15]])
		band("S",29.343,pair[0]-.217,pair[1]+.343,16.88,true)
	for s in [-1.,1.]:
		wall("W" if s<0 else "E",s*12.106,29.561,31.59,11.426,17.12)
		for x in [1.111,11.609]:pier(dining,x*s,12.042,16.645,.333,.429,false)
		for j in 13:
			var x=(.144+j)*.837*s
			garden._foliage(g,"jasmine" if j%3 else "grass",v(x,12.289,3.827-.0029*x*x),v(1.127,.695,1.076),j*2.041)
		var gardenwall=g.group(v(5.761*s,11.94,3.741))
		gardenwall.box(Vector3.ZERO,v(11.739,.431,1.664),stone,0,false,.06)
		gardenwall.box(v(0,-.177,.8),v(11.741,.061,.113),brass)
	blades(dining,6.349,14.348,8.676,3.999,25,-1.)
	cap(-12.186,3.192,12.192,31.584,16.906)
	cap(-17.652,3.15,-12.169,29.648,16.906)
	cap(12.147,3.151,18.717,29.648,16.906)

func _canopy(b):
	# A thin racetrack roof. Concentric perimeter reveals return through
	# the round end caps at precisely the same radius as the fascia.
	var g=face("S",32.969)
	var span=6.486
	for row in [[6.112,.181,4.585,pearl],[6.242,.091,4.741,graphite],[6.343,.134,4.784,brass],
			[6.514,.233,4.863,stone],[6.66,.078,4.868,EDGE],[6.776,.166,4.929,pearl]]:
		g.box(U*row[0],v(2.*span,row[1],row[2]*2.),row[3])
		for s in [-1.,1.]:
			g.arc(v(span*s,row[0],0),.001,row[2],row[1],0.,s*PI,row[3])
	for s in [-1.,1.]:
		for line in [[4.456,.107,5.997,graphite],[4.324,.076,6.007,EDGE],[4.081,.033,6.011,brass]]:
			g.arc(v(span*s,line[2],0),line[0]-line[1],line[0],.048,0.,s*PI,line[3])
			g.box(v(0,line[2],s*(line[0]-.5*line[1])),v(2.*span,.048,line[1]),line[3])
		for j in 7:
			var a=PI*s*(j+.5)/7.
			g.downlight(v(s*span+sin(a)*3.512,6.019,cos(a)*3.512),.086)
		var post=column(s*7.64,33.891,6.023,.511)
		post.cyl(U*5.201,.584,.729,pearl,false,48,.818)
		post.cyl(U*5.63,.823,.083,graphite,false,48)
		post.cyl(U*5.698,.82,.061,EDGE,false,48)
		post.cyl(U*5.884,.866,.311,pearl,false,48,.941)
		for j in range(3):
			g.downlight(v(s*(3.599+j*1.222),6.011,2.916),.085)
			g.downlight(v(s*(3.599+j*1.222),6.011,-2.791),.085)
		g.spot(v(7.348*s,5.827,3.416),v(7.554*s,2.43,.85),WARM,3.626,7.741,31.)
		g.light(v(4.171*s,4.986,.616),WARM,4.018,7.796)
	# The round ceiling at reception is echoed in the shelter.
	g.cyl(U*5.997,2.797,.104,stone,false,112)
	for row in [[2.591,2.721,5.924,.044,graphite],[2.53,2.589,5.909,.053,brass],
			[2.331,2.477,5.903,.033,"glow"],[2.232,2.317,5.876,.094,pearl],[1.549,1.579,5.896,.058,brass]]:
		g.arc(U*row[2],row[0],row[1],row[3],0.,TAU,row[4])
	g.cyl(U*5.93,1.492,.039,pearl,false,88)
	for j in 18:g.downlight(v(1.91*sin(j*TAU/18.),5.941,1.91*cos(j*TAU/18.)),.077)
	g.light(U*5.022,WARM,3.124,8.292)

func _garden_walk(b,s):
	var left=s<0
	var centre=s*26.
	var x0=-42.619 if left else 16.848
	var x1=-16.823 if left else 43.406
	var outer=-38.375 if left else 38.375
	# The colonnade soffit includes a 528 mm structural cap. Leave a
	# rebate below the 6.52 m upper slab in both lecture and office wings.
	var shade=5.955
	var line=wall("S",21.315,centre-8.229,centre+8.228,-.063,6.036,
		[[centre+3.956,2.291,4.167,2.329]],2.715,.087)
	var back=wall("S",20.846,outer-4.316,outer+4.311,-.072,6.032,
		[[outer,2.24,5.15,2.76]] if left else [],2.276,.135)
	if not left:
		blades(back,0,2.79,5.853,3.966,19,-.96,stone)
	# End cheeks seal the returns at the real waiting room wall.
	for x in [34.17,42.53]:
		b.box(v(x*s,2.969,21.132),v(.416,6.073,1.274),stone,0,true)
	b.box(v(17.21*s,2.998,21.473),v(1.624,6.073,.559),stone,0,true)
	band("S",21.315,x0,x1,5.463,false,1.136)
	var pierline=face("S",21.315)
	for x in [17.791,23.186,27.042,33.859,42.317]:
		if absf(s*x-centre-3.956)<2.675:continue
		pier(pierline,s*x,0.,5.351,.492,.512)
	var deck=soffit(x0,20.784,x1,34.617,shade)
	for j in 5:
		var x=s*(17.906+j*5.965)
		column(x,33.435,shade,.433)
		b.spot(v(x,.123,34.622),v(x,4.51,33.445),WARM,4.431,7.461,24.)
		b.light(v(x,4.575,29.973),WARM,1.364,6.614)
	# A reflecting garden stays visible to both the outside walk and salon.
	var water=garden._material("water")
	var q=b.group(v(s*30.075,0,26.96))
	q.box(U*.208,v(21.745,.456,4.663),stone,0,true,.163)
	q.box(U*.462,v(21.861,.112,4.794),pearl,0,false,.055)
	q.box(U*.527,v(21.372,.055,4.243),water)
	for j in range(-2,3):
		var u=q.group(X*(4.211*j))
		u.cyl(U*.586,.804,.215,graphite,false,44)
		u.cyl(U*.703,.861,.084,pearl,false,44)
		u.cyl(U*.731,.751,.087,"#555644",false,44)
		garden.tree(u,U*.749,3.946 if j%2 else 4.315,j+3)
		u.spot(v(-.915,.774,.841),v(0,2.848,0),WARM,3.747,5.972,27.)
		q.ring(v(4.211*j,.569,0),.923,.021,EDGE)
	for x in [2.16,-2.16,6.311,-6.311]:
		for i in range(3):
			var xx=x+.782*(i-1)
			q.cyl(v(xx,.536,0),.082,.087,brass,false,16)
			q.cyl(v(xx,.591,0),.058,.061,"glow",false,16)
	# A continuous paved connection beneath the two colonnades.
	b.box(v((x0+x1)*.5,-.151,30.184),v(x1-x0,.254,18.79),"tile")
	for z in [22.169,29.981,34.695]:b.box(v((x0+x1)*.5,-.017,z),v(x1-x0,.021,.053),brass)

func _foundation(b):
	var front=wall("S",33.808,-42.398,-17.366,6.163,17.121,
		[[-39.765,11.215,3.06,6.99,"single"],[-19.985,11.215,3.06,6.99,"single"]],2.571)
	wall("E",-17.381,28.183,33.938,6.098,11.586,[],2.147)
	wall("E",-17.381,29.348,33.938,11.586,17.161,[],2.147)
	wall("W",-42.405,28.994,34.109,6.094,11.971,[],2.295)
	for y in [6.194,16.913]:
		band("S",33.808,-42.771,-16.972,y,y>16.,1.517)
		band("E",-17.381,28.093,34.495,y,y>16.)
	for s in [-1.,1.]:
		pier(front,7.883*s,6.408,16.627,.537,.732)
		pier(front,12.158*s,6.381,16.627,.513,.731)
		for i in 3:
			var x=s*(2.192+1.831*i)
			pier(front,x,6.456,16.693,.447,.515,false)
			blades(front,x+s*.883,11.664,1.041,8.991,4,s,stone)
	for j in range(8):
		front.box(v(0,7.642+j*.174,.45),v(3.569,.061,.107),pearl)
	front.letters(v(0,12.073,.45),"Foundation",.209,3.242,"sign",0,.211)
	front.letters(v(0,11.563,.45),"Hall",.124,2.386,"sign",0,.299)
	for s in [-1.,1.]:
		front.box(v(1.544*s,11.821,.494),v(.067,3.361,.129),brass)
	front.spot(v(0,14.967,1.014),v(0,11.821,.517),WARM,3.387,4.249,39.)
	cap(-42.411,3.33,-17.364,34.013,16.902)

func _council(b):
	var g=wall("S",34.348,16.874,43.235,6.124,11.847,
		[[30.,8.813,4.091,2.264]],2.475,.158)
	var upper=wall("S",33.874,18.397,43.237,11.599,17.088,
		[[23.117,14.192,4.447,2.692],[28.374,14.192,4.484,2.692],
		[33.497,14.192,4.421,2.692],[38.641,14.192,4.338,2.692]],0.,.186)
	wall("W",18.411,29.586,33.933,11.645,17.197,[],2.128)
	wall("W",16.958,28.14,34.527,6.229,11.799,[],2.318)
	wall("E",43.23,20.839,34.351,6.129,17.075,[],2.88)
	for h in [6.18,11.636]:band("S",34.348,16.554,43.656,h,false,1.357)
	band("S",33.874,18.105,43.731,16.86,true,1.666)
	band("W",16.958,28.125,34.914,11.636)
	for j in [-1.,1.]:
		pier(g,j*12.573,6.443,11.415)
		pier(g,j*3.588,6.422,11.415)
		blades(g,j*8.088,8.89,7.272,3.731,18,j)
	for x in [19.776,25.74,30.923,36.088,41.813]:
		pier(upper,x-30.817,11.926,16.653,.358,.47,false)
	cap(18.507,29.219,43.264,34.043,16.943)
	var crown=wall("S",29.331,18.797,43.277,17.041,22.059,[],2.817)
	wall("W",18.795,3.217,29.437,17.082,22.058,[],2.657)
	wall("E",43.199,3.035,29.448,17.069,22.058,[],2.651)
	wall("N",3.146,18.879,43.232,17.064,22.063,[],2.748)
	for i in range(-2,3):
		blades(crown,i*4.451,19.339,3.472,3.761,10,1.,stone)
	for dir in [["S",29.331,18.424,43.57],["W",18.795,2.78,29.626],["E",43.199,2.78,29.626],["N",3.146,18.612,43.536]]:
		band(dir[0],dir[1],dir[2],dir[3],21.953,true)
	cap(18.807,3.167,43.251,29.41,21.919)

func _forecourt(b):
	var paved=b.mat("tile").duplicate()
	paved.roughness=.338
	paved.metallic=.059
	paved.albedo_color=Color(1.196,1.206,1.24)
	b.box(v(0,-.166,41.714),v(33.669,.322,26.918),paved)
	b.box(v(0,-.131,28.429),v(14.426,.247,.468),stone)
	for s in [-1.,1.]:
		D.run(b,v(D.ARRIVAL*s,0,28.334),v(D.ARRIVAL*s,0,47.898),"brass")
		D.run(b,v(D.ARRIVAL*s,0,47.898),v(D.ARRIVAL*s,0,49.09),"brass","ivory",.019)
		b.box(v(2.922*s,-.001,38.09),v(.112,.018,19.52),graphite)
		b.box(v(3.028*s,-.001,38.09),v(.042,.018,19.52),brass)
		b.box(v(s*16.022,-.013,41.644),v(1.592,.026,26.613),"stone")
		for i in 4:
			var j=s*(9.183+i*1.827)
			var p=v(j,.0,30.53)
			b.box(p+U*.227,v(1.927,.477,1.486),stone,0,true,.085)
			b.box(p+U*.489,v(1.95,.089,1.509),pearl,0,false,.026)
			garden._foliage(b,"hedge",p+U*.522,v(1.847,.51,1.365),.0)
			for k in [-1.,1.]:garden._foliage(b,"snowbell" if i%2 else "jasmine",p+v(k*.416,.846,.059),v(1.015,.55,1.346),i+k)
		for x in [8.791,15.051]:
			b.spot(v(x*s,.662,31.211),v(x*s,3.584,28.67),WARM,2.837,4.43,32.)
	# Broad arrival pools, each fed by a laminar rill beneath the planting.
	var water=garden._material("water")
	for s in [-1.,1.]:
		var terrace=b.group(v(10.624*s,0,41.535))
		terrace.box(U*.214,v(11.285,.453,7.617),"stone",0,true,.217)
		terrace.box(U*.463,v(11.307,.099,7.645),"ivory",0,false,.049)
		terrace.box(U*.515,v(10.767,.027,7.099),water)
		for k in [-1,0,1]:
			var island=terrace.group(v(3.712*k,0,0))
			island.cyl(U*.714,.976,.466,"stone",true,44,.89)
			island.cyl(U*.917,.849,.098,"#657346",false,48)
			island.ring(U*.718,.943,.029,"glow")
			garden.tree(island,U*.931,5.886 if k==0 else 3.927,1 if k!=0 else 0)
			terrace.spot(v(3.624*k,.597,.878),v(3.712*k,4.148,0),WARM,5.774,6.494,38)
		for z in [34.549,38.283,43.0,46.337]:
			var p=v(s*3.649,0,z)
			b.cyl(p+U*.336,.117,.684,"bronze",true,24)
			b.cyl(p+U*.642,.122,.056,"brass",false,24)
			b.cyl(p+U*.718,.113,.119,"glow",false,24)
			b.cyl(p+U*.804,.121,.047,"bronze",false,24)
			b.light(p+U*.945,WARM,1.407,3.664)
		for x in [8.091,13.677]:
			var bench=b.group(v(x*s,0,46.073))
			bench.box(U*.443,v(4.029,.152,.617),"stone",0,true,.071)
			for k in [-1,1]:
				bench.box(v(1.622*k,.179,0),v(.194,.371,.531),"bronze",0,true,.053)
			bench.box(U*.359+Z*.226,v(3.197,.033,.076),"glow")
			for j in 5:bench.seat(v((j-2)*.729,0,0))

		for signum in [-1.,1.]:
			terrace.box(v(.0,.365,3.82*signum),v(10.951,.044,.057),brass)
			terrace.box(v(.0,.299,3.814*signum),v(10.846,.026,.051),EDGE)
		# A view back to the entrance, just off the circuit.
		garden._bench(b,v(7.461*s,.0,53.293),PI)
	D.run(b,v(-16.8345,0,49.09),v(16.8345,0,49.09),"brass","ivory",.022)
	b.box(v(0,.004,47.953),v(33.649,.013,.102),graphite)
	b.box(v(0,.006,48.039),v(33.648,.013,.038),brass)
	b.box(v(0,.001,51.002),v(33.652,.013,5.217),"#b8b0a4")
	for j in range(-9,10):b.box(v(j*1.756,.009,51.002),v(.013,.008,5.217),graphite)
	for j in [-1,1]:
		b.box(v(0,.011,51.002+2.584*j),v(33.68,.009,.067),brass)
