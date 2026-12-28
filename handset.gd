extends "res://interface/room_desk.gd"
## Diegetic destinations, transient prompts and the house directory share one keyboard focus.
const PANELS={
	"command":Vector2(680,784),"cinema":Vector2(513,728),
	"welcome":Vector2(609,727),"course":Vector2(609,709),
	"visits":Vector2(628,648),
	"seats":Vector2(682,790),"map":Vector2(1332,830),"phone":Vector2(608,670),"help":Vector2(670,752),
	"rail":Vector2(562,620),"lift":Vector2(536,548),"tea":Vector2(620,724),
	"catalogue":Vector2(757,698),"assembly":Vector2(740,687),"theatre":Vector2(492,788)
}
var phone

func show_device():
	if not phone:
		phone=preload("res://interface/communicator.gd").new()
		add_child(phone)
		phone.attach(self)
	phone.present(true)
	phone.pose(0.)

func click(pos):
	if page=="phone" and phone:return phone.press(pos)
	if page=="seats" and hit(pos)=="chart":return chart_click(pos)
	if page=="theatre":
		var name_tag=hit(pos)
		if name_tag.begins_with("mix:"):
			dragging_fader=int(name_tag.right(1))
			move_level(pos.x)
		return name_tag
	return hit(pos)

func release():
	dragging_fader=-1
	if phone and phone.dragging!="":
		phone.dragging=""
		game.save_preferences()

var last_pointer=Vector2(-100,-100)
var last_hint=""
var hint_age=0.
var requested_change=false
var closing=""
var underlay=0.0
var last_where=""
var did_move=false

func open(kind,lift=null):
	if kind=="":
		closing=page
	else:closing=""
	if kind=="phone":show_device()
	elif kind!="" and phone:phone.present(false)
	if phone:phone.dragging=""
	dragging_fader=-1
	var former=page
	nav=""
	page=kind
	if kind=="visits":begin_visit()
	if page=="seats":_seat_focus()
	if page=="map":
		reset_search()
		plane=house_level()
		if plane==1 and (game.where=="court" or game.route.target.begins_with("court/")):view_index=4
		tab_pos=plane
	elif page=="rail" and game.route.active_stop>=0:
		if game.site.train.can_select(game.route.active_stop):nav="ride:"+str(game.route.active_stop)
	elif page=="lift" and game.route.target!="":
		nav="elev"+str(game.site.plan.floor_for(game.route.target))
	if page=="department":
		page_size=Vector2(682,813) if department=="keynote" else Vector2(554,minf(813,266+60*(P.SUITES[department].size()+1)))
	elif page!="":page_size=PANELS[page]
	if lift!=null:menu_lift=lift
	hover=""
	age=0
	weights.clear()
	controls.clear()
	choices.clear()
	did_move=false
	last_pointer=get_local_mouse_position()
	if former!=page and page!="":welcome_time=0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if not game.automated:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" else Input.MOUSE_MODE_VISIBLE
	queue_redraw()

func key(event,k):
	if page=="visits" and visit_key(event,k):return true
	if page=="seats" and seat_keystroke(k):return true
	if page=="map":return search_key(event,k)
	if page=="phone":
		if k in [KEY_LEFT,KEY_RIGHT]:
			var tabs=phone.screen.TABS
			game.choose("device:"+tabs[posmod(tabs.find(phone.screen.tab)+(1 if k==KEY_RIGHT else -1),tabs.size())])
			return true
		choices=phone.screen.choices
	if page=="theatre" and desk_key(k):return true
	if k in [KEY_DOWN,KEY_UP,KEY_LEFT,KEY_RIGHT] and choices.size()>0:
		var inc=1 if k==KEY_DOWN or k==KEY_RIGHT else -1
		var idx=choices.find(nav)
		if idx<0:idx=-1 if inc==1 else 0
		nav=choices[posmod(idx+inc,choices.size())]
		hover=""
		return true
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and nav!="" and nav in choices:
		game.choose(nav)
		return true
	return false

func select(id):
	if id.begins_with("lan:"):return visit_action(id)
	if page=="map" and id.begins_with("view:"):return select_view(id)
	if page=="seats" and seat_action(id):return true
	if id=="show_controls" and game.watch and game.where=="keynote":
		open("theatre")
		return true
	if id=="seats":open("seats")
	elif id.begins_with("transport:"):
		var r=game.route
		r.prefer_stairs=id=="transport:stairs"
		r.set_destination(r.target)
	elif id.begins_with("device:"):
		phone.screen.tab=id.trim_prefix("device:")
		phone.screen.phase=0.
		nav=""
	elif id=="search":typing=true
	elif id=="erase":reset_search()
	elif id=="motion":
		motion=not motion
		game.save_preferences()
	elif id.begins_with("level"):
		reset_search()
		plane=int(id.right(1))
	elif id=="back":
		game.choose("directory")
	else:return false
	return true

func _gui_scroll(delta):
	if page=="seats":
		var field=1 if hover.begins_with("position:") or hover.begins_with("seat") or hover=="edit:1" or edit_field==1 else 0
		_seat_focus()
		_adjust_seat(field,signi(delta))
		return
	if page!="map" or not results:return
	scroll=clampi(scroll+delta,0,maxi(0,results.size()-LIMIT))

func _process(dt):
	life=maxf(0.,life-dt)
	t+=dt if motion else 0.0
	age+=dt
	tab_pos=lerpf(tab_pos,plane,1.-exp(-20*dt)) if motion else plane
	if ready_to_visit:
		title_age+=dt
		if page=="":
			welcome_time=maxf(0,welcome_time-dt)
		else:
			pointer=get_local_mouse_position()
			if dragging_fader>=0:move_level(pointer.x)
			if pointer.distance_squared_to(last_pointer)>.22:
				last_pointer=pointer
				did_move=true
				nav=""
			if did_move and nav=="":
				var previous=hover
				hover=phone.raw_hit(pointer) if page=="phone" else hit(pointer)
				if previous!=hover:
					if hover=="search" or hover.begins_with("edit:"):Input.set_default_cursor_shape(Input.CURSOR_IBEAM)
					else:Input.set_default_cursor_shape(Input.CURSOR_ARROW if hover=="" else Input.CURSOR_POINTING_HAND)
			for item in controls:
				var id=item[1]
				var on=1.0 if active(id) else 0.0
				weights[id]=move_toward(weights.get(id,0.0),on,dt*9.76) if motion else on
		if hint!=last_hint:
			hint_age=0
			last_hint=hint
		hint_age+=dt
		if closing!="" and (not motion or age>=.117):closing=""
	queue_redraw()

func _draw():
	if not font:return
	origin=Vector2.ZERO
	controls.clear()
	choices.clear()
	var mx=size.x*.5
	var my=size.y*.5
	if phone and page!="phone" and closing!="phone" and phone.shown:phone.present(false)
	if not ready_to_visit:
		box(0,0,size.x,size.y,PAPER)
		draw_texture_rect(logo,Rect2(mx-46,my-138,92,103),false,GOLD)
		cap(mx,my+34,"OAM House",INK,.5,31)
		box(mx-144,my+88,288,2,LINE)
		box(mx-144,my+88,288*loading_fraction,2,GOLD)
		draw_text(mx,my+130,loading_title,17,SOFT,light_face,.5)
		cap(mx,size.y-55,"Edition  03",SOFT,.5)
		return
	if page!="" or closing!="":
		var current=page if page!="" else closing
		var width=page_size.x
		var height=page_size.y
		var transition=1.-pow(1.-clampf(age/.227,0.,1.),3.) if page!="" else pow(1.-clampf(age/.117,0.,1.),2.)
		if not motion:transition=1.0 if page!="" else 0.0
		if current=="phone":
			if not phone:return
			var lift=smoothstep(0.,.34,age) if page!="" else transition
			if not motion:lift=1.
			box(0,0,size.x,size.y,Color(.024,.026,.02,.107*lift))
			self_modulate.a=1.
			phone.pose(lift)
			phone.draw_item()
			if life>0:_notice(mx-107,64)
			return
		var desk=current=="theatre"
		var console=current in ["assembly","theatre","cinema","command"]
		box(0,0,size.x,size.y,Color(.044,.059,.066,(.016 if desk else (.183 if console else .37))*transition))
		var pos=Vector2(size.x-width-(28 if desk else 52) if console else mx-width*.5,my-height*.5)
		pos+=Vector2(41,0)*(1.-transition) if console else Vector2(0,31)*(1.-transition)
		origin=pos.round()
		for j in range(7,0,-1):
			var r=j*2
			box(-r,7-r,width+2*r,height+2*r,Color(0,0,0,.026),10+r)
		box(0,0,width,height,BASE if desk else PAPER,10)
		edge(1,1,width-2,height-2,METAL if desk else WHITE,10)
		box(37,0,(width-74)*transition,2,GLINT)
		match current:
			"map":directory()
			"seats":seating()
			"department":department_view()
			"lift":lift_page()
			"help":menu_page()
			"visits":visits_page()
			"rail":station_page()
			"command":command_page()
			"welcome":welcome_page()
			"course":course_page()
			"cinema":cinema_page()
			"tea":cafe_page()
			"catalogue":records_page()
			"assembly":walls_page()
			"theatre":show_page()
		if closing!="" or (motion and age<.11):
			# Fade the full group together, including the text and its shadow.
			self_modulate.a=transition
		else:self_modulate.a=1.0
		origin=Vector2.ZERO
		if life>0 and notice!="":_notice(mx,minf(pos.y+height+30.,size.y-24))
		return
	self_modulate.a=1.
	if clean:return
	var p=game.player
	var train=game.site.train
	var aboard=train.inside(p.position)
	if aboard or train.driver:_train_display(train,mx)
	elif game.route.target!="":_journey()
	elif welcome_time>0: _welcome(mx)
	if game.focused:
		draw_circle(Vector2(mx,my),2.55,Color(0,0,0,.307))
		draw_circle(Vector2(mx,my),1.66,Color(1,1,1,.875))
	if life>0 and notice!="":_notice(mx,52 if not aboard else (205 if train.driver else 161))
	if hint!="" or not game.focused:
		var prompt=hint if game.focused else "Click to resume"
		if not train.driver or not game.focused:_prompt(mx,67 if aboard and train.phase in ["run","close"] and size.x>1210 else size.y-(101 if welcome_time>0 else 64),prompt)
	if welcome_time<=0 and not train.driver and not aboard:
		box(size.x-245,size.y-64,212,44,Color(.04,.063,.071,.75),5)
		keycap(size.x-233,size.y-42,"M")
		draw_text(size.x-196,size.y-36,"Map",16,WHITE,font)
		keycap(size.x-134,size.y-42,"P")
		draw_text(size.x-97,size.y-36,"Device",16,WHITE,font)
	if game.services.drink>=0:
		var d=game.services.drink
		var secs=ceili(game.services.remaining)
		var y=size.y-41
		box(30,y-22,226,44,PANEL,5)
		circle(57,y,11,STONE,1.5)
		circle(57,y,11,IVY,3.,-PI*.5,TAU*game.services.remaining/DRINKS[d][3]-PI*.5)
		draw_text(80,y+5,DRINKS[d][0],17,PAPER,font)
		draw_text(242,y+5,"%d:%02d"%[secs/60,secs%60],16,IVY,number,1.)

func _notice(mx,y):
	var w=font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+55.
	if motion:y+=9.*(1.-smoothstep(0.,.17,duration-life))
	box(mx-w*.5,y-21,w,42,DEEP,6)
	box(mx-w*.5+8,y+19,(w-16)*life/duration,2,GLINT)
	draw_text(mx,y+6,notice,18,WHITE,font,.5)

func _prompt(mx,y,msg):
	var command=msg.get_slice("    ",0)
	var has_key=command in ["E","A / D","L","R"]
	var main=msg.substr(command.length()+4) if has_key else msg
	main=main.replace("    /    ","    ·    ").replace("      L    ","       L   ").replace("   L    ","   L   ")
	var kw=59 if command=="A / D" else 31
	var w=font.get_string_size(main,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+43+(kw+15 if has_key else 0)
	var x=mx-w*.5
	if motion:y+=8.*pow(1.-clampf(hint_age/.173,0.,1.),3.)
	box(x,y-26,w,53,PANEL,7)
	if has_key:
		keycap(x+18,y,command,kw)
		x+=kw+14
	draw_text(x+21,y+6,main,19,WHITE,font)

func _welcome(mx):
	var u=minf(smoothstep(.05,.566,title_age),smoothstep(0.,.38,welcome_time)) if motion else 1.
	var x=31-28*(1.-u)
	box(x,29,302,84,Color(PANEL,PANEL.a*u),6)
	draw_texture_rect(logo,Rect2(x+20,48,39,44),false,Color(GLINT,u))
	cap(x+81,62,"OAM House",Color(WHITE,u),0.,17)
	draw_text(x+81,89,"Enter the glass doors",17,Color(STONE,u),light_face)
	box(mx-429,size.y-62,858,45,Color(PANEL,PANEL.a*u),5)
	draw_text(mx,size.y-33,"WASD   Walk       Shift   Sprint       Space   Jump       E   Use       M   Map       P   Device       Esc   Menu",17,Color(WHITE,u),font,.5)

func _journey():
	var r=game.route
	var lead=P.title(r.target)
	var line2=r.instruction
	if line2=="":line2="Follow the blue inlay"
	if r.distance>1.4 and not r.instruction:line2+="    ·    "+str(ceili(r.distance))+" m"
	var w=maxf(230,maxf(font.get_string_size(lead,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x,font.get_string_size(line2,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x))+111
	box(29,28,w,87,PANEL,7)
	if r.points.size()>1:_bearing(Vector2(73,72))
	draw_text(116,64,lead,23,WHITE,font)
	draw_text(116,91,line2,16,ICE,font)

func _bearing(center):
	var path=game.route.points
	var p=game.player
	# Look a few metres ahead so the bearing stays steady when walking beside an inlay.
	var q=path[0]
	var left=3.85
	for i in range(1,path.size()):
		var next=path[i]
		var segment=q.distance_to(next)
		if segment>left:
			q=q.move_toward(next,left)
			break
		left-=segment
		q=next
	var offset=p.global_basis.inverse()*(q-p.position)
	var dir=Vector2(offset.x,offset.z).normalized()
	if dir.length_squared()<.5:return
	var v=dir.orthogonal()
	var shade=Color("a7e3ed")
	draw_arc(center,20,0,TAU,48,Color(.655,.89,.929,.36),1.65,true)
	var a=center+dir*12
	var b=center-dir*8
	var pts=PackedVector2Array([a,b+v*8,center-dir*4,b-v*8])
	draw_colored_polygon(pts,shade)
	draw_polyline(PackedVector2Array([pts[0],pts[1],pts[2],pts[3],a]),shade,1.2,true)


func _train_display(train,mx):
	var manual=train.driver
	var travelling=train.phase in ["close","run"]
	var dest=train.target if travelling or manual else train.station
	var heading="First Goetheanum" if dest==4 else P.STATIONS[dest]
	if not travelling and not manual:
		box(mx-256,28,512,83,PANEL,7)
		cap(mx-233,56,"Garden line",GLINT)
		draw_text(mx-233,92,heading,25,WHITE,font)
		keycap(mx-1,69,"R",34,true)
		draw_text(mx+46,76,"Automatic ride",20,WHITE,font)
		return

	# Leave a direct sightline to the tunnel, destination board and desk.
	var x=28.
	var width=432
	var start=train.departure if travelling else train.station
	var remaining=absf(P.STOPS[dest]-train.car.position.x)
	var total=maxf(1.,absf(P.STOPS[dest]-P.STOPS[start]))
	var progress=clampf(1.-remaining/total,0.,1.)
	box(x,26,width,111,PANEL,7)
	var label="Ready"
	if train.phase=="close":label="Closing doors"
	elif travelling:
		label="Docking" if train.assist else ("Brake" if train.braking else ("Power" if train.powering else ("Coast" if manual else "En route")))
	cap(x+21,55,"Manual" if manual else "Automatic",GLINT)
	draw_text(x+21,90,heading,24,WHITE,font)
	draw_text(x+width-112,56,"%d m"%ceili(remaining),16,STONE,number,1.)
	draw_text(x+width-112,89,label,18,GLINT if train.braking else IVY,font,1.)
	line(x+width-91,44,x+width-91,93,Color(1,1,1,.24))
	draw_text(x+width-46,73,"%02d"%roundi(train.speed*3.6),33,WHITE,number,.5)
	draw_text(x+width-46,93,"km/h",15,STONE,font,.5)
	var left=x+23.
	var right=x+width-23.
	var position_x=lerpf(left,right,progress)
	line(left,114,right,114,SLATE,3.)
	if progress>0:line(left,114,position_x,114,IVY,3.)
	for j in range(mini(start,dest),maxi(start,dest)+1):
		var ratio=absf(P.STOPS[j]-P.STOPS[start])/total
		dot(lerpf(left,right,ratio),114,3.36,WHITE)
	dot(position_x,114,5.3,IVY)
	if not manual:
		box(size.x-199,26,171,53,PANEL,6)
		keycap(size.x-184,53,"R")
		draw_text(size.x-142,59,"Change stop",17,WHITE,font)
		return
	var edge_x=size.x-519.
	var accent=GLINT if train.will_pass() else IVY
	var is_end=train.dock_locked()
	var mode_label="Pass" if train.will_pass() else "Dock"
	var station=P.STATIONS[train.next]
	if train.next==4:station="First Goetheanum"
	var distance=ceili(absf(P.STOPS[train.next]-train.car.position.x))
	box(edge_x,26,491,149,PANEL,7)
	keycap(edge_x+18,53,"X",31,not is_end)
	draw_text(edge_x+59,59,mode_label+"   ·   "+station,20,accent,font)
	draw_text(edge_x+472,59,("Terminus" if is_end else str(distance)+" m"),16,STONE,number,1.)
	line(edge_x+19,76,edge_x+471,76,SLATE)
	var center=edge_x+245
	var y=103
	var hot=train.assist or train.demand<-.02
	var tint=GLINT if hot else IVY
	var value=train.traction if train.assist else train.demand
	keycap(edge_x+18,y,"S",31,train.braking)
	draw_text(edge_x+59,y+6,"Brake",17,WHITE,font)
	keycap(edge_x+441,y,"W",31,train.powering)
	draw_text(edge_x+430,y+6,"Power",17,WHITE,font,1.)
	for j in range(-5,6):
		var w=4 if j==0 else 16
		var selected=(j>0 and j<=roundi(value*5.)) or (j<0 and j>=roundi(value*5.))
		box(center+j*22.-w*.5,y-5.,w,10.,tint if selected else (WHITE if j==0 else SLATE),1.5)
	dot(center+train.traction*110.,y,4.,WHITE)
	var action=train.pad_command if train.pad_command!="" else train.aim_at_desk(game.player)
	var hints={
		"power":"Set full power. Space returns to coast.",
		"coast":"Return the handle to neutral.",
		"brake":"Set full brake.",
		"automatic":"Hand over to automatic drive." if travelling else "Select an automatic journey.",
		"service":"Choose a stop for automatic drive.",
		"dock":"Automatic stop at the end of the line." if is_end else ("Dock at the next reachable stop." if train.passing else "Run through intermediate stops."),
		"handle":"Drag the lever. Release to hold its position."
	}
	var note="Scroll for fine control      Space   Coast      E   Leave"
	if travelling:note="Space   Coast       E   Automatic       R   Stops"
	if train.braking and train.speed<.12:note="Brake held. Press W to move or E for automatic drive."
	if train.assist:note="Docking brake engaged"
	draw_text(center,152,hints.get(action,note),16,IVY if action!="" else STONE,font,.5)
	if game.focused and action!="":circle(mx,size.y*.5,8.8,IVY,1.6)
