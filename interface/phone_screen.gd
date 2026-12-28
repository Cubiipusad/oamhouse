extends "res://interface/palette.gd"
## Rendered on the glass of the three-dimensional handset.
const TABS=["Home","Climate","Access","Sound"]
var tab="Home"
var phase=1.0
var accent=Color("234d56")
var display_hour=10.
func _process(dt):
	phase=minf(1.,phase+dt*5.69)
	if not motion:phase=1.
	for item in controls:weights[item[1]]=move_toward(weights.get(item[1],.0),1. if active(item[1]) else 0.,dt*10.)
	if game and game.loaded:display_hour=lerpf(display_hour,game.site.clock_hour,1.-exp(-dt*14.))

func _draw():
	if not game or not game.loaded:return
	controls.clear()
	choices.clear()
	origin=Vector2.ZERO
	box(0,0,420,758,PAPER)
	draw_text(39,36,_time(),18,INK,font)
	box(157,14,106,28,Color("090b0b"),14)
	box(176,25,47,5,Color("1c2022"),3)
	dot(244,28,6,Color("16252e"))
	dot(245,27,2,Color("24425a"))
	for k in 4:box(324+k*5,33-3*k,3.,3*(k+1),INK,1)
	edge(355,21,25,14,SOFT,4)
	box(358,24,18,8,INK,2)
	box(381,25,2.4,6,SOFT,1)
	draw_texture_rect(logo,Rect2(30,69,24,27),false,GOLD)
	cap(67,88,"OAM   /   "+tab,SOFT,0.,13)
	var f=zone(339,59,54,48,"close")
	dot(369,82,18,MIST.lerp(LINE,f))
	icon(369,82,"close",INK)
	origin.y=roundf(19.*pow(1.-phase,3.))
	match tab:
		"Home":_home()
		"Climate":_climate()
		"Access":_access()
		"Sound":_sound()
	origin=Vector2.ZERO
	line(26,645,394,645,LINE)
	for i in TABS.size():
		var x=21+i*95.
		var id="device:"+TABS[i]
		var w=zone(x,651,92,75,id)
		var c=TEAL if tab==TABS[i] else SOFT
		if w>.01:box(x+6,658,80,67,Color(MIST,w),13)
		if tab==TABS[i]:box(x+20,644,53,3,TEAL,2)
		_device_icon(x+46,677,i,c)
		draw_text(x+46,713,TABS[i],16,c,font,.5)
	zone(122,728,176,26,"close",false)
	box(144,738,132,5,INK,3)

func _device_icon(x,y,i,c):
	match i:
		0:
			line(x-11,y-1,x,y-11,c,2)
			line(x+11,y-1,x,y-11,c,2)
			for k in [-8,8]:line(x+k,y-2,x+k,y+10,c,2)
			line(x-8,y+10,x+8,y+10,c,2)
			box(x-2,y+3,4,7,c)
		1:
			circle(x,y,5,c,1.91)
			for j in 8:
				var v=Vector2.from_angle(PI*.25*j)
				line(x+8*v.x,y+8*v.y,x+12*v.x,y+12*v.y,c,1.95)
		2:
			edge(x-13,y-9,26,18,c,4)
			box(x-10,y-4,20,3,c)
			box(x-9,y+2,7,1.6,c)
		3:
			for j in 5:
				var h=[5,14,23,13,7][j]
				box(x-11+5*j,y-h*.5,2.5,h,c,1)

func _card(y,full=false):
	var h=161 if full else 109
	var c=DEEP if game.watch else Color("78654f")
	var f=zone(28,y,364,h,"device:Access" if not full else "")
	box(28,y,364,h,c.lerp(TEAL,.29*f),16)
	for k in range(3):circle(336,y+h*.5,47-k*6,Color(1.,1.,1.,.12),1.)
	draw_texture_rect(logo,Rect2(314,y+h*.5-26,45,51),false,GLINT)
	cap(52,y+34,"House pass",GLINT)
	draw_text(51,y+78,game.visitors.role() if game.visitors.mode=="client" else ("The Watch" if game.watch else "Visitor"),31,WHITE,light_face)
	if full:
		line(52,y+100,281,y+100,Color(1,1,1,.24))
		draw_text(52,y+132,"All levels" if game.watch else "Public areas",17,STONE,font)

func _rail(y,title,slider,value,caption,kind):
	box(27,y,366,88,WHITE,12)
	edge(27,y,366,88,Color("e6e4dc"),12)
	icon(53,y+27,kind,GOLD)
	draw_text(77,y+33,title,19,INK,font)
	draw_text(370,y+33,caption,18,TEAL,number,1.)
	var managed=game.visitors.mode=="client" and slider in ["local","power","clock"]
	var f=zone(33,y+41,355,44,"slider-"+slider,false) if not managed else 0.
	box(42,y+60,336,5,LINE,3)
	var nx=42+336*clampf(value,0.,1.)
	box(42,y+60,nx-42,5,TEAL,3)
	dot(nx,y+62,10+2*f,TEAL if not managed else SOFT)
	dot(nx,y+62,6.+f,WHITE)

func _home():
	var s=game.site
	draw_text(28,153,P.title(game.where),32,INK,light_face,0.,364)
	_card(181)
	var local=s.power.get(s.effective(game.where),1.0)
	_rail(309,"Room lighting","local",local/1.45,"%d%%"%roundi(local*100),"light")
	_rail(409,"Building lighting","power",s.global_power/1.45,"%d%%"%roundi(s.global_power*100),"sun")
	switcher(33,511,"auto","Adaptive lighting",s.automatic,348)
	if game.where=="keynote" and game.watch:
		button(28,565,146,56,"map","Directory",0,18)
		button(184,565,208,56,"show_controls","Stage controls",1,19)
	else:button(28,565,364,56,"map","Open directory",1,19)

func _climate():
	draw_text(29,153,"Climate and time",32,INK,light_face)
	var temp=game.get_meta("temperature")
	var angle=PI*.75+1.5*PI*inverse_lerp(16.,28.,temp)
	circle(210,288,95,LINE,6.5,PI*.75,PI*2.25)
	circle(210,288,95,TEAL,6.5,PI*.75,angle+.002)
	var p=Vector2.from_angle(angle)*95.+Vector2(210,288)
	dot(p.x,p.y,8.9,TEAL)
	dot(p.x,p.y,3.2,WHITE)
	cap(210,265,"Target",SOFT,.5)
	draw_text(210,319,"%.1f°"%temp,51,INK,light_face,.5)
	draw_text(210,346,"Celsius",16,SOFT,font,.5)
	button(40,267,48,48,"heat-","−",0,26)
	button(332,267,48,48,"heat+","+",0,26)
	_rail(412,"Time of day","clock",game.site.clock_hour/24.,_time(),"clock")
	switcher(34,533,"cycle","Clock running",not game.site.paused_clock,350)
	switcher(34,582,"auto","Adaptive lighting",game.site.automatic,350)

func _access():
	draw_text(29,153,"Access card",32,INK,light_face)
	_card(185,true)
	if game.visitors.mode=="client":
		cap(31,398,"Visit access",GOLD)
		draw_text(31,441,game.visitors.department(),26,INK,font)
		draw_text(31,489,"Your host manages your role and card.",17,SOFT)
		draw_text(31,532,"Press E to use a workstation or reader.",17,SOFT)
		button(28,586,364,55,"visits","People in this visit",1,18)
		return
	button(28,369,177,50,"guest","Guest",2 if not game.watch else 0,19)
	button(215,369,177,50,"watch","The Watch",2 if game.watch else 0,19)
	cap(31,475,"Access",GOLD)
	draw_text(30,514,"Rooms, offices and the Garden line" if game.watch else "Reception and public rooms",20,INK,font)
	draw_text(30,550,"Press E to present this card at a reader." if game.watch else "Switch cards here for private areas.",17,SOFT)
	if game.watch:
		button(28,607,364,51,"ceremonial","Ceremonial clearance    "+("On" if game.ceremonial else "Off"),2 if game.ceremonial else 0,17)
	draw_text(30,580,"Press L to secure a private door." if game.watch else "Gold locks mark restricted rooms.",17,SOFT)

func _sound():
	var a=game.audio
	draw_text(29,153,"Sound and motion",32,INK,light_face)
	_rail(185,"Volume","volume",a.volume,"%d%%"%roundi(a.volume*100),"")
	_device_icon(52,212,3,GOLD)
	_rail(293,"Machinery","machinery",a.machines,"%d%%"%roundi(a.machines*100),"")
	for i in 3:line(46+i*5,312,46+i*5,327,GOLD,1.92)
	switcher(33,406,"sound","Sound",not a.muted,349)
	switcher(33,455,"motion","Interface motion",game.ui.motion,349)
	switcher(33,504,"bob","Walking motion",game.player.bob,349)
	button(28,572,364,50,"help","Visitor guide",3,18)
