extends Node3D
## Invite-only presence and host-routed events. Gameplay packets and
## document requests are separate. No dynamic method or file dispatch.
const Link=preload("res://visit_link.gd")
const ROLES=["Visitor","Member","Staff","Watch","Director"]
const DEPARTMENTS=["General","Public Affairs","Treasury","Membership","Learning","Operations","Watch","OIO"]
signal peer_ready(id:int)
signal peer_left(id:int)
signal session_changed()
signal session_ending()
signal profile_changed()
signal message(sender:int,channel:String,data:Dictionary)
var nickname=""
var profiles={}
# Non-secret house identifier from the existing welcome. An address can
# belong to a different host on the next visit.
var filing_house=""
var invitation=""
var _accounts={}
var _pending={}
var _device=PackedByteArray()
const Actor=preload("res://rooms/wardrobe_actor.gd")
const Desk=preload("res://rooms/halls_technical.gd")
const DEFAULT_PORT=38431
const CAPACITY=8
const MAX_POINTS=1024
const SERVER=1
const MAGIC=0x064d414f
const HEADER=12
const SNAPSHOT_RATE=1./18.
enum Kind {ROSTER,POSE,GUIDE,HOUSE,GOODBYE,EVENT}

var status:String="Offline"
var mode:String="offline"
var address:String=""
var port:int=DEFAULT_PORT
var connected:bool=false
var count:int:
	get:return 1+people.size()
var share:bool=true:
	set(value):
		if share!=value:
			share=value
			_path_revision=-1
var people={}
var _house
var _wire
var _self_id=0
var _lost=false
var _elapsed=0.
var _pose_due=0.
var _heart=0.
var _wave_left=0.
var _sent=PackedFloat32Array()
var _path_revision=-1
var _guide_updates={}
var _world_due=0.
var _world_heartbeat=0.
var _previous=PackedInt32Array()
var _restore=PackedInt32Array()

class Guest:
	var actor
	var point=Vector3.ZERO
	var yaw=0.
	var pitch=0.
	var last=PackedFloat32Array()
	var path=PackedVector3Array()
	var allowance=146.
	var sector
	var sampled=Vector3.INF

	func receive(world,data):
		var p=Vector3(data[0],data[1],data[2])
		# Match the host building’s visibility groups. A room behind a
		# distant window can be culled long before the camera's far plane.
		if sampled.distance_squared_to(p)>.25:
			sampled=p
			var site=world._house.site
			var where=site.plan.location(p)
			if where=="gallery":where="atrium"
			elif where=="security":where="entrance"
			elif where=="train":where="station"
			sector=site.parts.get(where)
		if actor==null:
			actor=Actor.new()
			actor.name="Visitor"
			world.add_child(actor)
		if actor.selection!=int(data[8]):actor.fit(int(data[8]))
		if data.size()==19 and int(data[8])>=Actor.FIRST and (last.size()!=19 or last[8]!=data[8] or last.slice(12)!=data.slice(12)):
			var fit=[]
			for i in 7:fit.append(int(data[12+i]))
			actor.folded.dress(fit)
		if last.is_empty() or point.distance_squared_to(p)>49. or data[9]!=last[9]:
			point=p
			yaw=data[3]
			pitch=data[4]
		if data[11]>.01 and (last.is_empty() or data[11]>last[11]+.1):actor.wave()
		last=data

	func animate(dt,eye):
		allowance=minf(146.,allowance+dt*100.)
		if actor==null:return
		var target=Vector3(last[0],last[1],last[2])
		var blend=1.-exp(-19.1*dt)
		point=point.lerp(target,blend)
		yaw=lerp_angle(yaw,last[3],blend)
		pitch=lerpf(pitch,last[4],blend)
		var velocity=Vector3(last[5],last[6],last[7])
		# Two people may spawn at the same point. Avoid looking out through
		# the other person's shell until they step aside.
		actor.visible=eye.distance_squared_to(point)>.245 and (not is_instance_valid(sector) or sector.visible)
		actor.pose(dt,point,yaw,pitch,velocity,last[9]>0.,last[10]>0.)

func bind(h):
	_house=h
	# Identity never enters the project folder or an export. Tests and other
	# simulated visitors each get a disposable profile.
	_device=Crypto.new().generate_random_bytes(32)
	if not h.automated:
		var config=ConfigFile.new()
		var path="user://visit.cfg"
		config.load(path)
		var saved=config.get_value("visit","id",PackedByteArray())
		if saved is PackedByteArray and saved.size()==32:_device=saved
		else:
			config.set_value("visit","id",_device)
			config.save(path)
		nickname=clean_name(str(config.get_value("visit","name","")))
	return self

static func local_ip(s:String) -> bool:
	# Prefer private LAN or VPN adapters. No wildcard listener.
	if s.length()>15:return false
	var parts=s.split(".")
	if parts.size()!=4:return false
	var octets=[]
	for word in parts:
		if word.is_empty() or not word.is_valid_int():return false
		var number=int(word)
		if str(number)!=word or number<0 or number>255:return false
		octets.append(number)
	if s=="127.0.0.1" or (octets[0]==100 and octets[1]>=64 and octets[1]<=127):return true
	if octets[3]==255 or octets[3]==0:return false
	return octets[0]==10 or (octets[0]==172 and octets[1]>=16 and octets[1]<=31) or (octets[0]==192 and octets[1]==168)

static func local_interfaces():
	var available=PackedStringArray()
	for ip in IP.get_local_addresses():
		if local_ip(ip) and ip!="127.0.0.1" and not available.has(ip):available.append(ip)
	for ip in IP.get_local_addresses():
		if Link.address_valid(ip) and not ip.begins_with("127.") and not ip.begins_with("169.254.") and not available.has(ip):available.append(ip)
	return available

static func local_address(destination=""):
	if destination=="127.0.0.1":return destination
	var best="127.0.0.1"
	var score=-1
	for ip in local_interfaces():
		var rank=0
		for i in 3:
			if destination.get_slice(".",i)!=ip.get_slice(".",i):break
			rank+=1
		if rank>score:
			score=rank
			best=ip
	return best

func _fail(message):
	leave()
	status=message
	return false

func _open(ip,number):
	if not _house or not _house.player or not _house.route:return _fail("House is still opening")
	if not Link.address_valid(ip):return _fail("Invalid IPv4 address")
	if number<1024 or number>65535:return _fail("Choose a port from 1024 to 65535")
	leave()
	address=ip
	port=number
	_wire=Link.new()
	_wire.peer_connected.connect(_joined)
	_wire.peer_disconnected.connect(_departed)
	return true

func host(number:int=DEFAULT_PORT,bind_ip:String="") -> bool:
	var ip=local_address() if bind_ip.is_empty() else bind_ip.strip_edges()
	if ip not in local_interfaces() and ip!="127.0.0.1":return _fail("Choose a local interface")
	if not _open(ip,number):return false
	if not _wire.listen(ip,number,CAPACITY-1):return _fail("Host unavailable. Check the address or port.")
	mode="host"
	_self_id=SERVER
	connected=true
	invitation=_wire.invite
	profiles[SERVER]=_profile(SERVER,nickname,"Director","General")
	status="Hosting on "+address
	session_changed.emit()
	return true

func join(code:String) -> bool:
	var fields=Link.parse(code)
	if fields.is_empty():return _fail("Paste a complete OAM 6 invitation.")
	if not _open(fields.address,fields.port):return false
	if not _wire.dial(fields):return _fail("Could not start a connection")
	mode="client"
	_restore=_house_state()
	status="Joining "+address
	session_changed.emit()
	return true

func leave():
	if mode!="offline" and is_inside_tree():session_ending.emit()
	if _wire:
		if connected:
			_publish(Kind.GOODBYE,_self_id,PackedInt32Array())
		_wire.close()
		_wire=null
	for guest in people.values():
		if is_instance_valid(guest.actor):guest.actor.free()
	var old_mode=mode
	people.clear()
	_guide_updates.clear()
	_pending.clear()
	_accounts.clear()
	profiles.clear()
	invitation=""
	if is_instance_valid(_house) and is_instance_valid(_house.route):_house.route.clear_shared()
	if connected and mode=="client" and is_instance_valid(_house) and is_instance_valid(_house.site) and not _restore.is_empty():
		_apply_house(_restore,true)
	_restore.clear()
	_sent.clear()
	_previous.clear()
	connected=false
	mode="offline"
	filing_house=""
	address=""
	status="Offline"
	_self_id=0
	_lost=false
	_elapsed=0.
	_pose_due=0.
	_heart=0.
	_wave_left=0.
	_world_due=0.
	_world_heartbeat=0.
	_path_revision=-1
	if old_mode!="offline":session_changed.emit()

func _exit_tree():
	if _wire:
		_wire.close()
		_wire=null

func wave():
	if _house and _house.identity and _house.identity.actor:_house.identity.actor.wave()
	_wave_left=2.13
	_pose_due=0.

func _joined(id:int):
	if mode=="client":
		_self_id=_wire.local_id
		return
	if people.has(id) or id<=SERVER or count>=CAPACITY:
		_wire.disconnect_peer(id)
		return
	# The next step exchanges a house-specific identity over the pinned
	# connection. No world traffic until the host has accepted the profile.
	_pending[id]=_elapsed
	send_event(id,"welcome",{"house":_house_key()})

func _admit(id:int,hello:Dictionary):
	if not _pending.has(id):return
	var token=hello.get("device")
	var label=hello.get("name")
	if not _hex(token,64) or not label is String or label.length()>32:
		_wire.disconnect_peer(id)
		return
	var handle=token.sha256_text()
	if handle in _accounts.values():
		_wire.disconnect_peer(id)
		return
	_pending.erase(id)
	_accounts[id]=handle
	people[id]=Guest.new()
	profiles[id]=_profile(id,label,"Visitor","General")
	_roster()
	_sync_profiles()
	_send(id,Kind.HOUSE,SERVER,_house_state())
	_send(id,Kind.POSE,SERVER,_pose())
	var path=_path()
	if not path.is_empty():_send(id,Kind.GUIDE,SERVER,path)
	for other in people:
		var guest=people[other]
		if not guest.last.is_empty():_send(id,Kind.POSE,other,guest.last)
		if not guest.path.is_empty():_send(id,Kind.GUIDE,other,guest.path)
	peer_ready.emit(id)

static func clean_name(value:String):
	var words=""
	for c in value.strip_edges().left(24):
		if c.unicode_at(0)>=32 and c not in ["[","]","/","\\","\u202e","\u202d","\u200b"]:words+=c
	return words.strip_edges().left(18)

func rename_person(value:String):
	nickname=clean_name(value)
	if _house.automated:return
	var config=ConfigFile.new()
	var path="user://visit.cfg"
	config.load(path)
	config.set_value("visit","name",nickname)
	config.save(path)

static func _hex(value,size):
	if not value is String or value.length()!=size:return false
	for c in value:
		if c not in "0123456789abcdef":return false
	return true

func _house_key():
	return ("house/"+_device.hex_encode()).sha256_text()

func _profile(id,label,job,dept):
	var display=clean_name(label)
	if display=="" or (id!=1 and display.to_lower()=="host"):
		display="Host" if id==1 else "Guest "+str(id-1)
	for other in profiles:
		if other!=id and profiles[other].label.to_lower()==display.to_lower():display=display.left(12)+" · "+str(id)
	return {"id":id,"label":display,"role":job,"dept":dept}

func account(id=1):
	if mode=="client":return ""
	return "owner" if id==SERVER else _accounts.get(id,"")

func role(id=0):
	if mode=="offline" or (mode=="host" and id in [0,1]):return "Director"
	return profiles.get(_self_id if id==0 else id,{}).get("role","Visitor")

func department(id=0):
	return profiles.get(_self_id if id==0 else id,{}).get("dept","General")

func display_name(id=0):
	return profiles.get(_self_id if id==0 else id,{}).get("label",nickname if nickname!="" else "Host")

func assign(id:int,job:String,dept:String):
	if mode!="host" or id==SERVER or not people.has(id) or not job in ROLES or not dept in DEPARTMENTS:return false
	profiles[id].role=job
	profiles[id].dept=dept
	_sync_profiles()
	return true

func dismiss(id:int):
	if mode=="host" and people.has(id):
		_wire.disconnect_peer(id)
		# An excluded guest mustn't get back in with an old invitation.
		invitation=_wire.refresh()

func _sync_profiles():
	send_event(0,"profiles",{"people":profiles.values()})
	profile_changed.emit()

func _profile_list(rows):
	if not rows is Array or rows.size()!=count:return
	var next={}
	for entry in rows:
		if not entry is Dictionary or typeof(entry.get("id")) not in [TYPE_INT,TYPE_FLOAT]:return
		var id=int(entry.id)
		if (id!=_self_id and not people.has(id)) or next.has(id):return
		if not entry.get("label") is String or entry.get("role") not in ROLES or entry.get("dept") not in DEPARTMENTS:return
		next[id]={"id":id,"label":clean_name(entry.label),"role":entry.role,"dept":entry.dept}
	profiles=next
	profile_changed.emit()

func send_event(target:int,channel:String,data:Dictionary,reliable:bool=true):
	if not _wire:return false
	var bytes=JSON.stringify([channel,data],"",false).to_utf8_buffer()
	if bytes.size()>Link.MAX_FRAME-HEADER:return false
	if mode=="client" and target!=SERVER:return false
	if target==0 and mode=="host":
		for peer in people:_send(peer,Kind.EVENT,_self_id,bytes,reliable)
	else:_send(target,Kind.EVENT,_self_id,bytes,reliable)
	return true

func _event(sender,bytes):
	var parsed=JSON.parse_string(bytes.slice(HEADER).get_string_from_utf8())
	if not parsed is Array or parsed.size()!=2 or not parsed[0] is String or not parsed[1] is Dictionary:return
	var channel=parsed[0]
	var data=parsed[1]
	if mode=="host" and _pending.has(sender):
		if channel=="hello":_admit(sender,data)
		return
	if mode=="client":
		if channel=="welcome" and not connected and _hex(data.get("house"),64):
			# A different host gets a different anonymous return identifier.
			filing_house=data.house
			var token=Crypto.new().hmac_digest(HashingContext.HASH_SHA256,_device,data.house.to_utf8_buffer())
			send_event(SERVER,"hello",{"device":token.hex_encode(),"name":nickname})
			return
		if not connected:return
		if channel=="profiles":
			_profile_list(data.get("people"))
			return
	if channel in ["motion","records","programme"]:message.emit(sender,channel,data)

func _remove(id):
	if not people.has(id):return
	var remote=people[id]
	if is_instance_valid(remote.actor):remote.actor.free()
	people.erase(id)
	_guide_updates[id]=PackedVector3Array()

func _departed(id:int):
	if mode=="host":
		_pending.erase(id)
		if people.has(id):
			peer_left.emit(id)
			_remove(id)
			_accounts.erase(id)
			profiles.erase(id)
			_roster()
			_sync_profiles()
	elif id==SERVER:_lost=true

func _roster():
	var ids=PackedInt32Array([SERVER])
	for id in people:ids.append(id)
	_publish(Kind.ROSTER,SERVER,ids)

func _members(ids):
	if ids.is_empty() or ids[0]!=SERVER or not ids.has(_self_id):return
	var seen={}
	for id in ids:
		if id<1 or id in seen:return
		seen[id]=true
	for id in people.keys():
		if not seen.has(id):_remove(id)
	for id in ids:
		if id!=_self_id and not people.has(id):people[id]=Guest.new()
	connected=true
	status="Connected to "+address

func _send(target,kind,author,value,reliable=true):
	var bytes=PackedByteArray()
	bytes.resize(HEADER)
	bytes.encode_u32(0,MAGIC)
	bytes.encode_u32(4,kind)
	bytes.encode_u32(8,author)
	bytes.append_array(value if kind==Kind.EVENT else var_to_bytes(value))
	_wire.send(target,bytes,reliable)

func _publish(kind,author,value,initial=false):
	# Membership and a guest's first pose must travel in order. Motion
	# updates can use the lighter unreliable channel after the rig exists.
	var reliable=initial or kind!=Kind.POSE
	if mode=="client":
		_send(SERVER,kind,author,value,reliable)
	else:
		for id in people:
			if id!=author:_send(id,kind,author,value,reliable)

# Decode only the three fixed-width primitive arrays. Validate tag and
# exact byte count first. No object decoding or dispatch by received names.
static func _payload(bytes:PackedByteArray,kind:int):
	if bytes.size()<HEADER+8 or bytes.size()>HEADER+8+12*MAX_POINTS:return null
	var n=bytes.decode_u32(HEADER+4)
	var tag=TYPE_PACKED_INT32_ARRAY
	var stride=4
	match kind:
		Kind.ROSTER:
			if n<2 or n>CAPACITY:return null
		Kind.POSE:
			if n not in [12,19]:return null
			tag=TYPE_PACKED_FLOAT32_ARRAY
		Kind.GUIDE:
			if n==1 or n>MAX_POINTS:return null
			tag=TYPE_PACKED_VECTOR3_ARRAY
			stride=12
		Kind.HOUSE:
			if n!=2 and n!=21:return null
		Kind.GOODBYE:
			if n!=0:return null
		_:return null
	if bytes.decode_u32(HEADER)!=tag or bytes.size()!=HEADER+8+n*stride:return null
	var data=bytes_to_var(bytes.slice(HEADER))
	if typeof(data)!=tag or data.size()!=n:return null
	if kind==Kind.POSE:
		for f in data:
			if not is_finite(f):return null
		if Vector3(data[0],data[1],data[2]).length_squared()>16777216.:return null
		if absf(data[3])>3.142 or absf(data[4])>1.58:return null
		if Vector3(data[5],data[6],data[7]).length_squared()>6400.:return null
		if data[8]!=int(data[8]) or data[8]<0. or data[8]>=Actor.LABELS.size():return null
		if data[9] not in [0.,1.] or data[10] not in [0.,1.] or data[9]+data[10]>1.:return null
		if data[11]<0. or data[11]>2.14:return null
		if n==19:
			for i in 7:
				var item=data[12+i]
				if int(item)!=item or item<0 or item>=Actor.Fold.OPTIONS[i].size():return null
	elif kind==Kind.GUIDE:
		var run=0.
		for i in n:
			if not data[i].is_finite() or data[i].length_squared()>16777216.:return null
			if i>0:run+=data[i-1].distance_to(data[i])
		if run>4096. or (n and run<.02):return null
	elif kind==Kind.HOUSE:
		var high=[86399,1,Desk.CUES.size()-1,Desk.FOCUS.size()-1,Desk.VELVETS.size()-1,Desk.GELS.size()-1,1,1,Desk.STAGINGS.size()-1,1,13200,13200,13200,13200,
			2*Desk.Track.LIMIT,2,2*Desk.Track.LIMIT,7180,Desk.Track.State.HOLD,10000,10000]
		for i in n:
			if data[i]<0 or data[i]>high[i]:return null
	return data

func _read(sender,bytes):
	if bytes.size()<HEADER or bytes.decode_u32(0)!=MAGIC:return
	var kind=bytes.decode_u32(4)
	var author=bytes.decode_u32(8)
	if mode=="host":
		if sender!=author or kind not in [Kind.POSE,Kind.GUIDE,Kind.GOODBYE,Kind.EVENT]:return
		if _pending.has(sender):
			if kind==Kind.EVENT and bytes.size()<768:_event(sender,bytes)
			return
		if not people.has(sender):return
		var visitor=people[sender]
		var cost=4. if kind==Kind.GUIDE else (1.+float(bytes.size())/4096.)
		if visitor.allowance<cost:return
		visitor.allowance-=cost
	elif sender!=SERVER or author==_self_id:return
	elif kind in [Kind.ROSTER,Kind.HOUSE,Kind.GOODBYE,Kind.EVENT] and author!=SERVER:return
	elif kind not in [Kind.ROSTER,Kind.EVENT] and not people.has(author):return
	if kind==Kind.EVENT:
		_event(sender,bytes)
		return
	var value=_payload(bytes,kind)
	if value==null:return
	var initial=kind==Kind.POSE and people[author].last.is_empty()
	match kind:
		Kind.ROSTER:_members(value)
		Kind.POSE:people[author].receive(self,value)
		Kind.GUIDE:
			people[author].path=value
			_guide_updates[author]=value
		Kind.HOUSE:_apply_house(value)
		Kind.GOODBYE:_departed(author)
	if mode=="host" and kind in [Kind.POSE,Kind.GUIDE]:_publish(kind,author,value,initial)

func _pose():
	var p=_house.player
	var feet=p.resting if p.seated else p.global_position
	var v=Vector3.ZERO if p.seated else p.velocity
	var choice=_house.identity.choice if _house.identity else 0
	var result=PackedFloat32Array([feet.x,feet.y,feet.z,p.resting_yaw if p.seated else p.global_rotation.y,p.pitch,v.x,v.y,v.z,choice,int(p.seated),int(not p.is_on_floor() and absf(v.y)>1.1),_wave_left])
	if choice>=Actor.FIRST and _house.identity and "looks" in _house.identity:
		result.append_array(PackedFloat32Array(_house.identity.looks[choice-Actor.FIRST]))
	return result

func _path():
	return _house.route.trail.polyline if share else PackedVector3Array()

func _desk():
	var room=_house.site.parts.get("keynote")
	return room.get_meta("theatre") if room and room.has_meta("theatre") else null

func _house_state():
	var s=_house.site
	var data=PackedInt32Array([roundi(fposmod(s.clock_hour,24.)*3600.)%86400,int(s.paused_clock)])
	var d=_desk()
	if d:
		data.append_array(PackedInt32Array([d.current_cue,d.current_focus,d.velvet_index,d.gel_index,int(d.curtain_open),int(d.main_curtain_open),d.staging_index,int(d.apron_forward)]))
		for i in 4:data.append(roundi(d.fader_value(i)*10000.))
		data.append_array(d.travel.snapshot())
		data.append(roundi(d.main_motor*10000.))
		data.append(roundi(d.motor*10000.))
	return data

func _apply_house(data,restoring=false):
	var site=_house.site
	site.clock_hour=data[0]/3600.
	site.paused_clock=bool(data[1])
	var d=_desk()
	if not d or data.size()!=21:return
	if d.current_cue!=data[2]:d.set_scene(data[2])
	if d.current_focus!=data[3]:d.set_focus(data[3])
	if d.velvet_index!=data[4]:d.set_velvet(data[4])
	if d.gel_index!=data[5]:d.set_gel(data[5])
	d.set_curtain(bool(data[6]))
	d.set_main_curtain(bool(data[7]))
	var p=site.parts.keynote.to_local(_house.player.global_position)
	# As at the physical desk, defer moving scenery around a local visitor.
	if absf(p.x)>=23.4 or p.z>=-23.3 or p.z<=-42.:
		if d.staging_index!=data[8]:d.set_staging(data[8])
	# The carriage has its own pressure stop. A speaker on stage must see
	# it move as soon as they step away, even before leaving the stage.
	d.follow_stage(data,restoring)
	for i in 4:
		var level=data[10+i]/10000.
		if not is_equal_approx(d.fader_value(i),level):d.set_fader(i,level)

func tick(dt:float):
	if not _wire:return
	_elapsed+=dt
	_wire.poll()
	for i in 192:
		var frame=_wire.take()
		if frame==null:break
		_read(frame[0],frame[1])
	for id in _pending.keys():
		if _elapsed-_pending[id]>8.:_wire.disconnect_peer(id)
	if _lost or (not connected and _elapsed>17.):
		_fail(_wire.error if _wire.error!="" else (("Visit ended" if connected else "Check the invitation and host address.") if _lost else "No response. Check your network or VPN."))
		return
	if not connected:return
	if _guide_updates:
		_house.route.share_batch(_guide_updates)
		_guide_updates.clear()
	var p=_house.player
	for guest in people.values():guest.animate(dt,p.resting if p.seated else p.global_position)
	_wave_left=maxf(0.,_wave_left-dt)
	_pose_due-=dt
	_heart-=dt
	if _pose_due<=0.:
		_pose_due=SNAPSHOT_RATE
		var pose=_pose()
		if pose!=_sent or _heart<=0.:
			_publish(Kind.POSE,_self_id,pose,_sent.is_empty())
			_sent=pose
			_heart=.65
	var revision=_house.route.trail.changed
	if _path_revision!=revision:
		_path_revision=revision
		_publish(Kind.GUIDE,_self_id,_path())
	if mode=="host":
		_world_due-=dt
		_world_heartbeat-=dt
		if _world_due<=0.:
			_world_due=.125
			var state=_house_state()
			if _previous.is_empty() or state.slice(1)!=_previous.slice(1) or absi(state[0]-_previous[0])>90 or _world_heartbeat<=0.:
				_world_heartbeat=1.
				_publish(Kind.HOUSE,SERVER,state)
				_previous=state
