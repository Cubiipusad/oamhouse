extends Control
## This UI lives entirely inside the screen's SubViewport. Reuse the same
## layout and keyboard behaviour on a monitor, a tablet or a lectern.
const Filing=preload("res://filing.gd")
const Profiles=preload("res://interface/station_profile.gd")
const Speaker=preload("res://interface/presentation_screen.gd")
const DeskHome=preload("res://interface/desk_home.gd")
const B=preload("res://build.gd")
const P=preload("res://plan.gd")
const Paper=Color("f5f3ed")
const White=Color("fffefa")
const Ink=Color("202326")
const Dark=Color("1d2226")
const Pale=Color("e6e1d7")
const Grey=Color("464b50")
const Hint=Color("babbb8")
const Gold=Color("b48b4c")
const Brass=Color("e6c890")
const Active=Color("e7ebe5")
const Danger=Color("993029")
const READY=Color("27614e")
const X=274
const W=905
var station
var desk
var game
var stage
var purpose=""
var programme
var panel:Control
var page=""
var desk_room=""
var job=""
var unit=""
var staff=false
var official=false
var bar:Label
var feedback=""
var input:LineEdit
var text:TextEdit
var title:LineEdit
var cash:LineEdit
var search:LineEdit
var record={}
var rows=[]
var cursor=0
var query=""
var tab="Find"
var previous=""
var pending=""
var last={}
var dirty=false
var auto_in=-1.
var version=0
var serial=0
var after=""
var update_at=-1.
var review_entry:LineEdit
var buttons={}
var fields={}
var access_btn:Button
var dept_btn:Button
var currency_btn:Button
var copy_btn:Button
var fetch_btn:Button
var _headline:Label
var _subhead:Label
var _light:Label
var _floor=-1
var _due=0.
var _label
var _normal
var _strong
var _search_in=-1.
var _confirm=""
var _next_action=""
var _saving=false
var _history_source={}
var _notice_text=""

func bind(owner_node):
	station=owner_node
	game=station.h
	programme=game.programme
	_label=B.sign_face(.041,560)
	_normal=B.ui_face()
	_strong=B.ui_face(590)
	theme=Theme.new()
	theme.default_font=_normal
	theme.default_font_size=21

func _style(fill,border=Color.TRANSPARENT,r=7,pad=0):
	var s=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=border
	s.set_border_width_all(1 if border.a>0. else 0)
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	return s

func _put(c,x,y,w,height):
	panel.add_child(c)
	c.position=Vector2(x,y)
	c.size=Vector2(w,height)
	return c

func rect(x,y,w,height,fill):
	var c=ColorRect.new()
	c.color=fill
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return _put(c,x,y,w,height)

func boxed(x,y,w,height,fill,r=7):
	var c=Panel.new()
	c.add_theme_stylebox_override("panel",_style(fill,Color.TRANSPARENT,r))
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return _put(c,x,y,w,height)

func mark(x,y,w,height,colour):
	var emblem=TextureRect.new()
	emblem.texture=game.ui.logo
	emblem.modulate=colour
	emblem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return _put(emblem,x,y,w,height)

func label(value,x,y,w,height,px=21,colour=Ink,bold=false,align=0):
	var c=Label.new()
	c.text=str(value)
	c.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	c.horizontal_alignment=align
	c.clip_text=true
	c.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	c.add_theme_color_override("font_color",colour)
	c.add_theme_font_size_override("font_size",px)
	c.add_theme_font_override("font",_strong if bold else _normal)
	return _put(c,x,y,w,height)

func cap(value,x,y,w,colour=Grey):
	var c=label(str(value).to_upper(),x,y,w,25,15,colour)
	c.add_theme_font_override("font",_label)
	return c

func button(id,caption,x,y,w,height=45,kind=0,px=19):
	var b=Button.new()
	b.text=caption
	b.clip_text=true
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_override("font",_strong)
	b.add_theme_font_size_override("font_size",px)
	var bg=[White,Dark,Pale,Color.TRANSPARENT,Color("363d41"),Danger,Brass,White][kind]
	var fg=[Ink,White,Ink,Color("d5d7d8"),White,White,Ink,Ink][kind]
	var edge=Color("d3cec4") if kind==0 else Color.TRANSPARENT
	b.add_theme_stylebox_override("normal",_style(bg,edge))
	b.add_theme_stylebox_override("hover",_style(Color("32383d") if kind==3 else bg.lerp(Color("c49d65"),.19),Gold))
	b.add_theme_stylebox_override("pressed",_style(bg.lerp(Gold,.34),Brass))
	b.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,Gold))
	for s in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(s,fg)
	b.add_theme_stylebox_override("disabled",_style(Color("e9e6df"),Color.TRANSPARENT))
	b.add_theme_color_override("font_disabled_color",Color("868583"))
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(action.bind(id))
	b.focus_mode=Control.FOCUS_ALL
	buttons[id]=b
	return _put(b,x,y,w,height)

func select_button(id,selected):
	var b=buttons[id]
	if b.get_meta("lit",false)==selected:return
	b.set_meta("lit",selected)
	if selected:
		b.set_meta("rest",b.get_theme_stylebox("normal"))
		var fill=Color("665134") if b.get_theme_color("font_color").v>.7 else Color("f2dfbc")
		b.add_theme_stylebox_override("normal",_style(fill,Gold))
	else:b.add_theme_stylebox_override("normal",b.get_meta("rest"))

func line_edit(key,initial,placeholder,x,y,w,height=49,limit=88,px=22):
	var e=LineEdit.new()
	e.text=initial
	e.placeholder_text=placeholder
	e.max_length=limit
	e.flat=false
	e.context_menu_enabled=false
	e.virtual_keyboard_enabled=false
	_input_style(e,px)
	fields[key]=e
	return _put(e,x,y,w,height)

func _input_style(c,px):
	c.add_theme_font_size_override("font_size",px)
	c.add_theme_color_override("font_color",Ink)
	c.add_theme_color_override("font_uneditable_color",Ink)
	c.add_theme_color_override("font_readonly_color",Ink)
	c.add_theme_color_override("font_placeholder_color",Grey)
	c.add_theme_color_override("font_selected_color",White)
	c.add_theme_color_override("selection_color",Color("325269"))
	c.add_theme_color_override("caret_color",Ink)
	c.add_theme_stylebox_override("normal",_style(White,Color("d5d2ca"),6,12))
	c.add_theme_stylebox_override("read_only",_style(White,Color("e3dfd5"),6,12))
	c.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,Gold,6))

func _multi(value,y,height,edit=false,px=22):
	var e=TextEdit.new()
	e.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	e.text=value
	e.editable=edit
	e.context_menu_enabled=false
	e.virtual_keyboard_enabled=false
	e.add_theme_constant_override("line_spacing",6)
	e.scroll_fit_content_height=false
	e.scroll_smooth=false
	e.draw_tabs=false
	_input_style(e,px)
	fields.body=e
	return _put(e,X,y,W,height)

func _remove():
	_search_in=-1.
	if desk:desk.reset()
	if stage and stage.active:
		if game.services.broadcast:game.services.broadcast.preview_desk=false
		stage.active=false
		stage.nodes={}
		stage.pages=[]
	if is_instance_valid(panel):
		remove_child(panel)
		panel.queue_free()
	buttons={}
	fields={}
	_floor=-1
	panel=null
	input=null
	text=null
	title=null
	cash=null
	search=null
	review_entry=null
	access_btn=null
	dept_btn=null
	currency_btn=null
	copy_btn=null
	fetch_btn=null
	bar=null
	_headline=null
	_subhead=null
	_light=null

func clear_private():
	_remove()
	stage=null
	desk=null
	purpose=""
	tab="Find"
	cursor=0
	last={}
	record={}
	rows=[]
	query=""
	_history_source={}
	_notice_text=""
	pending=""
	dirty=false
	after=""
	_search_in=-1.
	auto_in=-1.
	feedback=""
	_next_action=""
	_saving=false
	page=""

func begin(room,role,department):
	clear_private()
	desk_room=room
	job=role
	unit=department
	staff=job in ["Staff","Watch","Director"]
	official=job in ["Watch","Director"]
	purpose=Profiles.mode(station.key)
	stage=Speaker.new(self)
	desk=DeskHome.new(self)
	if purpose in Profiles.SPEAKERS or purpose=="auditorium":stage._start()
	elif purpose=="refreshments":home()
	elif station.can_restore():_restore_prompt()
	elif purpose=="enquiries" and job=="Visitor" and station.key=="reception/desk/01":
		tab="Start"
		_new("Enquiry")
	elif purpose=="tutor" and staff:stage.live()
	else:home()

func home():
	desk.start()

func _shell(section,heading,sub):
	_remove()
	panel=Control.new()
	add_child(panel)
	panel.size=size
	rect(0,0,1216,684,Paper)
	rect(0,0,236,684,Dark)
	rect(236,0,980,4,Gold)
	rect(24,77,188,1,Color("474a4b"))
	mark(24,21,33,36,Brass)
	label("OAM House",71,21,150,36,22,White,true)
	var items=desk.nav()
	for i in items.size():
		var value=items[i]
		var y=100+50*i
		var active=section==value[0]
		var b=button("go/"+value[0],"   "+value[1],16,y,204,45,4 if active else 3,20)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		if value[0]=="Inbox" and station.inbox_pending:b.text="   Inbox    •"
		if active:rect(16,y+9,3,27,Brass)
	rect(24,470,188,1,Color("474a4b"))
	cap("Signed in",28,490,180,Brass)
	label(game.visitors.display_name(),28,522,187,32,22,White,true)
	label(job+"   ·   "+unit,28,554,190,33,16,Hint)
	button("leave","Esc    Leave desk",22,612,192,47,4,18)
	cap(P.title(desk_room),X,22,609,Color("806437"))
	var terminal=Profiles.LABELS[purpose]
	if terminal.to_lower() in [P.title(desk_room).to_lower(),heading.to_lower()]:terminal=station.key.get_slice("/",1).capitalize()
	label(terminal+"    /    "+station.key.get_slice("/",2),886,18,292,31,17,Grey,false,2)
	_headline=label(heading,X-1,53,W,55,39,Ink,true)
	_subhead=label(sub,X,112,W,35,20,Grey)
	rect(X,604,W,1,Color("d6d2c8"))
	bar=label("",X,618,W,43,18,Grey)
	status("Local filing room" if game.visitors.mode=="offline" else "Connected to "+game.visitors.display_name(1)+"’s filing room")
	_confirm=""
	_due=0.

func status(message,error=false):
	feedback=message
	if bar:
		bar.text=message
		bar.add_theme_color_override("font_color",Danger if error else Grey)

func _send(msg):
	if pending!="":return false
	pending=msg.op
	last=msg.duplicate(true)
	serial=version
	if not station.request(msg):
		pending=""
		status("Check your connection.",true)
		return false
	if msg.op in ["save","file","submit"]:status("Saving…")
	if msg.op in ["file","submit"]:_lock_editor(true)
	return true

func _lock_editor(locked):
	_saving=locked
	for f in [text,title,cash]:
		if f:f.editable=not locked
	for b in [dept_btn,currency_btn,access_btn]:
		if b:b.disabled=locked

func _open_target(next):
	match next:
		"leave":station.close()
		"Write":
			if job=="Visitor":_new("Enquiry")
			else:_templates()
		"Room":_room()
		"Present":
			desk.resume_list=false
			stage.files()
		"Notices":_notices()
		"Start","Equipment":home()
		"Home":
			if desk.resume_list:desk._queue(true)
			elif tab in ["Present","Start"]:home()
			else:_list(tab,true)
		_:_list(next)

func _go(next):
	if pending!="":
		after=next
		return
	if dirty:
		if _confirm=="discard/"+next:
			dirty=false
			after=""
			_open_target(next)
		elif record.get("state")=="Draft":
			after=next
			_save("save")
		else:
			_confirm="discard/"+next
			status("Unfiled changes. File this version or choose the same action again to discard.",true)
		return
	_open_target(next)

func leave():
	_go("leave")

func _restore_prompt():
	page="restore"
	_shell("Write","Unsent draft","This draft stayed on your computer when the workstation closed.")
	var d=station.dirty_copy
	label(d.get("title","Untitled"),X,175,W,43,26,Ink,true)
	_multi(d.get("body",""),230,244)
	button("recover","Reopen as a copy",X,506,244,55,1)
	button("forget","Discard draft",X+258,506,184,55,0)

func _list(which,same=false):
	desk.resume_list=false
	page="list"
	if not same:
		cursor=0
		query=""
	tab=which
	var subtitle={
		"Find":"Search by reference, title, text, name, department or date.",
		"Inbox":"Requests to review and replies to your own submissions.",
		"Department":"Files available at this department’s desks.",
		"My work":"Your drafts, filed documents and requests.",
		"Archive":"Archived records you can restore.",
		"Public":"Documents published to every visitor."
	}
	var title_text={"Find":"Filing room","Department":Filing.ROOMS.get(desk_room,unit),"Public":"Public files"}.get(which,which)
	if desk_room=="data" and official and which=="Find":subtitle.Find="Data Centre access   ·   Search all departments, decisions and drafts."
	_shell("Find" if which in ["Find","Department","Archive","Public"] else which,title_text,subtitle.get(which,""))
	search=line_edit("search",query,"Search files",X,161,509,48,100,20)
	search.text_submitted.connect(func(_s):_refresh(true))
	search.text_changed.connect(func(s):query=s;_search_in=.31)
	button("search","Search",X+518,161,111,48,1,18)
	if which in ["Find","Archive","Department","Public"]:
		button("filter","All files" if which!="Find" else "Public",X+642,161,124,48,0,17)
		button("archiveList","Department" if which=="Archive" else "Archive",X+776,161,129,48,0,17)
	else:button("go/Write","New document" if job!="Visitor" else "Send enquiry",X+665,161,240,48,0)
	_refresh()

func _refresh(reset=false):
	_search_in=-1.
	if reset:cursor=0
	if pending!="":
		_search_in=.18
		return
	_send({"op":"find","tab":tab,"filter":desk.filter_name(),"query":query,"offset":cursor})

func inbox_changed():
	if purpose in Profiles.INSTRUMENTS or stage and stage.active:return
	if buttons.has("go/Inbox"):buttons["go/Inbox"].text="   Inbox    •"
	if page=="list" and tab=="Inbox":
		_search_in=.15
	elif page not in ["editor","notices"]:
		status("Inbox updated   ·   Open Inbox to review")

func _clear_rows():
	for c in panel.get_children():
		if c.has_meta("row"):
			panel.remove_child(c)
			c.queue_free()
			for k in buttons.keys():
				if buttons[k]==c:buttons.erase(k)

func _mark_rows(first):
	for i in range(first,panel.get_child_count()):panel.get_child(i).set_meta("row",true)

func _list_result(data):
	if page!="list":return
	if desk.active=="list":
		desk.render(data)
		return
	if stage.active and tab=="Present":
		stage.render_rows(data)
		return
	if tab=="Inbox" and query=="" and cursor==0:
		station.inbox_pending=false
		if buttons.has("go/Inbox"):buttons["go/Inbox"].text="   Inbox"
	_clear_rows()
	var first=panel.get_child_count()
	rows=data.list
	var total=int(data.total)
	cursor=int(data.offset)
	if total==0:
		rect(X,245,W,270,White)
		var help="Try another reference or department." if query!="" else "Use Write to start a document or send an enquiry."
		if tab=="Inbox":help="Decisions and requests will appear here."
		label("No results" if query!="" else "Nothing here yet",X,290,W,56,31,Ink,true,1)
		label(help,X,350,W,36,20,Grey,false,1)
		button("go/Write","New enquiry" if job=="Visitor" else "Write",X+357,414,190,52,1)
	else:
		cap("Reference",X+15,224,147)
		cap("Title",X+162,224,240)
		cap("Department",X+497,224,191)
		cap("Status",X+704,224,167)
		for i in rows.size():
			var row=rows[i]
			var yy=255+i*48
			button("row/"+str(i),"",X,yy,W,45,7)
			label(row.ref,X+15,yy,138,44,18,Grey)
			label(row.title,X+162,yy,313,44,19,Ink,true)
			label(row.department,X+497,yy,190,44,18,Grey)
			label(row.state,X+704,yy,163,44,18,READY if row.state in ["Filed","Approved","Resolved"] else Grey)
			label("›",X+859,yy,31,41,29,Ink)
	if cursor>0:button("prevpage","Previous",X+657,620,116,41,0,16)
	if cursor+rows.size()<total:button("nextpage","Next",X+784,620,121,41,0,16)
	if bar:bar.size.x=635
	status(("%d–%d of %d"%[cursor+1,cursor+rows.size(),total]) if rows else "No matching files")
	_mark_rows(first)

func _templates():
	page="write"
	_shell("Write","Write","Choose a template. Drafts save to this house’s filing room.")
	var kinds=Filing.KINDS if staff else ["Document","Enquiry"]
	for i in kinds.size():
		var key=kinds[i]
		var y=169+i*100
		button("template/"+key,"",X,y,W,86,7)
		label(key,X+26,y+8,740,39,24,Ink,true)
		label({"Document":"A note, minutes or a working paper.","Presentation":"Separate slides with three dashes on their own line.","Spending request":"Send an amount and purpose to Treasury for a decision.","Enquiry":"Ask a department and receive the reply in your inbox."}[key],X+26,y+46,820,34,18,Grey)
		label("›",X+852,y+7,30,64,34,Ink)

func _new(kind,heading="",seed=""):
	var dept=unit
	if job=="Director" or kind=="Enquiry":dept=Filing.ROOMS.get(desk_room,"Membership" if kind=="Enquiry" else unit)
	var access="House" if kind=="Presentation" else "Personal"
	record={"ref":"","title":heading,"body":seed,"name":game.visitors.display_name(),"amount":"","currency":"GBP","department":dept,"kind":kind,"access":access,"revision":0,"state":"Draft","manage":true,"own":true}
	_edit()

func _edit():
	page="editor"
	var d=record
	_shell("Write",d.kind,"")
	var form=d.kind in ["Enquiry","Spending request"]
	var desc={"Enquiry":"Send a question to a department. Its reply will appear in Inbox.","Spending request":"Treasury reviews this revision. Approval does not transfer money.","Presentation":"Use a line with --- between slides. File for the House or Public to present.","Document":"Ctrl + S saves a draft on the host. Administrators can read drafts."}
	_subhead.text=desc[d.kind]
	title=line_edit("title",d.title,"Subject" if form else "Title",X,162,W,57,88,26)
	title.text_changed.connect(func(_v):_changed())
	var y=233
	if d.kind=="Spending request":
		cash=line_edit("amount",d.amount,"Amount",X,y,204,46,16,20)
		cash.text_changed.connect(func(_v):_changed())
		currency_btn=button("currency",d.currency,X+216,y,112,46,0)
		label("To   /   Treasury",X+353,y,299,46,19,Grey)
	else:
		if (job=="Director" or d.kind=="Enquiry") and d.state=="Draft":
			dept_btn=button("dept",("To   ·   " if d.kind=="Enquiry" else "")+d.department+"   ›",X,y,259,46,0)
		else:label(d.department,X,y,249,46,20,Grey)
		if not form and staff and d.manage:access_btn=button("access","Audience   ·   "+d.access+"   ›",X+271,y,274,46,0,18)
		elif not form:label(d.access,X+264,y,249,46,20,Grey)
	label(d.ref if d.ref!="" else "New draft",X+622,y,280,45,18,Grey,false,2)
	text=_multi(d.body,293,226,true)
	text.placeholder_text={"Document":"Write here…","Enquiry":"How can we help?","Presentation":"Opening slide\n---\nSecond slide","Spending request":"Describe the purpose, quote and relevant details."}[d.kind]
	text.text_changed.connect(_changed)
	button("back","Back",X,537,128,50,0)
	if d.state=="Draft":button("save","Save draft",X+141,537,161,50,0)
	copy_btn=button("copy","Save as copy",X+311,537,182,50,0)
	copy_btn.hide()
	fetch_btn=button("reload","Reload",X+501,537,108,50,0)
	fetch_btn.hide()
	button("submit" if form else "file",("Submit request" if d.kind=="Spending request" else "Send enquiry") if form else "File document",X+641,537,264,50,1)
	dirty=false
	auto_in=-1.
	after=""
	status("Drafts save automatically while you type." if d.state=="Draft" else ("Submit again for a new review." if form else "File this revision to replace the current version."))
	if d.ref=="" and d.body!="":
		text.grab_focus()
		text.set_caret_line(1)
	elif d.ref=="":title.grab_focus()
	else:text.grab_focus()

func _changed():
	version+=1
	dirty=true
	_confirm=""
	auto_in=1.55 if record.state=="Draft" else -1.
	status("Unsaved    /    %d of %d characters"%[text.text.length(),Filing.BODY_LIMIT],text.text.length()>Filing.BODY_LIMIT)

func _values():
	return {"kind":record.kind,"ref":record.ref,"revision":record.revision,"body":text.text,"title":title.text,"amount":cash.text if cash else "","currency":record.currency,"department":record.department,"access":record.access}

func unsent():
	if page=="editor" and (dirty or pending!=""):return _values()
	return {}

func _save(op):
	if page!="editor":return
	if pending!="":
		if pending=="save":_next_action=op
		return
	if text.text.length()>Filing.BODY_LIMIT:
		_confirm="discard/leave"
		status("Limit %d characters. Shorten the text, or press Esc to discard."%Filing.BODY_LIMIT,true)
		after=""
		return
	auto_in=-1.
	var d=_values()
	d.op=op
	_send(d)

func _read(d):
	if stage.active and tab=="Present":
		stage.review(d)
		return
	page="reading"
	record=d
	dirty=false
	var past=record.get("past",false)
	_shell("Find",d.title,"%s   ·   v%d   ·   %s   ·   %s   ·   %s"%[d.ref,int(d.revision),d.state,d.department,d.name])
	var details=d.kind+"    /    "+d.access
	if d.kind=="Spending request":details="Treasury     /     "+d.currency+"   "+d.amount
	label(details,X,157,W-332,39,19,Ink,true)
	if past:button("latest","Latest version",X+665,154,240,44,0,17)
	elif d.history or d.events:button("history","History",X+723,154,182,44,0,17)
	var end=434 if d.decide or d.reason!="" else 510
	_multi(d.body,209,end-209)
	if d.decide:
		review_entry=line_edit("reply","","Reason or reply",X,448,W,56,300,20)
	elif d.reason!="":
		var note=label(d.by+"    /    "+d.reason,X,438,W,83,18,Ink)
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		note.max_lines_visible=3
	button("back","Back",X,535,110,50,0)
	if d.decide:
		button("return","Ask for changes",X+126,535,203,50,0)
		if d.kind!="Enquiry":button("decline","Decline",X+342,535,157,50,0)
		button("resolve" if d.kind=="Enquiry" else "approve","Reply & close" if d.kind=="Enquiry" else "Approve v"+str(int(d.revision)),X+654,535,251,50,1)
		status("A decision records the revision and reviewer. No money is transferred.")
	else:
		if d.manage and d.state!="Submitted":
			button("restore" if d.state=="Archived" else "archive","Restore" if d.state=="Archived" else "Archive",X+122,535,154,50)
		if d.editable:button("edit","Edit",X+293,535,117,50,1 if not d.can_show else 0)
		if d.get("past",false) and job!="Visitor":button("copy","New copy",X+293,535,157,50,1)
		if d.can_show and desk_room in programme.PRESENTERS and desk_room!="keynote":
			button("present","Present here…",X+656,535,249,50,1)
		if desk_room=="files":button("retrieve","Open file bank",X+466,535,193,50)
		var date=Time.get_datetime_string_from_unix_time(int(d.changed),true).left(16)
		status("%s   ·   %s UTC"%[d.by,date])

func _history():
	page="history"
	_history_source=record
	_shell("Find","Revision history",record.ref+"    /    "+record.title)
	var y=171
	for v in record.history.slice(cursor,cursor+6):
		var when=Time.get_datetime_string_from_unix_time(int(v.changed),true).left(16)
		button("version/"+str(int(v.revision)),"",X,y,W,49,7)
		label("v"+str(int(v.revision)),X+19,y,75,49,19,Grey)
		label(v.state,X+104,y,224,49,20,Ink,true)
		label(v.by,X+323,y,250,49,19,Grey)
		label(when+" UTC",X+593,y,263,49,18,Grey)
		label("›",X+863,y,35,49,24,Ink)
		y+=57
	if record.history.is_empty():label("This is the first version.",X,181,W,52,24,Grey)
	button("latest","Current record",X,538,213,49)
	if cursor>0:button("olderPrev","Previous",X+585,538,148,49)
	if cursor+6<record.history.size():button("olderNext","Next",X+748,538,157,49)
	status("Last change    /    "+(str(record.events.back()) if record.events else record.by))

func _control(cmd,more={}):
	var packet={"op":"control","command":cmd}
	packet.merge(more)
	_send(packet)

func _room():
	if (desk_room in programme.PRESENTERS and desk_room!="keynote") or purpose in Profiles.SPEAKERS:
		stage.live()
		return
	page="room"
	_shell("Room","Room lighting","Controls affect everyone in "+P.title(desk_room)+".")
	var y=201
	_light=label("",X,y,264,50,21,Ink,true)
	button("cmd/low","Dim",X+296,y,130,48)
	button("cmd/brighter","Brighter",X+437,y,153,48)
	button("cmd/dim","Darker",X+601,y,148,48)
	button("cmd/full","Full",X+760,y,145,48)
	_update_room()

func _update_room():
	if stage.active:stage.tick(1.)
	elif _floor>=0:
		var stats=game.facilities.security.status(_floor)
		_light.text="%d open or moving     ·     %d secured out of %d lockable doors"%[stats[1],stats[2],stats[3]]
	elif _light:_light.text="Lights    /    %d%%"%roundi(game.site.power.get(desk_room,1.)*100.)

func _notices():
	page="notices"
	_shell("Notices","Broadcast","Notices run for five minutes. Emergency banners stay visible until cleared.")
	var current=programme.notice
	rect(X,165,W,120,Danger if current.get("urgent",false) else Dark)
	cap(current.get("label","No message on air"),X+23,180,697,Brass)
	var msg=label(current.get("body","Public screens are showing their usual programmes."),X+23,211,656,66,18,White)
	msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if current:button("cmd/dismiss","Clear screens",X+691,207,196,49,6)
	cap("Message",X,311,252)
	text=_multi(_notice_text,351,133,true)
	text.placeholder_text="Write up to 180 characters for everyone in the house…"
	text.text_changed.connect(func():_notice_text=text.text;_confirm="";status("%d / 180 characters"%text.text.length(),text.text.length()>180))
	button("notice","Post house notice",X,518,408,58,1)
	button("emergency","Emergency message…",X+421,518,484,58,5)
	status("Check the audience before sending. Do not include personal details.")

func _circuits(n):
	if not official or desk_room!="operations":return
	page="doors"
	var stats=game.facilities.security.status(n)
	_shell("Start",P.NAMES[n],"Security control    /    "+str(stats[0])+" doors on this level")
	_floor=n
	_light=label("",X,171,W,56,23,Ink,true)
	var actions=[["close","Close doors","Close open doors while keeping the current locks."],["secure","Secure level","Close and lock the doors that have an access reader."],["release","Release locks","Release locks. Card checks still apply."]]
	for i in actions.size():
		var y=243+84*i
		button("doors/"+str(n)+"/"+actions[i][0],actions[i][1],X,y,243,70,1 if i==1 else 0)
		label(actions[i][2],X+267,y,629,67,19,Grey)
	button("go/Equipment","Back to monitors",X,536,243,49)
	_update_room()
	status("Choose an operation, then press it again to confirm.")

func action(id):
	if not station.active:return
	game.audio.play("click",1.,-16.)
	var command=id.get_slice("/",0)
	var arg=id.get_slice("/",1)
	if id=="leave":
		leave()
		return
	if command=="go":
		_go(arg)
		return
	if pending!="":
		if command in ["file","submit"] and pending=="save":_next_action=command
		return
	if stage.action(id) or desk.action(id):return
	match command:
		"route":
			station._release()
			game.choose("visit:"+id.trim_prefix("route/"))
		"back":_go("Home")
		"template":_new(arg)
		"row":
			var i=int(arg)
			if i>=0 and i<rows.size():_send({"op":"get","ref":rows[i].ref})
		"edit":_edit()
		"recover":
			var copy=station.dirty_copy.duplicate()
			station.dirty_copy.clear()
			record=copy
			_as_copy()
		"forget":
			station.dirty_copy.clear()
			_list("My work")
		"reload","latest":
			cursor=0
			_send({"op":"get","ref":record.ref})
		"copy":_as_copy()
		"archive","restore","approve","resolve","return","decline":
			var data={"op":command,"ref":record.ref,"revision":record.revision}
			if review_entry:data.reason=review_entry.text
			_send(data)
		"file","submit","save":_save(command)
		"access":
			var options=Filing.ACCESS if official else Filing.ACCESS.slice(0,3)
			record.access=options[posmod(options.find(record.access)+1,options.size())]
			access_btn.text="Audience   ·   "+record.access+"   ›"
			_changed()
		"dept":
			record.department=Filing.DEPARTMENTS[posmod(Filing.DEPARTMENTS.find(record.department)+1,Filing.DEPARTMENTS.size())]
			dept_btn.text=("To   ·   " if record.kind=="Enquiry" else "")+record.department+"   ›"
			_changed()
		"currency":
			record.currency=Filing.CURRENCIES[posmod(Filing.CURRENCIES.find(record.currency)+1,Filing.CURRENCIES.size())]
			currency_btn.text=record.currency
			_changed()
		"search":_refresh(true)
		"filter":_list("Public" if tab=="Find" else "Find")
		"archiveList":_list("Department" if tab=="Archive" else "Archive")
		"prevpage","nextpage":
			cursor=maxi(0,cursor+(-Filing.PAGE if command=="prevpage" else Filing.PAGE))
			_refresh()
		"history":
			cursor=0
			_history()
		"olderPrev","olderNext":
			cursor=maxi(0,cursor+(-6 if command=="olderPrev" else 6))
			_history()
		"version":_send({"op":"get","ref":record.ref,"version":int(arg)})
		"cmd":_control(arg)
		"present":
			if _confirm!="present":
				buttons.present.text="Show to everyone"
				status("Everyone in the visit will see these pages. Press again to start.",true)
				_confirm="present"
			else:_control("start",{"ref":record.ref,"revision":record.revision})
		"notice","emergency":
			if _confirm!=command:
				_confirm=command
				status("Press again to send to "+("every screen and visitor" if command=="emergency" else "all public TVs")+".",true)
				return
			_control(command,{"text":text.text})
		"bank","retrieve":
			var bank=int(arg) if command=="bank" else posmod(int(record.ref.right(5))-1,14)
			station.close()
			game.services.request(bank)
		"camera":
			if desk_room=="operations":game.facilities.security.aim(1,int(arg))
			else:game.services.security.set_camera(int(arg))
			desk.tick(1.)
			status("Camera selected")
		"circuit":_circuits(int(arg))
		"doors":
			if _confirm!=id:
				_confirm=id
				status("Press again to confirm “"+buttons[id].text+"” on "+P.NAMES[int(arg)]+".",true)
				return
			_confirm=""
			_send({"op":"circuit","floor":int(arg),"command":id.get_slice("/",2)})
		"cinema":
			if game.visitors.mode=="client":game.visitors.send_event(1,"programme",{"id":id})
			else:
				var message=programme.cinema(id)
				if message!="":status(message,true);return
			_update_room()
			status("Projection updated")
		"equipment":
			station._release()
			if arg=="tickets":
				game.ui.department="keynote"
				game.ui.open("seats")
			else:game.ui.open(arg)
		"local":
			var ctrl=game.site.parts[desk_room].get_meta("comm_controller")
			if arg=="advance":_control("topic",{"number":(ctrl.page+1)%3})

func _as_copy():
	record=record.duplicate()
	record.ref=""
	record.revision=0
	record.state="Draft"
	record.manage=true
	record.own=true
	record.access="Personal"
	if record.kind!="Enquiry" and job!="Director":record.department=unit
	_edit()
	_changed()

func result(data):
	if not station.active or not panel:return
	var op=pending
	pending=""
	if _saving:_lock_editor(false)
	if not data.get("ok",false):
		var reason=str(data.get("error","Try again."))
		if dirty and op=="save":
			_confirm="discard/leave"
			reason+="   Press Esc to discard changes."
		status(reason,true)
		after=""
		_next_action=""
		if data.get("conflict",false) and page=="editor":
			if copy_btn:copy_btn.show()
			if fetch_btn:fetch_btn.show()
			auto_in=-1.
		return
	match op:
		"find":_list_result(data)
		"save":
			record.ref=data.record.ref
			record.revision=data.record.revision
			if dept_btn:dept_btn.disabled=false
			dirty=serial!=version
			if dirty:auto_in=1.3
			status("Saving…" if dirty else "Draft saved    ·    "+record.ref+"    /    v"+str(int(record.revision)))
			if _next_action!="":
				var action_id=_next_action
				_next_action=""
				_save(action_id)
				return
		"circuit":
			status(data.message)
			_update_room()
		"control":
			if last.command in ["notice","emergency","dismiss"]:
				_notice_text=""
				_notices()
			elif last.command=="start" or (last.command=="sample" and page=="list"):_room()
			elif purpose=="lectern" and (last.command.begins_with("mark:") or last.command=="resume"):
				station.close()
				game.ui.alert("Step away to let the lectern move.",4.)
				return
			_update_room()
			if last.command in ["topic","city"]:desk.tick(1.)
			status(stage.shortcut_hint if stage.active and stage.shortcut_hint!="" else data.get("message","Updated"))
		"archive","restore":_list("Archive" if op=="archive" else "My work")
		"get","submit","file","resolve","return","approve","decline":
			_read(data.record)
			if op=="submit":status("Sent    /    "+Filing.review_dept(record)+"    ·    "+record.ref)
			if op=="file":status("Filed    ·    "+record.ref+"    /    "+record.access)
	if after!="":
		var to=after
		after=""
		_go(to)

func shortcut(event,k):
	if k==KEY_S and event.is_command_or_control_pressed() and page=="editor":
		if record.state=="Draft":_save("save")
		elif record.kind in ["Spending request","Enquiry"]:status("Use the send button to submit this revision, or Ctrl + Enter.")
		else:_save("file")
		return true
	if k==KEY_ENTER and event.is_command_or_control_pressed() and page=="editor":
		_save("submit" if record.kind in ["Spending request","Enquiry"] else "file")
		return true
	if page=="preview" and k in [KEY_RIGHT,KEY_LEFT,KEY_PAGEUP,KEY_PAGEDOWN]:
		action("stage/next" if k in [KEY_RIGHT,KEY_PAGEDOWN] else "stage/prev")
		return true
	if page=="placement" and k in [KEY_LEFT,KEY_RIGHT]:
		action("stage/left" if k==KEY_LEFT else "stage/right")
		return true
	if page=="room" and stage.active:
		if k in [KEY_RIGHT,KEY_LEFT,KEY_PAGEUP,KEY_PAGEDOWN] and not buttons["cmd/next"].disabled:
			action("cmd/next" if k in [KEY_RIGHT,KEY_PAGEDOWN] else "cmd/prev")
			return true
		if desk_room=="keynote":
			if k in [KEY_C,KEY_V]:
				action("cmd/front" if k==KEY_C else "cmd/curtain")
				return true
			if k>=KEY_1 and k<=KEY_5:
				action("cmd/cue:"+str(k-KEY_1))
				return true
	return false

func tick(dt):
	if page=="editor" and dirty and auto_in>=0.:
		auto_in-=dt
		if auto_in<=0.:_save("save")
	if page=="list" and _search_in>=0.:
		_search_in-=dt
		if _search_in<=0.:_refresh(true)
	if stage and stage.active:
		stage.tick(dt)
		return
	if desk:desk.tick(dt)
	_due-=dt
	if _due<=0.:
		_due=.25
		_update_room()
