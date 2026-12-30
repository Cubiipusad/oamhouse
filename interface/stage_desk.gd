extends "res://interface/directory.gd"
## The booth stays dark and narrow to preserve a view of the stage. Operate the
## real theatre circuits from the faders, number row or keyboard focus.
const DESK=preload("res://rooms/halls_technical.gd")
const CHANNEL_NAMES=["House","Stage","Aisles & coves","Work lights"]
const KEY_FACE=Color("283335")
const METAL=Color("435051")
const WARM=Color("eee7d7")
const MUTED=Color("b5c1bf")
const LIVE=Color("91e2cf")
var show_tab=0
var dragging_fader=-1
var fader_x=0.
var screen_check:SubViewport
var restore_cue=0
var restore_levels=[]
var presets=[{},{},{}]
var memory=0

func _desk():
	return game.site.parts.keynote.get_meta("theatre")

func _screen_monitor():
	# Share the physical stage's material, including moving graphics, custom
	# images, and the blackout dimmer. Only draw this view when the tab is open.
	if screen_check:return
	screen_check=SubViewport.new()
	screen_check.size=Vector2i(870,294)
	screen_check.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	screen_check.own_world_3d=true
	add_child(screen_check)
	var quad=MeshInstance3D.new()
	quad.mesh=QuadMesh.new()
	quad.mesh.size=Vector2(870./294.,1.)
	quad.material_override=_desk().stage_image
	screen_check.add_child(quad)
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.
	cam.position=Vector3(0,0,2.)
	screen_check.add_child(cam)
	cam.current=true

func move_level(x):
	if page!="theatre" or dragging_fader<0:return
	var fraction=clampf((x-fader_x)/229.,0.,1.)
	_set_level(dragging_fader,snappedf(1.32*fraction,.0066))
	game.lights_tick=0.

func _set_level(index,value):
	if game.visitors.mode=="client":
		game.programme.route_panel("mix:%d:%d"%[index,roundi(value*10000.)])
	else:_desk().set_fader(index,value)

func desk_key(k):
	if k in [KEY_F1,KEY_F2,KEY_F3]:
		if not game.programme.route_panel("recall:"+str(k-KEY_F1)):_recall(k-KEY_F1)
		return true
	if k>=KEY_1 and k<=KEY_5:
		game.choose("cue:"+str(k-KEY_1))
		return true
	if k in [KEY_C,KEY_V]:
		game.choose("front" if k==KEY_C else "curtain")
		return true
	if nav.begins_with("mix:") and k in [KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END]:
		var index=int(nav.right(1))
		var value=_desk().fader_value(index)
		value+=.066 if k==KEY_RIGHT else -.066
		if k==KEY_HOME or k==KEY_END:value=0. if k==KEY_HOME else 1.32
		_set_level(index,value)
		return true
	if k in [KEY_LEFT,KEY_RIGHT] and show_tab==1 and game.services.slides:
		game.choose("slide:-1" if k==KEY_LEFT else "slide:1")
		return true
	return false

func desk_action(id):
	var token=id.get_slice(":",0)
	var pick=int(id.get_slice(":",1))
	if token=="front":
		_desk().set_main_curtain(not _desk().main_curtain_open)
		return true
	if token=="apron":
		if _can_change_deck():
			var forward=_desk().staging_index!=1 or not _desk().apron_forward
			_desk().set_staging(1)
			_desk().set_apron(forward)
		return true
	if token=="camera":
		game.services.broadcast.select(pick)
		return true
	if token in ["velvet","gel","layout","slot","store","recall"]:
		match token:
			"velvet":_desk().set_velvet(pick)
			"gel":_desk().set_gel(pick)
			"layout":
				if _can_change_deck():_desk().set_staging(pick)
			"slot":memory=pick
			"store":_record(memory)
			"recall":_recall(memory)
		game.lights_tick=0.
		return true
	if id.begins_with("desk:"):
		show_tab=int(id.right(1))
		nav=""
		return true
	if id.begins_with("mix:"):
		nav=id
		return true
	if id.begins_with("focus:"):
		_desk().set_focus(int(id.right(1)))
		return true
	if id=="cue:4":
		var desk=_desk()
		if desk.current_cue==4:
			desk.set_scene(restore_cue)
			for i in restore_levels.size():desk.set_fader(i,restore_levels[i])
		else:
			restore_cue=desk.current_cue
			restore_levels.clear()
			for j in 4:restore_levels.append(desk.fader_value(j))
			desk.set_scene(4)
		return true
	return false

func _key(x,y,w,h,id,text,selected=false,prefix="",sz=17):
	var f=zone(x,y,w,h,id)
	var marker=active(id)
	var bg=KEY_FACE.lerp(METAL,f)
	if selected:bg=WARM.lerp(WHITE,f)
	box(x,y,w,h,bg,5)
	var ink=BASE if selected else WHITE
	if prefix=="":
		draw_text(x+w*.5,y+h*.5+.323*sz,text,sz,ink,font,.5,w-7.)
	else:
		draw_text(x+14,y+h*.5+5,prefix,15,SOFT if selected else GLINT,number)
		draw_text(x+41,y+h*.5+.321*sz,text,sz,ink,font,0.,w-51.)
	if marker and nav==id:edge(x+1,y+1,w-2,h-2,GLINT,5)

func show_page():
	var desk=_desk()
	var black=desk.current_cue==4
	draw_texture_rect(logo,Rect2(origin+Vector2(28,24),Vector2(22,25)),false,GLINT)
	var header="Stage remote"
	if game.context=="theatre":
		header="Stage management" if game.site.parts.keynote.to_local(game.player.position).z<0 else "Technical balcony"
	cap(66,42,header,WARM,0.,14)
	draw_text(400,42,_time(),17,MUTED,number,1.)
	var close=zone(417,13,55,47,"close",false)
	dot(444,36,16,KEY_FACE.lerp(METAL,close))
	icon(444,36,"close",WHITE)
	line(28,67,464,67,METAL)
	for i in 4:
		var hover_key="desk:"+str(i)
		var x=28.+110.*i
		var f=zone(x,77,106,50,hover_key)
		var selected=show_tab==i or (i==2 and show_tab==4)
		draw_text(x+53,109,["Lighting","Projection","Stage","Cameras"][i],17,WHITE if selected else MUTED.lerp(WHITE,f),font,.5)
		line(x,127,x+106,127,GLINT if selected else METAL,2.24 if selected else 1.)
	if show_tab==0:_lighting(desk,black)
	elif show_tab==1:_projection(desk,black)
	elif show_tab==2:_staging(desk)
	elif show_tab==4:_placement(desk)
	else:_relay(desk)
	line(28,631,464,631,METAL)
	for i in 2:
		var above=desk.main_curtain_open if i==0 else desk.curtain_open
		var pos=desk.main_curtain_position if i==0 else desk.curtain_position
		var x=28+i*222
		var cloth="front" if i==0 else "backdrop"
		var command=("Open " if not above else "Close ")+cloth
		_key(x,644,214,47,"front" if i==0 else "curtain",command,false,"C" if i==0 else "V",17)
		box(x+4,697,206,3,METAL,1)
		if pos>.003:box(x+4,697,206*pos,3,GLINT,1)
	var f=zone(28,715,436,46,"cue:4")
	box(28,715,436,46,Color("dec99d").lerp(WHITE,f) if black else Color("0e1415").lerp(KEY_FACE,f),5)
	edge(28,715,436,46,GLINT if active("cue:4") else METAL,5)
	draw_text(44,744,"5",16,BASE if black else GLINT,number)
	draw_text(246,745,"Restore lighting" if black else "Blackout",19,BASE if black else WHITE,font,.5)

func _lighting(desk,black):
	cap(28,164,"Cues",GLINT)
	var label="Blackout" if black else ("Custom mix" if desk.customized else DESK.CUES[desk.current_cue])
	dot(461,158,3.2,GLINT if black else LIVE)
	draw_text(446,164,label,16,WARM,font,1.)
	for i in 4:
		_key(28+i%2*222,180+54*(i/2),214,46,"cue:"+str(i),DESK.CUES[i],not desk.customized and i==desk.current_cue,str(i+1),18)
	cap(28,324,"Stage focus",GLINT)
	for i in 4:
		_key(28+i*111,340,103,43,"focus:"+str(i),DESK.FOCUS[i],i==desk.current_focus,"",16)
	cap(28,426,"Levels",GLINT)
	draw_text(464,426,"Restore a cue to adjust" if black else "Drag or use the arrow keys",16,MUTED,font,1.)
	fader_x=origin.x+159.
	for i in 4:
		var y=464+i*44
		var channel="mix:"+str(i)
		var value=clampf(desk.fader_value(i)/1.32,0.,1.)
		var current=clampf(desk.levels[i]/1.32,0.,1.)
		var x=159.+value*229.
		var f=0. if black else zone(146,y-20,257,40,channel)
		draw_text(28,y+6,CHANNEL_NAMES[i],17,MUTED if black else WHITE,font)
		line(159,y,388,y,METAL,3.7)
		if current>.002:line(159,y,159+current*229.,y,LIVE,3.8)
		if not black:
			for dx in range(1,4):
				line(159+dx*57.25,y+6,159+dx*57.25,y+9,METAL,1.)
			if active(channel) or dragging_fader==i:circle(x,y,11.,GLINT,1.25)
			dot(x,y,6.2+1.04*f,WARM)
		draw_text(464,y+6,"%d%%"%roundi(100.*value),17,MUTED if black else WARM,number,1.)

func _projection(desk,black):
	var a=game.services
	cap(28,164,"Stage output",GLINT)
	draw_text(464,164,"Muted" if black else ("Live" if minf(desk.curtain_position,desk.main_curtain_position)>.99 else "Behind curtain"),16,MUTED if black else LIVE,font,1.)
	box(28,183,436,147,Color.BLACK)
	if not screen_check:call_deferred("_screen_monitor")
	else:draw_texture_rect(screen_check.get_texture(),Rect2(origin+Vector2(28,183),Vector2(436,147)),false)
	var custom=not a.slides.is_empty()
	var title=a.slides[a.slide][0] if custom else "House display"
	draw_text(28,365,title,19,WARM,font,0.,322)
	draw_text(464,365,"%d / %d"%[a.slide+1,a.slides.size()] if custom else DESK.CUES[desk.current_cue],16,MUTED,font,1.)
	if custom:
		_key(28,388,214,46,"slide:-1","Previous")
		_key(250,388,214,46,"slide:1","Next")
	else:
		draw_text(28,405,"The panorama follows the lighting cue.",17,WHITE,font)
		draw_text(28,430,"Add slides to show your own images.",17,MUTED,font)
	line(28,463,464,463,METAL)
	draw_text(28,500,"Drop up to 12 images here for this visit.",17,WHITE,font)
	draw_text(28,527,"PNG, JPEG or WebP up to 24 MB per image.",16,MUTED,font)
	_key(28,555,214,48,"resetshow","House display")
	_key(250,555,214,48,"media","Choose slides",true)

func _can_change_deck():
	var spot=game.site.parts.keynote.to_local(game.player.position)
	# A remote operator on the apron should never end up inside a prop.
	if absf(spot.x)<23.4 and spot.z< -23.3 and spot.z> -42.:
		alert("Step into the wings to change the stage layout")
		return false
	return true

func _record(index:int):
	var d=_desk()
	if d.current_cue==4:
		alert("Restore lighting to save this setup")
		return
	var mix=[]
	for i in 4:mix.append(d.fader_value(i))
	presets[index]={"cue":d.current_cue,"focus":d.current_focus,"layout":d.staging_index,"velvet":d.velvet_index,"gel":d.gel_index,"open":d.curtain_open,"main":d.main_curtain_open,"forward":d.apron_forward,"mark":d.travel.target_x,"row":d.travel.depth,"cam":game.services.broadcast.mode,"mix":mix}
	memory=index
	game.save_preferences()
	alert("Setup "+str(index+1)+" saved",1.41)

func _recall(index:int):
	var scene=presets[index]
	if scene.is_empty():
		alert("Save a setup in slot "+str(index+1)+" first",1.31)
		return
	var d=_desk()
	var to_x:int=scene.get("mark",DESK.Track.HOME_X)
	var to_row:int=scene.get("row",2 if scene.get("forward",false) else 1)
	if (d.staging_index!=scene.layout or d.travel.target_x!=to_x or d.travel.depth!=to_row) and not _can_change_deck():return
	d.set_scene(scene.cue)
	d.set_focus(scene.focus)
	d.set_staging(scene.layout)
	d.set_velvet(scene.velvet)
	d.set_gel(scene.gel)
	d.set_curtain(scene.open)
	d.set_main_curtain(scene.get("main",true))
	d.travel.aim(to_x,to_row)
	game.services.broadcast.select(scene.get("cam",0))
	for i in 4:d.set_fader(i,scene.mix[i])
	game.lights_tick=0.
	memory=index
	alert("Setup "+str(index+1)+" recalled",1.34)

func load_setups(data):
	# Keep user-chosen image files out of preferences. A memory is a lighting
	# and scenery state only. Invalid or partial slots can be ignored safely.
	if not data is Array:return
	for i in mini(3,data.size()):
		var saved=data[i]
		if not saved is Dictionary or not saved.has_all(["cue","focus","layout","velvet","gel","open","mix"]):continue
		if not saved.mix is Array or saved.mix.size()!=4 or not saved.open is bool:continue
		if saved.cue not in range(4) or saved.focus not in range(DESK.FOCUS.size()):continue
		if saved.layout not in range(DESK.STAGINGS.size()) or saved.velvet not in range(DESK.VELVETS.size()) or saved.gel not in range(DESK.GELS.size()):continue
		if not saved.get("forward",false) is bool or not saved.get("main",true) is bool or saved.get("cam",0) not in range(5):continue
		if not saved.get("mark",0) is int or not saved.get("row",1) is int:continue
		if not DESK.Track.valid(saved.get("mark",0),saved.get("row",1)):continue
		if not saved.mix.all(func(v):return (v is float or v is int) and v>=0. and v<=1.32):continue
		presets[i]=saved.duplicate(true)

func _swatches(y,caption,group,names,colours,chosen):
	cap(28,y,caption,GLINT)
	var selected=chosen
	var pointer_id=hover if hover!="" else nav
	if pointer_id.begins_with(group+":"):selected=int(pointer_id.right(1))
	draw_text(464,y,names[selected],17,WARM,font,1.)
	var stride=444./names.size()
	for i in names.size():
		var x=28.+stride*i
		var id=group+":"+str(i)
		var f=zone(x,y+12,stride-8,49,id)
		var col=Color(colours[i])
		box(x,y+12,stride-8,49,KEY_FACE.lerp(METAL,f),5)
		if chosen==i or active(id):edge(x+1,y+13,stride-10,47,WARM if chosen==i else GLINT,4)
		if i==0 and group=="gel":
			draw_text(x+(stride-8)*.5,y+42,"Auto",16,ICE,font,.5)
		else:
			box(x+7,y+19,stride-22,35,col.lerp(WHITE,f*.118),4)
			if chosen==i:icon(x+(stride-8)*.5,y+36,"tick",BASE if col.v>.64 else WHITE)

func _staging(desk):
	cap(28,164,"Stage layout",GLINT)
	for i in 4:
		_key(28+i%2*222,178+54*(i/2),214,46,"layout:"+str(i),DESK.STAGINGS[i],desk.staging_index==i,"",18)
	_swatches(312,"Curtain velvet","velvet",DESK.VELVETS,DESK.VELVET_COLORS,desk.velvet_index)
	_swatches(407,"Light colour","gel",DESK.GELS,DESK.GEL_COLORS,desk.gel_index)
	line(28,490,464,490,METAL)
	cap(28,521,"Saved setups",GLINT)
	var item=presets[memory]
	var summary="Empty" if item.is_empty() else DESK.STAGINGS[item.layout]+"   ·   "+DESK.VELVETS[item.velvet]
	draw_text(464,521,summary,16,MUTED,font,1.)
	for j in 3:
		_key(28+j*64,538,56,43,"slot:"+str(j),"F"+str(j+1),memory==j)
		if not presets[j].is_empty():dot(73+j*64,548,2.74,GOLD if memory==j else LIVE)
	_key(229,538,106,43,"store", "Save" if item.is_empty() else "Update")
	if item.is_empty():draw_text(403,565,"Recall",17,Color("809399"),font,.5)
	else:_key(343,538,121,43,"recall","Recall")
	_apron_control(desk,595)

func _apron_control(desk,y):
	var away=desk.apron_forward
	_key(28,y-19,207,43,"desk:4","Lectern position   ›",false,"",17)
	_key(245,y-19,219,43,"apron","Move back" if away and desk.staging_index==1 else "Bring to front",false,"",17)

func _placement(desk):
	var rail=desk.travel
	var travel=DESK.Track
	var state="Parked" if desk.staging_index!=1 else rail.status()
	cap(28,164,"Lectern",GLINT)
	draw_text(464,164,state,16,MUTED,font,1.)
	draw_text(28,199,"Audience view",17,WHITE,font)
	draw_text(464,199,"Tap a mark to move",16,MUTED,font,1.)
	for row in 3:
		for col in 3:
			var x=travel.MARKS[col]
			var chosen=desk.staging_index==1 and rail.target_x==x and rail.depth==row
			var text=travel.ROWS[row]+" "+["left","centre","right"][col]
			_key(28+148*col,216+52*row,140,46,"mark:%s:%s"%[x,row],text,chosen,"",16)
	line(28,394,464,394,METAL)
	var rel=(rail.point.x+10.)/20.
	dot(35.+422.*rel,394,5.9,LIVE)
	draw_text(28,429,"Target",17,MUTED,font)
	draw_text(464,429,travel.ROWS[rail.depth]+"    /    "+travel.side(rail.target_x),17,WHITE,font,1.)
	_key(28,447,140,47,"mark:%s:%s"%[maxi(-travel.LIMIT,rail.target_x-500),rail.depth],"0.5 m left")
	_key(176,447,140,47,"mark:%s:%s"%[mini(travel.LIMIT,rail.target_x+500),rail.depth],"0.5 m right")
	var hold=rail.state==travel.State.HOLD
	_key(324,447,140,47,"resume" if hold else "hold","Resume" if hold else "Hold",hold)
	draw_text(28,526,"Clear the carriage path before moving.",16,WARM,font)
	draw_text(28,550,"The front curtain lifts for the lectern.",16,MUTED,font)
	_key(28,573,214,42,"desk:2","Stage settings")
	_key(250,573,214,42,"focus:1","Follow lectern",desk.current_focus==1)

func _relay(desk):
	var f=game.services.broadcast
	cap(28,164,"Stage relay",GLINT)
	draw_text(464,164,"Live   /   "+f.NAMES[f.mode],16,LIVE,font,1.)
	box(28,182,436,245,Color.BLACK)
	if f.output and f.drawn>0:draw_texture_rect(f.output.get_texture(),Rect2(origin+Vector2(28,182),Vector2(436,245)),false)
	for i in 5:
		var x=28.+(i%3)*148. if i<3 else 28.+(i-3)*222.
		var y=442 if i<3 else 495
		_key(x,y,140 if i<3 else 214,45,"camera:"+str(i),f.NAMES[i],i==f.mode)
	draw_text(28,568,"Foyer, galleries, wings and technical balcony",16,MUTED,font)
	_apron_control(desk,599)
