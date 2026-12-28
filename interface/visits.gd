extends "res://interface/stage_desk.gd"
## The visitor panel is the only place where a connection starts. Its
## address field is transient. Pasting and copying require explicit input.
const Presence=preload("res://visitors.gd")
var visit_address=""
var visit_focus=false
var visit_mark=false
var visit_caret=0
var visit_back=false
var visit_note=""
var visit_feedback=""
var visit_until=0.
var visit_interfaces=PackedStringArray()

func begin_visit():
	visit_focus=false
	visit_mark=false
	visit_address=""
	visit_caret=0
	visit_back=false
	visit_note=""
	visit_feedback=""
	visit_until=0.
	visit_interfaces=Presence.local_interfaces() if game.visitors.mode=="host" else PackedStringArray()

func _edit_address(value,caret):
	visit_address=value
	visit_caret=clampi(caret,0,value.length())
	visit_mark=false
	visit_focus=true
	visit_note=""
	nav="lan:address"

func _visit_cursor(index):
	visit_mark=false
	visit_caret=clampi(index,0,visit_address.length())

func _visit_hint(message):
	visit_feedback=message
	visit_until=age+1.8

func _visit_digit(event,k):
	if k==KEY_PERIOD or k==KEY_KP_PERIOD:return "."
	if k>=KEY_KP_0 and k<=KEY_KP_9:return str(k-KEY_KP_0)
	if k>=KEY_0 and k<=KEY_9:return str(k-KEY_0)
	if event.unicode>=48 and event.unicode<=57:return String.chr(event.unicode)
	return "." if event.unicode==46 else ""

func visit_key(event,k):
	var session=game.visitors
	if k==KEY_ESCAPE:
		if visit_focus:
			visit_focus=false
			visit_mark=false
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
		visit_focus=nav=="lan:address"
		visit_mark=visit_focus
		visit_caret=visit_address.length()
		return true
	if session.mode!="offline":
		if k==KEY_Y and session.connected:
			game.choose("lan:wave")
			return true
		return false
	if k==KEY_V and (event.ctrl_pressed or event.meta_pressed):
		var pasted=DisplayServer.clipboard_get().strip_edges()
		if Presence.local_ip(pasted):_edit_address(pasted,pasted.length())
		else:visit_note="Paste a private IPv4 address."
		return true
	var digit=_visit_digit(event,k)
	if digit!="" and not event.ctrl_pressed and not event.alt_pressed:
		if visit_mark:_edit_address("",0)
		if visit_address.length()<15:
			_edit_address(visit_address.insert(visit_caret,digit),visit_caret+1)
		return true
	if not visit_focus:return false
	if k==KEY_A and (event.ctrl_pressed or event.meta_pressed):
		visit_mark=true
		visit_caret=visit_address.length()
		return true
	match k:
		KEY_LEFT:_visit_cursor(0 if visit_mark else visit_caret-1)
		KEY_RIGHT:_visit_cursor(visit_address.length() if visit_mark else visit_caret+1)
		KEY_HOME:_visit_cursor(0)
		KEY_END:_visit_cursor(visit_address.length())
		KEY_BACKSPACE,KEY_DELETE:
			if visit_mark:_edit_address("",0)
			else:
				var index=visit_caret-(1 if k==KEY_BACKSPACE else 0)
				if index>=0 and index<visit_address.length():_edit_address(visit_address.erase(index),index)
		KEY_ENTER,KEY_KP_ENTER:game.choose("lan:join")
		KEY_UP,KEY_DOWN:
			visit_focus=false
			visit_mark=false
			nav="lan:address"
			return false
		KEY_N:return false
	return true

func visit_action(id):
	var session=game.visitors
	var action=id.get_slice(":",1)
	visit_note=""
	visit_feedback=""
	visit_focus=false
	visit_mark=false
	nav=""
	match action:
		"open":
			game.ui.open("visits")
			visit_back=true
		"guide":game.ui.open("help")
		"host":
			if session.mode=="offline" and session.host():visit_interfaces=Presence.local_interfaces()
		"network":
			# Switching a bound address is offered only before anyone joins.
			if session.mode!="host" or session.count>1 or visit_interfaces.size()<2:return true
			var old=session.address
			var index=visit_interfaces.find(old)
			var other=visit_interfaces[(index+1)%visit_interfaces.size()]
			if not session.host(session.port,other):
				if session.host(session.port,old):_visit_hint("Other address unavailable")
				visit_interfaces=Presence.local_interfaces()
		"address":
			_edit_address(visit_address,visit_address.length())
			# Keyboard activation selects the address. A pointer can also
			# place the caret between any two digits.
			var dx=pointer.x-(size.x-page_size.x)*.5-52.
			if dx<0 or dx>314:visit_mark=true
			else:
				for i in visit_address.length():
					if dx<number.get_string_size(visit_address.left(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,22).x-4.:
						_visit_cursor(i)
						break
		"erase":_edit_address("",0)
		"join":
			if session.mode!="offline":return true
			if not Presence.local_ip(visit_address):
				visit_focus=true
				visit_note="Enter the host’s private IPv4 address."
			else:session.join(visit_address)
		"leave":
			session.leave()
			visit_address=""
			visit_caret=0
		"share":session.share=not session.share
		"copy":
			if session.connected:
				DisplayServer.clipboard_set(session.address)
				_visit_hint("Address copied")
		"wave":
			session.wave()
			_visit_hint("You waved")
		_:return false
	return true

func _visit_lamp(x,y,on,busy):
	var c=TEAL if on else (GOLD if busy else SOFT)
	dot(x,y,4.2,c)
	if on or busy:
		var cycle=.5+.5*sin(t*(6. if busy else 2.9))
		circle(x,y,7.+cycle*2.,Color(c,.2+.23*cycle),1.25)

func _visit_field():
	var f=zone(35,354,383,56,"lan:address")
	box(35,354,383,56,WHITE if visit_focus else WHITE.lerp(MIST,.46-.3*f),6)
	edge(35,354,383,56,TEAL if visit_focus or active("lan:address") else LINE,6)
	var value=visit_address
	if value=="" and not visit_focus:draw_text(52,389,"Host’s IPv4 address",19,SOFT)
	else:
		var w=number.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
		if visit_mark and value!="":box(51,367,w+3,29,PALE,3)
		draw_text(52,389,value,22,INK,number)
		if visit_focus and not visit_mark and (not motion or sin(t*5.71)>-.18):
			var caret=number.get_string_size(value.left(visit_caret),HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
			box(52+caret,369,1.6,26,TEAL)
		if value!="":
			zone(366,357,48,50,"lan:erase",false)
			icon(390,382,"close",SOFT)

func _visit_invitation(session):
	draw_text(35,216,"Host a visit",24,INK,font)
	draw_text(36,245,"Invite others with this computer’s address.",17,SOFT)
	button(432,196,161,55,"lan:host","Start hosting",1,17)
	line(35,284,593,284)
	draw_text(35,331,"Join a visit",24,INK,font)
	_visit_field()
	button(432,354,161,56,"lan:join","Join",1 if Presence.local_ip(visit_address) else 2)
	var problem=visit_note
	if problem=="" and session.status!="Offline" and not visit_focus:problem=session.status
	var helpful="Enter the address shown on the host’s screen."
	draw_text(37,438,problem if problem!="" else helpful,16,Color("8e482b") if problem!="" else SOFT)

func _visit_session(session):
	var joining=not session.connected
	var host=session.mode=="host"
	var note=visit_feedback if age<visit_until else ""
	box(35,186,558,129,WHITE,7)
	edge(35,186,558,129,LINE,7)
	cap(55,218,"Host address",GOLD)
	draw_text(54,259,session.address,29,INK,number)
	var message="Share with visitors on this network." if host else "The host controls the time and stage."
	if session.address=="127.0.0.1":message="Only on this computer."
	draw_text(55,293,note if note!="" else message,16,TEAL if note!="" else SOFT)
	if host and session.count==1 and visit_interfaces.size()>1:
		var f=zone(426,274,149,34,"lan:network")
		draw_text(500,296,"Next address",15,TEAL.lerp(DEEP,f),font,.5)
		chev(565,291,TEAL)
	if joining:
		for i in 3:dot(490+17*i,247,3.1+1.43*sin(t*5-i*.89),GOLD)
	else:button(426,218,148,52,"lan:copy","Copy address",2,16)
	if joining:
		draw_text(36,374,"Waiting for the host",23,INK,font)
		draw_text(36,405,"Check that you are on the same network.",17,SOFT)
	else:
		draw_text(35,370,"Visitors",23,INK,font)
		draw_text(592,370,"%d of %d"%[session.count,Presence.CAPACITY],20,TEAL,number,1.)
		for i in Presence.CAPACITY:
			var x=36+i*70
			box(x,391,65,5,GOLD if i==0 else (TEAL if i<session.count else LINE),2)
		draw_text(36,431,"The host controls the time and stage. Press Y to wave." if host else "Press Y to wave to the other visitors.",17,SOFT)

func visits_page():
	var session=game.visitors
	var offline=session.mode=="offline"
	var host=session.mode=="host"
	header("Local network","Visit together","Up to eight people can explore the house on one private network.")
	var label="Offline" if offline else ("Hosting" if host else ("Connected" if session.connected else "Joining"))
	var width=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	_visit_lamp(574-width,111,session.connected,not offline and not session.connected)
	draw_text(592,117,label,17,TEAL if session.connected else SOFT,font,1.)
	if offline:_visit_invitation(session)
	else:_visit_session(session)
	line(35,469,593,469)
	switcher(36,486,"lan:share","Share my directions",session.share,556)
	draw_text(36,545,"Others can follow my floor lights." if session.share else "Only I can see my floor lights.",16,SOFT)
	if offline:button(35,571,203,46,"lan:guide","Visitor guide",3)
	else:
		var leave="End visit" if host else ("Leave visit" if session.connected else "Cancel")
		button(35,571,160,46,"lan:leave",leave,3)
		if session.connected:button(206,571,130,46,"lan:wave","Wave",2)
	button(401,571,192,46,"close","Resume",1)
