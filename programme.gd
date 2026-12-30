extends Node
## A presenter controls a real room. Send only its current public page.
## The host retains drafts, inactive pages, originals and file paths.
const P=preload("res://plan.gd")
const Slides=preload("res://rooms/projection.gd")
const Card=preload("res://interface/notice_screen.gd")
const SIGNS=["reception","gardens","library","waiting2","information","commons","dispatch","westdesk","eastdesk","visiting","readyroom","lounge","tea","bookshop"]
const PRESENTERS=["class","class1","class2","training","press","meeting1","meeting2","cinema","foundation","keynote","assembly","board","council","ceremony","sanctum","commons","staffhub","operations","oio","international","analysis","office","visiting"]
const TOPICS=["staffhub","international"]
const MAPS=["atlas","oio"]
const MEDIA=["wall","panorama","cinema","projection"]
const QUICK=["cue","focus","front","curtain","mix","velvet","gel","layout","apron","mark","hold","resume","camera","slide","resetshow"]
var h
var net
var info
var desk
var notice={}
var shows={}
var _decks={}
var _cards={}
var _users={}
var _prior={}
var _last_lights={}
var _interval=0.
var _expires=0.
var _restoring=false
var _image={}
var _image_queue={}
var _image_id=0
var _receiving={}
var _external
var _offline={}
var _label:Label

func attach(game):
	name="House programme"
	h=game
	net=h.visitors
	info=h.information
	desk=h.site.parts.keynote.get_meta("theatre")
	desk.travel.obstructed=_track_occupied
	# Deployable lecture screens leave the permanent crest visible when idle.
	_screen("foundation",Vector3(0,5.15,8.48),PI,Vector2(8.96,5.04))
	_screen("council",Vector3(0,3.14,-6.53),0.,Vector2(4.41,2.48))
	_screen("ceremony",Vector3(0,3.68,-6.46),0.,Vector2(5.61,3.16))
	_screen("sanctum",Vector3(0,3.21,-4.12),0.,Vector2(4.44,2.50))
	_label=Label.new()
	_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size",19)
	_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_label.hide()
	var banner=CanvasLayer.new()
	banner.layer=12
	add_child(banner)
	banner.add_child(_label)
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.offset_left=-486
	_label.offset_right=486
	_label.offset_top=14
	_label.offset_bottom=71
	net.peer_ready.connect(_introduce)
	net.peer_left.connect(func(id):_image_queue.erase(id))
	net.session_changed.connect(_change)
	net.message.connect(_message)

func _screen(room,p,yaw,dim):
	if not h.site.parts.has(room):return
	var id=room+"/projection/01"
	var anchor=Marker3D.new()
	h.site.parts[room].add_child(anchor)
	anchor.position=p
	anchor.rotation.y=yaw
	anchor.name="Deployable projection"
	anchor.set_meta("category","projection")
	anchor.set_meta("endpoint",id)
	anchor.set_meta("room_id",room)
	anchor.set_meta("face_size",dim)
	anchor.add_to_group("oam_displays")
	info._index(id,anchor)

func _change():
	_last_lights.clear()
	_image_queue.clear()
	_receiving.clear()
	if net.mode=="client":
		_offline={"topics":_topics(),"power":h.site.power.duplicate(),"global":h.site.global_power,"auto":h.site.automatic,"temp":h.get_meta("temperature"),"shows":shows.duplicate(true),"notice":notice,"expiry":_expires,"external":_external}
		_external=null
		shows.clear()
		_notice({})
		_refresh_all()
	elif _offline:
		_restore_topics(_offline.topics)
		h.site.power=_offline.power
		h.site.global_power=_offline.global
		h.site.automatic=_offline.auto
		h.set_meta("temperature",_offline.temp)
		_external=_offline.external
		shows=_offline.shows
		_notice(_offline.notice)
		_expires=_offline.expiry
		_offline={}
		_refresh_all()
		h.lights_tick=0.

func _introduce(peer):
	_send(peer,{"type":"lights","settings":_settings()})
	if notice:_send(peer,{"type":"notice","page":notice})
	for room in shows:
		_send(peer,{"type":"page","room":room,"page":shows[room]})
	if _external and shows.get("keynote",{}).get("photo",false):_queue_image(peer)
	var proj=h.facilities.projector
	if proj.source!=Slides.FILM:_send(peer,{"type":"cinema","index":proj.index,"source":proj.source})
	_send(peer,{"type":"control","id":"camera:"+str(h.services.broadcast.mode)})

func _send(peer,data):
	if net.mode=="host":net.send_event(peer,"programme",data)

func _topics():
	var out=h.facilities.marker_at.duplicate()
	for room in TOPICS:
		if h.site.parts.has(room) and h.site.parts[room].has_meta("comm_controller"):
			out[room]=h.site.parts[room].get_meta("comm_controller").page
	return out

func _restore_topics(data):
	if not data is Dictionary:return
	for room in MAPS:
		var index=data.get(room)
		var last=h.site.parts[room].get_meta("cities").size()-1
		if _number(index,-1,last) and int(index)==index and h.facilities.marker_at[room]!=int(index):
			h.facilities.set_city(room,int(index))
	for room in TOPICS:
		if not data.has(room) or not _number(data[room],0,2):continue
		if not h.site.parts.has(room) or not h.site.parts[room].has_meta("comm_controller"):continue
		var board=h.site.parts[room].get_meta("comm_controller")
		if board.page!=int(data[room]):
			board.page=int(data[room])
			board.refresh()

func _settings():
	return {"power":h.site.power.duplicate(),"global":h.site.global_power,"auto":h.site.automatic,"temp":h.get_meta("temperature"),"topics":_topics()}

func tick(dt):
	if net.mode=="host" and not _image_queue.is_empty():
		for id in _image_queue.keys():
			var queue=_image_queue[id]
			if queue:_send(id,queue.pop_front())
			if queue.is_empty():_image_queue.erase(id)
	_interval-=dt
	if _interval>0.:return
	_interval=.128
	if net.mode!="client" and _expires>0. and Time.get_ticks_msec()>_expires:
		_announce({})
	if net.mode!="host":return
	var current=_settings()
	if current!=_last_lights:
		_last_lights=current
		_send(0,{"type":"lights","settings":current})

func _message(sender,channel,data):
	if channel!="programme":return
	if net.mode=="host":
		if net.role(sender) not in ["Staff","Watch","Director"]:return
		if not data.get("id") is String:return
		var p=position_for(sender)
		if not p.is_finite():return
		var room=h.site.plan.location(p)
		if data.id=="advance:"+room and room in TOPICS+MAPS:
			if net.role(sender)=="Staff" and h.P.private(room) and room not in h.motion.STAFF_AREAS:return
			var equipment=h.site.parts[room]
			var feet=equipment.to_local(p)
			if room in MAPS:
				if feet.distance_to(equipment.get_meta("briefing"))<2.5:
					var index=posmod(h.facilities.marker_at[room]+1,equipment.get_meta("cities").size())
					h.facilities.set_city(room,index)
			else:
				var points=equipment.get_meta("comm_positions",[]).duplicate()
				points.append(equipment.get_meta("comm_button"))
				for point in points:
					if feet.distance_to(point)<1.81:
						equipment.get_meta("comm_controller").advance()
						break
			return
		if room=="keynote" and (h.services.locate(room,p)=="theatre" or net.role(sender) in ["Watch","Director"]):
			_command(data.id,sender)
		elif room=="cinema" and data.id in ["cinema/prev","cinema/next","cinema/blank","cinema/slides","cinema/live","cinema/dim","cinema/light-","cinema/light+"]:
			cinema(data.id)
		return
	if net.mode!="client" or sender!=1:return
	match data.get("type"):
		"lights":
			var s=data.get("settings")
			if not s is Dictionary or not s.get("power") is Dictionary:return
			if not s.get("auto") is bool or not _number(s.get("global"),0.,1.45) or not _number(s.get("temp"),16.,28.):return
			var values={}
			for room in s.power:
				if room is String and _number(s.power[room],0.,1.45):values[room]=float(s.power[room])
			h.site.power=values
			h.site.global_power=float(s.global)
			h.site.automatic=s.auto
			_restore_topics(s.get("topics",{}))
			h.set_meta("temperature",float(s.temp))
			h.lights_tick=0.
		"page":
			var room=data.get("room")
			var page=data.get("page")
			if room not in PRESENTERS or not _valid(page):return
			if page:shows[room]=page
			else:shows.erase(room)
			_refresh(room)
		"notice":
			if _valid(data.get("page")):_notice(data.page)
		"control":
			var id=data.get("id")
			if id is String and id.begins_with("camera:") and int(id.get_slice(":",1)) in range(h.services.broadcast.NAMES.size()):
				h.services.broadcast.select(int(id.get_slice(":",1)))
		"image":_receive_photo(data)
		"cinema":
			if _number(data.get("index"),0,Slides.TITLES.size()-1) and data.get("source") in [Slides.LIVE,Slides.BLANK,Slides.SLIDES]:
				var projector=h.facilities.projector
				projector.index=int(data.index)
				projector._select(data.source)
				projector._sync(projector.room.is_visible_in_tree())

static func _number(f,lo,hi):
	return (f is float or f is int) and is_finite(float(f)) and f>=lo and f<=hi

static func _valid(v):
	if not v is Dictionary:return false
	if v.is_empty():return true
	for key in ["title","body","label","page"]:
		if not v.get(key,"") is String or v.get(key,"").length()>1200:return false
	for key in ["photo","blank","urgent"]:
		if v.has(key) and not v[key] is bool:return false
	for key in ["count","index"]:
		if v.has(key) and not _number(v[key],0,999):return false
	return true

func position_for(id):
	if id==1:return h.player.resting if h.player.seated else h.player.global_position
	if not net.people.has(id):return Vector3.INF
	var pose=net.people[id].last
	if pose.size()<3:return Vector3.INF
	return Vector3(pose[0],pose[1],pose[2])

func _name(room):
	return P.title(room) if room!="keynote" else "Keynote hall"

func _targets(room):
	var keys=[]
	for key in info.list_screens(room):
		if key.get_slice("/",1) in MEDIA:keys.append(key)
	return keys

# Only publish one texture per room and aspect. The nine tall assembly
# panels share a portrait layout. Most wall screens share a 16:9 format.
static func _resolution(dim:Vector2) -> Vector2i:
	var aspect=dim.x/maxf(.01,dim.y)
	if aspect<.9:return Vector2i(648,1152)
	if absf(aspect-16./9.)<.045:return Vector2i(1152,648)
	if aspect>3.15:return Vector2i(1920,roundi(1920./aspect))
	return Vector2i(roundi(aspect*648),648)

func _draw_page(channel,page,resolution):
	if not page:return null
	if page.get("photo",false) and not page.get("blank",false):return _external
	channel+="/"+str(resolution.x)+"x"+str(resolution.y)
	if DisplayServer.get_name()=="headless" and not _cards.has(channel):
		var stub=PlaceholderTexture2D.new()
		stub.size=resolution
		return stub
	if not _cards.has(channel):
		var view=SubViewport.new()
		view.name="Publication"
		view.disable_3d=true
		view.size=resolution
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(view)
		var card=Card.new()
		view.add_child(card)
		card.size=Vector2(view.size)
		_cards[channel]=view
	var holder=_cards[channel]
	if holder.get_child(0).current!=page:
		holder.get_child(0).update(page)
		holder.render_target_update_mode=SubViewport.UPDATE_ONCE
	return holder.get_texture()

# Reuse the published image. Private previews live in a local control and
# never write to _cards, which are shared between all public screens.
func preview(room:String):
	var announced=notice and (room in SIGNS or notice.get("urgent",false))
	var page=notice if announced else shows.get(room,{})
	if not page or page.get("blank",false):return null
	for key in _targets(room):
		if _users.has(key):
			return _draw_page("notice" if announced else room,page,_resolution(info.screens[key].get_meta("face_size")))
	return null

func use_projection_idle(key):
	if _users.has(key):
		info.publish(key,null)
		_users.erase(key)
		_prior.erase(key)

func _refresh(room):
	var page=shows.get(room,{})
	var announced=notice and (room in SIGNS or notice.get("urgent",false))
	var content=notice if announced else page
	for key in _targets(room):
		if key.get_slice("/",1)=="projection" and not page and not announced:use_projection_idle(key);continue
		var use=not page.is_empty() or announced
		if use:
			var a=info.screens[key]
			var tex=_draw_page("notice" if announced else room,content,_resolution(a.get_meta("face_size")))
			if not _users.has(key):
				if a.has_meta("surface") and a.get_meta("surface").get_shader_parameter("show_feed"):_prior[key]=a.get_meta("surface").get_shader_parameter("feed")
				elif a.has_node("Feed"):_prior[key]=a.get_node("Feed").material_override.albedo_texture
				_users[key]=true
			if room=="cinema":h.facilities.projector.override_texture=tex
			else:info.publish(key,tex)
		elif _users.has(key):
			if room=="cinema":h.facilities.projector.override_texture=null
			else:info.publish(key,_prior.get(key))
			_users.erase(key)
			_prior.erase(key)

func _refresh_all():
	var rooms={}
	for key in info.screens:
		if key.get_slice("/",1) in MEDIA:rooms[key.get_slice("/",0)]=true
	for room in rooms:_refresh(room)

func _notice(page):
	notice=page
	_label.visible=not notice.is_empty() and notice.get("urgent",false)
	if _label.visible:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("941f19")
		style.set_corner_radius_all(7)
		style.set_content_margin_all(12)
		_label.add_theme_stylebox_override("normal",style)
		_label.text="EMERGENCY     /     "+str(page.get("body",""))
	elif notice and h.ui:h.ui.alert("House notice   ·   See the public screens",3.)
	_refresh_all()

func _announce(page):
	_expires=Time.get_ticks_msec()+300000. if page and not page.get("urgent",false) else 0.
	_notice(page)
	_send(0,{"type":"notice","page":page})

func _publish(room,page):
	if page:shows[room]=page
	else:
		shows.erase(room)
		_decks.erase(room)
		if room=="keynote":
			_image.clear()
			_external=null
			_image_queue.clear()
	_refresh(room)
	_send(0,{"type":"page","room":room,"page":page})

func _show_page(room,index):
	var deck=_decks[room]
	var i=posmod(index,deck.pages.size())
	var page={"title":deck.title,"label":_name(room),"body":deck.pages[i],"page":"%02d   /   %02d"%[i+1,deck.pages.size()],"count":deck.pages.size(),"index":i}
	_publish(room,page)

static func paginate(body:String) -> Array:
	var pages=[]
	for piece in body.replace("\r","").split("\n---\n"):
		var remaining=piece.strip_edges()
		while remaining!="":
			var end=mini(remaining.length(),335)
			var lines=remaining.left(end).split("\n")
			if lines.size()>6:end="\n".join(lines.slice(0,6)).length()
			if end<remaining.length() and remaining[end]!="\n":
				var trailing=remaining.left(end).rfind(" ")
				if trailing>int(end*.64):end=trailing
			pages.append(remaining.left(maxi(1,end)).strip_edges())
			remaining=remaining.substr(maxi(1,end)).strip_edges()
	return pages

func _sample(room):
	var pages=[]
	for i in Slides.TITLES.size():pages.append(Slides.TITLES[i]+"\n\n"+" ".join(Slides.LESSONS[i]))
	_decks[room]={"title":"Welcome to OAM House","pages":pages}
	_show_page(room,0)

func _track_occupied(start:Vector2,finish:Vector2)->bool:
	# Check the swept distance, not just its target. Step off the lectern
	# to let it travel. Anyone crossing its path holds it until clear.
	if desk.staging_index!=1:return false
	for id in [1]+(net.people.keys() if net.mode=="host" else []):
		var p=position_for(id)
		if not p.is_finite():continue
		var at=h.site.parts.keynote.to_local(p)
		if at.y<.2 or at.y>3.6 or absf(at.x)>12. or at.z< -36.8 or at.z> -25.:continue
		var feet=Vector2(at.x,at.z)
		var nearest=Geometry2D.get_closest_point_to_segment(feet,start,finish)
		if absf(feet.x-nearest.x)<1.13 and absf(feet.y-nearest.y)<1.02:return true
	return false

func _clear_for_layout():
	for id in [1]+(net.people.keys() if net.mode=="host" else []):
		var p=position_for(id)
		if not p.is_finite():continue
		var at=h.site.parts.keynote.to_local(p)
		if absf(at.x)<23.4 and at.z< -23.3 and at.z> -42.:return false
	return true

func _command(id,sender=1):
	var token=id.get_slice(":",0)
	var value=id.get_slice(":",1) if ":" in id else ""
	if token not in QUICK or not value.is_empty() and not value.is_valid_int():return false
	var n=int(value)
	match token:
		"front":desk.set_main_curtain(not desk.main_curtain_open)
		"curtain":desk.set_curtain(not desk.curtain_open)
		"cue":
			if n not in range(desk.CUES.size()):return false
			desk.set_scene(n)
		"focus":
			if n not in range(desk.FOCUS.size()):return false
			desk.set_focus(n)
		"mix":
			if n not in range(4) or not id.get_slice(":",2).is_valid_int():return false
			desk.set_fader(n,clampf(int(id.get_slice(":",2))/10000.,0.,1.32))
		"camera":
			if n not in range(h.services.broadcast.NAMES.size()):return false
			h.services.broadcast.select(n)
			_send(0,{"type":"control","id":id})
		"velvet":
			if n not in range(desk.VELVETS.size()):return false
			desk.set_velvet(n)
		"gel":
			if n not in range(desk.GELS.size()):return false
			desk.set_gel(n)
		"mark":
			if id.get_slice_count(":")!=3 or not value.is_valid_int() or not id.get_slice(":",2).is_valid_int():return false
			var row=int(id.get_slice(":",2))
			if not desk.Track.valid(n,row):return false
			if desk.staging_index!=1:
				if not _clear_for_layout():return false
				desk.set_staging(1)
			desk.travel.aim(n,row)
		"hold":desk.travel.hold()
		"resume":desk.travel.resume()
		"layout","apron":
			if not _clear_for_layout():return false
			if token=="apron":
				var advance=desk.staging_index!=1 or not desk.apron_forward
				desk.set_staging(1)
				desk.set_apron(advance)
			elif n in range(desk.STAGINGS.size()):desk.set_staging(n)
			else:return false
		"slide":
			if n not in [-1,1]:return false
			_advance("keynote",n)
		"resetshow":
			h.services.slides.clear()
			h.services.slide=0
			_publish("keynote",{})
		_:return false
	h.lights_tick=0.
	return true

func _advance(room,step):
	if room=="keynote" and shows.get(room,{}).get("photo",false) and h.services.slides:
		h.services.slide=posmod(h.services.slide+step,h.services.slides.size())
		use_image()
	elif _decks.has(room):_show_page(room,int(shows[room].index)+step)
	elif room=="cinema":cinema("cinema/next" if step>0 else "cinema/prev")
	else:_sample(room)

func cinema(id):
	if id in ["cinema/slides","cinema/prev","cinema/next","cinema/blank","cinema/live"]:_publish("cinema",{})
	var result=h.facilities.projector.action(id)
	var proj=h.facilities.projector
	if proj.source!=Slides.FILM:_send(0,{"type":"cinema","index":proj.index,"source":proj.source})
	return result

func route_panel(id:String):
	if h.ui.page=="cinema" and id.begins_with("cinema/"):
		if net.mode=="client":
			if net.role() not in ["Staff","Watch","Director"]:h.ui.alert("Staff access required")
			elif id in ["cinema/prev","cinema/next","cinema/slides","cinema/live","cinema/dim","cinema/blank","cinema/light-","cinema/light+"]:net.send_event(1,"programme",{"id":id})
			else:h.ui.alert("Local films are operated by the host")
		else:
			var note=cinema(id)
			if note!="":h.ui.alert(note)
		return true
	if h.ui.page!="theatre":return false
	var token=id.get_slice(":",0)
	if token in ["layout","apron","recall"] and net.mode!="client" and not _clear_for_layout():
		h.ui.alert("Clear the stage before moving scenery")
		return true
	if token in ["media","recall","store"] and net.mode=="client":
		h.ui.alert("The host manages media and saved setups")
		return true
	if token not in QUICK or (token=="mix" and id.get_slice_count(":")<3):return false
	if net.mode=="client":
		if net.role() in ["Staff","Watch","Director"]:net.send_event(1,"programme",{"id":id})
		else:h.ui.alert("Staff access required")
		return true
	if token in ["camera","slide","resetshow","mark","hold","resume"]:
		if not _command(id):h.ui.alert("Clear the stage to bring out the lectern")
		return true
	return false

func control(user,packet,archive):
	var room=user.room
	var op=packet.get("command")
	if op in ["notice","emergency","dismiss"]:
		if not user.official:return archive.fail("Watch access required.")
		if op=="dismiss":_announce({})
		else:
			var body=packet.get("text")
			if not body is String or body.length()>180 or body.strip_edges()=="":return archive.fail("Enter up to 180 characters.")
			var urgent=op=="emergency"
			_announce({"label":"Emergency" if urgent else "House notice","title":"Attention" if urgent else "Notice","body":body.strip_edges(),"urgent":urgent})
		return {"ok":true,"message":"Screens updated"}
	if not user.staff:return archive.fail("Ask the host for staff access.")
	if op=="city" and room in MAPS:
		var index=packet.get("number")
		var last=h.site.parts[room].get_meta("cities").size()-1
		if not _number(index,-1,last) or int(index)!=index:return archive.fail("Choose a city.")
		h.facilities.set_city(room,int(index))
		return {"ok":true,"message":"Marker cleared" if index<0 else "Marker moved on the shared table. Your briefing stays private until you file it."}
	if op=="topic" and room in TOPICS:
		var target=packet.get("number")
		if not _number(target,0,2) or int(target)!=target:return archive.fail("Choose a channel.")
		var board=h.site.parts[room].get_meta("comm_controller")
		board.page=int(target)
		board.refresh()
		return {"ok":true,"message":("Link    ·    "+board.CHANNELS[board.page]) if board.international else ("Lesson    ·    "+board.CLASSES[board.page])}
	if op in ["brighter","dim","full","low"]:
		var value=h.site.power.get(room,1.)
		match op:
			"full":value=1.
			"low":value=.18
			_:value=clampf(value+(.15 if op=="brighter" else -.15),.06,1.45)
		h.site.power[room]=value
		h.lights_tick=0.
		return {"ok":true,"message":"Lighting   ·   %d%%"%roundi(value*100)}
	if room not in PRESENTERS:return archive.fail("There is no presentation screen here.")
	if op=="start":
		var record=archive.perform(user,{"op":"get","ref":packet.get("ref")})
		if not record.ok or not record.record.can_show or int(record.record.revision)!=packet.get("revision"):return archive.fail("Choose the latest filed House or Public document.")
		var pages=paginate(record.record.body)
		if not pages:return archive.fail("This document has no pages.")
		var first=packet.get("first",0)
		if not _number(first,0,pages.size()-1) or int(first)!=first:return archive.fail("Choose an opening slide.")
		_decks[room]={"title":record.record.title,"pages":pages}
		_show_page(room,int(first))
	elif op=="sample":_sample(room)
	elif op=="clear":_publish(room,{})
	elif op in ["prev","next","blank"] and room!="cinema" and not shows.has(room):return archive.fail("Start a presentation first.")
	elif op=="next" or op=="prev":_advance(room,1 if op=="next" else -1)
	elif op=="blank":
		if not shows.has(room) and room=="cinema":cinema("cinema/blank")
		else:
			var page=shows[room].duplicate()
			page.blank=not page.get("blank",false)
			_publish(room,page)
	elif room=="keynote" and op is String and op.get_slice(":",0) in ["mark","hold","resume"]:
		if not _command(op):return archive.fail("Clear the stage to bring out the lectern.")
		return {"ok":true,"message":"Lectern on hold" if op=="hold" else "Move queued. Step away to clear the carriage."}
	elif room=="keynote" and op is String and op.get_slice(":",0) in ["front","curtain","focus","cue","camera"] and _command(op):pass
	else:return archive.fail("Control unavailable here.")
	return {"ok":true,"message":"Room updated"}

func use_image():
	var service=h.services
	if not service.slides:return
	_external=service.slides[service.slide][1]
	_decks.erase("keynote")
	_image.clear()
	_image_id+=1
	_publish("keynote",{"photo":true,"title":"Imported slides","count":service.slides.size(),"index":service.slide})
	if net.mode=="host":
		for id in net.people:_queue_image(id)

func _queue_image(id):
	if not _external:return
	if not _image:
		var img=_external.get_image()
		img.clear_mipmaps()
		img.resize(1536,517,Image.INTERPOLATE_BILINEAR)
		var data=img.save_jpg_to_buffer(.86)
		if data.size()>600000:data=img.save_jpg_to_buffer(.6)
		if data.size()>600000:return
		_image={"raw":data}
	var bytes=_image.raw
	var frames=[]
	for i in range(0,bytes.size(),32000):
		frames.append({"type":"image","id":_image_id,"offset":i,"total":bytes.size(),"data":Marshalls.raw_to_base64(bytes.slice(i,i+32000))})
	_image_queue[id]=frames

func _receive_photo(d):
	if not _number(d.get("id"),0,1000000) or not _number(d.get("offset"),0,600000) or not _number(d.get("total"),1,600000):return
	if not d.get("data") is String or d.data.length()>43000:return
	if d.offset==0:_receiving={"id":d.id,"bytes":PackedByteArray()}
	if _receiving.get("id")!=d.id or _receiving.bytes.size()!=d.offset:return
	_receiving.bytes.append_array(Marshalls.base64_to_raw(d.data))
	if _receiving.bytes.size()==d.total and shows.get("keynote",{}).get("photo",false):
		var img=Image.new()
		if img.load_jpg_from_buffer(_receiving.bytes)==OK and img.get_size()==Vector2i(1536,517):
			_external=ImageTexture.create_from_image(img)
			_refresh("keynote")
		_receiving={}
