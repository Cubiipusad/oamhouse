extends RefCounted
## Classify furniture, not just the room. The operations wall, stage wings
## and public counters coexist with individual writing desks.
const LECTERNS=[
	"keynote/lectern/01","training/desk/01","foundation/tablet/01","cinema/tablet/01",
	"press/desk/01","council/tablet/14","ceremony/tablet/03","sanctum/tablet/03","staffhub/tablet/03"
]
const TEACHERS=["class/desk/01","class1/desk/03","class2/desk/03"]
const INSTRUMENTS=["lectern","production","projection","auditorium","refreshments"]
const SPEAKERS=["lectern","production","projection"]
const SERVICE=["reception","waiting1","waiting2","information"]
const LABELS={
	"lectern":"Lectern","production":"Stage management","projection":"Projection booth",
	"auditorium":"Keynote programme","refreshments":"Refreshments","tutor":"Teaching desk",
	"enquiries":"Visitor services","security":"Camera desk","relay":"International links",
	"course":"Course materials","reading":"Reading desk","library":"Library catalogue",
	"reference":"Reference library","room":"Meeting table","council":"Council papers",
	"finance":"Treasury review","archive":"File archive","records":"Data centre",
	"briefing":"Briefing desk","learning":"Training materials","staff":"Staff services",
	"publicity":"Public Affairs","director":"Executive review","intelligence":"OIO",
	"office":"Workstation","private":"Personal desk","exchange":"Staff exchange",
	"reports":"Board reports","publication":"Publications","storage":"Stores","world":"World table",
	"mail":"Mail desk","personnel":"Staff files","forms":"Staff forms","field":"OIO map table"
}

static func mode(endpoint:String)->String:
	if endpoint in LECTERNS:return "lectern"
	if endpoint in TEACHERS:return "tutor"
	var room=endpoint.get_slice("/",0)
	var kind=endpoint.get_slice("/",1)
	var number=int(endpoint.get_slice("/",2))
	match room:
		"keynote":
			if kind=="console" or (kind=="tablet" and number in [2,7]):return "production"
			if kind=="tablet" and number in [18,19,20,21]:return "refreshments"
			if kind=="tablet" and number<=11:return "briefing"
			return "auditorium"
		"tea":return "refreshments"
		"cinema":return "projection"
		"library":
			if number in [6,7,10,11,14,15,18,19]:return "reference"
			if number in [8,9,12,13,16,17,20,21]:return "reading"
			return "library"
		"coursepacks","class1","class2":return "course"
		"study","breakout","regalia","music":return "reading"
		"bookshop":return "publication"
		"staffhub":
			if kind=="tablet":return "learning" if number>3 else "forms"
			# Two sets of matching files, mail and forms stations.
			if number>=3 and number<=8:return ["personnel","mail","forms"][(number-3)%3]
			return "staff"
		"press","readyroom":return "briefing"
		"operations","guard":return "security"
		"treasury":return "finance"
		"data":return "records"
		"files":return "archive"
		"international":return "relay"
		"atlas":return "world"
		"relations":return "publicity"
		"office":return "director" if number==2 else "office"
		"oio":return "field" if number in [3,4,5] else "intelligence"
		"council","sanctum","ceremony":return "council"
		"analysis":return "reports"
		"meeting1","meeting2","board","commons","visiting","assembly":return "room"
		"apartment","lounge":return "private"
		"westdesk":return "exchange"
		"storage","estates":return "storage"
	if room in SERVICE:return "enquiries"
	return "office"

static func presenter(endpoint:String)->bool:
	return mode(endpoint) in SPEAKERS+["tutor","room","reports"]
