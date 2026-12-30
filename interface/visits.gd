extends "res://interface/stage_desk.gd"
## Hosting only starts from here. The invite is never put on the clipboard
## automatically, echoed in logs, or printed in full on the display.
const Presence=preload("res://visitors.gd")
const INVITE=preload("res://visit_link.gd")
const ROLE_EXPLANATIONS=[
	"Explore public rooms, read published notes and send enquiries.",
	"Use the reading rooms and create personal documents.",
	"Use office desks, present, file documents and submit requests.",
	"All levels, security, train, notices and Data Centre records.",
	"All terminals, records, rooms, decisions and broadcasts."
]
var visit_address=""
var visit_name=""
var visit_focus=""
var visit_mark=false
var visit_caret=0
var visit_back=false
var visit_note=""
var visit_feedback=""
var visit_until=0.
var visit_interfaces=PackedStringArray()
var visit_view=""
var visit_id=0
var visit_role=0
var visit_dept=0
var visit_confirm=false

func begin_visit():
	visit_focus=""
	visit_name=game.visitors.nickname
	visit_mark=false
	visit_address=""
	visit_caret=0
	visit_back=false
	visit_note=""
	visit_feedback=""
	visit_until=0.
	visit_view=""
	visit_confirm=false
	visit_interfaces=Presence.local_interfaces() if game.visitors.mode=="host" else PackedStringArray()

func _edit_address(value,caret):
	visit_address=value
	visit_caret=clampi(caret,0,value.length())
	visit_mark=false
	visit_focus="address"
	visit_note=""
	nav="lan:address"

func _visit_hint(message):
	visit_feedback=message
	visit_until=age+2.1

func _visit_paste():
	var pasted=DisplayServer.clipboard_get().strip_edges()
	if pasted.length()<200 and not INVITE.parse(pasted).is_empty():_edit_address(pasted,pasted.length())
	else:visit_note="Paste the complete invitation from the host."

func visit_key(event,k):
	var session=game.visitors
	if k==KEY_ESCAPE:
		if visit_focus!="":
			visit_focus=""
			visit_mark=false
			nav=""
			return true
		if visit_view!="":
			visit_view="roster" if visit_view=="manage" else ""
			nav=""
			return true
		if visit_back:
			game.ui.open("help")
			return true
		return false
	if k==KEY_TAB:
		if not choices:return true
		var selected=choices.find(nav)
		if selected<0 and event.shift_pressed:selected=0
		nav=choices[posmod(selected+(-1 if event.shift_pressed else 1),choices.size())]
		hover=""
		visit_focus=nav.get_slice(":",1) if nav in ["lan:address","lan:name"] else ""
		visit_mark=visit_focus!=""
		visit_caret=visit_address.length()
		return true
	if session.mode!="offline":
		if k==KEY_Y and session.connected:
			game.choose("lan:wave")
			return true
		return false
	if k==KEY_V and (event.ctrl_pressed or event.meta_pressed):
		var value=DisplayServer.clipboard_get().strip_edges()
		if visit_focus=="name" and not value.begins_with("OAM6/"):visit_name=Presence.clean_name(value)
		else:_visit_paste()
		return true
	if visit_focus=="":return false
	if k==KEY_A and (event.ctrl_pressed or event.meta_pressed):
		visit_mark=true
		return true
	if visit_focus=="name":
		if k in [KEY_ENTER,KEY_KP_ENTER]:
			visit_focus=""
			nav="lan:host"
		elif k in [KEY_BACKSPACE,KEY_DELETE]:
			visit_name="" if visit_mark else visit_name.left(-1)
			visit_mark=false
		elif event.unicode>=32 and not event.ctrl_pressed:
			var next=("" if visit_mark else visit_name)+String.chr(event.unicode)
			if next.length()<=18:visit_name=next
			visit_mark=false
		return true
	match k:
		KEY_BACKSPACE,KEY_DELETE:_edit_address("",0)
		KEY_ENTER,KEY_KP_ENTER:game.choose("lan:join")
		_:
			if event.unicode>=32 and visit_address.length()<170:
				var v=("" if visit_mark else visit_address)+String.chr(event.unicode)
				_edit_address(v,v.length())
	return true

func visit_action(id):
	var session=game.visitors
	var action=id.get_slice(":",1)
	visit_note=""
	visit_feedback=""
	visit_focus=""
	visit_mark=false
	nav=""
	match action:
		"open":
			game.ui.open("visits")
			visit_back=true
		"guide":game.ui.open("help")
		"host":
			if session.mode!="offline":return true
			session.rename_person(visit_name)
			if session.host():visit_interfaces=Presence.local_interfaces()
		"network":
			if session.mode!="host" or session.count>1 or visit_interfaces.size()<2:return true
			var old=session.address
			var other=visit_interfaces[(visit_interfaces.find(old)+1)%visit_interfaces.size()]
			if not session.host(session.port,other):
				if session.host(session.port,old):_visit_hint("Other address unavailable")
			else:_visit_hint("Copy the new invitation")
		"address","name":
			visit_focus=action
			visit_mark=true
			nav=id
		"erase":_edit_address("",0)
		"paste":_visit_paste()
		"join":
			if session.mode!="offline":return true
			if INVITE.parse(visit_address).is_empty():
				visit_focus="address"
				visit_note="Paste the complete invitation from the host."
			else:
				session.rename_person(visit_name)
				session.join(visit_address)
				visit_address=""
		"leave":
			var guide=visit_back
			session.leave()
			begin_visit()
			visit_back=guide
		"share":session.share=not session.share
		"copy":
			if session.mode=="host":
				DisplayServer.clipboard_set(session.invitation)
				_visit_hint("Invitation copied")
		"wave":
			session.wave()
			_visit_hint("You waved")
		"roster":visit_view="roster"
		"back":visit_view=""
		"edit":
			visit_id=int(id.get_slice(":",2))
			if session.mode=="host" and visit_id in session.people:
				visit_role=Presence.ROLES.find(session.role(visit_id))
				visit_dept=Presence.DEPARTMENTS.find(session.department(visit_id))
				visit_view="manage"
				visit_confirm=false
		"role":
			visit_role=int(id.get_slice(":",2))
			visit_confirm=false
		"dept":
			visit_dept=int(id.get_slice(":",2))
			visit_confirm=false
		"save":
			if session.assign(visit_id,Presence.ROLES[visit_role],Presence.DEPARTMENTS[visit_dept]):
				_visit_hint("Access updated")
			visit_view="roster"
		"remove":
			if visit_confirm:
				session.dismiss(visit_id)
				visit_view=""
				_visit_hint("Removed · Copy a new invitation")
			else:visit_confirm=true
		_:return false
	return true

func _visit_field(x,y,w,id,value,placeholder):
	var f=zone(x,y,w,53,"lan:"+id)
	var selected=visit_focus==id
	box(x,y,w,53,WHITE if selected else WHITE.lerp(MIST,.4-.27*f),6)
	edge(x,y,w,53,TEAL if selected or active("lan:"+id) else LINE,6)
	if selected and visit_mark and value!="":box(x+10,y+12,w-20,29,PALE,4)
	if value=="":draw_text(x+16,y+33,placeholder,17,SOFT)
	else:draw_text(x+16,y+33,value,18,INK,font,0.,w-42)
	if selected and not visit_mark and (not motion or sin(t*5.71)>-.18):
		var width=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		box(x+16+minf(width,w-36),y+15,1.6,23,TEAL)

func _visit_invitation(session):
	header("Multiplayer","Visit together","Host a private visit or paste an invitation from a friend.")
	cap(36,199,"Your display name",GOLD)
	_visit_field(35,213,558,"name",visit_name,"Optional · up to 18 characters")
	draw_text(35,312,"Host a visit",23,INK,font)
	draw_text(36,340,"Share this house and its filing room.",17,SOFT)
	button(410,288,183,54,"lan:host","Start hosting",1,17)
	line(35,365,593,365)
	draw_text(35,407,"Join a visit",23,INK,font)
	var invite=INVITE.parse(visit_address)
	var caption=invite.get("address","") if invite else ("Incomplete invitation" if visit_address!="" else "")
	_visit_field(35,426,306,"address",caption,"Paste invitation  ·  Ctrl + V")
	if caption!="":
		zone(296,427,44,50,"lan:erase",false)
		icon(316,452,"close",SOFT)
	button(349,426,103,53,"lan:paste","Paste",3,17)
	button(461,426,132,53,"lan:join","Join",1 if invite else 2,18)
	var problem=visit_note
	if problem=="" and session.status!="Offline" and visit_focus=="":problem=session.status
	draw_text(36,507,problem if problem!="" else "Use the same network, a private VPN or a reachable host.",16,Color("93432b") if problem!="" else SOFT,font,0.,558)
	switcher(36,532,"lan:share","Share my directions",session.share,556)
	button(35,588,184,48,"lan:guide","Visitor guide",3)
	button(402,588,191,48,"close","Resume",1)

func _visit_session(session):
	var host=session.mode=="host"
	var note=visit_feedback if age<visit_until else ""
	header("Multiplayer","Hosting" if host else ("Connected" if session.connected else "Joining"),"Only share your invitation with people you know." if host else "The host assigns your access for this visit.")
	box(35,184,558,137,WHITE,8)
	edge(35,184,558,137,LINE,8)
	cap(54,218,"Host address",GOLD)
	draw_text(53,258,session.address,25,INK,number)
	var message="TCP  "+str(session.port)+"    /    "+("Local computer only" if session.address=="127.0.0.1" else "Send the full invite" if host else "Private visit")
	draw_text(54,296,note if note!="" else message,16,TEAL if note!="" else SOFT,font,0.,312)
	if host:
		button(379,209,191,53,"lan:copy","Copy invitation",1,17)
		if session.count==1 and visit_interfaces.size()>1:button(378,274,192,34,"lan:network","Change network",2,15)
	if not session.connected:
		draw_text(35,391,"Waiting for the host…",23,INK,font)
		draw_text(36,424,"Check the address and that the visit is still open.",17,SOFT)
	else:
		draw_text(35,371,"People in the house",22,INK,font)
		draw_text(592,370,"%d of %d"%[session.count,Presence.CAPACITY],19,TEAL,number,1.)
		for i in Presence.CAPACITY:
			box(36+i*70,392,65,5,GOLD if i==0 else (TEAL if i<session.count else LINE),2)
		draw_text(35,451,session.display_name()+"    /    "+session.role(),18,INK,font,0.,300)
		button(351,421,242,48,"lan:roster","People & permissions" if host else "People",2,17)
		switcher(36,488,"lan:share","Share my directions",session.share,556)
		draw_text(36,551,"Others can follow my floor lights." if session.share else "Only I can see my floor lights.",16,SOFT)
	button(35,588,160,48,"lan:leave","End visit" if host else ("Leave visit" if session.connected else "Cancel"),3)
	if session.connected:button(206,588,130,48,"lan:wave","Wave",2)
	button(402,588,191,48,"close","Resume",1)

func _people(s):
	var host=s.mode=="host"
	header("Multiplayer","People & permissions" if host else "People","Access is assigned for this visit. New arrivals start as visitors." if host else "Your host manages access for this visit.")
	var y=180
	for id in s.profiles:
		var row=s.profiles[id]
		var editable=host and id!=1
		var f=zone(35,y,558,46,"lan:edit:"+str(id)) if editable else 0.
		box(35,y,558,46,WHITE.lerp(PALE,f),5)
		dot(54,y+23,4,GOLD if id==1 else TEAL)
		draw_text(68,y+29,row.label+("  ·  You" if id==s._self_id else ""),17,INK,font,0.,211)
		draw_text(287,y+29,"Host" if id==1 else row.role,16,TEAL)
		draw_text(423,y+29,row.dept,16,SOFT,font,0.,134)
		if editable:chev(570,y+23,TEAL)
		y+=50
	if s.count==1:draw_text(35,274,"Share your invitation to bring someone in.",17,SOFT)
	button(35,588,161,48,"lan:back","Back",3)
	if age<visit_until:draw_text(225,619,visit_feedback,17,TEAL)
	button(402,588,191,48,"close","Resume",1)

func _manage(s):
	header("Access  /  "+str(visit_id),s.display_name(visit_id),"Changes take effect immediately when you save.")
	cap(35,201,"Role",GOLD)
	for i in Presence.ROLES.size():
		button(35+112*i,219,105,47,"lan:role:"+str(i),Presence.ROLES[i],1 if i==visit_role else 0,16)
	draw_text(36,300,ROLE_EXPLANATIONS[visit_role],16,TEAL,font,0.,556)
	cap(35,353,"Department",GOLD)
	for i in Presence.DEPARTMENTS.size():
		button(35+141*(i%4),371+55*(i/4),134,47,"lan:dept:"+str(i),Presence.DEPARTMENTS[i],1 if i==visit_dept else 0,16)
	draw_text(35,510,"Removal also replaces the current invitation." if visit_confirm else "Department access applies to shared files and approvals.",16,SOFT,font,0.,555)
	button(35,588,113,48,"lan:roster","Back",3)
	button(158,588,205,48,"lan:remove","Confirm removal" if visit_confirm else "Remove",3,17)
	button(389,588,204,48,"lan:save","Save access",1)

func visits_page():
	var s=game.visitors
	if s.mode=="offline":_visit_invitation(s)
	elif s.connected and visit_view=="manage" and s.mode=="host" and visit_id in s.people:_manage(s)
	elif s.connected and visit_view!="":_people(s)
	else:_visit_session(s)
