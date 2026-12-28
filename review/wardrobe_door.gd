extends "res://review/walkthrough.gd"
## Mirror stability while looking through the open doors, walking in and looking back.
## Requires a rendered device. Save before/after evidence as well as bad frames.
var room
var studio
var previous
var samples=0
var bad=0
var peak=0.
var brightest=0.
var darkest=1.
var target=""

func run():
	if DisplayServer.get_name()=="headless":
		print("Skipped. Use a rendering device.")
		quit()
		return
	var args=OS.get_cmdline_user_args()
	target=args[0] if args.size() else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(target)
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	p=h.player
	s=h.site
	s.paused_clock=true
	s.clock_hour=10.58
	studio=h.identity
	room=s.parts.wardrobe
	if "fast" in args:h.choose("fast")
	h.ui.visible=false
	await sweep()
	quit(1 if bad>0 else 0)

func sweep():
	await put(room.to_global(Vector3(0,0,4.37)),room.rotation.y)
	await ticks(60)
	for i in 72:
		var t=i/71.
		var z=lerpf(4.37,2.84,t)
		place(Vector3(.27*sin(t*TAU),.001,z),Vector3(.41*cos(t*TAU),1.412+.13*sin(t*TAU*2),-3.12))
		await RenderingServer.frame_post_draw
		await sample("entry%02d"%i,i in [2,39,71])
	for i in 24:
		var t=i/23.
		place(Vector3(.063,.001,3.518),Vector3(-2.1+4.2*t,1.37,-3.12))
		await RenderingServer.frame_post_draw
		await sample("sweep%02d"%i,i in [1,13,23])
	print("Mirror doorway frames ",samples," dark frames ",bad," | peak frame difference ",snappedf(peak,.001)," | luminance ",snappedf(darkest,.001),"–",snappedf(brightest,.001))

func place(v,look):
	p.position=room.to_global(v)
	p.velocity=Vector3.ZERO
	var direction=p.eye.global_position.direction_to(room.to_global(look))
	p.rotation.y=atan2(-direction.x,-direction.z)
	p.pitch=asin(direction.y)
	p.eye.rotation.x=p.pitch
	studio.tick(0.)

func sample(tag,save):
	var image=root.get_texture().get_image()
	var luminance=0.
	var values=[]
	var diff=0.
	var size=Vector2(image.get_size())
	var viewport=p.eye.get_viewport().get_visible_rect().size
	for j in range(-4,5):
		for i in range(-7,8):
			var point=room.to_global(studio.PLANE+Vector3(i*.224,j*.239,0.))
			var pixel=Vector2i(p.eye.unproject_position(point)*size/viewport)
			if Rect2i(Vector2i.ZERO,Vector2i(size)).has_point(pixel):
				var l=image.get_pixelv(pixel).get_luminance()
				luminance+=l
				if previous and previous.size()>values.size():diff+=absf(l-previous[values.size()])
				values.append(l)
	if values.is_empty():
		bad+=1
		return
	luminance/=values.size()
	diff/=values.size()
	previous=values
	samples+=1
	darkest=minf(luminance,darkest)
	brightest=maxf(luminance,brightest)
	peak=maxf(peak,diff)
	if luminance<.095 or diff>.25:
		bad+=1
		save=bad<=6 or save
		print("UNSTABLE ",tag," ",luminance," diff ",diff," ",h.where," ",room.to_local(p.position))
	if save:
		image.save_png(target.path_join(tag+".png"))
		var direct=studio.window.get_texture().get_image()
		if direct:
			direct.convert(Image.FORMAT_RGB8)
			direct.save_png(target.path_join(tag+"_reflected.png"))
