extends RefCounted
## A workstation's front page. Documents always come from the same filing
## service. Every "view" below narrows the authorised result on the host.
const Profiles=preload("res://interface/station_profile.gd")
const X=274
const W=905
const Dark=Color("20252a")
const Slate=Color("51575d")
const Brass=Color("e6c890")
const Gold=Color("886127")
const Paper=Color("fffefa")
const Rule=Color("d7d2ca")
const Names={
	"finance":"Review desk","records":"Registers","enquiries":"Visitor desk","tutor":"Teaching",
	"archive":"Shelving","intelligence":"Briefings","security":"Monitors","relay":"Links",
	"library":"Catalogue","reference":"Reference","course":"Course desk","reading":"Study",
	"publication":"Publications","staff":"Dispatch","learning":"Training","publicity":"News desk",
	"room":"Meeting","council":"Papers","reports":"Papers","briefing":"Briefing","storage":"Stores",
	"office":"Overview","private":"Notebook","exchange":"Exchange","director":"Review desk",
	"world":"Map","field":"Map room","forms":"Forms","mail":"Mailbox","personnel":"Staff files"
}
const Views={
	"all":["All files","Find","all"],"drafts":["Drafts","Find","drafts"],"archive":["Archive","Archive","all"],
	"published":["Circulation","Find","published"],"show":["Slides","Find","showable"],
	"papers":["Department","Department","all"],"team":["Shared","Department","shared"],
	"slides":["Slides","Find","presentations"],"public":["Public","Public","all"],
	"review":["For review","Inbox","all"],"pending":["Pending","Inbox","pending"],
	"claims":["Spending","Find","requests"],"answers":["Decisions","Find","decisions"],
	"cases":["Enquiries","Find","enquiries"],"mine":["My work","My work","all"],
	"rough":["My drafts","My work","drafts"],"returned":["Returned","My work","returned"]
}
const Notes={
	"Minutes":["Meeting notes","Purpose\n\nPresent\n\nDecisions\n\nActions and owners\n"],
	"Paper":["Decision brief","Question\n\nEvidence\n\nOptions\n\nRecommendation\n"],
	"Reading":["Reading notes","Source and page\n\nKey points\n\nQuestions\n"],
	"Release":["Press release","Headline\n\nOpening paragraph\n\nDetails\n\nContact\n"],
	"Event":["Running order","Event\n\nSpeakers and times\n\nSlide references\n\nLighting and curtain cues\n"],
	"Request":["Spending note","Estimate\n\nSupporting references\n\nReview notes\n"],
	"Dispatch":["Dispatch request","Destination\n\nSubject\n\nAction requested\n"],
	"Transfer":["Transfer note","Shift\n\nOpen items\n\nNext actions\n"],
	"Visit":["Visitor record","Enquiry reference\n\nDestination\n\nFollow-up\n"],
	"Stock":["Stores check","Location\n\nItems and quantities\n\nItems to replenish\n"],
	"Report":["Situation report","Time and place\n\nObservations\n\nActions taken\n"],
	"Link":["Link log","Channel\n\nTime in UTC\n\nHandoff notes\n"]
}
var s
var game
var mode
var room
var view_id=""
var choices=[]
var quick=[]
var active=""
var resume_list=false
var live={}
var interval=0.

func _init(screen):
	s=screen
	game=s.game
	mode=s.purpose
	room=s.desk_room

func nav():
	var equipment=["learning","staff","security","world","field","forms","mail","personnel"]
	var items=[["Start",Names.get(mode,"Overview")]]
	if room=="international" and s.staff:items[0][1]="Link desk"
	if mode in equipment and not s.staff:items[0][1]="Overview"
	items.append_array([["Inbox","Inbox"],["Write","Write" if s.job!="Visitor" else "Enquiry"],["Find","Find files"],["My work","My work"]])
	if s.staff and room!="keynote":items.append(["Room","Present" if room in s.programme.PRESENTERS else "Lighting"])
	if s.official:items.append(["Notices","Broadcast"])
	return items

func start():
	resume_list=false
	if mode=="refreshments":_drinks();return
	if mode=="archive":_banks();return
	if mode=="security" and s.official:_monitors();return
	if s.staff:
		if mode in ["relay","learning"]:_links();return
		if mode in ["world","field"]:_map();return
		if mode=="forms":_forms();return
	if mode=="enquiries" and not s.staff:_welcome();return
	_queue()

func reset():
	active=""
	live={}
	interval=0.

func _suite():
	# Use the closest signed bay, so a change of desk numbering doesn't move
	# the finance office to the other side of the building.
	var name=""
	var nearest=16.
	var pos=game.site.parts[room].to_local(s.station.anchor.global_position)
	for bay in s.P.SUITES[room]:
		var d=Vector2(pos.x,pos.z).distance_squared_to(Vector2(bay[1],bay[2]))
		if d<nearest:
			nearest=d
			name=bay[0]
	return name

func _profile():
	var title=Profiles.LABELS[mode]
	var desc="Resume a draft or find a paper for this meeting."
	choices=["mine","published","rough"]
	quick=[["note/Minutes","Meeting notes"],["guide/open","House guide"]]
	match mode:
		"personnel":
			desc="Find shared Operations papers or resume your own work."
			choices=["team","mine","published"]
			quick=[["go/Archive","Archive"],["guide/filing","Filing guide"]]
		"staff":
			desc="Record a dispatch or hand an open item to the next shift."
			choices=["team","mine","cases"]
			quick=[["note/Dispatch","Dispatch note"],["note/Transfer","Handover"]]
		"mail","enquiries":
			desc="Review incoming questions, issue a reply or look up directions."
			choices=["review","cases","answers"]
			quick=[["template/Enquiry","New enquiry"],["guide/open","Visitor guide"]]
			if mode=="mail":
				desc="Follow up incoming questions, responses and dispatch requests."
				quick[1]=["note/Dispatch","Dispatch note"]
		"finance":
			title=_suite()
			if title=="":title="Treasury"
			desc="Review requests, check amounts and look up previous decisions."
			choices=["review","claims","answers"]
			quick=[["template/Spending request","New request"],["note/Request","Review note"]]
		"director":
			desc="Open requests, filed decisions and papers from across the House."
			choices=["pending","answers","all"]
			quick=[["note/Paper","Decision brief"],["note/Minutes","Minutes"]]
		"records":
			desc="Search all departments, including drafts and decisions." if s.official else "Search the records available to your card."
			choices=["all","drafts","answers"]
			quick=[["go/Archive","Archive"],["guide/filing","Record guide"]]
		"publicity":
			title=_suite()
			if title=="":title="Public Affairs"
			desc="Prepare press material, find shared copy and check recent releases."
			choices=["papers","slides","public"]
			quick=[["note/Release","Press release"],["template/Presentation","New slides"]]
		"library","reading","publication","reference","course","learning":
			desc="Search the collection or open the House guide."
			choices=["published","show","public"]
			quick=[["guide/open","House guide"],["note/Reading","Reading notes"]]
			if mode in ["course","learning"]:
				desc="Find a filed lesson or continue your own notes."
				choices=["show","published","rough"]
				quick[0]=["route/cinema","To theatre"]
			elif mode=="reading":choices=["mine","published","show"]
			elif mode=="reference":quick[0]=["guide/filing","Filing guide"]
			elif mode=="publication":
				choices=["public","published","show"]
				quick[0]=["route/coursepacks","To course packs"]
		"intelligence","council","reports","relay":
			desc="Review shared papers and prepare a decision brief."
			choices=["team","mine","published"]
			quick=[["note/Paper","Decision brief"],["note/Minutes","Minutes"]]
			if mode=="intelligence":
				title="OIO briefings"
				desc="Office of the International Organization"
				quick=[["note/Report","Field report"],["note/Paper","Brief"]]
		"briefing":
			desc="Prepare the running order and check the latest slides."
			choices=["show","mine","published"]
			quick=[["note/Event","Running order"],["template/Presentation","New slides"]]
		"storage":
			desc="Record a stock check or prepare a purchase request."
			choices=["mine","claims","returned"]
			quick=[["note/Stock","Stock check"],["template/Spending request","New request"]]
		"exchange":
			desc="Log a handover, leave a dispatch note or return a request."
			choices=["team","mine","cases"]
			quick=[["note/Transfer","Handover"],["note/Dispatch","Dispatch note"]]
		"room","tutor":
			title="Teaching desk" if mode=="tutor" else "Meeting papers"
			desc="Find a presentation or take notes alongside the agenda."
			choices=["show","mine","published"]
			quick=[["note/Minutes","Minutes"],["go/Room","Present"]]
			if mode=="tutor":quick[0]=["template/Presentation","New slides"]
		"private":
			desc="Continue writing or look up a publication."
			quick=[["template/Document","New document"],["note/Reading","Reading notes"]]
		_:
			if s.staff:choices=["mine","team","returned"]
			quick=[["template/Document","New document"],["note/Minutes","Minutes"]]
	if not s.staff:
		choices=["published","show","mine"] if s.job!="Visitor" else ["public","show","mine"]
		desc="Look up publications or open the House guide."
		quick=[["guide/open","House guide"],["note/Reading","Reading notes"] if s.job!="Visitor" else ["template/Enquiry","Enquiry"]]
	if s.staff and room=="assembly" and s.official:quick[1]=["equipment/assembly","Wall images"]
	if room=="keynote":quick[1]=["equipment/tickets","Choose seat"]
	return [title,desc]

func _queue(same=false):
	var spec=_profile()
	if not same:
		view_id=choices[0]
		s.query=""
		s.cursor=0
	s.page="list"
	s._shell("Start",spec[0],spec[1])
	s._headline.size.x=526
	active="list"
	resume_list=true
	for i in quick.size():
		var action=quick[i]
		var id="desk/present" if action[0]=="go/Room" else action[0]
		s.button(id,action[1],X+550+181*i,55,174,49,1 if i==0 else 0,18)
	for i in choices.size():
		var b=choices[i]
		s.button("view/"+b,Views[b][0],X+i*143,167,136,46,0,17)
	s.search=s.line_edit("search",s.query,"Search this view",X+443,167,347,46,100,19)
	s.search.text_submitted.connect(func(_v):s._refresh(true))
	s.search.text_changed.connect(func(val):s.query=val;s._search_in=.31)
	s.button("search","Search",X+798,167,107,46,1,18)
	_select(view_id,same)

func _select(id,same=false):
	view_id=id
	s.tab=Views[id][1]
	for b in choices:s.select_button("view/"+b,id==b)
	s._refresh(not same)

func render(data):
	s._clear_rows()
	var first=s.panel.get_child_count()
	var n=int(data.total)
	s.cursor=int(data.offset)
	s.rows=data.list
	if s.tab=="Inbox" and view_id=="review" and s.query=="" and s.cursor==0:
		s.station.inbox_pending=false
		s.buttons["go/Inbox"].text="   Inbox"
	if s.rows:
		var catalogue=view_id in ["show","public","published"]
		s.cap("Title",X+15,230,327)
		s.cap("Author",X+388,230,184)
		s.cap("Amount / team" if mode=="finance" else "Department",X+568,230,190)
		s.cap("Audience" if catalogue else "Status",X+765,230,134)
		for i in s.rows.size():
			var item=s.rows[i]
			var y=260+i*48
			s.button("row/"+str(i),"",X,y,W,45,7)
			s.label(item.title,X+15,y,352,44,20,Dark,true)
			s.label(item.name,X+388,y,164,44,18,Slate)
			s.label(item.get("sum",item.department),X+568,y,174,44,18,Slate)
			s.label(item.access if catalogue else item.state,X+765,y,111,44,17,Gold,true)
			s.label("›",X+875,y,27,42,28,Dark)
		s.status("%d–%d of %d     ·     %s"%[s.cursor+1,s.cursor+s.rows.size(),n,Views[view_id][0]])
		if s.cursor:s.button("prevpage","Previous",X+657,620,116,41,0,16)
		if s.cursor+s.rows.size()<n:s.button("nextpage","Next",X+784,620,121,41,0,16)
	elif s.query!="":
		s.boxed(X,247,W,327,Paper)
		s.label("No matches",X+15,300,W-30,62,30,Dark,true,1)
		s.label("Try a different name, title or reference.",X+15,362,W-30,44,20,Slate,false,1)
		s.button("starter/desk/clear","Clear search",X+306,447,293,53,1)
		s.status("No matching files")
	else:_empty_view()
	s.bar.size.x=639
	s._mark_rows(first)

# On a new visit the registers can be empty. Keep the work surface useful
# without seeding fictitious papers or making a search result look like one.
func _empty_view():
	var head="Start a working paper"
	var copy="Save a draft to pick it up later at another desk in this House. Use File when it’s ready to share."
	var tasks=[["go/Write","Choose a template"],["guide/filing","Filing guide"]]
	if not s.staff or mode in ["course","reading","publication","reference","library"]:
		head="Study in the House"
		copy="Read a filed paper in the library or follow a course in the member theatre. Your card determines which files you can open."
		tasks=[["guide/learn","Study guide"],["route/coursepacks","Find course materials"]]
	elif mode=="publicity":
		head="From draft to briefing"
		copy="File slides for House or Public. The speaker can then open them at the press lectern and pick the first slide in private."
		tasks=[["guide/show","Presentation guide"],["route/press","Find Press briefing"]]
	elif mode in ["finance","director","storage"] or view_id in ["review","claims","pending","returned","answers"]:
		head="Review a request"
		copy="Open a submitted request to check its purpose and amount. Reviewers can decide or return it with a note."
		tasks=[["guide/approval","How requests work"],["go/My work","Open my work"]]
		if mode=="mail":
			head="Reply to a department"
			copy="The inbox brings replies and requests together. Open an enquiry marked Submitted to send a response."
			tasks=[["guide/approval","Request guide"],["go/My work","Open my work"]]
		elif mode=="enquiries":
			head="Receive a visitor"
			copy="Use Enquiry to send a visitor’s question to the right department. The reply returns to the sender’s inbox."
			tasks=[["note/Visit","Start a visit record"],["guide/visit","Room directions"]]
	elif mode in ["room","tutor","briefing"]:
		head="Prepare the room"
		copy="You can rehearse with the House slides before anyone arrives. Start the talk from the lectern or meeting table."
		tasks=[["guide/show","Presentation guide"],["note/Event","Plan the running order"]]
		if mode=="briefing":tasks[1]=["guide/seats","Seating guide"]
	elif mode in ["council","reports","intelligence","relay","exchange"]:
		head="Before the meeting"
		copy="File the papers for your department. Record the decision and who will follow it up in the minutes."
		tasks=[["guide/filing","Sharing a paper"],["go/My work","Open my work"]]
	elif mode=="records":
		head="Trace a record"
		copy="Search for a paper by its author, reference or title. Check the revision history to see what changed."
		tasks=[["go/Find","Search the register"],["route/files","Find the file archive"]]
	s.boxed(X,246,W,325,Dark)
	s.cap(Views[view_id][0]+"    /    No records",X+31,280,485,Brass)
	s.label(head,X+30,321,485,51,31,Paper,true)
	var body=s.label(copy,X+31,392,468,133,21,Color("dddcd9"))
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	s.rect(X+526,281,1,254,Slate)
	for i in 2:s.button("starter/"+tasks[i][0],tasks[i][1],X+558,338+79*i,315,61,4 if i else 3)
	s.status("Showing only records available to this card.")


func filter_name():
	return Views[view_id][2] if active=="list" else "all"

const Guides={
	"visit":["Find a room","Use M to choose a destination. The floor inlays light the way to the next turn. Use a lift when the route changes levels.\n\nLook directly at a desk, panel or seat and press E to use it. If a room is restricted, ask the host to check your card.","reception"],
	"learn":["Study and training","The member theatre hosts training sessions. Use a course desk to find slides for review, or the Reading room to write up your notes.\n\nTo keep your notes, use Write, save a draft and reopen it under My work from a writing desk.","coursepacks"],
	"show":["Give a presentation","Prepare your slides at a writing desk with Write → Presentation. Type three dashes on their own line between slides. File the document for House or Public.\n\nAt a lectern choose a file, preview the opening slide and confirm Show to everyone. Blank hides the picture. End show clears the deck.","keynote"],
	"filing":["Look up a file","Find files searches the papers your card can open. Type a title, reference, name or date. Use History to check an earlier version when available.\n\nStaff can consult another department’s shared files at that department’s desks. The host keeps the records for this visit.","library"],
	"approval":["Send a request","Open Write → Spending request. Enter a purpose, amount and currency, then submit it to Treasury. Use Enquiry for a question or referral.\n\nCheck Inbox for a decision or a request for changes. Each revision needs a fresh review. No money changes hands.","information"],
	"seats":["Choose your seat","Use the programme desk in the Keynote foyer to pick a row and seat. Follow the inlays to the stalls or take the stairs to the circle.\n\nYou can also choose a seat from the Keynote hall entry on the map.","keynote"]
}

func _guide(topic):
	s.page="guide"
	if not Guides.has(topic):
		s._shell("Start","House guide","Open a guide or follow the route to its destination.")
		var i=0
		for key in Guides:
			var item=Guides[key]
			var x=X+(i%2)*458
			var y=167+int(i/2)*144
			s.button("guide/"+key,"",x,y,447,130,7)
			s.cap(s.P.title(item[2]),x+23,y+22,378,Gold)
			s.label(item[0],x+23,y+53,362,49,25,Dark,true)
			s.label("›",x+401,y+49,26,47,30,Dark)
			i+=1
		s.status("House guide    /    Edition 06")
		return
	var guide=Guides[topic]
	s._shell("Start",guide[0],"House guide    /    "+s.P.title(guide[2]))
	s.boxed(X,171,W,324,Paper)
	var body=guide[1]
	if not s.staff:
		if topic=="show":
			body="Ask the host for a Staff card to prepare slides and run a show. Then use Write → Presentation at a writing desk and file it for House or Public.\n\nWith your current card, you can see the programme and choose a seat in the Keynote foyer."
		elif topic=="approval":
			body="Spending requests require a Staff card. You can ask a department a question from the reception desk. Choose Send an enquiry, select the department and send your question.\n\nUse Inbox to check the reply."
		elif topic=="learn" and s.job=="Visitor":
			body="Read public files in the library or follow a session in the member theatre.\n\nAsk the host for a Member card to see House files and keep your own reading notes."
	var copy=s.label(body,X+33,193,W-66,275,23,Dark)
	copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	s.button("guide/open","All guides",X,526,224,55)
	s.button("route/"+guide[2],"Route to "+s.P.title(guide[2]),X+488,526,417,55,1)
	s.status("Choose a route to leave this screen and follow the floor lights.")

func _welcome():
	s.page="welcome"
	s.tab="Start"
	s._shell("Start","Visitor services","Send a question or follow the floor lights to a room.")
	s.button("template/Enquiry","Send an enquiry",X,160,445,59,1,21)
	s.button("guide/open","House guide",X+458,160,447,59,0,21)
	s.cap("Directions",X,263,536,Gold)
	var places=["library","class","keynote","tea","study","visiting"]
	for i in places.size():
		var name=places[i]
		s.button("route/"+name,s.P.title(name)+"    ›",X+458*(i%2),314+94*int(i/2),446,82,7,22)
	s.status("Use Inbox to check for an answer to an enquiry.")

func _banks():
	s.page="equipment"
	s._shell("Start","Compact shelving","Open a physical aisle or choose Find files to retrieve a specific record.")
	for i in 14:
		var row=int(i/7)
		var x=X+458*row
		var y=164+(i%7)*61
		s.button("bank/"+str(i),"",x,y,447,54,7)
		s.label(game.services.archive_code(i),x+22,y,78,53,18,Gold,true)
		s.label(game.services.RECORDS[row][i%7],x+103,y,285,53,21,Dark,true)
		s.label("›",x+400,y,34,51,29,Dark)
	s.status("Choose an aisle, then wait for the shelves to stop before entering.")

func _monitors():
	var wall=room=="operations"
	var names=game.facilities.security.VIEWS if wall else game.services.security.VIEWS
	s.page="equipment"
	s._shell("Start","Live cameras" if wall else "Entrance cameras","Select a camera to change the view on the wall.")
	active="monitors"
	s.boxed(X,167,498,280,Dark)
	s.label("Camera standby",X+27,265,444,73,22,Paper,true,1)
	var img=TextureRect.new()
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter=Control.MOUSE_FILTER_IGNORE
	live.screen=s._put(img,X,167,498,280)
	for i in names.size():
		s.button("camera/"+str(i),names[i][0],X+521+(195*(i%2) if wall else 0),167+int(i/2 if wall else i)*73,189 if wall else 384,60)
	if wall:
		s.cap("Door circuits",X,465,395,Slate)
		for i in 4:
			s.button("circuit/"+str(i),"",X+229*i,504,218,79)
			s.label("Level "+str(s.P.CODES[i]),X+229*i+19,512,180,27,19,Dark,true)
			live[i]=s.label("",X+229*i+19,541,186,29,16,Slate)
		s.status("Select a level to inspect and operate the doors.")
	else:
		s.button("note/Report","Write an incident report",X,513,497,59,1)
		s.button("desk/notice","Broadcast",X+521,513,384,59)
		s.status("Camera selection is local to this desk.")
	tick(1.)

func _links():
	var network=room=="international"
	var patch=game.site.parts[room].get_meta("comm_controller")
	s.page="equipment"
	s._shell("Start","World channels" if network else "Staff training","Select the channel shown on the globe display." if network else "Choose a lesson for the training board or open its related form.")
	active="links"
	var options=patch.CHANNELS if network else patch.CLASSES
	for i in options.size():s.button("topic/"+str(i),options[i],X+305*i,167,295,54)
	s.boxed(X,248,W,205,Dark)
	s.cap("Channel" if network else "Current lesson",X+27,270,431,Brass)
	live.title=s.label("",X+27,305,W-56,55,33,Paper,true)
	if network:
		live.detail=s.label("",X+28,377,W-56,51,22,Paper)
		s.button("note/Link","Start a link log",X,500,443,61,1)
		s.button("note/Transfer","Prepare a handover",X+459,500,446,61)
		s.status("These are simulated links for the House. No external traffic is sent.")
	else:
		for i in 4:live[i]=s.label("",X+28+215*i,378,205,42,22,Paper)
		live.write=s.button("desk/form","",X,502,444,65,1)
		s.button("desk/print","Print sample at dispatch",X+458,502,447,65)
		s.status("Use Write to start an enquiry. Printed samples stay at dispatch.")
	tick(1.)

func _forms():
	s.page="equipment"
	s._shell("Start","Staff forms","Choose a working copy to fill in or print a blank sample at dispatch.")
	var patch=game.site.parts[room].get_meta("comm_controller")
	var notes=["Dispatch","Transfer","Visit"]
	for i in 3:
		var y=171+141*i
		s.boxed(X,y,W,124,Paper)
		s.cap(patch.CLASSES[i],X+26,y+19,409,Gold)
		s.label(patch.FORMS[i],X+25,y+47,426,55,27,Dark,true)
		s.button("note/"+notes[i],"Fill in",X+470,y+33,181,58,1)
		s.button("desk/print/"+str(i),"Print sample",X+662,y+33,218,58)
	s.status("Filled forms save in My work. Only the sample appears on the counter.")

func _map():
	s.page="equipment"
	s._shell("Start","City briefing" if room=="atlas" else "Field briefing","Move the marker on the shared table by selecting a city.")
	active="map"
	var cities=game.site.parts[room].get_meta("cities")
	s.boxed(X,165,553,303,Dark)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://interface/desk_map.gdshader")
	mat.set_shader_parameter("districts",preload("res://art/suites_earth.png"))
	var chart=s.rect(X+8,182,537,268,Paper)
	chart.material=mat
	for i in cities.size()+1:
		var reset=i==cities.size()
		var at=-1 if reset else i
		s.button("city/"+str(at),"Clear" if reset else cities[i][0].capitalize(),X+573+i%2*170,165+int(i/2)*62,162,55,0,18)
		if reset:continue
		var pos=chart.position+chart.size*Vector2(.5+cities[i][1]/360.,.5-cities[i][2]/180.)
		var hit=s.button("pin/"+str(i),"",pos.x-13,pos.y-13,26,26,3)
		hit.add_theme_stylebox_override("hover",s._style(Color.TRANSPARENT,Brass,13))
		s.boxed(pos.x-6,pos.y-6,12,12,Dark,6)
		s.boxed(pos.x-4,pos.y-4,8,8,Brass,4)
		var ring=s.boxed(pos.x-10,pos.y-10,20,20,Color.TRANSPARENT,10)
		var line=s._style(Color.TRANSPARENT,Paper,10)
		line.set_border_width_all(2)
		ring.add_theme_stylebox_override("panel",line)
		live[i]=ring
	live.city=s.label("",X,482,550,46,28,Dark,true)
	live.bearing=s.label("",X,533,550,42,22,Slate)
	s.button("desk/brief","Start a brief",X+573,489,332,48,1)
	s.button("go/Department","Department papers",X+573,544,332,48,2)
	tick(1.)
	s.status("Briefs start as private drafts. The map shows the marker only.")

func _map_update():
	var index=game.facilities.marker_at[room]
	var cities=game.site.parts[room].get_meta("cities")
	for i in cities.size():
		live[i].visible=i==index
		s.select_button("city/"+str(i),i==index)
	s.buttons["city/-1"].disabled=index<0
	s.buttons["desk/brief"].disabled=index<0
	if index<0:
		live.city.text="No marker"
		live.bearing.text="Select a pin or a city name."
		return
	var place=cities[index]
	live.city.text=place[0].capitalize()
	live.bearing.text="%.2f° %s     /     %.2f° %s"%[absf(place[2]),"N" if place[2]>0 else "S",absf(place[1]),"E" if place[1]>0 else "W"]


func _drinks():
	s.page="drinks"
	s._remove()
	s.panel=Control.new()
	s.add_child(s.panel)
	s.panel.size=s.size
	s.rect(0,0,1216,684,s.Paper)
	s.rect(0,0,1216,105,Dark)
	s.rect(0,104,1216,2,Brass)
	s.mark(36,28,44,49,Brass)
	s.cap("Keynote hall" if room=="keynote" else s.P.title(room),106,18,538,Brass)
	s.label("Interval bar" if room=="keynote" else "Tea and coffee",106,45,626,41,30,Paper,true)
	s.button("leave","Esc    Leave",1007,29,170,48,4)
	for i in game.services.DRINKS.size():
		var item=game.services.DRINKS[i]
		var x=38+(i%2)*578
		var y=137+int(i/2)*155
		s.button("serve/"+str(i),"",x,y,562,141,7)
		s.rect(x+17,y+21,4,98,Color(item[4]))
		s.label(item[0],x+44,y+15,362,38,26,Dark,true)
		s.label(item[1],x+44,y+54,489,33,19,Slate)
		s.label(item[2],x+44,y+92,478,31,18,Gold,true)
		if item[3]:s.label("%d:%02d"%[int(item[3]/60),item[3]%60],x+432,y+20,95,31,19,Slate,true,2)
	s.rect(38,614,1140,1,Rule)
	s.bar=s.label("",38,625,1140,42,20,Slate)
	active="drinks"
	tick(1.)

func tick(dt):
	interval-=dt
	if interval>0.:return
	interval=.25
	match active:
		"map":_map_update()
		"links":
			var patch=game.site.parts[room].get_meta("comm_controller")
			for i in 3:s.select_button("topic/"+str(i),patch.page==i)
			if room=="international":
				live.title.text=patch.CHANNELS[patch.page]
				live.detail.text=Time.get_datetime_string_from_system(true,true)+"  UTC"
			else:
				live.title.text=patch.CLASSES[patch.page]
				for i in 4:live[i].text=str(i+1)+"   "+patch.STEPS[patch.page][i]
				live.write.text="Write "+patch.FORMS[patch.page].to_lower()
		"drinks":
			var current=game.services.drink
			var seconds=ceili(game.services.remaining)
			s.status("Choose a drink. Its effect replaces any current drink." if current<0 else "%s   ·   %d:%02d remaining. A new drink replaces this one."%[game.services.DRINKS[current][0],int(seconds/60),seconds%60])
		"monitors":
			var guard=game.services.security
			var wall=game.facilities.security
			var selected=wall.channel if room=="operations" else guard.index
			var feed=wall.feeds[1] if room=="operations" and wall.feeds.size()>1 else guard.vp
			if feed:live.screen.texture=feed.get_texture()
			for i in (wall.VIEWS if room=="operations" else guard.VIEWS).size():s.select_button("camera/"+str(i),selected==i)
			if room=="operations":
				for i in 4:
					var n=wall.status(i)
					live[i].text="%d secured   ·   %d open"%[n[2],n[1]]

func action(id:String)->bool:
	var arg=id.get_slice("/",1)
	match id.get_slice("/",0):
		"starter":s.action(id.trim_prefix("starter/"))
		"view":_select(arg)
		"note":
			var item=Notes[arg]
			s._new("Document",item[0],item[1])
		"guide":_guide(arg)
		"city","pin":s._control("city",{"number":int(arg)})
		"topic":s._control("topic",{"number":int(arg)})
		"serve":
			s.station._release()
			game.services.action("serve:"+arg)
		"desk":
			if arg=="clear":
				s.query=""
				s.search.text=""
				s._refresh(true)
			elif arg=="present":s._go("Room")
			elif arg=="notice":s._go("Notices")
			elif arg=="brief":
				s._new("Document",live.city.text+" briefing",live.city.text+"    /    "+live.bearing.text+"\n\nContext\n\nSources\n\nNext action\n")
			elif arg in ["form","print"]:
				var patch=game.site.parts[room].get_meta("comm_controller")
				if arg=="form":action("note/"+["Dispatch","Transfer","Visit"][patch.page])
				else:
					var selection=int(id.get_slice("/",2)) if id.get_slice_count("/")==3 else patch.page
					patch.copy=selection-1
					s.status("Sample printed    ·    "+patch.forms())
		_:return false
	return true
