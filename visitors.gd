extends Node3D
## Opt-in LAN presence. This node owns one raw ENet socket, independent of
## SceneMultiplayer. Joining never grants remote scene or filesystem access.
const Actor=preload("res://rooms/wardrobe_actor.gd")
const Desk=preload("res://rooms/halls_technical.gd")
const DEFAULT_PORT=38431
const CAPACITY=8
const MAX_POINTS=1024
const SERVER=1
const MAGIC=0x034d414f
const HEADER=12
const SNAPSHOT_RATE=1./18.
enum Kind {ROSTER,POSE,GUIDE,HOUSE,GOODBYE}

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
var _wire:ENetMultiplayerPeer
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
	var allowance=48.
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
		if last.is_empty() or point.distance_squared_to(p)>49. or data[9]!=last[9]:
			point=p
			yaw=data[3]
			pitch=data[4]
		if data[11]>.01 and (last.is_empty() or data[11]>last[11]+.1):actor.wave()
		last=data

	func animate(dt,eye):
		allowance=minf(48.,allowance+dt*34.)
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
	return self

static func local_ip(s:String) -> bool:
	# Numeric IPv4 only. No DNS lookup, wildcard bind or public endpoints.
	if s.length()>15:return false
	var parts=s.split(".")
	if parts.size()!=4:return false
	var octets=[]
	for word in parts:
		if word.is_empty() or not word.is_valid_int():return false
		var number=int(word)
		if str(number)!=word or number<0 or number>255:return false
		octets.append(number)
	if s=="127.0.0.1":return true
	if octets[3]==255 or octets[3]==0:return false
	return octets[0]==10 or (octets[0]==172 and octets[1]>=16 and octets[1]<=31) or (octets[0]==192 and octets[1]==168)

static func local_interfaces():
	var available=PackedStringArray()
	for ip in IP.get_local_addresses():
		if local_ip(ip) and ip!="127.0.0.1" and not available.has(ip):available.append(ip)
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
	if not local_ip(ip):return _fail("Enter a private IPv4 address")
	if number<1024 or number>65535:return _fail("Choose a port from 1024 to 65535")
	leave()
	address=ip
	port=number
	_wire=ENetMultiplayerPeer.new()
	_wire.peer_connected.connect(_joined)
	_wire.peer_disconnected.connect(_departed)
	return true

func host(number:int=DEFAULT_PORT,bind_ip:String="") -> bool:
	var ip=local_address() if bind_ip.is_empty() else bind_ip.strip_edges()
	if not _open(ip,number):return false
	_wire.set_bind_ip(address)
	if _wire.create_server(port,CAPACITY-1)!=OK:return _fail("Could not host on this address and port")
	mode="host"
	_self_id=SERVER
	connected=true
	status="Hosting on "+address
	return true

func join(ip:String,number:int=DEFAULT_PORT) -> bool:
	if not _open(ip.strip_edges(),number):return false
	var own=local_address(address)
	if own=="127.0.0.1" and address!=own:return _fail("No private network available")
	_wire.set_bind_ip(own)
	if _wire.create_client(address,port)!=OK:return _fail("Could not start a connection")
	mode="client"
	_self_id=_wire.get_unique_id()
	_restore=_house_state()
	status="Joining "+address
	return true

func leave():
	if _wire:
		if connected and _wire.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			_publish(Kind.GOODBYE,_self_id,PackedInt32Array())
			_wire.get_host().flush()
		_wire.close()
		_wire=null
	for guest in people.values():
		if is_instance_valid(guest.actor):guest.actor.free()
	people.clear()
	_guide_updates.clear()
	if is_instance_valid(_house) and is_instance_valid(_house.route):_house.route.clear_shared()
	if connected and mode=="client" and is_instance_valid(_house) and is_instance_valid(_house.site) and not _restore.is_empty():
		_apply_house(_restore)
	_restore.clear()
	_sent.clear()
	_previous.clear()
	connected=false
	mode="offline"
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

func _exit_tree():
	if _wire:leave()

func wave():
	if _house and _house.identity and _house.identity.actor:_house.identity.actor.wave()
	_wave_left=2.13
	_pose_due=0.

func _joined(id:int):
	var link=_wire.get_peer(id)
	if not link or not local_ip(link.get_remote_address().trim_prefix("::ffff:")):
		_wire.disconnect_peer(id,true)
		return
	if mode!="host":return
	if people.has(id) or id<=SERVER or count>=CAPACITY:
		_wire.disconnect_peer(id,true)
		return
	people[id]=Guest.new()
	_roster()
	# A late joiner sees every current traveller and path, even if nobody
	# moves or changes their destination again.
	_send(id,Kind.HOUSE,SERVER,_house_state())
	_send(id,Kind.POSE,SERVER,_pose())
	var path=_path()
	if not path.is_empty():_send(id,Kind.GUIDE,SERVER,path)
	for other in people:
		var guest=people[other]
		if not guest.last.is_empty():_send(id,Kind.POSE,other,guest.last)
		if not guest.path.is_empty():_send(id,Kind.GUIDE,other,guest.path)

func _remove(id):
	if not people.has(id):return
	var remote=people[id]
	if is_instance_valid(remote.actor):remote.actor.free()
	people.erase(id)
	_guide_updates[id]=PackedVector3Array()

func _departed(id:int):
	if mode=="host":
		if people.has(id):
			_remove(id)
			_roster()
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
	bytes.append_array(var_to_bytes(value))
	_wire.set_target_peer(target)
	_wire.transfer_mode=MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	_wire.put_packet(bytes)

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
			if n!=12:return null
			tag=TYPE_PACKED_FLOAT32_ARRAY
		Kind.GUIDE:
			if n==1 or n>MAX_POINTS:return null
			tag=TYPE_PACKED_VECTOR3_ARRAY
			stride=12
		Kind.HOUSE:
			if n!=2 and n!=14:return null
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
	elif kind==Kind.GUIDE:
		var run=0.
		for i in n:
			if not data[i].is_finite() or data[i].length_squared()>16777216.:return null
			if i>0:run+=data[i-1].distance_to(data[i])
		if run>4096. or (n and run<.02):return null
	elif kind==Kind.HOUSE:
		var high=[86399,1,Desk.CUES.size()-1,Desk.FOCUS.size()-1,Desk.VELVETS.size()-1,Desk.GELS.size()-1,1,1,Desk.STAGINGS.size()-1,1,13200,13200,13200,13200]
		for i in n:
			if data[i]<0 or data[i]>high[i]:return null
	return data

func _read(sender,bytes):
	if bytes.size()<HEADER or bytes.decode_u32(0)!=MAGIC:return
	var kind=bytes.decode_u32(4)
	var author=bytes.decode_u32(8)
	if mode=="host":
		if not people.has(sender) or sender!=author or kind not in [Kind.POSE,Kind.GUIDE,Kind.GOODBYE]:return
		var visitor=people[sender]
		var cost=4. if kind==Kind.GUIDE else 1.
		if visitor.allowance<cost:return
		visitor.allowance-=cost
	elif sender!=SERVER or author==_self_id:return
	elif kind in [Kind.ROSTER,Kind.HOUSE,Kind.GOODBYE] and author!=SERVER:return
	elif kind!=Kind.ROSTER and not people.has(author):return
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
	return PackedFloat32Array([feet.x,feet.y,feet.z,p.global_rotation.y,p.pitch,v.x,v.y,v.z,choice,int(p.seated),int(not p.is_on_floor() and absf(v.y)>1.1),_wave_left])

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
	return data

func _apply_house(data):
	var site=_house.site
	site.clock_hour=data[0]/3600.
	site.paused_clock=bool(data[1])
	var d=_desk()
	if not d or data.size()!=14:return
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
		d.set_apron(bool(data[9]))
	for i in 4:
		var level=data[10+i]/10000.
		if not is_equal_approx(d.fader_value(i),level):d.set_fader(i,level)

func tick(dt:float):
	if not _wire:return
	_elapsed+=dt
	_wire.poll()
	if _lost or _wire.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:
		_fail("Host disconnected" if connected else "Could not reach the host")
		return
	for i in mini(128,_wire.get_available_packet_count()):
		var sender=_wire.get_packet_peer()
		_read(sender,_wire.get_packet())
	if _lost or (not connected and _elapsed>9.):
		_fail("Session ended" if _lost else "No response from the host")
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
