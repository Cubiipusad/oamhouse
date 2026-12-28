extends Node
## Members' cinema. A single programme surface drives the projection wall
## and the operator's confidence monitor. Nothing is persisted or uploaded.
const TITLES=["Welcome to the House","Finding a room","Joining a session","At the lectern","The garden line"]
const LESSONS=[
	["Start at reception. Choose a wing on the map,","or ask for a route to a specific room."],
	["Press M and select a destination.","Follow the light in the floor to the next turn."],
	["Approach an empty seat and press E to sit.","Press E again when you are ready to leave."],
	["Check the programme screen from the booth.","Dim the room before starting a film or relay."],
	["At the platform, board the train and press R.","Choose a stop for an automatic journey."]
]
const FILM="film"
const SLIDES="slides"
const LIVE="live"
const BLANK="blank"
const DEFAULT_LEVEL=1.106
var stand:Node3D
var travel:=1.
var _datum:=0.
var _key:SpotLight3D
var source=SLIDES
var index=0
var title=TITLES[0]
var status="Member training"
var filename=""
var playing=false
var paused=false
var volume=.32
var brightness=1.
var light=1.
var timecode="00:00"
var choosing=false
var room
var game
var screen:ShaderMaterial
var player:VideoStreamPlayer
var chooser:FileDialog
var output:SubViewport
var deck:Control
var _feed:Texture2D
var override_texture:Texture2D:
	set(tex):
		override_texture=tex
		if screen:_show(_feed)
var _lesson=-1
var _signal=-1.
var _dim_restore=1.
var _audio_gain=.0
var _fade=.0
var _active=false
var _return_to=SLIDES
var _resume=false
var _film_file=""


func attach(house):
	name="Projection"
	game=house
	room=game.site.parts.cinema
	screen=room.get_meta("cinema_screen")
	stand=room.get_meta("lift_lectern")
	_datum=stand.position.y
	_key=room.get_meta("speaker_lamp")
	# Keep a published lectern feed attached to the moving tablet.
	for anchor in room.get_children():
		if anchor is Marker3D and anchor.get_meta("category","")=="tablet" and anchor.position.z< -4.:
			anchor.reparent(stand,true)
	light=game.site.power.get("cinema",1.)
	_dim_restore=maxf(light,.75)
	# Allocate a drawing surface only when the cinema is actually visible.
	_sync(false)


func wants_live()->bool:
	return source==LIVE and game!=null and game.where=="cinema"


func action(id:String)->String:
	id=id.trim_prefix("cinema/")
	match id:
		"prev","next","slides":
			if id!="slides":index=posmod(index+(-1 if id=="prev" else 1),TITLES.size())
			_select(SLIDES)
		"live":_select(LIVE)
		"open":_open()
		"film":
			if _film_file=="":_open()
			else:_select(FILM)
		"play":
			if not _start():return status
		"pause":
			if source!=FILM or not player or not player.is_playing():return "Start a film first"
			player.paused=not player.paused
			_resume=false
			_flags()
		"stop":
			if player:
				player.stop()
				player.paused=false
				_resume=false
			timecode="00:00"
			if source==FILM:
				playing=false
				paused=false
				status="Stopped"
				_show(null)
		"volume-","volume+":
			volume=clampf(snappedf(volume+(.05 if id.ends_with("+") else -.05),.01),0.,1.)
		"bright-","bright+":
			brightness=clampf(snappedf(brightness+(.1 if id.ends_with("+") else -.1),.01),.25,1.5)
		"dim","light-","light+":
			light=game.site.power.get("cinema",1.)
			if id=="dim":
				if light<=.31:light=_dim_restore
				else:
					_dim_restore=light
					light=.18
			else:light=clampf(snappedf(light+(.15 if id.ends_with("+") else -.15),.01),.1,1.45)
			game.site.power["cinema"]=light
			game.lights_tick=0.
		"blank":
			_select(_return_to if source==BLANK else BLANK)
		_:return ""
	_sync(room.is_visible_in_tree())
	return ""


func _select(channel:String):
	if source==channel:
		if source==SLIDES:
			title=TITLES[index]
			status="Member training"
		return
	if source!=BLANK:_return_to=source
	if player and player.is_playing():
		if source==FILM:
			_resume=not player.paused
			player.paused=true
		elif channel==FILM and _resume:
			player.paused=false
			_resume=false
	source=channel
	_fade=.0
	_show(null)
	_flags()
	match channel:
		SLIDES:
			title=TITLES[index]
			status="Member training"
		LIVE:
			title="Keynote hall"
			status="Connecting to stage"
		FILM:
			title=filename.get_basename()
			if not playing and not paused:status="Ready"
		BLANK:
			title="Screen off"
			status="Blank"


func _show(tex:Texture2D):
	if screen==null:return
	_feed=tex
	var active=override_texture if override_texture else tex
	screen.set_shader_parameter("feed",active)
	screen.set_shader_parameter("show_feed",active!=null)
	screen.set_shader_parameter("house_cue",4 if source==BLANK and not override_texture else 0)


func _sync(draw:bool):
	if not screen:return
	if source==SLIDES:
		title=TITLES[index]
		if draw and DisplayServer.get_name()!="headless":
			if not output:
				output=SubViewport.new()
				output.name="Orientation deck"
				output.size=Vector2i(1536,864)
				output.disable_3d=true
				output.render_target_update_mode=SubViewport.UPDATE_DISABLED
				add_child(output)
				deck=Lesson.new()
				deck.size=Vector2(output.size)
				output.add_child(deck)
			if _lesson!=index:
				_lesson=index
				deck.page=index
				deck.queue_redraw()
				output.render_target_update_mode=SubViewport.UPDATE_ONCE
			_show(output.get_texture())
	elif source==LIVE:
		var stage=game.services.broadcast
		var relay=stage.output
		if relay and stage.enabled:
			if _feed!=relay.get_texture():_show(relay.get_texture())
			status="Live  /  "+stage.NAMES[stage.mode]
		else:
			if _feed:_show(null)
			status="Connecting to stage"
	elif source==FILM:
		if player and player.is_playing():
			var tex:=player.get_video_texture()
			if tex!=null and tex.get_width()>0 and tex.get_height()>0 and _feed!=tex:_show(tex)
	else:_show(null)


func _lift(dt:float):
	var teaching=(_return_to if source==BLANK else source)==SLIDES
	var target:=1. if teaching else 0.
	if travel==target:return
	if teaching and game is Node and game.get("player")!=null:
		# Never rise into the player. If someone steps onto a partly raised
		# platform, reverse the motor and retry once the recess is clear.
		var feet:Vector3=stand.to_local(game.player.global_position)
		if absf(feet.x)<1.172 and absf(feet.z)<.907 and absf(feet.y)<4.:target=.0
	if travel==target:return
	travel=move_toward(travel,target,dt*.741)
	var stage=smoothstep(.0,1.,travel)
	stand.position.y=_datum-1.697*(1.-stage)
	stand.visible=travel>.0
	_key.light_color=Color.BLACK.lerp(Color("ffebcf"),smoothstep(.137,.912,stage))

func tick(dt:float):
	if room==null or not is_instance_valid(room):return
	_lift(dt)
	var visible:bool=room.is_visible_in_tree()
	var hear:bool=game.where=="cinema"
	if visible!=_active or source in [LIVE,FILM] or (visible and source==SLIDES and index!=_lesson and DisplayServer.get_name()!="headless"):
		_active=visible
		if visible or source==LIVE:_sync(visible)
	light=game.site.power.get("cinema",1.)
	if visible:
		_fade=move_toward(_fade,1.,dt*6.)
		var target:float=brightness*DEFAULT_LEVEL*smoothstep(0.,1.,_fade)
		if _signal!=target:
			_signal=target
			screen.set_shader_parameter("output_level",_signal)
	if not player:return
	if source==FILM and player.is_playing():
		var t:=maxi(0,floori(player.stream_position))
		timecode="%02d:%02d"%[t/60,t%60]
		_flags()
	var wanted:float=volume*game.audio.gain() if hear and source==FILM and playing else 0.
	_audio_gain=lerpf(_audio_gain,wanted,1.-exp(-dt*11.))
	player.volume_db=linear_to_db(maxf(.00001,_audio_gain))


func _open():
	if choosing:return
	if DisplayServer.get_name()=="headless":
		status="Choose a local .ogv file in the desktop app"
		return
	if not chooser:
		chooser=FileDialog.new()
		add_child(chooser)
		chooser.title="Select a local Ogg Theora film"
		chooser.use_native_dialog=true
		chooser.access=FileDialog.ACCESS_FILESYSTEM
		chooser.file_mode=FileDialog.FILE_MODE_OPEN_FILE
		chooser.filters=PackedStringArray(["*.ogv ; Ogg Theora video"])
		chooser.file_selected.connect(load_file)
		chooser.canceled.connect(_cancel)
	choosing=true
	chooser.popup_centered_ratio(.75)


func _cancel():
	choosing=false


func load_file(path:String)->bool:
	choosing=false
	# Verify the Ogg identification packet before handing the file to Godot.
	# The cue already running is kept intact for invalid and unsupported files.
	if path.get_extension().to_lower()!="ogv" or not FileAccess.file_exists(path):
		status="Choose an Ogg Theora video (.ogv)"
		return false
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f:
		status="The film could not be opened"
		return false
	var header:=f.get_buffer(mini(131072,f.get_length()))
	f.close()
	var theora:=false
	if header.size()>=64 and header.slice(0,4).get_string_from_ascii()=="OggS":
		var pos:=header.find(128,25)
		while pos>=0 and pos+7<header.size():
			if header.slice(pos+1,pos+7).get_string_from_ascii()=="theora":
				theora=true
				break
			pos=header.find(128,pos+1)
	if not theora:
		status="This file has no Theora video track"
		return false
	if not player:
		player=VideoStreamPlayer.new()
		player.name="Local film"
		player.expand=true
		player.size=Vector2.ONE
		player.mouse_filter=Control.MOUSE_FILTER_IGNORE
		player.visible=false
		player.volume_db=-100.
		player.finished.connect(_ended)
		add_child(player)
	var stream=VideoStreamTheora.new()
	stream.file=path
	if player.is_playing():player.stop()
	player.paused=false
	player.stream=stream
	_film_file=path
	filename=path.get_file()
	title=filename.get_basename()
	timecode="00:00"
	_resume=false
	return _start()


func _start()->bool:
	if not player or _film_file=="":
		_open()
		return false
	_select(FILM)
	if player.paused:player.paused=false
	if not player.is_playing():player.play()
	if not player.is_playing():
		playing=false
		paused=false
		status="The film could not be decoded"
		return false
	_resume=false
	_flags()
	_sync(true)
	return true


func _flags():
	paused=source==FILM and player!=null and player.is_playing() and player.paused
	playing=source==FILM and player!=null and player.is_playing() and not player.paused
	if playing:status="Playing"
	elif paused:status="Paused"


func _ended():
	playing=false
	paused=false
	_resume=false
	if source==FILM:
		status="Finished"
		_show(null)


func _exit_tree():
	if player:player.stop()
	if screen:
		screen.set_shader_parameter("show_feed",false)
		screen.set_shader_parameter("feed",null)
		screen.set_shader_parameter("house_cue",0)


## A small, original induction deck. Draw once at each change of page.
class Lesson extends Control:
	const B=preload("res://build.gd")
	const PAPER=Color("fcf1da")
	const GOLD=Color("ddb77e")
	const SKY=Color("9ccfca")
	const EDGE=Color("385854")
	const INK=Color("102929")
	var page=0

	func _type(at:Vector2,copy:String,px:int,ink:Color,bold=false,tracked=false):
		var face=B.sign_face(.128 if tracked else .006,546 if bold else 412)
		draw_string(face,at,copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

	func _draw():
		draw_rect(Rect2(Vector2.ZERO,size),INK)
		var a:=Color("264747")
		for k in range(26,0,-1):
			draw_circle(Vector2(1133,342),31.*k,INK.lerp(a,1.-float(k)/26.))
		draw_line(Vector2(89,129),Vector2(1445,129),EDGE,2.)
		_type(Vector2(89,92),"MEMBER TRAINING",28,GOLD,true,true)
		_type(Vector2(1218,92),"OAM  HOUSE",26,PAPER,true,true)
		_type(Vector2(89,269),"ORIENTATION     /     %02d"%(page+1),26,SKY,true,true)
		_type(Vector2(85,387),TITLES[page],71,PAPER,true)
		for k in 2:_type(Vector2(89,486+52*k),LESSONS[page][k],34,PAPER)
		for k in TITLES.size():
			var a0:=89.+k*146.
			draw_line(Vector2(a0,734),Vector2(a0+136.,734),GOLD if k==page else EDGE,6. if k==page else 3.)
		_type(Vector2(89,789),"GROUND FLOOR    /    CINEMA",21,GOLD,true,true)
		draw_set_transform(Vector2(1182.,440.))
		draw_arc(Vector2.ZERO,259.,.14,TAU-.14,184,EDGE,2.,true)
		draw_arc(Vector2.ZERO,247.,.08,TAU-.08,184,GOLD,3.,true)
		draw_circle(Vector2(247.,0.),7.,GOLD,true,-1.,true)
		_diagram()

	func _path(points:Array,c:Color=GOLD,w:float=4.):
		draw_polyline(PackedVector2Array(points),c,w,true)

	func _ring(r:float,c:Color=GOLD,w:float=4.,centre:Vector2=Vector2.ZERO):
		draw_arc(centre,r,0.,TAU,100,c,w,true)

	func _diagram():
		match page:
			0:
				# Plan of the central ring desk and the two public wings.
				for radius in [142.,157.]:
					for j in 4:draw_arc(Vector2.ZERO,radius,.281+j*PI*.5,PI*.5-.281+j*PI*.5,34,SKY,3.,true)
				for j in 4:
					for signum in [-1.,1.]:
						var guide:=Vector2(138.,signum*37.).rotated(j*PI*.5)
						draw_line(guide,guide+Vector2(56.,0).rotated(j*PI*.5),SKY,3.,true)
				_ring(79.)
				_ring(64.,GOLD,2.)
				_ring(31.,SKY,4.)
				for i in 16:draw_circle(Vector2(96.,0).rotated(i*TAU/16.),3.,PAPER,true,-1.,true)
			1:
				for x in [-116,-43,21,113]:
					draw_rect(Rect2(x,-127,58,83),SKY,false,2.,true)
				draw_rect(Rect2(-123,37,149,79),SKY,false,2.,true)
				draw_rect(Rect2(44,37,104,79),SKY,false,2.,true)
				_path([Vector2(-165,89),Vector2(-165,-3),Vector2(141,-3),Vector2(141,-89)],GOLD,7.)
				_ring(11.,GOLD,4.,Vector2(-165,89))
				_ring(21.,GOLD,4.,Vector2(141,-89))
				draw_circle(Vector2(141,-89),9.,PAPER,true,-1.,true)
			2:
				for row in 4:
					for col in 5:
						var p:=Vector2((col-2)*61.,row*60.-68.)
						var c:=GOLD if row==1 and col==3 else SKY
						draw_arc(p,21.,0.,PI,28,c,4.,true)
						draw_line(p+Vector2(-21,0),p+Vector2(-21,-18),c,4.,true)
						draw_line(p+Vector2(21,0),p+Vector2(21,-18),c,4.,true)
						if c==GOLD:draw_circle(p,8.,GOLD,true,-1.,true)
				draw_arc(Vector2(0,-657),548.,1.32,PI-1.32,42,GOLD,6.,true)
			3:
				draw_rect(Rect2(-162,-118,324,182),SKY,false,4.,true)
				draw_rect(Rect2(-149,-106,298,157),SKY,false,1.,true)
				_path([Vector2(-42,3),Vector2(95,3),Vector2(95,31),Vector2(79,31),Vector2(67,137),Vector2(-14,137),Vector2(-26,31),Vector2(-42,31),Vector2(-42,3)],GOLD,5.)
				draw_line(Vector2(-42,31),Vector2(88,31),GOLD,3.,true)
				_path([Vector2(-4,3),Vector2(-4,-19),Vector2(27,-37)],GOLD,4.)
				draw_circle(Vector2(30,-38),5.,PAPER,true,-1.,true)
			4:
				draw_arc(Vector2(0,-82),88.,PI,TAU,80,SKY,4.,true)
				for signum in [-1.,1.]:
					draw_line(Vector2(signum*94,81),Vector2(signum*146,143),GOLD,4.,true)
					draw_circle(Vector2(signum*47,51),12.,GOLD,false,4.,true)
				draw_rect(Rect2(-89,-86,178,173),SKY,false,4.,true)
				draw_rect(Rect2(-68,-66,136,78),GOLD,false,4.,true)
				draw_line(Vector2(-122,108),Vector2(122,108),GOLD,4.,true)
				draw_line(Vector2(-144,136),Vector2(144,136),GOLD,4.,true)
