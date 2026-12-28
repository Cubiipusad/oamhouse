extends "res://review/workstations.gd"
## Rendered approach test. Reports scale-sensitive frame intervals, no fixed target.
func measure(segment,room,from,to,n):
	var point=s.parts[room]
	var spans=[]
	var last=Time.get_ticks_usec()
	for i in n:
		p.position=point.to_global(lerp(from,to,float(i)/float(n-1)))+.024*Vector3.UP
		p.velocity=Vector3.ZERO
		aim_at(point.to_global(Vector3(0,2.18,-7.32)))
		await process_frame
		var now=Time.get_ticks_usec()
		spans.append((now-last)*.001)
		if spans[-1]>70.:print("Spike ",spans[-1]," at ",i," in ",segment,", room ",h.where,", tick ",h.facilities.security.frames)
		last=now
	spans.sort()
	print("Camera benchmark ",segment,"   median %.2f  p95 %.2f   peak %.2f ms"%[spans[n/2],spans[int(n*.95)],spans[-1]])

func run():
	if OS.get_cmdline_user_args():folder=OS.get_cmdline_user_args()[0]
	await start_house()
	u.clean=true
	h.site.paused_clock=true
	var c=h.facilities.security
	await put(s.parts.operations.to_global(Vector3(0,0,11.12)))
	await _wait(32)
	await measure("approach","operations",Vector3(0,0,10.97),Vector3(0,0,8.45),38)
	await measure("enter","operations",Vector3(0,0,8.45),Vector3(0,0,5.1),45)
	await snapshot("ops_"+OS.get_cmdline_user_args()[1])
	await measure("live","operations",Vector3(0,0,4.9),Vector3(0,0,-1.58),76)
	await snapshot("monitor_"+OS.get_cmdline_user_args()[1])
	check(c.active and c.frames>6 and c.sensors.size()==3,"three live operators")
	for i in 3:
		var image=c.feeds[i].get_texture().get_image()
		check(image!=null and image.get_width()>400 and not c.sensors[i].get_cull_mask_value(20),"video active, no private layer")
		image.save_png(folder.path_join("cctv_"+str(i)+"_"+OS.get_cmdline_user_args()[1]+".png"))
	c.aim(1,6)
	await _wait(16)
	check(c.channel==6,"change view")
	await put(Vector3(0,0,25))
	await _wait(8)
	var old=c.frames
	await _wait(18)
	check(not c.active and old==c.frames,"no security video updates outside")
	print("Camera checks ",checks,"  failures ",errors)
	quit(1 if errors else 0)
