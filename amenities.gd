extends Node
## Services are local to a visit. Images are selected by the visitor and kept in memory.
const P=preload("res://plan.gd")
const DRINKS=[
	["Sencha","Green tea, pear and mint","Walk and sprint 30% faster",120,"749770"],
	["Darjeeling","First flush with lemon","Jump 14% higher",90,"bd853c"],
	["White peony","White tea with elderflower","Wider field of view",120,"8d948c"],
	["Jasmine","Night jasmine and orange blossom","Quieter footsteps and a steady view",150,"a07854"],
	["Espresso","Double shot, served short","Move 50% faster",45,"715140"],
	["Spring water","Still, with a slice of lime","Clear the current effect",0,"5e969b"]
]
const RECORDS=[
	["Correspondence","Minutes","Programmes","Press files","Publications","Photographs","Oral histories"],
	["Applications","Agreements","Accounts","Budgets","Procurement","Site drawings","Inventories"]
]
const ART=["Dusk","Lake","Amber","Blue hills","Valley","Dawn"]
const SCENE="keynote/panorama/01"
var game
var drink=-1
var remaining=0.0
var wall=0
var sheets=[]
var slides=[]
var slide=0
var chooser:FileDialog
var pending_room=""
var blends={}
var arrived=-1
var security
var broadcast=preload("res://rooms/broadcast.gd").new()

func attach(house):
	game=house
	name="Amenities"
	security=preload("res://rooms/watch_console.gd").new()
	add_child(security)
	security.attach(game)
	add_child(broadcast)
	broadcast.attach(game.site.parts.keynote)
	sheets.resize(9)
	get_window().files_dropped.connect(import_media)

func locate(where:String,world:Vector3) -> String:
	if not game.site.parts.has(where):return ""
	var room=game.site.parts[where]
	var p=room.to_local(world)
	match where:
		"guard":
			if p.distance_to(room.get_meta("console"))<1.261:return "camera"
		"tea","lounge","lantern":
			if room.has_meta("bar") and p.distance_to(room.get_meta("bar"))<1.7:return "tea"
		"files":
			if p.distance_to(room.get_meta("catalogue"))<1.52:return "catalogue"
		"assembly":
			if room.has_meta("console") and p.distance_to(room.get_meta("console"))<1.56:return "assembly"
		"keynote":
			if p.distance_to(Vector3(14.36,.01,38.6))<2.18:return "tickets"
			var stall=preload("res://rooms/foyer.gd").service(p)
			if stall!="":return stall
			if absf(absf(p.x)-25.216)<1.84 and absf(p.z+41.81)<1.35 and absf(p.y-1.176)<1.25:return "theatre"
			if room.has_meta("console") and p.distance_to(room.get_meta("console"))<2.19:return "theatre"
	return ""

func tick(dt:float):
	var relay=game.facilities!=null and game.facilities.projector.wants_live()
	if game.site.relay_live!=relay:
		game.site.relay_live=relay
		game.site.cull(game.player.position)
	broadcast.tick(dt,game.player.position,relay or game.ui.page=="theatre" and game.ui.show_tab==3)
	if drink>=0:
		remaining=maxf(remaining-dt,0)
		if remaining<=0:
			game.ui.alert(DRINKS[drink][0]+"   ·   Effect ended")
			_serve(-1)
	if arrived>=0 and not game.site.parts.files.get_meta("archive").moving():
		if game.where=="files":
			game.audio.play("verify",.91,-6)
			game.ui.alert("Aisle open   ·   "+archive_code(arrived))
		arrived=-1

func _serve(which:int):
	var p=game.player
	drink=which if which>=0 and DRINKS[which][3]>0 else -1
	remaining=DRINKS[drink][3] if drink>=0 else 0.0
	p.pace_multiplier=1.3 if drink==0 else (1.5 if drink==4 else 1.0)
	p.jump_multiplier=1.14 if drink==1 else 1.0
	p.fov_bias=11.0 if drink==2 else 0
	p.steady=drink==3

func archive_code(n:int):
	return ("A" if n<7 else "B")+"%02d"%[n%7+1]

func request(n:int):
	if game.visitors.connected:
		game.motion._send("bank",n)
		return
	var room=game.site.parts.files
	var c=room.get_meta("archive")
	if c.retrieve(n/7,n%7,room.to_local(game.player.position)):
		arrived=n
		game.audio.play("open",.7,-8)
		game.ui.open("")
		game.ui.alert(archive_code(n)+"   ·   Opening "+("left" if n<7 else "right")+" bank")
	else:game.ui.alert("Please wait for the shelves to stop")

func action(id:String):
	var part=id.get_slice(":",0)
	var n=int(id.get_slice(":",1))
	match part:
		"ride":
			var train=game.site.train
			var msg=train.to_station(n,game.player)
			var accepted=msg.begins_with("Automatic ride")
			if accepted:game.ui.open("")
			game.ui.alert(msg,1.64)
			game.audio.play("open" if accepted else "deny",1.22,-6)
			game.cooldown=0
		"serve":
			_serve(n)
			game.ui.open("")
			game.audio.play("verify",1.18,-5)
			game.ui.alert(DRINKS[n][0]+"    ·    "+(DRINKS[n][2] if drink>=0 else "Refreshed"))
		"request":request(n)
		"panel":wall=n
		"picture":
			if n<0:
				_assign(null)
			else:
				if not blends.has(n):
					var source=load("res://art/land_%d.jpg"%n)
					blends[n]=_fit(source.get_image(),"assembly",true)
				_assign(blends[n])
		"curtain":
			var control=game.site.parts.keynote.get_meta("theatre")
			control.set_curtain(not control.curtain_open)
		"cue":
			game.site.parts.keynote.get_meta("theatre").set_scene(n)
			if n in [1,2]:game.site.parts.keynote.get_meta("theatre").set_curtain(true)
			game.lights_tick=0.
		"media":_browse()
		"resetshow":
			slides.clear()
			slide=0
			game.information.publish(SCENE,null)
		"slide":
			if not slides.is_empty():
				slide=posmod(slide+n,slides.size())
				game.information.publish(SCENE,slides[slide][1])
		_:return false
	return true

func _assign(texture):
	for i in 9:
		if wall in [0,i+1]:
			sheets[i]=texture
			game.information.publish("assembly/wall/%02d"%(i+1),texture)

func _browse():
	if chooser and chooser.visible:return
	pending_room=game.ui.page
	if not chooser:
		chooser=FileDialog.new()
		add_child(chooser)
		chooser.use_native_dialog=true
		chooser.access=FileDialog.ACCESS_FILESYSTEM
		chooser.file_mode=FileDialog.FILE_MODE_OPEN_FILES
		chooser.filters=PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp ; Images"])
		chooser.files_selected.connect(_selected)
		chooser.canceled.connect(_cancel)
	chooser.title="Select slides" if pending_room=="theatre" else "Select wall images"
	chooser.popup_centered_ratio(.75)

func _cancel():
	pending_room=""
	game.focused=true

func _selected(paths:PackedStringArray):
	if pending_room==game.ui.page:import_media(paths)
	_cancel()

func _fit(img:Image,room:String,crop=false):
	# Interpolate within a black matte for presentations, preserving the full slide.
	var d=Vector2i(648,1152) if room=="assembly" else Vector2i(2560,862)
	if img.is_compressed():img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var a=Vector2(d)/Vector2(img.get_size())
	var f=maxf(a.x,a.y) if crop else minf(a.x,a.y)
	# Retain the slide edges inside the proscenium's curved shoulders
	# even when viewed from the extreme seats on the upper galleries.
	if room!="assembly" and not crop:f*=.91
	var m=Vector2i((Vector2(img.get_size())*f).round())
	img.resize(maxi(1,m.x),maxi(1,m.y),Image.INTERPOLATE_LANCZOS)
	var board=Image.create(d.x,d.y,false,Image.FORMAT_RGBA8)
	board.fill(Color("101517"))
	board.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),(d-img.get_size())/2)
	board.generate_mipmaps()
	return ImageTexture.create_from_image(board)

func import_media(paths:PackedStringArray):
	var mode=game.ui.page
	if mode not in ["theatre","assembly"]:return
	var selected=[]
	for path in paths:
		if selected.size()>=(12 if mode=="theatre" else (9 if wall==0 else 1)):break
		if path.get_extension().to_lower() not in ["jpg","jpeg","webp","png"]:continue
		var handle=FileAccess.open(path,FileAccess.READ)
		if not handle or handle.get_length()>24*1024*1024:continue
		handle.close()
		var img=Image.load_from_file(path)
		if not img or img.is_empty():continue
		selected.append([path.get_file(),_fit(img,mode)])
	if selected.is_empty():
		game.ui.alert("Select a PNG, JPEG or WebP under 24 MB")
		return
	if mode=="theatre":
		slides=selected
		slide=0
		game.programme.use_image()
		game.site.parts.keynote.get_meta("theatre").set_curtain(true)
	elif selected.size()==1:_assign(selected[0][1])
	else:
		for i in selected.size():
			wall=i+1
			_assign(selected[i][1])
		wall=0
	game.ui.alert("Loaded %d image%s"%[selected.size(),"" if selected.size()==1 else "s"])
	game.audio.play("verify")
