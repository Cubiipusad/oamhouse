extends SceneTree
const Wire=preload("res://visit_link.gd")
func _initialize():
	call_deferred("run")
func run():
	var a=Wire.new()
	var b=Wire.new()
	if not a.listen("127.0.0.1",52934,7):quit(1);return
	if not b.dial(Wire.parse(a.invite)):quit(2);return
	var body=Crypto.new().generate_random_bytes(65536)
	var sent=false
	var t=Time.get_ticks_msec()
	while Time.get_ticks_msec()<t+4000:
		a.poll()
		b.poll()
		if b.local_id and not sent:
			b.send(1,body)
			sent=true
		var back=a.take()
		if back!=null:
			a.send(back[0],back[1])
		var reply=b.take()
		if reply!=null and reply[1]==body:
			print("Pinned TLS loopback 65536-byte frame, id ",b.local_id)
			b.close()
			a.close()
			quit(0)
			return
		await process_frame
	print("Timeout ",a.error,"/",b.error," ",a._links," ",b._links)
	quit(3)
