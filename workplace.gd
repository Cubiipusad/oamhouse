extends Node
## One reusable display surface follows the selected piece of furniture. The
## player's body stays at the desk. Only its camera moves. All other views
## (including CCTV, reflection and broadcast cameras) see the idle screen.
const Filing=preload("res://filing.gd")
const PanelUI=preload("res://interface/work_screen.gd")
const SIZE=Vector2i(1216,684)
const PRIVATE_LAYER=20
const Profiles=preload("res://interface/station_profile.gd")
var h
var net
var info
var screen
var store=Filing.new()
var view:SubViewport
var lens:Camera3D
var plane:MeshInstance3D
var matte:MeshInstance3D
var anchor:Node3D
var active=false
var _start=Transform3D.IDENTITY
var _sequence=0
var _serial=0
var _close=false
var _step=0.
var _ready_for_input=false
var _touch=0.
var _wait=0.
var _times={}
var _saved_auth=""
var _saved_house=""
var _pointer=Vector2.ZERO
var _original_mask=0
var _body_layers=0
var _old_seat=false
var key=""
var room=""
var last_received={}
var dirty_copy={}
var inbox_pending=false

func attach(game):
	name="Workstations"
	h=game
	net=h.visitors
	info=h.information
	net.message.connect(_message)
	net.profile_changed.connect(_profile)
	net.peer_left.connect(func(id):_times.erase(id))
	net.session_ending.connect(_end)
	net.session_changed.connect(_end)
	var path=get_tree().root.get_meta("filing_path","" if h.automated else Filing.PATH)
	store.open(path)
	if store.recovered or store.unavailable:h.ui.alert("Records   ·   %d recovered, %d need attention"%[store.recovered,store.unavailable],6.)
	_mask_cameras()

func _mask_cameras():
	h.player.eye.set_cull_mask_value(PRIVATE_LAYER,false)
	if h.identity and h.identity.reflected:h.identity.reflected.set_cull_mask_value(PRIVATE_LAYER,false)
	if h.services.broadcast.eye:h.services.broadcast.eye.set_cull_mask_value(PRIVATE_LAYER,false)

func _end():
	_times.clear()
	inbox_pending=false
	if active:
		_keep_draft()
		_release()
	last_received={}

func _identity():
	return net.role()+" / "+net.department()

func _filing_house():
	return net.filing_house if net.mode=="client" else "local"

func _profile():
	if _saved_auth!=_identity():inbox_pending=false
	if active and _saved_auth!=_identity():
		_keep_draft()
		_release()
		h.ui.alert("Access changed   ·   Open the workstation again")

func _keep_draft():
	if screen and screen.has_method("unsent"):
		var local=screen.unsent()
		if local:
			dirty_copy=local
			# Use the house and card at desk opening. On a role change the
			# current card may already have lost access to this paper.
			dirty_copy["host"]=_saved_house
			dirty_copy["card"]=_saved_auth

func can_restore():
	var house=_filing_house()
	return house!="" and dirty_copy.get("host")==house and dirty_copy.get("card")==_identity()

func _create():
	lens=Camera3D.new()
	lens.name="Desk view"
	lens.near=.018
	lens.far=96.
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.set_cull_mask_value(PRIVATE_LAYER,true)
	if h.identity:lens.set_cull_mask_value(h.identity.PERSONAL,false)
	add_child(lens)
	view=SubViewport.new()
	view.name="Desk display"
	view.size=SIZE*3/2
	view.size_2d_override=SIZE
	view.size_2d_override_stretch=true
	view.disable_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.handle_input_locally=true
	add_child(view)
	screen=PanelUI.new()
	screen.size=Vector2(SIZE)
	view.add_child(screen)
	screen.bind(self)
	plane=MeshInstance3D.new()
	plane.name="Private writing surface"
	plane.mesh=QuadMesh.new()
	plane.layers=1<<(PRIVATE_LAYER-1)
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture=view.get_texture()
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	m.texture_repeat=false
	plane.material_override=m
	add_child(plane)
	matte=MeshInstance3D.new()
	matte.mesh=QuadMesh.new()
	matte.layers=plane.layers
	matte.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var backing=StandardMaterial3D.new()
	backing.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	backing.albedo_color=Color("15191a")
	matte.material_override=backing
	matte.position.z=-.0016
	plane.add_child(matte)
	plane.hide()

static func presenter(endpoint):
	return Profiles.presenter(endpoint)

func prompt(endpoint):
	var purpose=Profiles.mode(endpoint)
	if purpose in Profiles.SPEAKERS:
		if net.role() not in ["Staff","Watch","Director"]:return "View programme"
		return {"lectern":"Use lectern","production":"Stage controls","projection":"Projection controls"}[purpose]
	if purpose=="records" and h.watch:return "Data centre   /   All records"
	return {"enquiries":"Visitor services","security":"Security desk","finance":"Treasury desk",
		"auditorium":"Programme & seats","refreshments":"Order a drink","library":"Search catalogue",
		"archive":"Archive terminal","tutor":"Teaching desk","room":"Meeting table",
		"publicity":"Public Affairs desk","director":"Review desk","reading":"Reading desk",
		"reference":"Reference desk","publication":"Browse publications","course":"Course desk",
		"intelligence":"OIO briefings","world":"World table","field":"Map console","relay":"Link desk",
		"learning":"Training materials","staff":"Dispatch","mail":"Mail desk","forms":"Staff forms",
		"personnel":"Staff files"}.get(purpose,"Use workstation")

func begin(endpoint):
	if active or h.ui.page!="" or not info.stations.has(endpoint):return false
	if net.mode=="client" and not net.connected:
		h.ui.alert("Wait for the host to admit you")
		return false
	var feet=h.player.resting if h.player.seated else h.player.position
	if not info.in_reach(endpoint,feet,.22):return false
	if not lens:_create()
	key=endpoint
	room=key.get_slice("/",0)
	anchor=info.stations[endpoint]
	_saved_auth=_identity()
	_saved_house=_filing_house()
	_start=h.player.eye.global_transform
	_old_seat=h.player.seated
	active=true
	_close=false
	_sequence+=1
	_step=0.
	_ready_for_input=false
	_touch=0.
	_wait=0.
	_pointer=Vector2(SIZE)*.5
	_mask_cameras()
	h.ui.open("")
	h.ui.visible=false
	h.ui.welcome_time=0.
	h.pending_jump=false
	var dims=anchor.get_meta("face_size")
	var w=minf(dims.x,dims.y*SIZE.aspect())
	plane.mesh.size=Vector2(w,w/SIZE.aspect())
	matte.mesh.size=dims+Vector2(.012,.012)
	plane.global_transform=anchor.global_transform.translated_local(Vector3(0,0,.004))
	plane.visible=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	lens.global_transform=_start
	lens.fov=h.player.eye.fov
	lens.make_current()
	# Hide the player's jacket from the close lens only. The audience relay
	# and mirrors still need to show the person operating this console.
	if h.identity and h.identity.actor and h.identity.actor.figure:
		_body_layers=h.identity.actor.figure.layers
		h.identity.actor.figure.layers=1<<(h.identity.PERSONAL-1)
		h.identity.actor.feet.layers=h.identity.actor.figure.layers
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if not h.automated:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	h.audio.play("click",1.1,-13.)
	screen.begin(room,net.role(),net.department())
	if not h.ui.motion:_step=1.
	return true

func close():
	if not active or _close:return
	_close=true
	_ready_for_input=false
	if not h.ui.motion:_release()

func _release():
	if not active:return
	_sequence+=1
	active=false
	_ready_for_input=false
	h.player.eye.make_current()
	plane.hide()
	plane.material_override.albedo_texture=view.get_texture()
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	screen.clear_private()
	h.ui.visible=true
	h.cooldown=0.
	anchor=null
	key=""
	room=""
	last_received={}
	_wait=0.
	if _body_layers and h.identity and h.identity.actor:
		h.identity.actor.figure.layers=_body_layers
		h.identity.actor.feet.layers=_body_layers
	_body_layers=0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if h.focused and not h.automated:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _process(dt):
	if not active:return
	_touch+=dt
	if _wait>0.:
		_wait-=dt
		if _wait<=0.:
			_sequence+=1
			screen.result(Filing.fail("Host did not respond. Check My work before trying again."))
	var presenting=screen.stage and screen.stage.active and screen.page in ["room","cameras","projector"]
	if (_touch>300. and not presenting) or not h.loaded or not is_instance_valid(anchor) or not anchor.is_visible_in_tree() or _old_seat!=h.player.seated:
		_keep_draft()
		_release()
		return
	var feet=h.player.resting if h.player.seated else h.player.position
	if not info.in_reach(key,feet,.54):
		_keep_draft()
		_release()
		return
	_step=move_toward(_step,0. if _close else 1.,dt/(.245 if _close else .36))
	var eased=smoothstep(.0,1.,_step)
	if _close and _step<=0.:
		_release()
		return
	plane.global_transform=anchor.global_transform.translated_local(Vector3(0,0,.004))
	var bounds=Vector2(h.get_viewport().get_visible_rect().size)
	var ratio=maxf(1.,SIZE.aspect()*bounds.y/bounds.x)
	var target=plane.global_transform.translated_local(Vector3(0,0,plane.mesh.size.y*ratio*.552/tan(deg_to_rad(26.))))
	lens.global_transform=_start.interpolate_with(target,eased)
	lens.fov=lerpf(h.player.eye.fov,52.,eased)
	if _step>=1. and not _close:
		_ready_for_input=true
		screen.tick(dt)

func pixel_at(pos):
	var p=lens.project_ray_origin(pos)
	var ray=lens.project_ray_normal(pos)
	var surface=Plane(plane.global_basis.z,plane.global_position)
	var hit=surface.intersects_ray(p,ray)
	if not hit is Vector3:return Vector2(-1,-1)
	var uv=plane.to_local(hit)
	return (Vector2(uv.x,-uv.y)/plane.mesh.size+Vector2(.5,.5))*Vector2(SIZE)

func handle(event):
	if not active:return false
	_touch=0.
	if not h.focused:
		if event is InputEventMouseButton and event.pressed:
			h.focused=true
			if not h.automated:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		return true
	if _close:return true
	if event is InputEventKey and event.pressed and not event.echo:
		var k=event.keycode if event.keycode!=0 else event.physical_keycode
		if k==KEY_ESCAPE:
			screen.leave()
			return true
		if screen.shortcut(event,k):return true
	if not _ready_for_input:return true
	if event is InputEventMouse:
		var e=event.duplicate()
		var pt=pixel_at(e.position)
		if e is InputEventMouseMotion:e.relative=pt-_pointer
		e.position=pt
		e.global_position=pt
		_pointer=pt
		view.push_input(e,true)
		var hovered=view.gui_get_hovered_control()
		var shape=Input.CURSOR_ARROW
		if hovered is BaseButton and not hovered.disabled:shape=Input.CURSOR_POINTING_HAND
		elif hovered is LineEdit or hovered is TextEdit:shape=Input.CURSOR_IBEAM
		Input.set_default_cursor_shape(shape)
	elif event is InputEventKey or event is InputEventShortcut:
		view.push_input(event,true)
	return true

func request(packet):
	if _wait>0. or not active:return false
	_serial+=1
	var msg={"seq":_sequence,"serial":_serial,"key":key,"packet":packet}
	_wait=8.
	if net.mode=="client":
		if not net.send_event(1,"records",msg):
			_wait=0.
			_response.call_deferred(_sequence,_serial,Filing.fail("Unable to send. Check your connection and document length."))
	else:_response.call_deferred(_sequence,_serial,_request(1,msg))
	return true

func _message(sender,channel,data):
	if channel!="records":return
	if net.mode=="client" and sender==1 and data.get("inbox",false)==true:
		_inbox()
		return
	var seq=data.get("seq")
	var serial=data.get("serial")
	if not h.programme._number(seq,0,100000000) or not h.programme._number(serial,0,100000000):return
	if net.mode=="client":
		if sender==1 and data.get("result") is Dictionary:_response(int(seq),int(serial),data.result)
		return
	if net.mode!="host":return
	var now=Time.get_ticks_msec()
	var recent=_times.get(sender,[])
	while recent and now-recent.front()>1000:recent.pop_front()
	if recent.size()>=16:return
	recent.append(now)
	_times[sender]=recent
	var output=_request(sender,data)
	net.send_event(sender,"records",{"seq":seq,"serial":serial,"result":output})

func _response(seq,serial,data):
	if not active or _serial!=serial or _sequence!=seq:return
	_wait=0.
	last_received=data
	screen.result(data)

func _request(sender,msg):
	var endpoint=msg.get("key")
	var packet=msg.get("packet")
	if not packet is Dictionary or not endpoint is String or not endpoint in info.stations:return Filing.fail("Choose a workstation.")
	if net.mode=="client":return Filing.fail("Only the host holds the filing room.")
	var location=h.programme.position_for(sender)
	var id=endpoint.get_slice("/",0)
	if not location.is_finite() or not info.in_reach(endpoint,location,.365):return Filing.fail("Move closer to this workstation.")
	var who=Filing.context(net.account(sender),net.display_name(sender),net.role(sender),net.department(sender),id)
	if not who.owner:return Filing.fail("You are not signed in.")
	if sender!=1:
		# Roles and departments are never accepted from a request. Match
		# the physical reader to the same access rules as its doors.
		if id in ["regalia","foundation","reserve"] and not who.admin:return Filing.fail("Director access required.")
		if h.P.private(id) and not who.official and not (who.staff and id in h.motion.STAFF_AREAS):return Filing.fail("This terminal is restricted.")
	var purpose=info.stations[endpoint].get_meta("purpose")
	if purpose in Profiles.SPEAKERS:
		# Shared workstations can reach private material. Stage furniture
		# can only open the latest showable edition, even with a Director card.
		if not who.staff:return Filing.fail("Ask the host for staff access.")
		match packet.get("op"):
			"find":
				if packet.get("tab")=="Present":return store.perform(who,packet)
			"get":
				if not packet.has("version"):
					var read=store.perform(who,packet)
					if read.ok and read.record.can_show:
						var doc=read.record
						return {"ok":true,"record":{"ref":doc.ref,"revision":doc.revision,"title":doc.title,"body":doc.body,"name":doc.name,"department":doc.department}}
			"control":
				if packet.get("command") not in ["notice","emergency","dismiss"]:return h.programme.control(who,packet,store)
		return Filing.fail("Use a writing desk to open private files.")
	if purpose in Profiles.INSTRUMENTS:return Filing.fail("Use a writing desk for records.")
	if packet.get("op")=="circuit":
		if not who.official or id!="operations" or (sender==1 and not h.watch):
			return Filing.fail("Use a Watch card in Security control.")
		var floor_id=packet.get("floor")
		var operation=packet.get("command")
		if not h.programme._number(floor_id,0,3) or int(floor_id)!=floor_id or operation not in ["close","secure","release"]:
			return Filing.fail("Choose a level and an operation.")
		return {"ok":true,"message":h.facilities.security.apply_circuit(int(floor_id),operation)}
	if packet.get("op")=="control":
		if id=="keynote" and packet.get("command") not in ["notice","emergency","dismiss"]:return Filing.fail("Use the lectern, wings or technical balcony.")
		return h.programme.control(who,packet,store)
	var reply=store.perform(who,packet)
	if reply.get("changed",false) and reply.get("record") and packet.op in ["submit","return","resolve","approve","decline"]:
		_notify_reviewers(sender,reply.record.ref)
	return reply

func _notify_reviewers(sender,ref):
	# No private title, amount, author or record identifier is pushed.
	# Each recipient must retrieve the item through an authorised desk.
	if net.mode!="host":return
	var doc=store.index[ref]
	for id in [1]+net.people.keys():
		if id==sender:continue
		var who=Filing.context(net.account(id),net.display_name(id),net.role(id),net.department(id),"")
		if doc.state=="Submitted":
			if not Filing.reviewer(doc,who):continue
		elif doc.owner!=who.owner:continue
		if id==1:_inbox()
		else:net.send_event(id,"records",{"inbox":true})

func _inbox():
	inbox_pending=true
	if active:screen.inbox_changed()
	else:h.ui.alert("Inbox updated   ·   Open a workstation to review",4.5)
