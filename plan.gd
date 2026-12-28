extends RefCounted
## Single source of truth for shells, access, signage, pocket map and routing.
const Estate=preload("res://rooms/estate_plan.gd")
const Sites=preload("res://district.gd")
const I=preload("res://interior.gd")
const HALL=preload("res://rooms/halls_routes.gd")
const LEVELS=[-10.8,0.0,6.52,11.92]
const CODES=["B","G","1","2"]
const NAMES=["Undercroft","Public concourse","Gallery & training","The Watch"]
const LIFTS=[-68.0,-15.0,15.0,68.0]
const STOPS=[-55.0,0.0,55.0,154.0,242.0]
const STATIONS=["West wing","Assembly","East wing","Gardens","Goetheanum"]
const EXCURSIONS={"gardens":3,"goetheanum":4}
const YARDS=[-55.0,0.0,55.0]
# Public labels and exact visitor-side landings in the local plan of each department.
const SUITES={
	"court":Estate.STATIONS,
	"train":[["West wing station",-55.,9.57],["Assembly station",0.,9.57],["East wing station",55.,9.57]],
	"stairs":[["West stair · B",-75.,0.],["West stair · G",-75.,0.],["West stair · 1",-75.,0.],["West stair · 2",-75.,0.]],
	"treasury":[["Payments",-10.6,10.8],["Consultation",10.6,10.8],["Accounts",0,2.5],["Payroll",-10.6,2.5],["Grants",10.6,2.5],["Purchasing",-10.6,-3.6],["Audit",10.6,-3.6],["Records",-7.25,-8.3],["Budget review",7.25,-8.3],["Finance director",0,-8.3]],
	"relations":[["Marketing",-3.84,5.05],["Public relations",3.84,5.05],["Editorial",-3.84,-.62],["Partnerships",3.84,-.62],["Media studio",-3.84,-6.28],["Production",3.84,-6.28],["Communications director",0,-10.45],["Interview room",-10.1,11.6],["Print room",10.1,11.6],["Green room",-8.79,-10.45],["Screening",8.79,-10.45]],
	"keynote":[["Stalls",0,HALL.AISLE,HALL.DECK,"stalls"],["Dress circle",0,HALL.CROSS,HALL.UPPER,"balcony"],["Technical balcony",0,HALL.BOOTH.z,HALL.BOOTH.y,"booth"],["Stage",0,-30.8,1.176,"stage"],["Left dress gallery",-27.35,-11.45,HALL.RAIL,"left_gallery"],["Right dress gallery",27.35,-11.45,HALL.RAIL,"right_gallery"],["Stage left",23.8,-38.4,1.176,"stage_left"],["Stage right",-23.8,-38.4,1.176,"stage_right"],
		["Green room",30.36,-38.4,1.176,"green_room"],["Dressing room",-30.36,-38.4,1.176,"wardrobe"],["Crossover",0,-47.3,1.176,"crossover"],
		["Upper circle",0,HALL.SKY_CROSS.z,HALL.SKY_CROSS.y,"upper_circle"],["Left upper gallery",-HALL.GALLERY,-11.45,HALL.SKY_RAIL,"upper_left"],["Right upper gallery",HALL.GALLERY,-11.45,HALL.SKY_RAIL,"upper_right"],
		["Left lower gallery",-HALL.GALLERY,-11.45,HALL.FRONT_BOX,"box_left"],["Right lower gallery",HALL.GALLERY,-11.45,HALL.FRONT_BOX,"box_right"]],
	"office":[["Private office",0,1.4]],
	"lounge":[["Reading club",-7.6,8.2],["Tea bar",7.878,8.732],["Restaurant",0,-1.41],["Kitchen",-5.9,-9.2],["Private dining",5.9,-9.2]],
	"waiting1":[["Visitor services",-4.70,-3.82],["Consultation",4.70,-3.82]],
	"waiting2":[["Admissions",-4.70,-3.82],["Registration",4.70,-3.82]],
}
const TITLES={
	"court":"Arrival court","guard":"Security office","tea":"Atrium café","goetheanum":"First Goetheanum",
	"entrance":"Circle entrance","security":"Security","reception":"Reception","atrium":"Grand atrium","gallery":"Upper gallery",
	"bookshop":"House bookshop","study":"Reading room","library":"Library","class":"Public classroom","waiting1":"West waiting salon","waiting2":"East waiting salon",
	"ceremony":"Ceremonial hall","wardrobe":"Mirror room","keynote":"Keynote hall","press":"Press briefing",
	"class1":"Seminar room I","class2":"Seminar room II","training":"Staff briefing","meeting1":"Meeting room I","meeting2":"Meeting room II","office1":"Office I","office2":"Office II","relations":"Public affairs",
	"office":"WEARD’s office","apartment":"Private residence","atlas":"World table","lounge":"Members’ lounge","board":"Boardroom","treasury":"Treasury","council":"Council chamber","sanctum":"Private temple",
	"assembly":"Circular assembly","data":"Data centre","plant":"Plant & power","files":"File archive","storage":"Reserve storage","train":"Garden line","gardens":"Sculpture gardens"
}
const ROWS=[
	["assembly",0,0,-1],["plant",0,-25,-1],["data",0,-46,-1],["files",0,25,-1],["storage",0,42,-1],
	["waiting1",1,-26,1],["library",1,-35,-1],["study",1,-51,-1],["ceremony",1,-55,1],
	["waiting2",1,26,1],["class",1,35,-1],["press",1,51,-1],["keynote",1,78,1],["wardrobe",1,78,-1],
	["class1",2,-25,-1],["class2",2,-41,-1],["training",2,-57,-1],["meeting1",2,-24,1],["meeting2",2,-35,1],
	["relations",2,30,1],["office1",2,23,-1],["office2",2,34,-1],
	["office",3,0,-1],["lounge",3,0,1],["board",3,37.6,-1],["treasury",3,-43,-1],
	["sanctum",3,-26,1],["council",3,31,1]
]
var rooms:Dictionary={}
var level_ids=[[],[],[],[]]

func _init():
	for row in ROWS:
		var id=row[0]
		var lvl=row[1]
		var side=row[3]
		var s=I.size(id)
		_add(id,lvl,Vector3(row[2],LEVELS[lvl],side*(3.24+s.z*.5)),PI if side==1 else 0.0,side)
	_add("guard",1,Vector3(10.84,0,23.1),-PI*.5,0)
	_add("tea",1,Vector3(20.04,0,-16.89),-PI*.5,0)
	rooms.tea.goal=rooms.tea.xf*Vector3(0,0,-.434)
	rooms.guard.goal=rooms.guard.xf*Vector3(0,0,.706)
	_add("bookshop",1,Vector3(-20.24,0,-29.7),PI*.5,0)
	for side in [-1,1]:
		_add("apartment" if side<0 else "atlas",3,Vector3(18.74*side,LEVELS[3],-16.64),-side*PI*.5,0)
	for row in [["court",1,0,41],["entrance",1,0,23],["security",1,0,14],["reception",1,0,3.6],["atrium",1,0,-16.2],["gallery",2,0,-12],["train",0,0,7.6],["gardens",0,STOPS[3],-29],["goetheanum",0,STOPS[4],-49.28]]:
		level_ids[row[1]].append(row[0])

	Sites.install(self)

func _add(id,lvl,p,yaw,side):
	var size=I.size(id)
	var tr=Transform3D(Basis(Vector3.UP,yaw),p)
	var wid=5.6 if size.y>6 else (6.0 if id in ["bookshop","tea"] else 3.6)
	rooms[id]={"id":id,"level":lvl,"xf":tr,"size":size,"width":wid,"side":side,"door":tr*Vector3(0,0,size.z*.5),"goal":tr*Vector3(0,0,size.z*.5-1.25)}
	level_ids[lvl].append(id)

static func near_level(y:float):
	if y < -4.0:return 0
	if y < LEVELS[2]-.47:return 1
	if y < LEVELS[3]-.45:return 2
	return 3

static func lift_side(x:float):
	return 1 if absf(x)<20 else -1

static func private(id):
	if id.begins_with("stairs/"):return id in ["stairs/0","stairs/3"]
	id=id.get_slice("/",0)
	return Sites.is_private(id) or id in ["board","office","atlas","apartment","sanctum","treasury","lounge","council","class1","class2","relations","training","meeting1","meeting2","office1","office2","files","storage","plant","data","assembly","gardens","train","goetheanum","guard"]

func location(p:Vector3):
	if p.x< -72.07 and p.x>=-88.05 and absf(p.z)<3.42:return "stairs"
	if p.y>=6.3 and p.y<11.4 and p.x>=-42.31 and p.x<=-39.99 and p.z>=3.18 and p.z<13.78:return "foundation"
	if p.y>=11.58 and p.y<16.6 and absf(p.x+45.45)<1.18 and p.z>28.99 and p.z<29.51:return "regalia"
	if p.x>199:return "goetheanum" if p.z<3.21 else "train"
	if p.x>127. or (p.x>118 and p.y<-.72):return "gardens" if p.z<3.21 else "train"
	if Estate.outdoors(p):return "court"
	for id in rooms:
		var r=rooms[id]
		var v:Vector3=r.xf.inverse()*p
		if v.y>-.24 and v.y<r.size.y+.1 and absf(v.x)<=r.size.x*.5+.12 and absf(v.z)<=r.size.z*.5+.14 and Sites.contains(id,p):return id
	var lvl=near_level(p.y)
	if lvl==0 and p.z>3: return "train"
	if lvl in [1,2] and absf(p.x)<14.2 and p.z<=-9.6:
		return "gallery" if p.y>=LEVELS[2]-.22 else "atrium"
	if lvl==1 and absf(p.x)<9.7:
		if p.z>=18.05: return "entrance"
		if p.z>=9.65: return "security"
		return "reception"
	return "west" if p.x<0 else "east"

func floor_for(id):
	if id.begins_with("stairs/"):return int(id.right(1))
	id=id.get_slice("/",0)
	if rooms.has(id):return rooms[id].level
	for i in 4:
		if id in level_ids[i]:return i
	return 1

func goal(id):
	if id.begins_with("court/"):
		var station=Estate.STATIONS[int(id.get_slice("/",1))]
		return Vector3(station[1],0,station[2])
	if id.begins_with("train/"):return Vector3(STOPS[int(id.right(1))],LEVELS[0],9.57)
	if id.begins_with("stairs/"):return Vector3(-75.,LEVELS[int(id.right(1))],0.)
	if id.begins_with("keynote/seat_"):
		var target=id.get_slice("/",1)
		return rooms.keynote.xf*HALL.seat_target(int(target.get_slice("_",1)),int(target.get_slice("_",2)))
	if "/" in id:
		var room=id.get_slice("/",0)
		var item=SUITES[room][int(id.get_slice("/",1))]
		return rooms[room].xf*Vector3(item[1],item[3] if item.size()>3 else 0,item[2])
	if rooms.has(id): return rooms[id].goal
	match id:
		"stairs":return Vector3(-75.,0.,0.)
		"court":return Vector3(0,0,41)
		"entrance":return Vector3(0,0,22)
		"security":return Vector3(0,0,14)
		"reception":return Vector3(0,0,3.6)
		"gallery":return Vector3(0,LEVELS[2],-12)
		"atrium":return Vector3(0,0,-16)
		"goetheanum":return Vector3(STOPS[4],0,-49.28)
		"gardens":return Vector3(STOPS[3],0,-28)
	return Vector3(0,-10.8,7.8)

static func title(id):
	if id=="stairs":return "West stair"
	if id.begins_with("keynote/seat_"):return "Row "+id.get_slice("_",1)+"  ·  Seat "+id.get_slice("_",2)
	if "/" in id:return SUITES[id.get_slice("/",0)][int(id.get_slice("/",1))][0]
	if id in Sites.ROOMS:return Sites.ROOMS[id][0]
	return TITLES.get(id,"West promenade" if id=="west" else "East promenade")

func ports(level:int,side:int,from_x:float,to_x:float):
	var entries=[]
	for id in rooms:
		var r=rooms[id]
		if r.level==level and r.side==side:
			entries.append([r.door.x,r.width,id])
	for i in 4:
		if lift_side(LIFTS[i])==side: entries.append([LIFTS[i],2.4,"lift"+str(i)])
	if level==0 and side==1:
		for i in 3: entries.append([YARDS[i],5.0,"line"+str(i)])
	if level==2 and side==-1: entries.append([0.0,5.4,"gallery"])
	entries=entries.filter(func(a):return a[0]>from_x and a[0]<to_x)
	entries.sort_custom(func(a,b):return a[0]<b[0])
	return entries
