extends RefCounted
## The console is a separate application. Only filed material and controls
## for the equipment in this room are exposed to a speaker.
const Profiles=preload("res://interface/station_profile.gd")
const Track=preload("res://rooms/lectern_track.gd")
const Paper=Color("f4f2ec")
const White=Color("fffefa")
const Ink=Color("1c2024")
const Dark=Color("181d20")
const Slate=Color("30363a")
const Silver=Color("bcc4c8")
const Brass=Color("e8ca93")
const Line=Color("d7d3ca")
const Gold=Color("916728")
const Muted=Color("50575c")
const Green=Color("326654")
const Alert=Color("9f3028")
var s
var game
var show
var room
var endpoint
var purpose
var nodes={}
var pages=[]
var index=0
var clock=0
var elapsed=0
var selected_x=0
var selected_depth=1
var selecting_mark=false
var interval=0.
var active=false
var shortcut_hint=""

func _hint(line:String):
	shortcut_hint=line
	s.status(line)

func _init(screen):
	s=screen
	game=s.game
	show=s.programme
	room=s.desk_room
	endpoint=s.station.key
	purpose=s.purpose

func _start():
	if not s.staff or purpose=="auditorium":
		_audience()
	elif endpoint=="keynote/console/03":_position()
	elif endpoint in ["keynote/console/01","keynote/tablet/02"]:_cameras()
	elif purpose=="projection" and endpoint.ends_with("02"):_film()
	else:live()

func _header(section:String,buttons=[]):
	s._remove()
	active=true
	shortcut_hint=""
	nodes={}
	interval=0.
	s._confirm=""
	s._due=0.
	s.panel=Control.new()
	s.add_child(s.panel)
	s.panel.size=s.size
	s.rect(0,0,1216,684,Paper)
	s.rect(0,0,1216,79,Dark)
	s.rect(0,78,1216,2,Brass)
	s.mark(32,22,32,35,Brass)
	s.cap(s.P.title(room),81,11,412,Brass)
	var mark=Profiles.LABELS[purpose]
	if endpoint.begins_with("keynote/console"):mark="Technical balcony"
	elif room=="keynote" and purpose=="production":mark="Stage left" if endpoint.ends_with("07") else "Stage right"
	elif not s.staff:mark="Audience"
	s.label(mark,81,34,415,33,22,White,true)
	if purpose not in Profiles.INSTRUMENTS:buttons=buttons+[["stage/desk","Back to desk",150]]
	if s.staff and purpose in ["production","projection"]:buttons=buttons+[["stage/full","Full desk",126]]
	var x=1035
	for i in range(buttons.size()-1,-1,-1):
		var item=buttons[i]
		x-=item[2]+6
		s.button(item[0],item[1],x,17,item[2],45,4 if section==item[0] else 3,18)
		if section==item[0]:s.rect(x+13,66,item[2]-26,2,Brass)
	s.button("leave","Esc   Leave",1052,17,132,45,4,18)
	s.rect(32,613,1152,1,Line)
	s.bar=s.label("",32,627,1152,37,19,Muted)

func _tabs():
	var tabs=[["go/Room","Show",101]]
	if room=="keynote":tabs.append_array([["stage/position","Position",115],["stage/cameras","Cameras",119]])
	if room=="cinema" and purpose=="projection":tabs.append(["stage/film","Projector",132])
	return tabs

func _image(x,y,w,h):
	var image=TextureRect.new()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return s._put(image,x,y,w,h)

func _screen():
	# The private lens reads the public viewports, never the reverse.
	var n=nodes
	n.caption=s.label("",32,102,510,38,27,Ink,true)
	n.counter=s.label("",544,105,109,36,21,Muted,true,2)
	s.boxed(32,154,621,283,Dark,7)
	n.plate=_image(37,158,611,275)
	n.empty=s.label("",57,226,572,89,27,White,true,1)
	n.empty.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	n.hint=s.label("",46,310,593,54,18,Silver,false,1)
	n.hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	s.rect(40,436,605,3,Line)
	n.progress=s.rect(40,436,1,3,Gold)
	n.signal=s.label("",33,448,617,38,18,Muted)

func _audience():
	s.page="audience"
	_header("programme")
	_screen()
	s.label("Programme",698,109,470,47,31,Ink,true)
	var msg="See the current presentation here. A staff card is required to run a show."
	if room=="keynote":msg="Choose your seat or follow the floor lights to a seating area."
	var lead=s.label(msg,699,167,463,84,21,Muted)
	lead.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if room=="keynote":
		s.button("equipment/tickets","Choose a seat",699,283,485,61,1,21)
		for i in 3:
			s.button("route/keynote/"+str([0,1,11][i]),["Stalls","Dress circle","Upper circle"][i],699,360+66*i,485,54)
		if purpose in Profiles.SPEAKERS:
			s.status("Read-only display. Ask the host for a staff card to run the show.")
		else:
			s.status("Select a destination to leave this screen and start the floor guide.")
	else:
		s.status("Read-only display. Ask the host for a staff card to present.")
		s.button("equipment/map","View house map",699,281,462,57,1)
	_update_picture()

func live():
	s.page="room"
	_header("go/Room",_tabs())
	_screen()
	s.button("go/Present","Choose file",32,488,211,50,1)
	s.button("cmd/sample","House slides",252,488,206,50)
	s.button("cmd/clear","End show",467,488,186,50)
	s.button("cmd/prev","Previous",32,547,160,49)
	s.button("cmd/blank","Blank",201,547,161,49)
	s.button("cmd/next","Next slide    →",371,547,282,49,6)
	s.rect(676,105,1,491,Line)
	s.cap("Timer",700,118,142,Muted)
	nodes.clock=s.label("00:00",846,106,126,48,30,Ink,true,2)
	s.button("stage/timer","Start",984,107,99,46,2,17)
	s.button("stage/reset","Reset",1092,107,92,46,0,17)
	s.rect(699,175,485,1,Line)
	s.cap("Room lights",700,193,243,Muted)
	nodes.level=s.label("",1021,188,163,33,20,Ink,true,2)
	s.rect(700,230,484,3,Line)
	nodes.gain=s.rect(700,230,1,3,Gold)
	for i in 4:
		s.button("cmd/"+["low","dim","brighter","full"][i],["Dim","Darker","Brighter","Full"][i],700+i*123,251,115,48,0,18)
	if room=="keynote":
		s.cap("Lighting scenes",700,319,277,Muted)
		nodes.cue=s.label("",948,314,236,33,17,Gold,true,2)
		for i in 5:
			s.button("cmd/cue:"+str(i),show.desk.CUES[i],700+i%2*246,351+53*int(i/2),238,46,0,18)
		s.button("cmd/focus:1","Follow lectern",946,457,238,46,2,18)
		s.cap("Curtains",700,511,280,Muted)
		for i in 2:
			s.button("cmd/front" if i==0 else "cmd/curtain","",700+i*246,546,238,46,1,18)
			s.rect(706+i*246,596,226,2,Line)
			nodes["curtain"+str(i)]=s.rect(706+i*246,596,1,2,Gold)
		_hint("←   →   Slides          C   Front curtain          V   Rear curtain          1–5   Lighting scenes")
	else:
		_extras()
	_update_live()

func _extras():
	if room=="cinema":
		s.cap("Source",700,338,382)
		nodes.source=s.label("",700,367,478,42,23,Ink,true)
		s.button("cinema/slides","Training slides",700,433,237,57,1)
		s.button("cinema/live","Live stage",946,433,238,57)
		var hint="Film controls are in the projection booth." if purpose=="lectern" else "Open Projector to manage local film playback."
		s.label(hint,700,505,481,70,17,Muted).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	elif room=="staffhub":
		s.cap("Training board",700,342,388)
		var patch=game.site.parts.staffhub.get_meta("comm_controller")
		nodes.source=s.label(patch.CLASSES[patch.page],700,376,481,61,24,Ink,true)
		s.button("local/advance","Next training topic",700,463,484,54,1)
	elif purpose not in Profiles.INSTRUMENTS:
		s.cap("Preparation",700,342,388)
		s.button("go/Write","Write",700,388,484,60,1)
		s.button("stage/notes","Take meeting notes" if purpose=="room" else "New presentation",700,457,484,60)
		if room=="assembly" and s.official:s.button("equipment/assembly","Wall images",700,526,484,60)
	elif room=="press":
		s.cap("Press briefing",700,334,483)
		s.label("Both side displays carry the same image. Use Blank to pause the picture during questions.",700,367,460,125,22,Ink).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	else:
		s.cap("Projection",700,340,377)
		var instructions="End show to retract the screen and uncover the wall." if room in ["foundation","council","sanctum","ceremony"] else "Use Blank for a pause, or End show to restore the room display."
		s.label(instructions,700,377,463,96,23,Ink).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		s.label("Use a writing desk to prepare a presentation.",700,483,466,64,19,Muted).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_hint("←   →   Change slides       ·       Room controls affect everyone here.")

func _update_picture():
	var n=nodes
	var d=show.shows.get(room,{})
	var alert=show.notice and (room in show.SIGNS or show.notice.get("urgent",false))
	var frame=show.notice if alert else d
	var blank=d.get("blank",false)
	var count=int(d.get("count",0))
	n.caption.text=str(d.get("title","Ready for a talk" if s.page=="room" else "House programme"))
	n.counter.text="%02d / %02d"%[int(d.index)+1,count] if count else ""
	n.progress.visible=count>0
	if count:n.progress.size.x=605.*(int(d.index)+1)/count
	n.empty.text="No presentation selected" if s.page=="room" else "No presentation in progress"
	n.hint.text="Choose a filed presentation or try the House slides." if s.page=="room" else ""
	var texture=show.preview(room)
	var status="Room display ready"
	if frame:
		status="Showing   ·   "+s.P.title(room)
		n.empty.text="" if texture else str(frame.get("title",""))
		n.hint.text=""
	elif room=="cinema":
		var film=game.facilities.projector
		n.caption.text=film.title
		blank=film.source==film.BLANK
		texture=film._feed
		status=film.status
		n.empty.text=film.title if not texture else ""
		n.hint.text=""
	if blank and not alert:
		status="Picture paused"
		n.empty.text="Screen blank"
		n.hint.text="Resume to restore the picture." if s.page=="room" else ""
		texture=null
	elif room=="keynote":
		var desk=show.desk
		if desk.current_cue==4:status="Blackout"
		elif minf(desk.main_curtain_position,desk.curtain_position)<.99:status="Behind curtain"
	if alert:
		status="House broadcast in progress"
		n.caption.text=frame.get("label","Announcement")
		n.counter.text=""
	n.signal.text=status
	n.signal.add_theme_color_override("font_color",Alert if alert else Muted)
	n.plate.texture=texture
	n.plate.visible=texture!=null
	if s.buttons.has("cmd/blank"):s.buttons["cmd/blank"].text="Resume" if blank else "Blank"
	if s.buttons.has("cmd/clear"):
		s.buttons["cmd/clear"].disabled=d.is_empty()
		for command in ["cmd/prev","cmd/next","cmd/blank"]:
			s.buttons[command].disabled=d.is_empty() and room!="cinema"

func _update_live():
	_update_picture()
	var n=nodes
	var time=int((elapsed+Time.get_ticks_msec()-clock if clock>0 else elapsed)/1000)
	n.clock.text="%02d:%02d"%[int(time/60),time%60]
	s.buttons["stage/timer"].text="Pause" if clock>0 else ("Resume" if elapsed else "Start")
	var room_gain=float(game.site.power.get(room,1.))
	n.level.text="%d%%"%roundi(room_gain*100)
	n.gain.size.x=clampf(room_gain*484.,.1,484.)
	if room=="keynote":
		var desk=show.desk
		n.cue.text="Custom" if desk.customized else desk.CUES[desk.current_cue]
		for i in 5:s.select_button("cmd/cue:"+str(i),not desk.customized and desk.current_cue==i)
		s.select_button("cmd/focus:1",desk.current_focus==1)
		for i in 2:
			var open=desk.main_curtain_open if i==0 else desk.curtain_open
			n["curtain"+str(i)].size.x=226.*(desk.main_curtain_position if i==0 else desk.curtain_position)
			s.buttons["cmd/front" if i==0 else "cmd/curtain"].text=("Close" if open else "Open")+(" front curtain" if i==0 else " rear curtain")
	elif room=="cinema":n.source.text=game.facilities.projector.title
	elif room=="staffhub":
		var patch=game.site.parts.staffhub.get_meta("comm_controller")
		n.source.text=patch.CLASSES[patch.page]


func _ring(x,y,r,tint):
	var ring=s.boxed(x,y,r*2,r*2,Color.TRANSPARENT,r)
	var outline=s._style(Color.TRANSPARENT,tint,r)
	outline.set_border_width_all(2)
	ring.add_theme_stylebox_override("panel",outline)
	return ring


func _position():
	s.page="placement"
	_header("stage/position",_tabs())
	var travel=show.desk.travel
	selected_x=travel.target_x
	selected_depth=travel.depth
	selecting_mark=false
	s.label("Lectern position",32,102,353,43,30,Ink,true)
	s.boxed(443,118,13,13,Gold,7)
	s.label("Current",467,109,82,31,18,Muted)
	_ring(563,117,8,Gold)
	s.label("Target",590,109,72,31,18,Muted)
	s.boxed(32,164,631,421,Dark,8)
	# The stops form a diagram. The small brass marker shows the actual cart.
	s.cap("Back wall",284,181,195,Silver)
	s.rect(64,212,567,1,Slate)
	for i in 3:
		for j in 3:
			s.button("stage/mark/"+str(i*3+j),Track.ROWS[i]+" "+["left","centre","right"][j],79+184*j,244+93*i,169,54,4,18)
	s.rect(64,395,567,1,Color("977f5a"))
	s.rect(64,509,567,1,Slate)
	s.cap("Audience",288,529,229,Silver)
	nodes.ring=_ring(0,0,12,Brass)
	nodes.marker=s.boxed(0,0,14,14,Brass,7)
	s.cap("Carriage",697,112,139,Muted)
	nodes.state=s.label("",838,109,346,31,20,Ink,true,2)
	nodes.position=s.label("",696,158,488,42,25,Ink,true)
	s.rect(697,218,487,1,Line)
	s.cap("Destination",697,238,301,Muted)
	s.button("stage/home","Home",1068,229,116,40,2,17)
	nodes.target=s.label("",696,278,488,52,29,Ink,true)
	s.button("stage/left","←   0.5 m left",697,345,239,52)
	s.button("stage/right","0.5 m right   →",945,345,239,52)
	s.button("stage/move","Move lectern",697,408,487,60,1,21)
	s.button("cmd/hold","Hold",697,477,239,50)
	s.button("cmd/resume","Resume",945,477,239,50)
	s.button("cmd/focus:1","Follow with spotlight",697,536,487,48,2)
	_hint("Audience view    ·    Choose a mark, adjust with ← or →, then move the lectern and step clear.")
	_update_position()

func _update_position():
	var deck=show.desk
	var p=deck.travel
	# Another console can send the carriage while this one stays open.
	# Follow the shared destination unless the speaker is composing a move.
	if not selecting_mark or (selected_x==p.target_x and selected_depth==p.depth):
		selected_x=p.target_x
		selected_depth=p.depth
		selecting_mark=false
	var shown=deck.staging_index==1
	nodes.position.text=Track.side(roundi(p.point.x*1000.)) if shown else deck.STAGINGS[deck.staging_index]
	nodes.state.text=p.status() if shown else "Off stage"
	nodes.state.add_theme_color_override("font_color",Alert if p.state in [Track.State.OCCUPIED,Track.State.HOLD] else Green)
	nodes.target.text=Track.ROWS[selected_depth]+"   ·   "+Track.side(selected_x)
	nodes.ring.position=Vector2(335.+float(selected_x)*184./Track.HOME_X,217.+selected_depth*93.)
	nodes.marker.visible=shown
	if shown:
		var y=p.point.y
		var depth=clampf(inverse_lerp(Track.DEPTHS[0],Track.DEPTHS[1],y),0.,1.)+clampf(inverse_lerp(Track.DEPTHS[1],Track.DEPTHS[2],y),0.,1.)
		nodes.marker.position=Vector2(340.+p.point.x*184./Track.HOME.x,222.+depth*93.)
		if p.state==Track.State.DOCKED:nodes.position.text=Track.ROWS[p.depth]+"   ·   "+Track.side(p.target_x)
	for i in 9:
		s.select_button("stage/mark/"+str(i),selected_x==Track.MARKS[i%3] and selected_depth==int(i/3))
	s.buttons["stage/move"].disabled=shown and selected_x==p.target_x and selected_depth==p.depth
	s.buttons["stage/move"].text="Move lectern" if shown else "Bring out lectern"
	s.buttons["stage/left"].disabled=selected_x<=-Track.LIMIT
	s.buttons["stage/right"].disabled=selected_x>=Track.LIMIT
	s.buttons["cmd/hold"].disabled=not shown or p.state in [Track.State.DOCKED,Track.State.HOLD]
	s.buttons["cmd/resume"].disabled=not shown or p.state!=Track.State.HOLD
	s.select_button("cmd/focus:1",deck.current_focus==1)

func _cameras():
	s.page="cameras"
	_header("stage/cameras",_tabs())
	game.services.broadcast.preview_desk=true
	s.label("Stage relay",32,101,530,46,30,Ink,true)
	s.boxed(32,160,760,425,Dark,7)
	nodes.wait=s.label("Connecting to stage…",53,326,721,66,24,White,true,1)
	nodes.plate=_image(37,164,750,417)
	nodes.source=s.label("",510,109,281,33,20,Gold,true,2)
	s.cap("Camera",824,111,360,Muted)
	for i in game.services.broadcast.NAMES.size():
		var solo=i==4
		s.button("cmd/camera:"+str(i),game.services.broadcast.NAMES[i],824+i%2*184,160+int(i/2)*67,360 if solo else 176,57)
	s.rect(824,385,360,1,Line)
	s.cap("Spotlight",824,407,360,Muted)
	for i in show.desk.FOCUS.size():
		s.button("cmd/focus:"+str(i),show.desk.FOCUS[i],824+i%2*184,462+int(i/2)*67,176,57)
	_hint("Camera changes go live to the foyer, wings and any screen relaying the stage.")
	_update_camera()

func _update_camera():
	var cam=game.services.broadcast
	if cam.output:
		nodes.plate.texture=cam.output.get_texture()
		nodes.wait.hide()
	nodes.source.text="On air   ·   "+cam.NAMES[cam.mode]
	for i in cam.NAMES.size():s.select_button("cmd/camera:"+str(i),cam.mode==i)
	for i in show.desk.FOCUS.size():s.select_button("cmd/focus:"+str(i),show.desk.current_focus==i)

func _film():
	s.page="projector"
	_header("stage/film",_tabs())
	_screen()
	s.button("cinema/slides","Training slides",32,496,201,55)
	s.button("cinema/live","Live stage",242,496,201,55)
	s.button("cinema/blank","Blank",452,496,201,55)
	s.rect(676,109,1,461,Line)
	s.label("Local film",699,103,342,46,28,Ink,true)
	nodes.time=s.label("",1013,108,171,41,24,Ink,true,2)
	if game.visitors.mode=="client":
		s.label("The host loads and plays films locally. Slides and the stage relay are shared with visitors.",699,167,481,153,22,Muted).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	else:
		nodes.file=s.label("",699,166,477,49,20,Muted)
		s.button("stage/openfilm","Open film…",699,226,485,55,1)
		for i in 3:s.button("cinema/"+["play","pause","stop"][i],["Play","Pause","Stop"][i],699+164*i,290,157,51)
		for i in 2:
			var channel=["volume","bright"][i]
			nodes[channel]=s.label("",699,403+81*i,282,50,22,Ink,true)
			s.button("cinema/"+channel+"-","−",995,403+81*i,91,52)
			s.button("cinema/"+channel+"+","+",1093,403+81*i,91,52)
	_hint("Select Show for filed presentations and room lighting.")
	_update_film()

func _update_film():
	_update_picture()
	var film=game.facilities.projector
	nodes.time.text=film.timecode
	for source in ["slides","live","blank"]:s.select_button("cinema/"+source,film.source==source and not show.shows.has(room))
	s.buttons["cinema/blank"].text="Resume" if film.source==film.BLANK and not show.shows.has(room) else "Blank"
	if not nodes.has("file"):return
	nodes.file.text=film.filename if film.filename!="" else "Ogg Theora   ·   .ogv"
	nodes.volume.text="Volume   ·   %d%%"%roundi(film.volume*100)
	nodes.bright.text="Brightness   ·   %d%%"%roundi(film.brightness*100)
	s.buttons["cinema/play"].disabled=film.filename=="" or (film.playing and not film.paused)
	s.buttons["cinema/stop"].disabled=film.source!=film.FILM
	s.buttons["cinema/pause"].disabled=film.source!=film.FILM or not (film.playing or film.paused)
	s.buttons["cinema/pause"].text="Resume" if film.paused else "Pause"

func files(same=false):
	s.page="list"
	_header("",_tabs())
	if not same:
		s.query=""
		s.cursor=0
	s.tab="Present"
	s.label("Choose a presentation",32,102,470,55,31,Ink,true)
	s.search=s.line_edit("search",s.query,"Title, speaker or reference",539,104,514,51,100,20)
	s.search.text_submitted.connect(func(_v):s._refresh(true))
	s.search.text_changed.connect(func(value):s.query=value;s._search_in=.31)
	s.button("search","Search",1063,104,121,51,1)
	s.status("Retrieving filed House and Public documents…")
	s._refresh()

func render_rows(data):
	s._clear_rows()
	var first=s.panel.get_child_count()
	s.rows=data.list
	s.cursor=int(data.offset)
	var total=int(data.total)
	if s.rows:
		s.cap("Filed title",52,179,430,Muted)
		s.cap("Author",526,179,238,Muted)
		s.cap("Reference",813,179,175,Muted)
		s.cap("Audience",1015,179,160,Muted)
		for i in s.rows.size():
			var row=s.rows[i]
			var y=216+54*i
			s.button("row/"+str(i),"",32,y,1152,50,7)
			s.label(row.title,52,y,449,49,22,Ink,true)
			s.label(row.name,526,y,262,49,20,Muted)
			s.label(row.ref,813,y,180,49,19,Muted)
			s.label(row.access,1015,y,109,49,19,Gold,true)
			s.label("›",1140,y-1,34,48,30,Ink)
		if s.cursor>0:s.button("prevpage","Previous",902,624,135,44)
		if s.cursor+s.rows.size()<total:s.button("nextpage","Next",1046,624,138,44)
		s.bar.size.x=859
		s.status("%d–%d of %d     ·     Select a file to preview in private."%[s.cursor+1,s.cursor+s.rows.size(),total])
	else:
		s.boxed(32,202,1152,340,White)
		s.label("No matching files" if s.query!="" else "No presentations filed yet",62,263,1092,57,32,Ink,true,1)
		s.label("Try another title or author." if s.query!="" else "At a writing desk, file a document for the House or Public audience.",62,325,1092,47,22,Muted,false,1)
		s.button("cmd/sample","Show House slides",462,405,292,59,1,21)
		s.status("The room display is unchanged until you start a show.")
	s._mark_rows(first)

func review(doc):
	s.page="preview"
	s.record=doc
	_header("",_tabs())
	pages=show.paginate(doc.body)
	index=0
	var card=show.Card.new()
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	s._put(card,32,115,1152,648)
	card.scale=Vector2.ONE*.625
	nodes.slide=card
	s.button("stage/prev","Previous",32,538,211,54)
	nodes.number=s.label("",257,538,270,54,22,Ink,true,1)
	s.button("stage/next","Next",541,538,211,54)
	s.cap("Private preview",786,126,390,Gold)
	var title=s.label(doc.title,785,160,399,162,27,Ink,true)
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for px in [25,23,21,19]:
		if title.get_line_count()<=title.get_visible_line_count():break
		title.add_theme_font_size_override("font_size",px)
	s.label(doc.ref+"   ·   v"+str(int(doc.revision)),786,324,398,38,20,Muted)
	s.label(doc.name,786,362,398,66,20,Muted).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	s.button("present","Start here",786,467,398,61,1,22)
	s.button("stage/back","Back to files",786,538,398,54)
	_slide()

func _slide():
	var count=pages.size()
	s.buttons["stage/prev"].disabled=index==0
	s.buttons["stage/next"].disabled=index>=count-1
	s.buttons.present.disabled=count==0
	s._confirm=""
	s.buttons.present.text="Start from slide %d…"%(index+1)
	nodes.number.text="Slide %d of %d"%[index+1,count] if count else "Empty file"
	nodes.slide.update({"label":show._name(room),"title":s.record.title,"body":pages[index] if count else "","page":"%02d   /   %02d"%[index+1,count]})
	s.status("←   →   Preview slides     ·     Only you can see this preview.")

func action(id:String)->bool:
	if not active:return false
	if id=="present":
		if s._confirm!="present":
			s._confirm="present"
			s.buttons.present.text="Show to everyone"
			s.status("Start on slide %d for everyone in the room? Press again to confirm."%(index+1),true)
		else:s._control("start",{"ref":s.record.ref,"revision":s.record.revision,"first":index})
		return true
	if not id.begins_with("stage/"):return false
	if id.get_slice("/",1) in ["mark","left","right","home"]:selecting_mark=true
	match id.get_slice("/",1):
		"desk":s.home()
		"notes":s._new("Document" if purpose=="room" else "Presentation")
		"timer":
			if clock>0:
				elapsed+=Time.get_ticks_msec()-clock
				clock=0
			else:clock=Time.get_ticks_msec()
		"reset":
			elapsed=0
			clock=0
		"position":_position()
		"home":
			selected_x=Track.HOME_X
			selected_depth=1
		"mark":
			var i=int(id.get_slice("/",2))
			selected_x=Track.MARKS[i%3]
			selected_depth=int(i/3)
		"left","right":selected_x=clampi(selected_x+(-500 if id.ends_with("left") else 500),-Track.LIMIT,Track.LIMIT)
		"move":s._control("mark:%d:%d"%[selected_x,selected_depth])
		"cameras":_cameras()
		"film":_film()
		"openfilm","full":
			var menu="cinema" if room=="cinema" else "theatre"
			s.station._release()
			game.ui.open(menu)
			if id=="stage/openfilm" and game.visitors.mode!="client":show.cinema("cinema/open")
			return true
		"prev","next":
			index=clampi(index+(-1 if id=="stage/prev" else 1),0,maxi(0,pages.size()-1))
			_slide()
		"back":files(true)
	tick(1.)
	return true

func tick(dt):
	if not active:return
	interval-=dt
	if interval>0.:return
	interval=.08
	match s.page:
		"room":_update_live()
		"audience":_update_picture()
		"placement":_update_position()
		"cameras":_update_camera()
		"projector":_update_film()
