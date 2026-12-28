extends RefCounted
## The infill survey uses absolute metres. Openings and route points use the
## same grid as the floor survey. The split-level hall owns its entry passage.
# title, level, west, north, east, south, ceiling, side, door x,z, clear width, goal x,z, entrance, plot(s).
const ROOMS={
	"commons":["Community rooms",1,-71.5,-19,-59.5,-3.24,4.6,-1,-62.25,-3.24,3.3,-62.25,-6.08,"auto","G01 G02"],
	"cinema":["Member cinema",1,-26.5,-19,-14.5,-3.24,4.6,-1,-20.5,-3.24,3.6,-20.5,-4.68,"manual","G03"],
	"coursepacks":["Course library",1,-26,-23.42,-14.5,-19.2,4.6,0,-25.1,-19.2,1.49,-22.42,-21.31,"","G04"],
	"breakout":["Open study",1,14.5,-10.75,26.5,-3.24,4.6,-1,20.5,-3.24,5.38,20.5,-6.65,"","G05"],
	"well":["Purification well",1,59.5,-19,71.5,-3.24,4.6,-1,62.25,-3.24,3.3,65.5,-11.685,"manual","G06 G07"],
	"visiting":["Visiting staff",1,-42.25,3.24,-34.5,20.75,4.6,1,-38.375,3.24,3.3,-38.375,5.84,"auto","G08"],
	"information":["Visitor information",1,-16.25,18.5,-7.5,28.1,4.6,0,-7.5,23.1,3.6,-11.9,23.1,"","G10"],
	"checkroom":["Visitor lockers",1,-16.25,8,-4.1,17.5,4.6,0,-13.3,17.5,2.03,-13.3,14.16,"","G09 G14"],
	"dispatch":["Security support",1,4.1,8,16.25,17.5,4.6,0,12.96,17.5,2.03,12.96,14.16,"","G11 G15"],
	"chapel":["Chapel",1,34.5,3.24,42.25,20.75,5.38,1,38.375,3.24,3.3,38.375,6.32,"manual","G12"],
	"cloister":["West walk",1,-71.5,3.24,-67.5,29,4.6,1,-69.5,3.24,2.69,-69.5,9,"","G13"],
	"readyroom":["Speaker’s lounge",2,-71.5,-19,-65.5,-8,4.6,0,-65.5,-14.615,1.82,-67.85,-14.615,"","L01"],
	"salon":["Gallery lounge",2,-16.5,-9,-3.5,-3.24,4.6,-1,-10,-3.24,10,-10,-6.11,"","L02"],
	"tables":["Gallery tables",2,3.5,-9,16.62,-3.24,4.6,-1,10.06,-3.24,10,10.06,-6.11,"","L03"],
	"operations":["Security control",2,39.5,-19,65,-3.24,4.6,-1,52.25,-3.24,4.04,52.25,-7.82,"lock","L04"],
	"foundation":["Foundation stone",2,-42.25,13.75,-17.5,33.75,9.68,1,-41.125,3.24,1.84,-29.875,27.94,"rank","L05"],
	"lantern":["The Lantern",2,-12,3.24,12,17.5,4.6,1,0,3.24,5.32,0,7.54,"","L07"],
	"oio":["OIO",2,-18.5,8,16.5,28.75,4.6,0,-12,11.3,2.15,0,22.94,"hidden","L06 L08 L09 L10 L11 L13"],
	"sunwalk":["Sun gallery",2,-71.5,3.24,-67.5,29,4.6,1,-69.5,3.24,2.69,-69.5,9,"","L12"],
	"estates":["Head of estates",2,65.21,-19,71.5,-8,4.6,0,65.21,-13.5,2.18,67.68,-13.5,"","L14"],
	"international":["International links",3,-71.5,-19,-58.5,-3.24,4.6,-1,-61.75,-3.24,3.32,-61.75,-5.2,"lock","W01 W02"],
	"westdesk":["West exchange",3,-27.5,-8,-11,-3.24,4.6,-1,-19.25,-3.24,11.88,-19.25,-5.58,"","W03"],
	"eastdesk":["East exchange",3,11,-8,27.5,-3.24,4.6,-1,19.25,-3.24,11.88,19.25,-5.58,"","W04"],
	"staffhub":["Staff communications",3,47.5,-19,71.5,-3.24,4.6,-1,56.25,-3.24,3.6,56.25,-5.18,"lock","W05 W12"],
	"watchhall":["Watch ceremonial hall",3,-71.5,3.24,-42.5,29,8.8,1,-57,3.24,4.8,-57,13.87,"gate","W06"],
	"regalia":["Inner retreat",3,-59,29.4,-42.5,43.4,4.6,0,-45.45,29.4,2.24,-50.75,36.55,"hidden","W07"],
	"winter":["Winter garden",3,-17.5,8,-12.5,29.25,4.6,0,-12.5,20.719,2.45,-14.95,20.719,"","W08"],
	"music":["Listening room",3,12.5,8,18.42,29.25,4.6,0,12.5,20.719,2.45,15.38,20.719,"","W09"],
	"retiring":["Council gallery",3,18.59,29.75,42.73,33.75,4.6,0,19.88,29.75,1.4,30.66,31.6,"","W10"],
	"reserve":["House store",3,-66.95,34.175,-59.2,38.925,4.6,0,-59.2,36.55,2.24,-63.075,36.55,"hidden","W11"],
	"analysis":["Board research",3,28.5,-31,46.75,-21.75,4.6,0,30.88,-21.75,2.21,37.625,-24.35,"","W13"],
}
const PRIVATE=["dispatch","readyroom","operations","estates","foundation","oio"]
const DEEP=["coursepacks","well","foundation","analysis","retiring","estates","regalia"]
const BENDS=["guard","coursepacks","well","foundation","analysis","retiring","oio","regalia"]
const JOINED=[["cinema","coursepacks","bookshop"],["guard","dispatch"],["checkroom","information"],
	["operations","estates"],["readyroom","training"],["lantern","oio"],["regalia","watchhall","reserve"],
	["board","analysis"],["lounge","music","winter"],["council","retiring"]]

static func install(plan):
	for id in ROOMS:
		var a=ROOMS[id]
		var lvl=int(a[1])
		var y=plan.LEVELS[lvl]
		var tr=Transform3D(Basis.IDENTITY,Vector3((a[2]+a[4])*.5,y,(a[3]+a[5])*.5))
		var rise=.54 if id=="oio" else 0.0
		var r={"id":id,"level":lvl,"xf":tr,"size":Vector3(a[4]-a[2],a[6],a[5]-a[3]),
			"width":a[10],"side":a[7],"door":Vector3(a[8],y,a[9]),"goal":Vector3(a[11],y+rise,a[12]),
			"annex":true,"access":a[13],"plots":a[14],"precise_goal":id in DEEP}
		plan.rooms[id]=r
		if a[13]!="hidden":plan.level_ids[lvl].append(id)

static func contains(id,p):
	match id:
		"foundation":return p.y<11.378 or p.z>19.61 or p.x< -34.5
		"international","staffhub","commons","well":return p.z< -7.94 or absf(p.x)<65.04
		"dispatch","checkroom":return p.z>10.72 or absf(p.x)>10.72
		"oio":
			if p.z<17.51 and absf(p.x)<12.0:return false
			if p.z>13.75 and p.x< -17.5:return false
			if p.z<18.47 and absf(p.x)<7.25:return false
			if p.z>28.02 and absf(p.x)<7.25:return false
	return true

static func is_private(id):
	return id in PRIVATE or (id in ROOMS and ROOMS[id][1]==3)

static func links(n):
	var g=n.plan.LEVELS[2]
	var t=n.plan.LEVELS[3]
	n.link("guard_cross-1","information_door","arrival")
	n.stroke("check","information",["information",Vector3(-13.3,0,23.1),"checkroom_door"])
	var junction=n.node("watch_junction",Vector3(9.16,0,23.1))
	n.stroke("control","guard",["guard_door",junction,"guard"])
	n.stroke("post","guard",[junction,Vector3(9.16,0,20.26),Vector3(12.96,0,20.26),"dispatch_door"])
	n.stroke("cinema_side","cinema",["cinema",Vector3(-25.1,0,-4.68),"coursepacks_door"])
	n.stroke("borrow","coursepacks",["coursepacks_door",Vector3(-25.1,0,-21.31),"coursepacks"])
	var door=n.node("theory_link",Vector3(-17.229,0,-23.55))
	n.stroke("shelving","bookshop",["bookshop",Vector3(-17.229,0,-29.7),door])
	n.stroke("pickup","coursepacks",[door,Vector3(-17.229,0,-21.31),"coursepacks"])
	n.stroke("sanctuary","well",["well_door",Vector3(62.25,0,-11.685),"well"])
	n.stroke("speaker","training",["training",Vector3(-57,g,-14.615),"readyroom_door"])
	n.stroke("director","operations",["operations",Vector3(63.06,g,-7.82),Vector3(63.06,g,-13.5),"estates_door"])
	n.room_line("foundation","bays",["foundation_door",Vector2(-11.25,-8.72),Vector2(0,-8.72),"foundation"])
	n.stroke("hidden","lantern",["lantern",Vector3(-8.8,g,7.54),Vector3(-8.8,g,11.3),"oio_door"])
	n.stroke("private_west","oio",["oio_door",Vector3(-14.86,g,11.3),Vector3(-14.86,g,18.86),Vector3(-14.86,g,22.94),Vector3(-10.94,g,22.94),Vector3(-7.,g+.54,22.94),"oio"])
	n.stroke("private_east","oio",["oio",Vector3(7.,g+.54,22.94),Vector3(10.94,g,22.94),Vector3(14.25,g,22.94),Vector3(14.25,g,11.3),Vector3(12.,g,11.3)])
	n.stroke("private_entry","lantern",["private_east:5",Vector3(8.8,g,11.3),Vector3(8.8,g,7.54),"lantern"])
	n.room_line("watchhall","east",["watchhall_door",Vector2(0,-10.6),Vector2(12.9,-10.6),Vector2(12.9,10.78),Vector2(11.55,10.78),"regalia_door"])
	n.room_line("regalia","passage",["regalia_door",Vector2(5.30,.15),"regalia","reserve_door"])
	var restaurant=n.node("dining_centre",Vector3(0,t,22.62))
	n.link("lounge/2",restaurant,"lounge")
	for s in [-1,1]:
		var annex="winter" if s<0 else "music"
		n.stroke(annex+"_access","lounge",[restaurant,Vector3(s*7.6,t,22.62),Vector3(s*7.6,t,20.719),annex+"_door"])
		var board_gate="analysis_door" if s<0 else n.node("board_east",Vector3(44.32,t,-21.75))
		var pivot=n.loc("board","board_intersection",0,6.05)
		n.link("board",pivot,"board")
		n.room_line("board","access"+str(s),[pivot,Vector2(6.72*s,6.05),board_gate])
		n.stroke("board"+str(s),"analysis",[board_gate,Vector3(37.6+s*6.72,t,-24.35),"analysis"])
		var gate="retiring_door" if s<0 else n.node("council_east",Vector3(42.12,t,29.75))
		n.stroke("council"+str(s),"council",["council",Vector3(31+s*9.4,t,5.57),Vector3(31+s*11.12,t,11.25),gate])
		n.stroke("evidence"+str(s),"retiring",[gate,Vector3(31+s*11.12,t,31.60),"retiring"])
