extends "res://rooms/wing.gd"
## Ground floor reading room and private booths for visiting staff.
## All openings, including the through route to the window lounge, are in metres.

func furnish(b,id):
	match id:
		"visiting":_visits(b)
		"breakout":_study(b)


func _visits(b):
	shell(b,"tile",{"N":[[0.,3.3,3.35]]},{"S":[[0.,5.15,2.24,2.76]]},false)
	var half=b.w*.5
	# Continuous spine. Each booth has a pocket door and a pair of clerestories
	# screened below eye height. The booths share a print table at the rear.
	var aisle=1.178
	var north=-2.151
	var south=3.364
	var m=(north+south)*.5
	for s in SIDES:
		for z in [north,south]:
			_wall(b,s*(half+aisle)*.5,z,half-aisle,0.,"stone")
			_pier(b,s*aisle,z)
		var wing=_bay(b,v(aisle*s,0,m),-s*HALF,south-north,"Meeting A" if s<0 else "Meeting B",2,1.456,true,2.897)
		for k in SIDES:
			var panel=wing.group(v(k*2.158,0,0))
			panel.box(v(0,1.416,.011),v(1.052,1.245,.035),CLOUD)
			for y in [1.965,2.057,2.122]:
				panel.box(v(0,y,.01),v(1.052,.023,.046),"brass" if y<2. else CLOUD)
		var booth=b.group(v(s*2.525,0,m))
		_visit_booth(booth,s)
		# The chair bays remain behind the pocket doors.
		_cove(booth,0,0,2.527,5.321,.137,.223,"plaster",b.h)
	for z in [north,south]:
		var span=1.821
		_portal(b,0,z,span,3.33,"",0.)
		for s in SIDES:
			var width=aisle-span*.5
			_wall(b,s*(span+width)*.5,z,width)
	_cove(b,0,m,2*aisle-.19,south-north-.194,.142,.222,"plaster",b.h)
	_coffer(b,0,m,1.402,4.61,4.447)
	for dz in [-1.53,0.,1.53]:
		b.downlight(v(0,4.353,m+dz),.085)
	b.light(v(0,3.186,m),MILK,1.151,5.178)
	_visits_front(b,north)
	_visits_lounge(b,south)


func _visits_front(b,back):
	var d=b.d*.5+back-.097
	var mid=back-.097-d*.5
	_cove(b,0,mid,b.w,d,.19,.278,"plaster",b.h)
	var g=b.group(v(-2.474,0,back-.104),PI)
	# Shallow bowed counter with staff work surface and a visitor signing ledge.
	_canopy(g,0,2.057,2.396,3.244,4.048)
	_service_counter(g,0,2.51,2.13,1)
	_cred(g,v(0,0,.333),2.356,0.,"stone","ivory")
	g.box(v(0,2.048,.025),v(2.279,2.293,.045),"ivory",0,false,.021)
	for s in SIDES:
		g.box(v(s*1.117,2.048,.067),v(.026,2.247,.033),"brass")
		g.box(v(s*1.078,2.048,.069),v(.022,2.247,.034),HONEY)
		g.downlight(v(s*.688,4.045,.991),.061)
		g.spot(v(s*.688,3.956,.991),v(s*.611,1.934,.125),MILK,1.84,4.3,31.)
	g.letters(v(0,2.146,.062),"Visiting staff",.121,2.11,"sign",0.,.131)
	g.box(v(0,1.958,.064),v(1.907,.013,.014),"brass")
	g.letters(v(0,1.805,.062),"Coordinator",.084,1.889,"bronze",0.,.078)
	_folio(g,v(-.799,.866,.393))
	g.lamp(v(.857,.862,.302))
	# A visitor luggage shelf and a quiet bench face the service position.
	var wait=b.group(v(2.525,0,back-.099),PI)
	wait.art(v(0,2.098,.018),2.081,1.371,0.,5)
	wash(wait,0,2.182,.085,4.578)
	wait.box(v(0,.433,.346),v(2.111,.095,.652),"ivory",0,true,.029)
	wait.box(v(0,.106,.335),v(2.075,.184,.633),"stone")
	for s in SIDES:
		wait.box(v(s*.96,.258,.359),v(.068,.268,.597),"bronze")
	for i in 10:
		wait.box(v((i-4.5)*.189,.487,.345),v(.074,.018,.589),"chrome",0,false,.008)
	b.sofa(v(3.189,0,-5.791),2.524,-HALF,"ivory")
	_low_table(b,v(3.228,0,-7.637),.378)
	_folio(b,v(3.221,.445,-7.638),2)
	_lamp(b,v(3.331,0,-4.015),1.754)
	for i in 2:
		for x in [-.441,1.548]:
			b.downlight(v(x,b.h,-4.433-i*2.741),.086)
	light_grid(b,7.212,d,2,2,v(0,0,mid),1.061)


func _visit_booth(b,s):
	# Two people meet across the table. It is offset to the outside wall to
	# keep a full standing space from the slider to both seats and the locker.
	_rug(b,0,0,2.419,5.161)
	var table=b.group(v(.747*s,0,0))
	table.shade(v(0,.019,0),1.037,1.468)
	Mill.slab(table,v(0,.052,0),v(.592,.077,.977),.29,"chrome")
	Mill.slab(table,v(0,.378,0),v(.39,.611,.671),.19,"stone")
	Mill.slab(table,v(0,.69,0),v(.874,.041,1.334),.36,"bronze")
	Mill.slab(table,v(0,.714,0),v(.944,.021,1.471),.401,"brass")
	Mill.slab(table,v(0,.754,0),v(.956,.06,1.482),.405,"ivory",0.,.017)
	table.collider(v(0,.42,0),v(.79,.731,1.372))
	_portable(table,v(.054*s,.784,-.244),PI-.302*s,1 if s>0 else 0)
	_paper(table,v(-s*.072,.784,.407),.139*s,LAKE)
	_cup(table,v(.306*s,.785,.151))
	for t in SIDES:
		b.chair(v(.493*s,0,1.136*t),(.174*s if t<0 else PI-.174*s),"ivory")
	var back=b.group(v(0,0,2.636),PI)
	_cred(back,v(0,0,.318),2.185,0.,"ivory","ivory")
	_folio(back,v(-.579,.861,.236),1)
	back.lamp(v(.766,.86,.266))
	back.art(v(0,2.043,.026),1.84,1.102,0.,2 if s<0 else 3)
	wash(back,0,1.96,.135,4.522)
	var side=b.group(v(s*1.261,0,0),-s*HALF)
	_lining(side,0,0,2.535,.814,2.989,"ivory")
	_screen(side,v(0,1.791,.059),1.68,.945,2)
	for d in SIDES:
		side.box(v(1.164*d,1.92,.037),v(.021,2.071,.015),"brass")
	side.box(v(0,2.958,.077),v(2.537,.084,.232),"ivory",0,false,.024)
	side.box(v(0,2.913,.155),v(2.412,.013,.045),"glow")
	side.light(v(0,2.266,.732),MILK,.683,2.892)
	scallop(b,0,0,.708,4.398,.794)
	var g=b.group(v(0,0,-2.641))
	_cred(g,v(-s*.465,0,.361),1.326,0.,"ivory")
	_folio(g,v(-s*.482,.862,.436),3)
	g.box(v(.693*s,1.254,.388),v(.838,2.501,.628),"stone",0,true,.024)
	g.box(v(.693*s,1.315,.731),v(.743,2.298,.043),"ivory",0,false,.009)
	g.box(v(.424*s,1.256,.784),v(.025,.424,.047),"brass",0,false,.009)
	g.box(v(.655*s,2.039,.77),v(.118,.067,.031),"chrome")
	for i in [-.826,-.394,.038]:
		g.beam(v(s*i,2.035,.01),v(s*i,2.035,.217),.019,"brass")
		g.beam(v(s*i,2.035,.217),v(s*i,2.127,.224),.021,"brass")
	for z in [-1.577,1.577]:
		b.downlight(v(0,4.587,z),.092)
		b.light(v(0,3.196,z),MILK,1.067,4.201)


func _visits_lounge(b,start):
	var d=b.d*.5-start-.099
	var m=start+d*.5+.099
	_cove(b,0,m,b.w,d,.182,.264,"plaster",b.h)
	var g=b.group(v(0,0,m))
	_rug(g,0,.791,4.706,3.313)
	seat_set(g,0,1.863,PI,2.744,"ivory",1.764)
	_halo(g,v(0,4.577,.724),1.087,.834)
	for s in SIDES:
		_club(g,v(s*1.629,0,.119),-s*.855,"ivory")
		var h=g.group(v(s*3.472,0,.058),-s*HALF)
		if s<0:
			_cred(h,v(-.527,0,0),3.083,0.,"stone","ivory")
			_printer(h,v(1.598,0,.062))
			h.panel(v(-.52,1.843,-.341),2.338,1.32,0.,0)
		else:
			_cred(h,Vector3.ZERO,4.172,0.,"stone","ivory")
			h.books(v(0,.861,-.099),4.022,1.997)
		for x in [-1.287,1.287]:
			h.downlight(v(x,4.577,.774),.073)
			h.spot(v(x,4.512,.744),v(x,1.768,-.055),MILK,1.481,4.25,38.)
		_folio(g,v(s*3.502,.862,-s*1.619),1)
	light_grid(g,b.w,d,2,2,Vector3.ZERO,1.214)


func _study(b):
	shell(b,"tile",{"S":[[0.,5.38,3.35]]})
	# Three scales of work: a quiet central alcove, a discussion circle and
	# individual carrels. Keep the entrance and the route between them open.
	_reading_niche(b)
	_round_study(b)
	_study_carrels(b)
	for s in SIDES:
		var q=b.group(v(s*4.312,0,b.d*.5-.055),PI)
		q.art(v(0,2.144,.027),2.212,1.245,0.,3 if s==1 else 0)
		wash(q,0,2.213,.173,4.592)
		b.downlight(v(1.743*s,b.h,2.694),.084)
	light_grid(b,11.512,6.914,3,2,Vector3.ZERO,1.202)


func _reading_niche(b):
	var g=b.group(v(0,0,-b.d*.5+.065))
	# The wall-width library is a single piece of joinery around a recessed
	# central seat. Both returns share their top datum and plinth.
	for s in SIDES:
		var stack=g.group(v(s*3.946,0,0))
		_cred(stack,v(0,0,.326),3.177,0.,"stone","ivory")
		stack.books(v(0,.861,.253),3.087,2.084)
		stack.box(v(0,3.167,.273),v(3.24,.44,.533),"stone",0,false,.019)
		stack.box(v(0,2.962,.493),v(3.14,.041,.074),HONEY)
		for side in SIDES:
			stack.box(v(side*1.608,1.686,.31),v(.112,3.381,.608),"ivory",0,false,.029)
			stack.box(v(side*1.608,1.688,.616),v(.037,3.363,.029),"brass")
		wash(stack,0,3.138,.492,4.591)
		g.box(v(s*2.171,1.666,.247),v(.176,3.351,.478),"stone",0,false,.029)
		g.box(v(s*2.133,1.69,.491),v(.036,3.281,.031),HONEY)
		g.box(v(s*2.191,1.69,.491),v(.021,3.281,.031),"bronze")
		_pendant(g,v(s*1.862,3.166,.942),1.198)
	g.box(v(0,1.68,.037),v(4.321,3.334,.063),"ivory")
	g.art(v(0,1.995,.089),3.095,1.506,0.,1)
	g.sofa(v(0,0,.754),3.195,0.,"ivory")
	_rug(g,0,1.448,4.132,2.833,"fabric")
	_low_table(g,v(0,0,1.932),.598)
	_folio(g,v(-.077,.449,1.895),2)
	_cup(g,v(.342,.449,1.982))
	for j in [[3.567,4.601,.473,1.322,"stone"],[3.296,4.622,.115,1.361,"brass"],[3.237,4.623,.14,1.462,"ivory"]]:
		g.box(v(0,j[0],j[3]*.5),v(j[1],j[2],j[3]),j[4],0,false,.052)
	for x in [-.983,0.,.983]:
		g.downlight(v(x,3.162,.854),.061)
		g.spot(v(x,3.069,.831),v(.859*x,1.889,.132),MILK,1.269,3.151,35.)
	g.light(v(0,2.431,1.344),MILK,.79,3.597)
	_canopy(b,0,-.876,4.053,4.266,4.123)
	scallop(b,0,-.632,1.08,4.123,.296)
	for s in SIDES:
		b.downlight(v(s*1.544,4.121,.472),.078)


func _round_study(b):
	var g=b.group(v(-3.896,0,.569))
	_rug(g,0,0,3.448,4.339)
	var p=v(0,.021,0)
	g.shade(p,1.958,1.958)
	g.cyl(p+U*.054,.509,.078,"bronze")
	g.cyl(p+U*.348,.314,.564,"stone",true,48,.218)
	g.cyl(p+U*.606,.237,.054,"brass")
	g.cyl(p+U*.657,.854,.064,"bronze",false,64)
	g.cyl(p+U*.704,.884,.074,"ivory",true,64)
	g.ring(p+U*.739,.834,.007,"brass")
	_folio(g,v(.028,.764,0),1)
	var material=g.textile("b7aa94")
	for j in 4:
		var a=PI*.25+j*HALF
		var seat=g.group(Vector3.ZERO,a)
		_club(seat,v(0,.014,1.417),PI,material)
		if j%2:_paper(seat,v(0,.764,.563),.052,GRASS)
		else:_cup(seat,v(.093,.764,.584))
	_halo(g,v(0,b.h-.021,0),.937,1.096)
	g.light(v(0,3.093,0),MILK,.943,3.837)
	# Flush pin-up rail and porcelain writing surface next to the circle.
	var q=g.group(v(-2.074,0,-.371),HALF)
	q.box(v(0,1.863,.045),v(3.574,1.769,.092),"bronze",0,false,.038)
	q.box(v(0,1.863,.099),v(3.493,1.691,.039),"ivory",0,false,.018)
	q.box(v(0,1.021,.174),v(2.243,.035,.154),"chrome",0,false,.008)
	for k in 3:
		q.box(v(-.586+.21*k,1.066,.177),v(.151,.041,.033),[GRASS,"ink","leather"][k],0,false,.013)
	wash(q,0,3.344,.143,4.593)


func _study_carrels(b):
	var g=b.group(v(5.941,0,.384),-HALF)
	var pitch=1.716
	g.box(v(0,.721,.516),v(pitch*3,.087,.935),"ivory",0,true,.034)
	g.box(v(0,.677,.537),v(pitch*3-.036,.032,.861),"bronze")
	g.box(v(0,1.183,.075),v(pitch*3,.855,.112),CLOUD)
	g.box(v(0,1.774,.19),v(pitch*3,.291,.326),"stone",0,false,.024)
	g.box(v(0,1.616,.276),v(pitch*3,.024,.114),"glow")
	g.box(v(0,1.911,.326),v(pitch*3,.019,.081),"brass")
	for j in 4:
		var x=(j-1.5)*pitch
		g.box(v(x,.363,.509),v(.072,.702,.862),"stone",0,true,.021)
		g.box(v(x,.061,.513),v(.104,.101,.897),"bronze",0,false,.012)
		g.box(v(x,1.069,.492),v(.043,.641,.893),CLOUD,0,false,.021)
		g.box(v(x,1.377,.501),v(.043,.025,.863),"brass")
	for i in 3:
		var x=(i-1.)*pitch
		g.chair(v(x,0,1.475),PI,"ivory")
		if i!=1:g.monitor(v(x-.203,.764,.391),0.,i)
		else:
			_folio(g,v(x-.469,.766,.362),0)
			_cup(g,v(x+.471,.766,.401))
		_paper(g,v(x+.393 if i!=1 else x,.767,.697),-.027,LAKE)
		g.downlight(v(x,4.589,1.304),.076)
		g.spot(v(x,4.476,1.294),v(x,.819,.561),MILK,1.75,4.659,29.)
