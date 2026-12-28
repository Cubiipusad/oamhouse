extends RefCounted
## Footprints at walking level. Galleries on columns are deliberately open
## underneath. The pathfinder and the visitor's position use the same outline.
const WEST=-105.
const EAST=125.5
const NORTH=-59.
const SOUTH=121.
# The same metre marks drive the dressed edges, inlays, 3D map markers
# and both walking directions. The southern ends meet the reception paving.
const WALK=[
	Vector2(-16.8345,49.09),Vector2(-94.431,49.09),Vector2(-94.431,-39.511),
	Vector2(95.222,-39.511),Vector2(95.222,-2.021),Vector2(117.924,-2.021),
	Vector2(117.924,110.231),Vector2(37.053,110.231),Vector2(37.053,49.09),
	Vector2(16.8345,49.09)
]
const WIDTHS=[4.861,4.866,3.509,3.691,3.891,4.089,4.021,4.003,4.862]
const STATIONS=[
	["West colonnade",-55.328,49.09,0],
	["Sun garden",-94.431,18.921,1],
	["Reflecting pond",0.,-39.511,2],
	["East terrace",95.222,-18.56,3],
	["Theatre walk",78.193,110.231,6]
]
# Stone directories. Coordinates, facing and clockwise sign as seen
# from the path. They are in a separate line outside the optical channel.
const MARKERS=[
	[4.927,48.223,0.,-1],[-55.328,46.393,0.,-1],
	[-91.795,18.921,-PI*.5,-1],[-6.111,-41.603,0.,1],
	[92.895,-18.56,PI*.5,-1],[78.193,112.665,PI,1]
]
const FOOTPRINT=[
	[-71.78,-19.60,71.79,21.43],[-88.23,-3.62,-71.51,3.62],
	[-71.78,21.15,-42.849,29.31],[-26.439,-35.879,-14.,-19.11],
	[-14.26,-37.105,14.26,-19.21],[14.,-22.679,25.993,-19.21],
	[-16.712,21.,-7.,28.348],[-7.,21.,7.,28.13],[7.,21.,16.712,28.348],
	[71.4,-10.497,82.751,-3.18],[71.45,-3.417,85.26,3.413],
	[43.748,3.021,112.229,103.513]
]
const TERRACE_ROOMS=["entrance","information","guard","lounge","waiting1","waiting2","winter","music","foundation","retiring","visiting","ceremony","relations","regalia","watchhall","cloister","sunwalk","chapel"]
const NORTH_ROOMS=["atrium","gallery","tea","coursepacks","bookshop","office","treasury","analysis","class","class1","office2","study","atlas","apartment","readyroom","international","staffhub","operations","estates","commons","well","stairs"]
static func outdoors(p:Vector3):
	if p.y<-.72 or p.y>4.681 or p.x>EAST+1.5:return false
	for q in FOOTPRINT:
		if p.x>=q[0] and p.x<=q[2] and p.z>=q[1] and p.z<=q[3]:return false
	return true

static func outside_views(id,p):
	# Windows use transparent glass at close range. Keep the actual room
	# active at those openings, with extra depth for elevated viewpoints.
	match id:
		"atrium","bookshop","tea":return p.z< -18. and absf(p.x)<56.
		"entrance","information","guard":return p.z>18. and absf(p.x)<37.
	if id in TERRACE_ROOMS:return p.z>14. or p.x< -68. and p.z>0.
	if id in NORTH_ROOMS:return p.z< -4. or absf(p.x)>69. and p.z<5.
	return false
