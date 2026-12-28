extends "res://interface/controls.gd"
## The desk panels borrow the handset palette and focus traversal. Only the
## physical projection and operations consoles expose their local controls.

func command_page():
	var wall=game.facilities.security
	header("The Watch    /    Operations","Security control")
	var selected=wall.VIEWS[wall.channel][0]
	var tile=Rect2(origin+Vector2(35,154),Vector2(384,216))
	box(35,154,384,216,BASE,6)
	if not wall.feeds.is_empty():
		draw_texture_rect(wall.feeds[1].get_texture(),tile,false)
	else:
		cap(227,265,selected,STONE,.5)
	box(35,370,384,43,DEEP,0)
	dot(55,391,4.5,IVY)
	cap(70,396,selected,WHITE,0.,13)
	draw_text(403,397,"CAM  %02d"%(wall.channel+1),15,STONE,number,1.)
	for i in wall.VIEWS.size():
		var y=151+i*33.2
		var hot=wall.channel==i
		var id="routecam/"+str(i)
		var f=zone(435,y,210,32,id)
		box(435,y,210,32,PALE if hot else PAPER.lerp(MIST,f),3)
		draw_text(449,y+22,"%02d"%(i+1),14,TEAL if hot else GOLD,number)
		draw_text(484,y+22,wall.VIEWS[i][0],17,TEAL if hot else INK,font)
		if hot:dot(627,y+16,3.8,TEAL)
		if nav==id:edge(435,y,210,32,GOLD,3)
	cap(36,455,"Room doors",GOLD)
	draw_text(645,455,"Manual and lockable doors",15,SOFT,light_font,1.)
	line(35,470,645,470)
	for i in 4:
		var y=480+60*i
		var group=[1,2,3,0][i]
		var stats=wall.status(group)
		badge(56,y+21,P.CODES[group])
		draw_text(87,y+17,P.NAMES[group],18,INK,font)
		var summary="%d open  ·  %d closed"%[stats[1],stats[0]-stats[1]]
		if stats[3]:summary+="  ·  %d locked"%stats[2]
		draw_text(87,y+39,summary,15,SOFT)
		var key="doors/"+str(group)+"/"
		if stats[0]:
			button(374,y+1,117,42,key+"close","Close",3,17)
			if stats[3]:
				var secure=stats[2]<stats[3]
				button(500,y+1,145,42,key+("secure" if secure else "release"),"Close and lock" if secure else "Unlock",2 if secure else 0,17)
			else:draw_text(572,y+27,"Manual only",16,SOFT,light_font,.5)
		else:draw_text(645,y+26,"Automatic only",16,SOFT,light_font,1.)
		line(35,y+52,645,y+52)
	draw_text(35,753,"Gates stay active. Private rooms still require a card.",16,SOFT)

func _dial_row(y,title,id,value,limit):
	draw_text(36,y+23,title,18,INK,font)
	draw_text(425,y+23,"%d%%"%roundi(value*100.),16,TEAL,number,1.)
	button(173,y-6,41,43,"cinema/"+id+"-","−",3,22)
	button(437,y-6,41,43,"cinema/"+id+"+","+",3,22)
	box(229,y+13,123,4,LINE,2)
	var x=123*value/limit
	box(229,y+13,x,4,TEAL,2)
	dot(229+x,y+15,5.,TEAL)

func cinema_page():
	var d=game.facilities.projector
	header("Member cinema","Projection")
	for j in 3:
		var x=35+151*j
		var key=["slides","live","film"][j]
		button(x,145,141,43,"cinema/"+key,["Course","Keynote","Local film"][j],1 if d.source==key else 0)
	box(35,205,443,103,DEEP,6)
	dot(57,232,4,IVY if d.source!="blank" else GLINT)
	draw_text(71,238,d.status,16,STONE,light_font,0.,298)
	if d.source=="film":draw_text(460,238,d.timecode,16,ICE,number,1.)
	if d.source=="slides":draw_text(460,238,"%d  /  %d"%[d.index+1,d.TITLES.size()],17,STONE,number,1.)
	draw_text(54,283,d.title,26,WHITE,font,0.,406)
	if d.source=="slides":
		button(35,323,133,43,"cinema/prev","Previous",3)
		button(177,323,153,43,"cinema/next","Next slide",2)
		button(339,323,139,43,"cinema/blank","Screen off",3)
	elif d.source=="film":
		button(35,323,127,43,"cinema/open","Open .ogv",3)
		var action="pause" if d.playing or d.paused else "play"
		button(170,323,111,43,"cinema/"+action,"Resume" if d.paused else ("Pause" if d.playing else "Play"),2)
		button(289,323,79,43,"cinema/stop","Stop",3)
		button(376,323,102,43,"cinema/blank","Blank",3)
	elif d.source=="blank":
		button(35,323,443,43,"cinema/blank","Restore programme",2)
	else:
		draw_text(37,351,"Live feed from the stage",17,SOFT)
		button(340,323,138,43,"cinema/blank","Screen off",3)
	line(36,390,478,390)
	_dial_row(417,"Room lights","light",d.light,1.45)
	_dial_row(480,"Projector","bright",d.brightness,1.5)
	_dial_row(543,"Film volume","volume",d.volume,1.)
	button(35,611,247,48,"cinema/dim","Restore lights" if d.light<=.31 else "Dim for screening",2)
	button(292,611,186,48,"close","Done",1)
	draw_text(256,697,"Local playback uses Ogg Theora (.ogv) files.",16,SOFT,light_font,.5)

func _desk_row(y,id,label,sub):
	var f=zone(34,y,540,70,"visit:"+id)
	box(34,y,540,70,PAPER.lerp(PALE,f),5)
	draw_text(46,y+28,label,20,INK,font)
	draw_text(46,y+52,sub,16,SOFT)
	arrow(546+f*7,y+35,TEAL)
	line(36,y+70,572,y+70)

func welcome_page():
	header("Visitor information","Welcome to OAM House")
	draw_text(36,169,"Start at the screening circle. The doors open when the light",18,INK)
	draw_text(36,195,"turns green. You can visit the public floor without a card.",18,INK)
	draw_text(36,239,"Both wings meet at reception. The atrium, café and bookshop",18,INK)
	draw_text(36,265,"are straight ahead. Staff areas have their own card readers.",18,INK)
	cap(36,314,"Show a route",GOLD)
	line(35,333,573,333)
	_desk_row(334,"reception","Reception","Screening and main desk")
	_desk_row(405,"waiting1","West wing","Visitor services and consultations")
	_desk_row(476,"waiting2","East wing","Registration and classes")
	_desk_row(547,"tea","Atrium café","Drinks and places to sit")
	button(35,643,539,48,"map","All destinations",1)

func course_page():
	var reel=game.facilities.projector
	header("Course library    /    01","First visit","Member orientation     ·     Course pack")
	for j in reel.TITLES.size():
		var y=188+j*83
		var live=reel.source=="slides" and reel.index==j
		box(35,y,539,81,PALE if live else PAPER,5)
		draw_text(49,y+31,"%02d"%(j+1),16,TEAL if live else GOLD,number)
		draw_text(92,y+29,reel.TITLES[j],20,INK,font)
		for i in 2:draw_text(93,y+50+19*i,reel.LESSONS[j][i],16,SOFT)
		if live:dot(550,y+21,4.5,TEAL)
	button(35,628,261,44,"visit:cinema","Back to the cinema",2)
	button(306,628,268,44,"visit:bookshop","Find the bookshop",2)
