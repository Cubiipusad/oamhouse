extends SceneTree
## Alignment check for the live mirror and first-person layer. No saved settings.
const B=preload("res://build.gd")
const I=preload("res://interior.gd")
const Player=preload("res://player.gd")
const Wear=preload("res://rooms/wardrobe.gd")
const Actor=preload("res://rooms/wardrobe_actor.gd")
var out
var room
var studio
var visitor
var alt
var failures=[]
var checks=0
func _initialize():call_deferred("run")

func run():
	var gui=DisplayServer.get_name()!="headless"
	var args=OS.get_cmdline_user_args()
	out=args[0] if args.size() else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(out)
	if gui:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1280,800)
	var site=Node3D.new()
	root.add_child(site)
	I.environment(site)
	room=B.new()
	site.add_child(room)
	room.name="Wardrobe"
	room.init(9.,7.,4.6)
	room.transform=Transform3D(Basis(Vector3.UP,-PI/2.),Vector3(24.,17.,-52.))
	I.build(room,"wardrobe")
	if not room.has_meta("mirror"):Wear.new().build(room,"wardrobe")
	room.box(Vector3(0,1.654,3.681),Vector3(3.649,3.351,.14),"ivory")
	room.box(Vector3(0,1.654,3.593),Vector3(.034,3.337,.095),"bronze")
	room.finish()
	studio=room.get_meta("mirror")
	visitor=Player.new()
	site.add_child(visitor)
	visitor.install()
	studio.bind(visitor,true)
	place(Vector3(0,0,.045),Vector3(0,1.172,-3.12))
	verify(studio.can_change(),"Eligible at the fitting mark")
	verify(studio.choice==4 and studio.label()=="Cascade","No persisted appearance in review")
	verify(not visitor.eye.get_cull_mask_value(18),"Player camera hides local jewel")
	verify(visitor.eye.get_cull_mask_value(17),"Mirror is visible to player")
	verify(studio.actor.figure.layers==1 and studio.actor.folded.jewel.layers==1<<17,"Jewel private, jacket visible in first person")
	if gui:
		verify(studio.reflected.get_cull_mask_value(18),"Body visible to reflected eye")
		verify(not studio.reflected.get_cull_mask_value(17),"Looking glass excluded recursively")
	for step in 7:
		var i=posmod(step+Actor.FIRST,7)
		verify(studio.actor.figure.mesh==Actor.MODELS[i],"Mesh follows choice %d"%i)
		verify(studio.nameplate.text==Actor.LABELS[i].to_upper(),"Name plate follows choice %d"%i)
		verify(studio.previews[studio.bay()].selection==i,"Display matches %d"%i)
		verify(studio.actor.figure.layers==(1 if i>=Actor.FIRST else 1<<17),"Body layer follows choice %d"%i)
		var lit=0
		for s in studio.swatches:
			if s.emission_enabled:lit+=1
		verify(lit==1 and studio.swatches[studio.bay()].emission_enabled,"Matching fitting bay illuminated %d"%i)
		studio.cycle(1)
	verify(studio.choice==4,"Forward wrap")
	studio.cycle(-1)
	verify(studio.choice==3,"Reverse wrap")
	studio.cycle(1)
	place(Vector3(0,0,2.917),Vector3(0,1.78,-3.12))
	verify(not studio.can_change(),"No interference with doorway")
	if gui:
		await shot("entry")
		place(Vector3(0,0,-.647),Vector3(0,1.261,-3.12))
		await shot("mirror")
		place(Vector3(1.131,0,-1.271),Vector3(.785,1.357,-3.12))
		studio.cycle(1)
		await shot("parallax")
		place(Vector3(0,0,-2.437),Vector3(0,1.603,-3.12))
		studio.cycle(1)
		await shot("close")
		place(Vector3(-.752,0,-1.425),Vector3(-.763,1.273,-3.12))
		studio.cycle(-2)
		studio.actor.wave()
		alt=Actor.new()
		site.add_child(alt)
		alt.fit(5)
		alt.pose(0.,room.to_global(Vector3(.417,0,-1.244)),room.global_rotation.y+.073,0.,Vector3.ZERO,false)
		await shot("shared",32)
		alt.visible=false
		place(Vector3(1.241,0,-.384),Vector3(-3.865,1.891,-.042))
		await shot("bay")
		place(Vector3(0,0,-1.573),Vector3(0,1.325,3.137))
		await shot("benches")
	else:
		place(Vector3(0,0,-1.573),Vector3(0,1.325,3.137))
	verify(not studio.can_change(),"Ignore selection while turned away")
	place(Vector3(-4.,0,.087),Vector3(0,1.172,-3.12))
	verify(not studio.can_change(),"Ignore selection beside cabinets")
	place(Vector3(0,0,0),Vector3(0,1.172,-3.12))
	visitor.sit(visitor.position,Vector3.FORWARD)
	studio.tick(.062)
	verify(not studio.can_change(),"No selection while seated")
	visitor.stand()
	for i in 15:
		place(Vector3(.752*cos(i*.7),0,-.946+sin(i*.7)),Vector3(0,1.172,-3.12))
		if gui:
			var local=room.to_local(visitor.eye.global_position)-studio.PLANE
			var image_origin=room.to_local(studio.reflected.global_position)-studio.PLANE
			verify(image_origin.is_equal_approx(Vector3(local.x,local.y,-local.z)),"Reflection plane alignment")
	room.visible=false
	studio.tick(.061)
	if gui:verify(studio.window.render_target_update_mode==SubViewport.UPDATE_DISABLED,"No render outside dressing room")
	# A round-trip is opt-in and only allowed under our isolated review
	# APPDATA directory. This never overwrites a visitor's real selection.
	if "prefs" in args and OS.get_user_data_dir().replace("\\","/").contains("/oam-identity/review-data/"):
		studio.automated=false
		studio.looks[0]=[1,1,1,4,5,2,2]
		studio.looks[1]=[2,0,0,1,3,3,2]
		studio.looks[2]=[0,2,0,2,1,0,1]
		var wardrobe=studio.looks.duplicate(true)
		studio._try_on(5)
		verify(studio._remember(),"Store all three patterns")
		studio.choice=0
		studio.looks=Actor.Fold.DEFAULTS.duplicate(true)
		studio.bind(visitor,false)
		verify(studio.choice==5 and studio.looks==wardrobe,"Local appearance preference round trip")
		for i in 3:
			verify(studio.previews[i].folded.settings==wardrobe[i],"Plinth remembers pattern %d"%i)
		var legacy=ConfigFile.new()
		legacy.set_value("person","selection",3)
		legacy.save(studio.PREFS)
		studio.bind(visitor,false)
		verify(studio.choice==3 and studio.label()=="Champagne" and studio.looks==Actor.Fold.DEFAULTS,"Open original four-companion profile")
		legacy.set_value("patterns","2",[2,956,"oops",null,-2,3,0])
		legacy.save(studio.PREFS)
		studio.bind(visitor,false)
		verify(studio.looks[2]==[2,2,1,0,2,3,0],"Invalid saved swatches revert independently")
	print("WARDROBE  ",checks-failures.size(),"/",checks,"  ",failures)
	site.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)

func place(feet,target):
	visitor.position=room.to_global(feet)
	var direction=room.to_global(target)-visitor.eye.global_position
	visitor.rotation.y=atan2(-direction.x,-direction.z)
	visitor.pitch=asin(direction.normalized().y)
	visitor.eye.rotation.x=visitor.pitch
	studio.tick(.1)

func shot(id,n=12):
	studio.actor.clock=.661
	for frame in n:
		studio.tick(1./60.)
		await process_frame
	var error=root.get_texture().get_image().save_png(out.path_join(id+".png"))
	print(id,"  ",error)

func verify(ok,title):
	checks+=1
	if not ok:failures.append(title)
