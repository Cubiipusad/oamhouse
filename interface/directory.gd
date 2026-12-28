extends "res://interface/seating.gd"
## Visitor directory. Plan geometry, duplicate room names and floor assignments all come from Plan.
var query=""
var typing=false
var results=[]
var cursor=0
var scroll=0
var tab_pos=1.
const LIMIT=11
const ALIAS={
	"office":"weard principal executive","waiting1":"west reception","waiting2":"east reception",
	"wardrobe":"mirror room character avatar model outfit fitting changing appearance", "relations":"marketing sales pr","keynote":"theater theatre conference auditorium",
	"assembly":"panoramic display","training":"briefing","class1":"classroom","class2":"classroom",
	"guard":"security check","tea":"tea coffee cafe espresso","ceremony":"lodge misraim",
	"atlas":"world earth hologram","train":"rail gardens station","apartment":"bedroom",
	"files":"records terminal","goetheanum":"dornach garden line","data":"servers",
	"sanctum":"lodge","treasury":"finance","lounge":"dining bar"
}

func reset_search():
	typing=false
	query=""
	cursor=0
	scroll=0
	results.clear()
	nav=""

func _find():
	cursor=0
	scroll=0
	nav=""
	results.clear()
	if query.strip_edges()=="":return
	var needle=query.strip_edges().to_lower()
	var matches=[]
	for group in P.TITLES.keys()+["stairs"]:
		var all=[group] if group!="stairs" else []
		for i in P.SUITES.get(group,[]).size():all.append(group+"/"+str(i))
		for id in all:
			var title=P.title(id).to_lower()
			var rank=0 if title.begins_with(needle) else (1 if needle in title else 2)
			if rank<2 or (id==group and needle in ALIAS.get(group,"")) or (group=="stairs" and needle in "stairs"):
				matches.append([rank,id])
	matches.sort_custom(func(a,b):return a[0]<b[0] if a[0]!=b[0] else P.title(a[1])<P.title(b[1]))
	for item in matches:results.append(item[1])
	if results:plane=game.site.plan.floor_for(results[0])

func entry(id):
	return ("visit:" if "/" in id else "to:")+id

func search_key(event,k):
	if k==KEY_ESCAPE and (typing or query!=""):
		reset_search()
		return true
	if k==KEY_TAB:return false
	if k in [KEY_UP,KEY_DOWN]:
		var seq=game.site.plan.level_ids[plane] if query.strip_edges()=="" else results
		if seq.size()>0:
			cursor=posmod((cursor if nav!="" or typing else (-1 if k==KEY_DOWN else 0))+(1 if k==KEY_DOWN else -1),seq.size())
			hover=""
			nav=entry(seq[cursor])
			plane=game.site.plan.floor_for(seq[cursor])
			scroll=clampi(scroll,cursor-LIMIT+1,cursor)
		return true
	if k in [KEY_ENTER,KEY_KP_ENTER]:
		var seq=game.site.plan.level_ids[plane] if query.strip_edges()=="" else results
		if seq:game.choose(entry(seq[mini(cursor,seq.size()-1)]))
		return true
	if not typing:
		if k in [KEY_LEFT,KEY_RIGHT]:
			reset_search()
			plane=posmod(plane+(-1 if k==KEY_LEFT else 1),4)
			return true
		if k==KEY_SLASH or (k==KEY_F and event.ctrl_pressed):
			typing=true
			return true
		if k in [KEY_M,KEY_P,KEY_R]:return false
	if k==KEY_BACKSPACE:
		query=query.left(-1)
		_find()
		return true
	if event.unicode>=32 and event.unicode<0x10000 and not event.ctrl_pressed and not event.alt_pressed:
		typing=true
		if query.length()<34:query+=String.chr(event.unicode)
		_find()
		return true
	return false

func _room_rect(id):
	var plan=game.site.plan
	if plan.rooms.has(id):
		var r=plan.rooms[id]
		var p=r.xf.origin
		var d=Vector2(r.size.x,r.size.z)
		if r.side==0:d=Vector2(d.y,d.x)
		return Rect2(Vector2(p.x,p.z)-d*.5,d)
	match id:
		"court":return Rect2(-26.5,28.36,53,30)
		"reception":return Rect2(-9.7,-9.7,19.4,19.4)
		"entrance":return Rect2(-7,18,14,10.32)
		"security":return Rect2(-3.68,9.73,7.36,8.21)
		"gallery","atrium":return Rect2(-14,-37,28,27.04)
		"train":return Rect2(-61,3.18,122,11.26)
		"gardens":return Rect2(67,-70,78,66)
		"goetheanum":return Rect2(161,-113,58,91)
	return Rect2()

# Across floors the same labels sit inside the spaces they describe.
# The train map is schematic. The house plan uses actual architectural coordinates.
const SHORT={
	"waiting1":"West waiting\nsalon","waiting2":"East waiting\nsalon","tea":"Atrium\ncafé",
	"wardrobe":"Mirror\nroom","study":"Reading\nroom","library":"Library","class":"Public\nclassroom",
	"keynote":"Keynote hall","ceremony":"Ceremonial\nhall","bookshop":"Bookshop",
	"press":"Press\nbriefing","guard":"Security office","entrance":"Entrance",
	"meeting1":"Meeting\nroom I","meeting2":"Meeting\nroom II","office1":"Office I",
	"office2":"Office II","class1":"Seminar\nroom I","class2":"Seminar\nroom II",
	"training":"Staff\nbriefing","office":"WEARD’s\noffice","apartment":"Private\nresidence",
	"atlas":"World\ntable","plant":"Plant & power","assembly":"Circular\nassembly","data":"Data\ncentre",
	"storage":"Reserve\nstorage","treasury":"Treasury","sanctum":"Private\ntemple",
	"council":"Council\nchamber","files":"File\narchive"
}
var anchor=Vector2.ZERO
var scale_plan=Vector2.ONE
var rail_x=[0.,0.,0.,0.,0.]
const MAP_INK=Color("354444")
const PASSAGE=Color("e0dcd0")
const BOUND=Color("cdc8bc")
const MAP_BG=Color("f1efe8")
const RESTRICTED=Color("fcf8ef")

func _highlight():
	var ref=hover if hover!="" else nav
	if ref.begins_with("to:") or ref.begins_with("visit:"):return ref.get_slice(":",1)
	if query!="" and results.size()>0:return results[cursor]
	return game.route.target

func _project(p:Vector3):
	var point=anchor+Vector2(p.x,p.z)*scale_plan
	if plane==0 and p.z>3.1 or plane==0 and p.x>80:
		if p.x>76 or p.z>9.58:
			point.y=579.
			for k in range(1,5):
				if p.x<=P.STOPS[k]+.25 or k==4:
					point.x=lerpf(rail_x[k-1],rail_x[k],clampf(inverse_lerp(P.STOPS[k-1],P.STOPS[k],p.x),0.,1.))
					break
			if p.x>118 and p.z<7.1:
				point.y=636.
				point.x=rail_x[4 if p.x>(P.STOPS[3]+P.STOPS[4])*.5 else 3]
		else:
			point.y=lerpf(anchor.y+3.1*scale_plan.y,579.,clampf(inverse_lerp(3.1,9.57,p.z),0.,1.))
	return point

func _lift_mark(x,y,i):
	box(x-13,y-10,26,20,SOFT,4)
	draw_text(x,y+5,["A","B","C","D"][i],15,WHITE,font,.5)

func _room(id,selected):
	var plan=game.site.plan
	var item=_room_rect(id)
	var mid=anchor+item.get_center()*scale_plan
	var d=item.size*scale_plan-Vector2(4,3)
	var is_detail=P.SUITES.has(id)
	var c=SOFT
	var group=selected==id
	var accessed=P.private(id)
	var here=game.where==id
	var door=plan.rooms.get(id)
	var r=5
	if id=="reception":
		d.x-=5.
		d.y+=.3
		r=34
	var pt=mid-d*.5
	var f=zone(pt.x,pt.y,d.x,d.y,entry(id),false)
	var fill=RESTRICTED if accessed else WHITE
	if here:fill=Color("e0eeec")
	if group:fill=DEEP
	var tone=WHITE if group else (TEAL if here else MAP_INK)
	box(pt.x,pt.y,d.x,d.y,fill,r)
	edge(pt.x,pt.y,d.x,d.y,TEAL if group or here else BOUND,r)
	if group:edge(pt.x-1,pt.y-1,d.x+2,d.y+2,TEAL,r)
	if door:
		var at=anchor+Vector2(door.door.x,door.door.z)*scale_plan
		if door.side==0:box(at.x-2.42,at.y-8,5,16,TEAL if group else PASSAGE,2)
		else:box(at.x-12,at.y-2,24,5,TEAL if group else PASSAGE,2)
	if id in ["keynote","assembly","ceremony","gallery","atrium","lounge","treasury","relations","council","sanctum","court"]:
		var accent=Color(1,1,1,.364) if group else Color("d9d4ca")
		match id:
			"gallery","atrium":
				edge(pt.x+10,pt.y+10,d.x-20,d.y-20,accent,4)
				for k in [-1,1]:
					for j in 5:box(mid.x+k*(d.x*.5-20)-6,mid.y-10+j*5,12,1.6,accent,1)
			"keynote":
				mid.y=pt.y+52.
				for i in 7:
					circle(mid.x,pt.y+d.y-40,85+12*i,accent,2.1,PI*1.199,PI*1.485)
					circle(mid.x,pt.y+d.y-40,85+12*i,accent,2.1,PI*1.515,PI*1.801)
				box(mid.x-76,pt.y+d.y-69,152,30,accent,5)
				draw_text(mid.x,pt.y+d.y-49,"Stage",15,tone,number,.5)
			"ceremony","lounge","treasury","relations","council","sanctum":
				for j in [-1,1]:
					for k in 5:box(mid.x+j*(d.x*.5-10)-2,mid.y+(k-2)*d.y*.154,4,6,accent,1)
			"assembly":circle(mid.x,mid.y,minf(d.x,d.y)*.427,accent,1.6)
			"court":
				for i in 3:
					for j in [-1,1]:
						dot(mid.x+j*(d.x*.5-23),pt.y+d.y*.23+i*32,8.3,accent)
	var title=SHORT.get(id,P.title(id))
	if id=="guard":
		box(mid.x-3,mid.y-3,6,6,GOLD,3)
		line(mid.x+6,mid.y,mid.x+36,mid.y,BOUND,1.4)
		zone(mid.x+32,mid.y-19,144,38,entry(id),false)
		icon(mid.x+50,mid.y,"lock",GOLD)
		draw_text(mid.x+63,mid.y+5,title,16,TEAL if group else SOFT,font)
		return
	var px=18 if d.x>=105. else (16 if d.x>66 else 14)
	if id=="security":px=13
	if id=="reception":px=17
	var words=title.split("\n")
	var y=mid.y-(words.size()-1)*px*.565+px*.34
	var widest=0.
	for word in words:
		while font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>d.x-5 and px>12:px-=1
		draw_text(mid.x,y,word,px,tone,font,.5)
		widest=maxf(widest,font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
		y+=px*1.113
	if accessed and d.y>76 and d.x>80:icon(pt.x+14,pt.y+12,"lock",GLINT if group else GOLD)
	if is_detail and d.x>widest+31:chev(pt.x+d.x-10,mid.y,tone,1.,3.7)

func _rail_plan(picked):
	for i in 5:
		var x=rail_x[i]
		if i<3:line(x,anchor.y+20,x,579.,PASSAGE,12)
		if i<4:line(x,579.,rail_x[i+1],579.,GOLD,2.5)
		var title=P.STATIONS[i]
		var dest=["train/0","train/1","train/2","gardens","goetheanum"][i]
		var select_here=picked==dest
		zone(x-79,566,158,65,entry(dest),false)
		dot(x,579.,8,TEAL if select_here else GOLD)
		dot(x,579.,5,PAPER)
		if select_here:box(x-78,595,156,34,DEEP,5)
		draw_text(x,618,"First Goetheanum" if i==4 else title,18,WHITE if select_here else INK,font,.5)
	var tr=game.site.train
	var car_x=_project(Vector3(tr.car.position.x,-10.8,12.)).x
	box(car_x-18,570,36,18,TEAL,6)
	for k in 4:box(car_x-12+k*7,574,4.4,7,WHITE,1)
	cap(1035,521,"Garden line",GOLD)
	draw_text(1035,551,"Select a station for directions",16,SOFT)
	draw_text(71,694,"Call the train with E. Once on board, press R to ride or walk to a desk to drive.",17,SOFT)

func _path():
	var target=game.route.target
	var here=house_level()
	var trail=game.route.points
	if here==plane and not game.site.train.aboard:
		for i in range(1,trail.size()):
			var q=_project(trail[i-1])
			var r=_project(trail[i])
			if q.distance_squared_to(r)>.06 and q.distance_to(r)<540:
				line(q.x,q.y,r.x,r.y,Color(.071,.55,.675,.85),3.12)
	if target!="" and game.site.plan.floor_for(target)==plane:
		var end=_project(game.site.plan.goal(target))
		circle(end.x,end.y,7.1,TEAL,2.)
		dot(end.x,end.y,3.7,TEAL)
	if here==plane:
		var pos=game.player.position
		var m=_project(pos)
		var look=game.player.rotation.y
		var dir=Vector2(-sin(look),-cos(look))
		var v=dir.orthogonal()
		var a=origin+m
		draw_colored_polygon(PackedVector2Array([a,a+dir*22.-v*11.,a+dir*22.+v*11.]),Color(.057,.531,.57,.379))
		dot(m.x,m.y,9,WHITE)
		dot(m.x,m.y,6.6,TEAL)
		circle(m.x,m.y,12+sin(t*2.8)*1.7,Color(.04,.41,.48,.55),1.24)


func plan_view():
	anchor=[Vector2(488,412),Vector2(579,349),Vector2(696,430),Vector2(696,454)][plane]
	scale_plan=[Vector2(5.48,6.6),Vector2(6.16,3.62),Vector2(7.854,6.72),Vector2(7.934,7.22)][plane]
	rail_x=[anchor.x-55*scale_plan.x,anchor.x,anchor.x+55*scale_plan.x,1038.,1199.]
	var plan=game.site.plan
	var selection=_highlight()
	var body=selection.get_slice("/",0)
	var x=anchor.x-72*scale_plan.x
	var y=anchor.y
	var a=scale_plan
	var dx=157 if plane==1 else 144
	box(35,165,1262,563,MAP_BG,6)
	box(x,y-3.15*a.y,dx*a.x,6.3*a.y,PASSAGE,2)
	if plane==2:box(anchor.x-2.7*a.x,y-10*a.y,5.4*a.x,8*a.y,PASSAGE)
	if plane==1:
		box(anchor.x+5*a.x,y+22*a.y,6*a.x,2*a.y,PASSAGE)
		box(anchor.x-2*a.x,y+8*a.y,4*a.x,23*a.y,PASSAGE)
	var stair_key="stairs/"+str(plane)
	var from=x-50.
	var active_stair=selection==stair_key
	box(from,y-26,52,52,DEEP if active_stair else PAPER,4)
	edge(from,y-26,52,52,BOUND,4)
	zone(from-7,y-32,65,82,"visit:"+stair_key,false)
	for i in 5:
		var left=from+8+i*6
		line(left,y+11-i*5,left+6,y+11-i*5,GLINT if active_stair else GOLD,2.)
		if i<4:line(left+6,y+11-i*5,left+6,y+6-i*5,GLINT if active_stair else GOLD,2.)
	draw_text(from+26,y+45,"Stairs",15,MAP_INK,font,.5)
	var compass=Vector2(1252,206)
	line(compass.x,compass.y+11,compass.x,compass.y-4,SOFT,1.5)
	line(compass.x-4,compass.y+1,compass.x,compass.y-5,SOFT,1.5)
	line(compass.x+4,compass.y+1,compass.x,compass.y-5,SOFT,1.5)
	draw_text(compass.x,compass.y-11,"N",13,SOFT,font,.5)
	if plane==0:_rail_plan(selection)
	for id in plan.level_ids[plane]:
		if id in ["train","gardens","goetheanum"]:continue
		_room(id,body)
	for i in 4:
		var lr=P.LIFTS[i]
		_lift_mark(anchor.x+lr*a.x,anchor.y+P.lift_side(lr)*maxf(5.55*a.y,24),i)
	_path()
	if plane!=0:
		dot(69,697,5,TEAL)
		draw_text(83,702,"You",16,SOFT)
		box(144,689,18,17,SOFT,3)
		draw_text(153,702,"A",13,WHITE,font,.5)
		draw_text(174,702,"Lift",16,SOFT)
		icon(246,696,"lock",GOLD)
		draw_text(263,702,"Watch access",16,SOFT)
		if plane==1 and not hover.begins_with("to:") and not hover.begins_with("visit:"):
			cap(210,218,"West wing",SOFT,.5,12)
			cap(989,219,"East wing",SOFT,.5,12)
	if query.strip_edges()!="":
		var count=results.size()
		var h=maxi(116,mini(count,LIMIT)*50+51)
		box(872,105,390,h+6,Color(0,0,0,.11),10)
		box(872,98,390,h,WHITE,8)
		edge(872,98,390,h,LINE,8)
		zone(872,98,390,h,"search",false)
		cap(893,130,"Results",GOLD)
		draw_text(1239,131,"%02d"%count,16,TEAL,number,1.)
		if count==0:draw_text(894,178,"No matching rooms",19,SOFT)
		else:
			scroll=clampi(scroll,0,maxi(0,count-LIMIT))
			for i in range(scroll,mini(count,scroll+LIMIT)):
				var id=results[i]
				var v=146+(i-scroll)*50
				var f=zone(882,v,369,49,entry(id),false)
				var name=P.title(id)
				var level=plan.floor_for(id)
				box(882,v,369,48,PALE if i==cursor or active(entry(id)) else WHITE.lerp(MIST,f),4)
				draw_text(902,v+31,P.CODES[level],17,TEAL,number)
				draw_text(944,v+31,name,18,INK,font,0.,257)
				if P.private(id):icon(1220,v+24,"lock",GOLD)
			if count>LIMIT:
				box(1254,146,3,50*LIMIT,MIST)
				box(1254,146+(50*LIMIT*scroll/float(count)),3,(50*LIMIT*LIMIT)/float(count),GOLD)
	else:
		var s=hover.get_slice(":",1)
		if s!="" and s not in ["stairs","lift"]:draw_text(68,204,P.title(s),18,TEAL,font,0.,287)

func directory():
	var w=page_size.x
	draw_texture_rect(logo,Rect2(origin+Vector2(35,24),Vector2(34,38)),false,GOLD)
	draw_text(87,55,"Directory",33,INK,light_face)
	dot(285,44,4.25,TEAL)
	draw_text(302,51,P.title(game.where),18,TEAL,font,0.,290)
	if game.watch:
		icon(689,43,"tick",TEAL)
		draw_text(707,50,"Watch card active",17,SOFT,font)
	else:draw_text(703,50,"Guest card",17,SOFT,font)
	line(35,84,w-35,84)
	var f=zone(w-73,20,40,48,"close",false)
	dot(w-54,44,18,MIST.lerp(LINE,f))
	icon(w-54,44,"close",INK)
	zone(872,20,378,48,"search",false)
	box(872,20,378,48,WHITE if typing else MIST,6)
	if typing:edge(872,20,378,48,TEAL)
	icon(898,44,"search",TEAL)
	if query=="" and not typing:draw_text(922,50,"Search every floor",17,SOFT)
	else:
		draw_text(922,50,query,17,INK,light_font,0,280)
		if typing and sin(t*5.7)>0:
			var tx=923+minf(light_font.get_string_size(query,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,280)
			box(tx,33,1.5,21,TEAL)
	if typing or query!="":
		zone(1202,24,44,41,"erase",false)
		icon(1226,44,"close",SOFT)
	else:draw_text(1227,51,"/",18,SOFT,font,.5)
	for i in 4:
		var x=36+i*315
		var wgt=zone(x,89,315,64,"level"+str(i),false)
		var on=plane==i
		box(x,89,315,64,PAPER.lerp(MIST,wgt),5)
		draw_text(x+54,130,P.CODES[i],23,TEAL if on else SOFT,number,.5)
		draw_text(x+91,128,P.NAMES[i],19,INK if on else SOFT,font)
		if i>0:line(x,105,x,137)
	box(36+315*tab_pos,151,315,3,TEAL,2)
	plan_view()
	var path=game.route
	if path.target=="":
		draw_text(36,785,"Choose a room to light the way.",19,SOFT)
	else:
		dot(45,779,4.5,TEAL)
		draw_text(60,785,P.title(path.target),20,INK,font,0.,287)
		button(361,754,141,47,"clear","Clear route",3)
	if "prefer_stairs" in path:
		draw_text(611,785,"Change floors by",17,SOFT)
		button(754,755,103,46,"transport:lift","Lift",1 if not path.prefer_stairs else 0)
		button(861,755,103,46,"transport:stairs","Stairs",1 if path.prefer_stairs else 0)
	button(1088,754,209,47,"phone","Device",3)

func department_view():
	var id=department
	if id=="keynote":
		theatre_directory()
		return
	header("Directory  /  Level "+P.CODES[plane],P.title(id),"Choose where to go. The floor lights continue inside.")
	var entries=P.SUITES[id]
	var rh=mini(60,floori((page_size.y-266.)/(entries.size()+1.)))
	for i in range(-1,entries.size()):
		var dest=id if i<0 else id+"/"+str(i)
		var y=180+(i+1)*rh
		var height=y+rh*.5
		var key="visit:"+dest
		var f=zone(35,y,page_size.x-70,rh,key)
		box(35,y,page_size.x-70,rh-1,PALE if active(key) else PAPER.lerp(MIST,f),4)
		draw_text(54,height+6,"—" if i<0 else "%02d"%(i+1),16,GOLD,number)
		draw_text(102,height+6,"Entrance" if i<0 else P.title(dest),18,INK,font)
		arrow(page_size.x-58,height,TEAL)
		line(36,y+rh-1,page_size.x-36,y+rh-1)
	button(35,page_size.y-68,page_size.x-70,42,"directory","Back to directory",3)
