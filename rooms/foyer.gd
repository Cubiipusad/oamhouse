extends RefCounted
## Four public counters built against the perimeter. No freestanding
## queue furniture on the 42.217 m transverse aisle or the stair landing.
const Mill=preload("res://rooms/millwork.gd")
const Suites=preload("res://rooms/suites.gd")
const Books=preload("res://rooms/collection.gd")
const SIDES=[-1.,1.]
const Y=Vector3.UP
const SELECT=19.023
const SERVE=26.451
var h
var suite=Suites.new()
var books=Books.new()

static func service(p:Vector3):
	if p.y<-.3 or p.y>.55:return ""
	if absf(absf(p.x)-SERVE)<3.86 and p.z>35.22 and p.z<36.997:return "tea"
	if absf(p.x-SELECT)<3.699 and p.z>45.746 and p.z<48.2:return "tickets"
	return ""

func V(x:float,y:float,z:float)->Vector3:
	return Vector3(x,y,z)

func line(b,hall):
	h=hall
	for s in SIDES:
		var end=b.group(V(s*SERVE,.014,33.513))
		_stand(end,"Tea room" if s<0 else "Interval bar",true)
		_refreshments(end,s)
		var rear=b.group(V(s*SELECT,.014,49.592),PI)
		_stand(rear,"Publications" if s<0 else "Programmes",false)
		_publications(rear,s)
		_directory(b.group(V(s*5.193,.014,49.508),PI),s)
		var plant=b.group(V(s*32.12,.014,48.607))
		plant.cyl(Y*.417,.684,.828,h.limestone,true,48,.826)
		plant.ring(Y*.827,.827,.023,h.champagne)
		plant.cyl(Y*.838,.786,.037,h.shadow)
		plant.plant(Y*.437,3.303)
		plant.spot(Y*5.864,Y*1.239,Color("fff0d8"),3.115,6.941,28.)
	_canopy(b)

func _canopy(b):
	# Small concentric lanterns over the threshold echo the pendants at
	# the ends of the hall. Keep views to the Stalls lettering unobstructed.
	var q=b.group(V(0,9.677,45.093))
	for j in 8:
		var a=(j+.5)*TAU/8.
		var n=V(sin(a),0,cos(a))
		q.beam(n*2.69,n*2.69-Y*2.85,.016,h.nickel)
	for row in [[2.78,2.857,.092,h.champagne],[2.69,2.899,.089,h.pearl_light],[2.568,2.867,.052,h.nickel],
				[2.034,3.348,.067,h.champagne],[1.947,3.367,.071,h.pearl_light],[1.85,3.387,.022,h.nickel]]:
		q.ring(-Y*row[1],row[0],row[2],row[3])
	for i in 36:
		var a=i*TAU/36.
		var n=V(sin(a),0,cos(a))
		q.beam(n*2.624-Y*2.86,n*1.996-Y*3.344,.01 if i%3 else .023,h.nickel)
		if i%3==0:
			q.cyl(n*2.724-Y*2.58,.036,.532,h.honey,false,14)
			q.cyl(n*2.724-Y*2.315,.041,.071,h.champagne,false,14)
	h._practical(q,-Y*3.576,2.338,8.109)

func _directory(g,s:float):
	g.box(V(0,1.855,.065),V(2.372,3.649,.298),h.limestone,0,true,.143)
	g.box(V(0,1.839,.212),V(2.028,2.591,.079),h.linen,0,false,.034)
	g.letters(V(0,2.694,.258),"Foyer",.176,1.81,h.shadow,0,.239)
	g.box(V(0,2.422,.262),V(1.68,.017,.011),h.champagne)
	var list=["Cloakroom","Publications","Tea room"] if s<0 else ["Tickets","Programmes","Interval bar"]
	for i in 3:
		var p=V(-.752*s,2.017-.429*i,.258)
		g.letters(V(.166*s,p.y,.257),list[i],.095,1.341,h.shadow,0,.081)
		for side in SIDES:g.beam(p+V(.051*s,side*.069,.001),p-V(s*.024,0,0),.011,h.shadow)
	h._practical(g,V(0,3.691,.777),.829,4.648)

func _stand(g,label:String,drinks:bool):
	var fascia=h.limestone if drinks else h.linen
	g.box(V(0,1.955,.092),V(7.602,3.91,.197),fascia,0,true,.075)
	# A glazed inset at hand level, with its own light and a deep stone
	# fascia. A continuous back seals the gap below the service top.
	g.box(V(0,1.671,.202),V(7.211,1.836,.189),h.biscuit if drinks else h.limestone,0,false,.067)
	g.letters(V(0,3.225,.221),label,.246,6.983,h.shadow,0,.201)
	g.box(V(0,2.878,.211),V(3.658,.023,.025),h.champagne)
	for s in SIDES:
		g.box(V(3.743*s,1.957,.319),V(.251,3.916,.681),h.linen,0,true,.081)
		g.box(V(3.74*s,1.982,.658),V(.057,3.663,.019),h.pearl_light)
	for row in [[3.859,.107,7.974,3.752,h.champagne],[3.967,.139,8.143,3.881,h.linen],
				[4.051,.032,8.054,3.801,h.honey],[4.156,.182,7.871,3.642,fascia]]:
		Mill.slab(g,V(0,row[0],1.902),V(row[2],row[1],row[3]),.884,row[4],0.,.024)
	for j in 5:
		var x=(j-2)*1.44
		h._bezel(g,V(x,3.792,1.228),.092)
		g.spot(V(x,3.741,1.23),V(x,1.635,.531),Color("ffeace"),1.207,4.,36.)
	for s in SIDES:
		var z=2.861
		var x=2.151*s
		g.cyl(V(x,3.267,z),.017,1.081,h.champagne,false,12)
		g.cyl(V(x,2.761,z),.156,.102,h.champagne,false,32,.081)
		g.ellipsoid(V(x,2.665,z),V(.406,.287,.406),h.pearl_light,Vector3.ZERO)
		h._practical(g,V(2.156*s,2.452,2.196),1.089,4.217)
	g.box(V(0,.558,.761),V(6.376,1.111,1.274),fascia,0,true)
	for edge in SIDES:
		g.box(V(3.327*edge,.48,.999),V(.447,.953,1.493),h.limestone,0,true,.071)
	for row in [[.066,.124,7.129,.843,h.shadow],[.141,.037,7.141,.851,h.honey],
		[.531,.756,7.268,.948,fascia],[.895,.063,7.363,.973,h.nickel],
		[.938,.031,7.436,1.046,h.champagne],[.998,.106,7.542,1.149,h.linen]]:
		Mill.slab(g,V(0,row[0],1.456),V(row[2],row[1],row[3]),.412,row[4],0.,.022)
	g.collider(V(0,.487,1.48),V(7.221,.973,.918))
	for j in 7:
		g.box(V(0,.23+j*.094,1.937),V(6.325,.041,.041),h.limestone,0,false,.017)
	g.box(V(0,.818,1.961),V(6.512,.024,.041),h.pearl_light)
	g.box(V(0,1.094,.636),V(6.75,.052,.594),h.linen)
	g.box(V(0,2.516,.482),V(7.229,.09,.394),h.linen)
	g.box(V(0,2.458,.636),V(7.132,.027,.041),h.pearl_light)

func _refreshments(g,s:float):
	var inks=["#31605d","#835945","#807a55","#73505b"]
	for side in SIDES:
		for row in 3:
			var y=1.212+.417*row
			var mid=side*2.469
			g.box(V(mid,y,.51),V(1.981,.065,.425),h.linen,0,false,.016)
			g.box(V(mid,y-.041,.669),V(1.938,.022,.052),h.honey)
			for i in 6:
				var x=mid+(i-2.5)*.31
				var colour=inks[(row*2+int(side*s)+i+4)%4] if s<0. else h.linen
				g.cyl(V(x,y+.169,.511),.115,.27,colour,false,20)
				g.cyl(V(x,y+.308,.511),.118,.051,h.champagne,false,20)
				g.box(V(x,y+.175,.618),V(.124,.107,.019),h.linen if s<0. else inks[(i+row)%4])
				g.box(V(x,y+.19,.629),V(.089,.011,.009),h.champagne)
		for i in 4:
			var p=V(side*(1.419+i*.317),1.053,1.522)
			suite._cup(g,p)
		h._tablet(g,V(side*.93,1.051,1.681),0.)
	g.box(V(0,1.928,.33),V(2.573,.949,.06),h.shadow,0,false,.027)
	for j in 3:
		var y=2.185-j*.269
		var row=[["Sencha","Jasmine"],["White peony","Darjeeling"],["Espresso","Spring water"]][j]
		for k in 2:g.letters(V((k-.5)*1.197,y,.369),row[k],.083,1.071,h.linen,0,.081)
	var brewer=g.group(V(s*2.886,1.05,1.365))
	brewer.box(V(0,.29,0),V(.844,.581,.397),h.nickel,0,false,.084)
	brewer.box(V(0,.288,.208),V(.742,.392,.18),h.shadow,0,false,.027)
	brewer.box(V(0,.519,.25),V(.862,.139,.341),h.nickel,0,false,.039)
	brewer.box(V(0,.033,.287),V(.841,.066,.468),h.nickel,0,false,.028)
	for side in SIDES:
		brewer.cyl(V(side*.193,.41,.395),.056,.147,h.champagne)
		suite._cup(brewer,V(side*.193,.066,.371))
		brewer.beam(V(side*.193,.383,.374),V(side*.312,.371,.535),.018,h.shadow)
	var tray=g.group(V(0,1.061,1.755))
	Mill.slab(tray,Vector3.ZERO,V(.755,.022,.392),.143,h.champagne)
	for i in 2:suite._cup(tray,V((i-.5)*.271,.011,0))

func _publications(g,s:float):
	for row in 2:
		var y=1.156+.627*row
		g.box(V(0,y,.519),V(6.993,.064,.405),h.linen,0,false,.022)
		g.box(V(0,y+.069,.709),V(6.939,.077,.025),h.champagne)
		for i in 12:
			var x=(i-5.5)*.563
			if s>0. and i in [4,5,6,7]:continue
			books._book(g,V(x,y+.032,.499),(i+3*row)%6,.501,.034*(i%3-1))
	if s>0.:
		g.box(V(0,1.811,.71),V(2.141,1.214,.106),h.shadow,0,false,.035)
		g.quad(V(0,1.807,.768),2.058,1.157,h.live)
		h._tablet(g,V(0,1.057,1.804),0.)
	else:
		books._open_volume(g,V(0,1.053,1.632),.119)
	for i in SIDES:
		books._book_lamp(g,V(.914*i,1.052,1.252))
		for j in 5:
			var x=i*(1.556+j*.389)
			for k in (2+j%3):
				books._laid_volume(g,V(x,1.052+.045*k,1.553),-.055*j,(j+2*int(i)+6)%6)
