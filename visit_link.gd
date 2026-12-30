extends RefCounted
## One opt-in listener, no rendezvous service. Each invitation carries the
## address, a pin for this session's certificate and a one-session pass.
## Only the public certificate travels before the TLS handshake. Never send
## credentials, world state, or files until the pinned connection is ready.
const CN="visit.oam.house"
const MAX_FRAME=65536
const MAX_WAIT=15000
const MAX_QUEUE=1048576
const HOST_ID=1
const PREFIX="OAM6"
signal peer_connected(id:int)
signal peer_disconnected(id:int)
var error=""
var invite=""
var local_id=0
var _server:TCPServer
var _links={}
var _tls:TLSOptions
var _certificate=PackedByteArray()
var _pin=""
var _pass=PackedByteArray()
var _next_id=2
var _limit=0
var _incoming=[]
var _crypto=Crypto.new()

class Link:
	var tcp:StreamPeerTCP
	var stream:StreamPeerTLS
	var since=Time.get_ticks_msec()
	var rx=PackedByteArray()
	var tx=PackedByteArray()
	var phase="connect"
	var bad=false
	var timeout=Time.get_ticks_msec()+25000
	var last_sent=Time.get_ticks_msec()
	func close():
		if stream:stream.disconnect_from_stream()
		if tcp:tcp.disconnect_from_host()
	func write(frame):
		if frame.size()>MAX_FRAME or tx.size()+frame.size()>MAX_QUEUE:
			bad=true
			return
		var start=tx.size()
		tx.resize(start+4)
		tx.encode_u32(start,frame.size())
		tx.append_array(frame)
	func flush():
		if tx.is_empty():return
		var channel:StreamPeer=stream if stream else tcp
		var part=channel.put_partial_data(tx.slice(0,mini(16384,tx.size())))
		if part[0]!=OK and part[0]!=ERR_BUSY:bad=true
		elif part[1]>0:
			last_sent=Time.get_ticks_msec()
			tx=tx.slice(part[1])
	func read_more(bound):
		var channel:StreamPeer=stream if stream else tcp
		var remaining=mini(bound-rx.size(),16384)
		if remaining<1:
			bad=true
			return false
		var part=channel.get_partial_data(remaining)
		if part[0]!=OK and part[0]!=ERR_BUSY:bad=true
		if part[1].is_empty():return false
		rx.append_array(part[1])
		timeout=Time.get_ticks_msec()+25000
		return true

static func _fingerprint(bytes):
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

static func address_valid(ip:String) -> bool:
	if ip.length()>15 or ip.get_slice_count(".")!=4:return false
	for i in 4:
		var word=ip.get_slice(".",i)
		if not word.is_valid_int() or str(int(word))!=word or int(word)<0 or int(word)>255:return false
		if i==0 and (int(word)==0 or int(word)>=224):return false
	return true

static func parse(raw:String) -> Dictionary:
	var fields=raw.strip_edges().split("/")
	if fields.size()!=4 or fields[0]!=PREFIX:return {}
	var pair=fields[1].split(":")
	if pair.size()!=2 or not address_valid(pair[0]) or not pair[1].is_valid_int():return {}
	var port=int(pair[1])
	if port<1024 or port>65535:return {}
	if fields[2].length()!=64 or fields[3].length()!=32:return {}
	for c in fields[2]+fields[3]:
		if not c in "0123456789abcdef":return {}
	return {"address":pair[0],"port":port,"pin":fields[2],"pass":fields[3]}

func listen(ip:String,port:int,capacity:int) -> bool:
	_server=TCPServer.new()
	if _server.listen(port,ip)!=OK:return false
	_limit=capacity
	var key=_crypto.generate_rsa(2048)
	if key==null:return false
	var cert=_crypto.generate_self_signed_certificate(key,"CN="+CN+",O=OAM House,C=GB","20200101000000","20491231000000")
	if cert==null:return false
	# Godot 4.7's certificate string writer appends U+FFFD for the C
	# terminator. Use the exact PEM bytes instead. Only the public
	# certificate passes through a temporary file. The key stays in memory.
	var temp="user://visit-"+_crypto.generate_random_bytes(16).hex_encode()+".crt"
	if cert.save(temp)!=OK:return false
	_certificate=FileAccess.get_file_as_bytes(temp)
	DirAccess.remove_absolute(temp)
	_tls=TLSOptions.server(key,cert)
	_pass=_crypto.generate_random_bytes(16)
	if _pass.size()!=16 or _certificate.is_empty():return false
	invite="%s/%s:%d/%s/%s"%[PREFIX,ip,port,_fingerprint(_certificate),_pass.hex_encode()]
	local_id=HOST_ID
	return true

func refresh():
	_pass=_crypto.generate_random_bytes(16)
	invite=invite.get_slice("/",0)+"/"+invite.get_slice("/",1)+"/"+_fingerprint(_certificate)+"/"+_pass.hex_encode()
	return invite

func dial(fields:Dictionary) -> bool:
	_pin=fields.pin
	_pass=fields["pass"].hex_decode()
	var link=Link.new()
	link.tcp=StreamPeerTCP.new()
	if link.tcp.connect_to_host(fields.address,fields.port)!=OK:return false
	_links[HOST_ID]=link
	return true

func _poll_link(id:int,link:Link):
	var now=Time.get_ticks_msec()
	if link.bad or now>link.timeout or (link.phase!="ready" and now-link.since>MAX_WAIT):return false
	link.tcp.poll()
	if link.tcp.get_status()==StreamPeerTCP.STATUS_CONNECTING:return true
	if link.tcp.get_status()!=StreamPeerTCP.STATUS_CONNECTED:return false
	if link.phase=="connect":
		link.tcp.set_no_delay(true)
		link.phase="cert"
		if _server:link.write(_certificate)
	if link.phase=="cert":
		var opts=_tls
		if _server:
			link.flush()
			if not link.tx.is_empty():return not link.bad
		else:
			link.read_more(4096)
			if link.rx.size()<4:return not link.bad
			var size=link.rx.decode_u32(0)
			if size<1 or size>4092:return false
			if link.rx.size()<size+4:return not link.bad
			var bytes=link.rx.slice(4)
			if bytes.size()!=size or _fingerprint(bytes)!=_pin:
				error="This invite has expired. Ask the host for a new one."
				return false
			var cert=X509Certificate.new()
			if cert.load_from_string(bytes.get_string_from_utf8())!=OK:return false
			opts=TLSOptions.client(cert,CN)
			link.rx.clear()
		link.stream=StreamPeerTLS.new()
		var err=link.stream.accept_stream(link.tcp,opts) if _server else link.stream.connect_to_stream(link.tcp,CN,opts)
		if err!=OK:return false
		link.phase="handshake"
	link.stream.poll()
	if link.stream.get_status()==StreamPeerTLS.STATUS_HANDSHAKING:return true
	if link.stream.get_status()!=StreamPeerTLS.STATUS_CONNECTED:return false
	if link.phase=="handshake":
		link.phase="invite"
		if not _server:link.write(_pass)
	if link.phase=="ready" and now-link.last_sent>5000 and link.tx.is_empty():link.write(PackedByteArray())
	link.flush()
	# Bound the amount a single connection can ask the main thread to do.
	for burst in 8:
		if link.rx.size()>=MAX_FRAME+4:break
		if not link.read_more(MAX_FRAME+16388):break
	var start=0
	for i in 96:
		if link.rx.size()-start<4:break
		var size=link.rx.decode_u32(start)
		if size>MAX_FRAME or (link.phase=="invite" and size>16):return false
		if link.rx.size()-start<4+size:break
		var frame=link.rx.slice(start+4,start+4+size)
		start+=4+size
		if link.phase=="invite":
			if _server:
				if size!=16 or not _crypto.constant_time_compare(_pass,frame):return false
				if clients()>=_limit:return false
				var reply=PackedByteArray()
				reply.resize(4)
				reply.encode_u32(0,id)
				link.write(reply)
			else:
				if size!=4:return false
				local_id=frame.decode_u32(0)
				if local_id<2 or local_id>2147483647:return false
			link.phase="ready"
			peer_connected.emit(id)
		elif size>0:
			if _incoming.size()>=512:return false
			_incoming.append([id,frame])
	if start>0:link.rx=link.rx.slice(start)
	return not link.bad

func clients():
	var total=0
	for link in _links.values():
		if link.phase=="ready":total+=1
	return total

func poll():
	if _server and _server.is_connection_available():
		var conn=_server.take_connection()
		if _links.size()<_limit+3:
			var link=Link.new()
			link.tcp=conn
			_links[_next_id]=link
			_next_id+=1
		else:conn.disconnect_from_host()
	for id in _links.keys():
		if not _poll_link(id,_links[id]):disconnect_peer(id)

func take():
	return _incoming.pop_front() if not _incoming.is_empty() else null

func send(id:int,bytes:PackedByteArray,reliable=true):
	var link=_links.get(id)
	if link==null or link.phase!="ready":return
	# Superseded positions needn't queue behind large reliable transfers.
	if not reliable and link.tx.size()>32768:return
	link.write(bytes)

func disconnect_peer(id:int):
	if not _links.has(id):return
	var link=_links[id]
	_links.erase(id)
	link.close()
	if link.phase=="ready" or id==HOST_ID:peer_disconnected.emit(id)

func close():
	if _server:_server.stop()
	for link in _links.values():
		if link.phase=="ready":link.flush()
		link.close()
	_links.clear()
	_incoming.clear()
	_pass.clear()
	invite=""
	_tls=null
	_server=null
