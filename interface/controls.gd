extends "res://interface/visits.gd"
## Instrument panels. Each row is a single target for pointer and keyboard selection.
const FLOOR_DETAILS=["Garden line, records, assembly","Reception, public halls, library","Meeting rooms, public affairs","WEARD, council, treasury"]
const DRINKS=preload("res://amenities.gd").DRINKS

func station_page():
	var train=game.site.train
	var rolling=train.phase=="run"
	var active_trip=rolling or train.phase=="close"
	var suggest=game.route.active_stop
	var pos=train.car.position.x
	var hint_text="Choose a stop. Then take a seat or walk around."
	if rolling:hint_text="Choose a stop ahead. The train will handle the braking."
	header("Garden line","Automatic ride",hint_text)
	var dx=page_size.x-36
	line(61,212,61,496,GOLD,1.55)
	for i in P.STOPS.size():
		var y=179+i*71
		var destination=active_trip and i==train.target
		var here=not rolling and i==train.station
		var allowed=train.can_select(i)
		var key="ride:"+str(i)
		var f=zone(84,y,dx-84,66,key if allowed else "")
		var accent=allowed and (suggest==i or active(key) or destination)
		box(85,y,dx-85,65,PALE if accent else PAPER.lerp(MIST,f),4)
		var shade=TEAL if here or accent else (GOLD if allowed else LINE)
		dot(61,y+33,8.7 if here else 6.64,shade)
		if not here:dot(61,y+33,4.0,PAPER)
		elif motion:circle(61,y+33,11.+sin(t*3.),Color(.09,.42,.49,.36),1.47)
		draw_text(102,y+40,str(i+1),18,GOLD if allowed else SOFT,number)
		draw_text(139,y+41,"First Goetheanum" if i==4 else P.STATIONS[i],22,TEAL if accent else (INK if allowed or here else SOFT),font)
		if here:cap(dx-10,y+37,"Here",TEAL,1.)
		elif not allowed:
			var behind=(P.STOPS[i]-pos)*train.direction<0
			draw_text(dx-11,y+39,"Passed" if behind else "Too close",16,SOFT,font,1.)
		elif suggest==i and not destination:
			draw_text(dx-44,y+38,"On route",16,TEAL,font,1.)
			arrow(dx-20,y+32,TEAL)
		else:
			var dist="%d m"%ceili(absf(P.STOPS[i]-pos))
			draw_text(dx-43,y+39,dist,16,TEAL if destination else SOFT,number,1.)
			if destination:dot(dx-19,y+33,4.1,TEAL)
			else:arrow(dx-19,y+33,TEAL)
		if i<4:line(92,y+68,dx-8,y+68)
	if rolling:
		var run=P.STOPS[train.next]-P.STOPS[train.station]
		var part=clampf((pos-P.STOPS[train.station])/run,0,1) if absf(run)>.01 else 0.
		var current=212.+71.*lerpf(train.station,train.next,part)
		dot(61,current,10.,PAPER)
		dot(61,current,7.6,TEAL)
		dot(61,current,2.5,WHITE)
	line(35,550,dx,550)
	draw_text(36,589,"Select a stop or press 1 – 5. Press R to return." if rolling else "Press 1 – 5 to ride, or use either end desk to drive.",17,SOFT)

func lift_page():
	header("House lifts","Lift "+menu_lift.code,"Watch card active   ·   All levels available" if game.watch else "Guest card   ·   Public levels only")
	var route=game.route.target
	var suggested=game.site.plan.floor_for(route) if route!="" else -1
	for j in 4:
		var i=3-j
		var y=180+j*86
		var key="elev"+str(i)
		var here=i==menu_lift.level
		var allow=i in [1,2] or game.watch
		var f=zone(33,y,471,82,key)
		box(33,y,471,82,PALE if active(key) or (suggested==i and not here) else PAPER.lerp(MIST,f),4)
		if here:box(34,y+8,3,66,TEAL,1)
		draw_text(73,y+50,P.CODES[i],30,TEAL if here else GOLD,number,.5)
		draw_text(121,y+36,P.NAMES[i],22,INK,font)
		draw_text(121,y+61,FLOOR_DETAILS[i],16,SOFT)
		if here:draw_text(488,y+47,"Here",16,TEAL,font,1.)
		elif not allow:icon(475,y+41,"lock",GOLD)
		elif suggested==i:badge(451,y+41,"On route",TEAL,WHITE)
		elif i in [0,3]:icon(475,y+41,"tick",TEAL)
		else:arrow(475,y+41,TEAL)
		if j<3:line(36,y+84,500,y+84)

func cafe_page():
	header({"tea":"Atrium café","lantern":"The Lantern"}.get(game.where,"Members’ lounge"),"Drinks","Choose one drink. A new order replaces the previous effect.")
	for j in DRINKS.size():
		var d=DRINKS[j]
		var y=176+79*j
		var active_drink=game.services.drink==j
		var accent=Color(d[4])
		var id="serve:"+str(j)
		var f=zone(35,y,551,76,id)
		box(35,y,551,76,PALE if active_drink else PAPER.lerp(MIST,f),4)
		dot(65,y+38,18.,WHITE)
		circle(65,y+38,15.5,accent,1.61)
		dot(65,y+38,11.55,accent)
		circle(65,y+38,8.,Color(1.,1.,1.,.449),1.7,3.2,4.9)
		draw_text(98,y+33,d[0],22,INK,font)
		draw_text(98,y+57,d[2],16,SOFT)
		if j<5:
			var seconds=ceili(game.services.remaining) if active_drink else d[3]
			draw_text(530,y+44,"%d:%02d"%[seconds/60,seconds%60],18,TEAL if active_drink else GOLD,number,1.)
		arrow(560,y+38,TEAL)
		if j<5:line(36,y+77,583,y+77)
	var message="A selection of teas, coffee and water"
	for i in DRINKS.size():
		if active("serve:"+str(i)):message=DRINKS[i][1]
	draw_text(310,690,message,17,SOFT,light_face,.5)

func records_page():
	var c=game.site.parts.files.get_meta("archive")
	var ticket=c.get_meta("ticket",Vector2i(-1,-1))
	header("File archive","Request an aisle","Choose a collection. The shelves move to open its aisle and a blue light marks the file bank.")
	for i in 2:
		var x=35+355*i
		cap(x+12,207,"Left bank" if i==0 else "Right bank",GOLD)
		for j in 7:
			var y=232+54*j
			var n=i*7+j
			var key="request:"+str(n)
			var on=ticket.x==i and ticket.y==j
			var f=zone(x,y,333,53,key)
			box(x,y,333,53,PALE if on or active(key) else PAPER.lerp(MIST,f),4)
			draw_text(x+15,y+33,game.services.archive_code(n),16,TEAL,number)
			draw_text(x+79,y+33,game.services.RECORDS[i][j],19,INK,font)
			if on:icon(x+310,y+26,"tick",TEAL)
			elif active(key):arrow(x+310,y+26,TEAL)
			line(x,y+53,x+332,y+53)
	var info="Both banks ready"
	if c.moving():info="Moving shelves"
	elif ticket.x>=0:info=game.services.archive_code(ticket.x*7+ticket.y)+"   ·   Aisle open"
	dot(42,654,4.45,TEAL)
	draw_text(60,660,info,18,INK,font)
	draw_text(721,660,"Stand clear of moving shelves.",16,SOFT,light_font,1.)

func walls_page():
	var a=game.services
	header("Circular assembly","Wall displays","Choose a panel or the entire room, then select a view.")
	for j in 10:
		var x=35+j*68
		var on=a.wall==j
		var key="panel:"+str(j)
		var f=zone(x,188,60,92,key)
		box(x,188,60,92,DEEP if on else MIST.lerp(LINE,f),4)
		if j>0 and a.sheets[j-1]:
			draw_texture_rect(a.sheets[j-1],Rect2(origin+Vector2(x+4,192),Vector2(52,84)),false)
			box(x+4,244,52,32,PANEL,2)
		else:
			if j==0:
				for q in 3:edge(x+14+11*q,202,9,33,GLINT if on else GOLD,1)
			else:edge(x+20,202,20,33,GLINT if on else GOLD,2)
		draw_text(x+30,265,"All" if j==0 else "%02d"%j,17,WHITE if on or j>0 and a.sheets[j-1] else INK,font,.5)
	draw_text(36,313,"Panel 05 faces the entrance. Panel 01 is on your right as you enter.",16,SOFT)
	for j in 6:
		var x=36+113*j
		var id="picture:"+str(j)
		var f=zone(x,343,103,141,id)
		var preview=B.texture("res://art/land_%d.jpg"%j)
		var d=preview.get_size()
		var w=d.y*.96
		draw_texture_rect_region(preview,Rect2(origin+Vector2(x,344),Vector2(103,107)),Rect2((d.x-w)*.5,0,w,d.y))
		if active(id):edge(x,344,103,107,GLINT,0)
		draw_text(x+51.5,476,a.ART[j],16,TEAL if active(id) else SOFT,font,.5)
	line(35,507,704,507)
	draw_text(36,544,"Local images",21,INK,font)
	draw_text(36,574,"Drop a portrait image or a set of up to nine. Use 9∶16 for an edge-to-edge fit.",17,SOFT)
	button(35,605,325,49,"picture:-1","Restore landscape",3)
	button(375,605,330,49,"media","Choose images",1)

func menu_page():
	header("OAM House","Visitor guide")
	var rows=[
		["W A S D    /    Mouse","Walk and look around"],["Shift    /    Space","Sprint and jump"],["E   or   Click","Use a control, open a door or sit"],["L","Lock or unlock the nearest private door"],["M    /    P","Find a room or adjust the house controls"],["R    on board","Ride to a stop on automatic"],["E    at a desk","Drive the train or hand back control"],["W   /   S   /   Wheel","Set throttle or brake. Space to coast."],["X    at a desk","Switch between docking and passing stops"],["H    /    F11","Hide the interface or toggle full screen"]]
	for i in rows.size():
		var y=133+35*i
		draw_text(38,y+28,rows[i][0],18,TEAL,font)
		draw_text(234,y+28,rows[i][1],17,INK)
		line(36,y+35,637,y+35)
	var f=zone(35,491,600,44,"lan:open")
	box(35,491,600,44,PALE.lerp(Color("d1e3e2"),f),6)
	draw_text(49,519,"N",18,TEAL,font)
	draw_text(83,519,"Visit together",18,DEEP,font)
	draw_text(254,519,"Y",17,TEAL,font)
	draw_text(280,519,"Wave",17,DEEP,light_font)
	var online="visitors" in game and game.visitors and game.visitors.connected
	var state="Offline" if not online else "%d of 8 here"%game.visitors.count
	draw_text(593,519,state,16,TEAL if online else SOFT,font,1.)
	chev(615,513,TEAL)
	switcher(36,547,"sound","Sound",not game.audio.muted,260)
	switcher(352,547,"motion","Interface motion",motion,282)
	switcher(36,593,"bob","Walking motion",game.player.bob,260)
	switcher(352,593,"fast" if game.quality else "quality","Full detail",game.quality,282)
	button(35,670,121,48,"quit","Quit",3)
	button(170,670,219,48,"phone","House controls",0)
	button(403,670,232,48,"close","Resume",1)
