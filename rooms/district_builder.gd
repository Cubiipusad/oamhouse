extends "res://rooms/wing.gd"
const MemberRooms=preload("res://rooms/members.gd")
const Acoustic=preload("res://rooms/coherence_acoustic.gd")
## The public promenade faces the same building joints at each storey.
## Large rooms are independent groups so that exhibits can be culled as a unit.
func fit(campus,b,id):
	begin(campus,b,id)
	match id:
		"cinema","coursepacks","chapel","well":
			MemberRooms.new().build(b,id)
			if id=="cinema":
				Acoustic.new().fit(site,b,v(-4.6,.008,-7.98),0.,MemberRooms.COURSE_OPENING,2.692,false)
				Acoustic.new().fit(site,b,MemberRooms.BOOTH_CENTER,HALF,MemberRooms.BOOTH_OPENING,MemberRooms.BOOTH_HEIGHT,true)
			if id=="coursepacks":bridge(world(b),-17.229,-23.56,2.08,.28)
		"watchhall","regalia":
			preload("res://rooms/watch_ritual.gd").new().build(b,id)
			if id=="regalia":_passage(b)
		"foundation":
			preload("res://rooms/foundation.gd").new().build(b,id)
			_inner_hall(b)
		"winter","music":
			preload("res://rooms/clubs.gd").new().begin(site,b,id).furnish(b,id)
			bridge(world(b),-12.25 if id=="winter" else 12.25,20.719,2.45,.5,HALF)
		"reserve":_store(b)
		"staffhub","international":
			preload("res://rooms/communications.gd").new().build(b,id)
		"breakout","visiting":
			preload("res://rooms/civic.gd").new().begin(site,b,id).furnish(b,id)
		"retiring":
			preload("res://rooms/council_annex.gd").new().begin(site,b,id).furnish(b,id)
		"analysis":
			preload("res://rooms/research.gd").new().begin(site,b,id).furnish(b,id)
		"lantern","oio":
			preload("res://rooms/lantern.gd").new().begin(site,b,id).furnish(b,id)
		"operations","estates":
			preload("res://rooms/command.gd").new().begin(site,b,id).furnish(b,id)
		_:preload("res://rooms/public_wings.gd").new().begin(site,b,id).furnish(b,id)
	threshold()

func _inner_hall(b):
	var g=world(b)
	g.h=4.60
	slab(g,-42.25,3.24,-40.,13.75)
	for s in SIDES:
		var side=g.group(v(-41.125+1.125*s,0,8.495),-s*HALF)
		Interior.wall(side,10.51,"stone")
		for j in range(-2,3):
			var x=j*2.09
			side.box(v(x,2.45,.02),v(1.699,3.134,.074),"ivory",0,false,.033)
			side.box(v(x,2.314,.063),v(.078,2.511,.026),"bronze")
			side.box(v(x,2.314,.089),v(.031,2.418,.042),HONEY)
			side.box(v(x,.769,.018),v(2.096,.021,.092),"brass")
		for z in [3.16,13.75]:
			g.box(v(-41.125+(1.84+.201)*.5*s,1.465,z),v(.201,2.93,.116),"stone",0,true)
	for j in 4:
		var z=4.638+j*2.571
		g.box(v(-41.125,4.496,z),v(2.128,.194,1.991),"ivory",0,false,.085)
		g.cyl(v(-41.125,4.361,z),.266,.09,"bronze")
		g.cyl(v(-41.125,4.313,z),.225,.042,"glow")
		g.light(v(-41.125,3.213,z),MILK,1.025,4.584)

func _passage(b):
	var g=world(b)
	bridge(g,-45.45,29.20,2.24,.40,0,2.83,"carpet")
	var screen=gate(v(-45.45,11.92,29.19),0,2.24,2.819,"hidden","Inner retreat",true)
	screen.rank=1
	bridge(g,-59.10,36.55,2.24,.20,HALF,2.83,"carpet")
	gate(v(-59.10,11.92,36.55),HALF,2.219,2.816,"manual","House store")

func _store(b):
	shell(b,"carpet",{"E":[[0,2.24,2.83,"Inner retreat"]]})
	for s in SIDES:
		var q=b.group(v(s*3.822,0,0),-s*HALF)
		if s>0:
			b.downlight(v(s*2.33,4.55,0),.114)
			b.light(v(s*1.899,3.225,0),MILK,1.456,4.95)
			continue
		_files(q,v(0,0,.383),3.754,0,6)
		_cred(b,v(s*2.133,0,-1.883),2.139,PI,"ivory","oak")
		q.letters(v(0,3.253,.063),"Casework" if s<0 else "Ceremonial service",.116,3.151)
		b.downlight(v(s*2.331,4.55,0),.116)
		b.light(v(s*1.819,3.31,0),MILK,1.296,4.627)
	var back=b.group(v(0,0,2.331),PI)
	for i in 9:
		var x=(i-4)*.721
		_lining(back,x,.13,.695,.143,3.41,"ivory" if i%2==0 else "stone")
		back.box(v(x+.173,1.147,.21),v(.033,.474,.103),"brass",0,false,.013)
		back.letters(v(x,2.523,.227),"%02d"%(i+1),.087,.452)
