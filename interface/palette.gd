extends Control
## The same cast-letter typeface and warm nickel / limestone palette as the door plates.
const P=preload("res://plan.gd")
const B=preload("res://build.gd")
var logo:Texture2D
const MARK=preload("res://art/oam.svg")
const PAPER=Color("faf9f5")
const WHITE=Color("ffffff")
const INK=Color("252b2d")
const DEEP=Color("233c42")
const TEAL=Color("116574")
const SOFT=Color("626968")
const LINE=Color("d8d7cf")
const PALE=Color("e3eeee")
const MIST=Color("efeee8")
const GOLD=Color("906b35")
const GLINT=Color("debd81")
const IVY=Color("7de1db")
const PANEL=Color(.075,.103,.114,.893)
const BASE=Color("171f21")
const SLATE=Color("30474a")
const ICE=Color("b9e9fa")
const STONE=Color("d1d9d8")
var game
var page=""
var font
var light_font
var light_face
var number
var caps
var plane=1
var controls=[]
var choices=[]
var hover=""
var nav=""
var weights={}
var pointer=Vector2.ZERO
var origin=Vector2.ZERO
var notice=""
var life=0.0
var duration=0.0
var clean=false
var ready_to_visit=false
var loading_fraction=.031
var loading_title="The arrival court and atrium"
var menu_lift
var department=""
var hint=""
var welcome_time=8.0
var t=0.0
var age=0.0
var motion=true
var frames={}
var title_age=0.0
var opening=0.0
var easing=0.0
var page_size=Vector2.ZERO

func attach(main):
	game=main
	var im=MARK.get_image()
	if im.is_compressed():im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var rgba=im.get_data()
	for i in range(0,rgba.size(),4):
		rgba[i]=255
		rgba[i+1]=255
		rgba[i+2]=255
	im=Image.create_from_data(im.get_width(),im.get_height(),false,Image.FORMAT_RGBA8,rgba.slice(0,im.get_width()*im.get_height()*4))
	im.generate_mipmaps()
	logo=ImageTexture.create_from_image(im)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=B.sign_face(0,520)
	light_face=B.sign_face(0,412)
	caps=B.sign_face(.02,545)
	number=B.sign_face(.01,478)
	light_font=SystemFont.new()
	light_font.font_names=PackedStringArray(["Segoe UI","Inter","Noto Sans"])
	light_font.font_weight=400
	return self

func house_level():
	return P.near_level(game.player.position.y) if game.where in ["east","west","stairs"] else game.site.plan.floor_for(game.where)

func _time():
	var hour=game.site.clock_hour
	return "%02d:%02d"%[floori(hour),floori(fposmod(hour,1)*60)]

func alert(message,period=2.3):
	if message=="":return
	notice=message
	life=period
	duration=period

func hit(pos:Vector2):
	for i in range(controls.size()-1,-1,-1):
		var item=controls[i]
		if item[0].has_point(pos):return item[1]
	return ""

func active(id):
	return id!="" and (hover==id if hover!="" else nav==id)

func zone(x,y,w,h,id,tab=true):
	if id=="" or page=="":return 0.
	# Store the control where it was actually drawn. The origin moves
	# during a slide and is reset before drawing screen-space notices.
	controls.append([Rect2(origin+Vector2(x,y),Vector2(w,h)),id])
	if tab and id not in choices:choices.append(id)
	return weights.get(id,0.0)

func draw_text(x,y,value,px=18,color=INK,f=null,align=0.0,maxw=-1.0):
	if f==null:f=light_font
	var txt=str(value)
	if txt.is_empty():return
	var w=f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if maxw>0 and w>maxw:
		while txt.length()>1 and w>maxw:
			txt=txt.left(-1)
			w=f.get_string_size(txt+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		txt+="…"
	draw_string(f,(origin+Vector2(x-w*align,y)).round(),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func cap(x,y,txt,c=SOFT,align=0.0,px=13):
	draw_text(x,y,txt.to_upper(),px,c,caps,align)

func box(x,y,w,h,c,r=0):
	if w<=0 or h<=0:return
	var rect=Rect2(origin+Vector2(x,y),Vector2(w,h))
	if r<=0:draw_rect(rect,c)
	else:
		var key=Vector2i(r,c.to_rgba32())
		if not frames.has(key):
			if frames.size()>512:frames.clear()
			var sb=StyleBoxFlat.new()
			sb.bg_color=c
			sb.set_corner_radius_all(int(r))
			sb.corner_detail=8
			frames[key]=sb
		draw_style_box(frames[key],rect)

func edge(x,y,w,h,c,r=6):
	if r==0:
		draw_rect(Rect2(origin+Vector2(x,y),Vector2(w,h)),c,false,1.)
		return
	var sb=StyleBoxFlat.new()
	sb.draw_center=false
	sb.border_color=c
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(r)
	sb.corner_detail=7
	draw_style_box(sb,Rect2(origin+Vector2(x,y),Vector2(w,h)))

func line(x,y,x1,y1,c=LINE,width=1.):
	draw_line(origin+Vector2(x,y),origin+Vector2(x1,y1),c,width,true)

func dot(x,y,r,c):
	draw_circle(origin+Vector2(x,y),r,c,true,-1,true)

func circle(x,y,r,c,w=1.5,a=0.,b=TAU):
	draw_arc(origin+Vector2(x,y),r,a,b,56,c,w,true)

func chev(x,y,c=SOFT,way=1.,h=5.):
	line(x-way*h*.51,y-h,x+way*h*.51,y,c,1.63)
	line(x+way*h*.51,y,x-way*h*.51,y+h,c,1.63)

func arrow(x,y,c,way=1.):
	line(x-7*way,y,x+7*way,y,c,1.6)
	chev(x+4.7*way,y,c,way,5.)

func icon(x,y,kind,c=INK):
	match kind:
		"close":
			line(x-5.5,y-5.5,x+5.5,y+5.5,c,1.8)
			line(x+5.5,y-5.5,x-5.5,y+5.5,c,1.8)
		"search":
			circle(x-1.7,y-1.7,6.52,c,1.7)
			line(x+3.2,y+3.2,x+8.2,y+8.2,c,1.84)
		"lock":
			circle(x,y-1,3.4,c,1.45,PI,TAU)
			edge(x-5,y-1.4,10,8,c,2)
			dot(x,y+2.66,1.15,c)
		"tick":
			line(x-6,y,x-2,y+4,c,2.)
			line(x-2,y+4,x+6,y-5,c,2.)
		"sun":
			circle(x,y,4.,c)
			for i in 8:
				var v=Vector2.from_angle(PI*.25*i)
				line(x+6*v.x,y+6*v.y,x+9*v.x,y+9*v.y,c,1.4)
		"light":
			circle(x,y-1,6,c,1.47,-PI*1.27,PI*.27)
			line(x-4,y+3.5,x+4,y+3.5,c,1.4)
			line(x-2.7,y+6.7,x+2.7,y+6.7,c,1.4)
		"clock":
			circle(x,y,8,c)
			line(x,y,x,y-5,c,1.46)
			line(x,y,x+3.6,y+2,c,1.46)
		"climate":
			circle(x,y+4.8,3.6,c)
			circle(x,y-6,2.32,c,1.5,PI,TAU)
			for s in [-1,1]:line(x+s*2.35,y+2.1,x+s*2.35,y-6,c,1.5)
			line(x,y+5,x,y-2,c,1.2)

func button(x,y,w,h,id,txt,style=0,px=18):
	var f=zone(x,y,w,h,id)
	var bg=MIST.lerp(Color("dfded4"),f)
	var color=INK
	if style==1:
		bg=DEEP.lerp(TEAL,f)
		color=WHITE
	elif style==2:
		bg=PALE.lerp(Color("cee4e6"),f)
		color=TEAL
	elif style==3:
		bg=PAPER.lerp(MIST,f)
		color=SOFT
	elif style==4:
		bg=SLATE.lerp(TEAL,f)
		color=WHITE
	box(x,y,w,h,bg,5)
	if style==3:edge(x,y,w,h,LINE)
	draw_text(x+w*.5,y+h*.5+.323*px,txt,px,color,font,.5,w-8)
	if active(id) and nav==id:edge(x+1,y+1,w-2,h-2,GLINT,4)

func switcher(x,y,id,title,on,w=232):
	var f=zone(x,y,w,37,id)
	draw_text(x,y+24,title,17,TEAL if f>.25 else INK,light_font)
	box(x+w-39,y+8,39,22,TEAL if on else Color("b6b8b4"),11)
	dot(x+w-(11 if on else 28),y+19,7.54,WHITE)

func badge(x,y,txt,c=TEAL,bg=PALE):
	var w=number.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+18.
	box(x-w/2.,y-12,w,24,bg,4)
	draw_text(x,y+5,txt,14,c,number,.5)

func keycap(x,y,key,w=29,lit=false):
	box(x,y-13,w,26,IVY if lit else Color(1,1,1,.119),4)
	if not lit:edge(x,y-13,w,26,Color(1,1,1,.25),4)
	draw_text(x+w*.5,y+5,key,15,BASE if lit else WHITE,font,.5)

func header(category,title,subtitle=""):
	var w=page_size.x
	draw_texture_rect(logo,Rect2(origin+Vector2(35,24),Vector2(24,27)),false,GOLD)
	cap(73,43,category,SOFT,0.,13)
	draw_text(w-97,44,_time(),17,SOFT,number,1.)
	var f=zone(w-77,17,47,42,"close",false)
	dot(w-53,38,17,MIST.lerp(LINE,f))
	icon(w-53,38,"close",INK)
	line(35,68,w-35,68)
	draw_text(34,122,title,38,INK,light_face)
	if subtitle!="":draw_text(36,154,subtitle,17,SOFT,light_font,0.,w-72)
