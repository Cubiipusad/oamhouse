extends "res://interface/seating.gd"
## Visitor directory. Plan geometry, duplicate room names and floor assignments all come from Plan.
var query=""
var typing=false
var results=[]
var cursor=0
var scroll=0
var tab_pos=1.
var view_index=0
const LIMIT=11
const ALIAS={
	"court":"outside house grounds garden exterior loop paths walk return entrance",
	"office":"weard principal executive","waiting1":"west reception","waiting2":"east reception",
	"wardrobe":"mirror room character avatar model outfit fitting changing appearance", "relations":"marketing sales pr","keynote":"theater theatre conference auditorium",
	"assembly":"panoramic display","training":"briefing","class1":"classroom","class2":"classroom",
	"guard":"security check","tea":"tea coffee cafe espresso","ceremony":"lodge misraim",
	"atlas":"world earth hologram","train":"rail gardens station","apartment":"bedroom",
	"files":"records terminal","goetheanum":"dornach garden line","data":"servers",
	"sanctum":"lodge","treasury":"finance","lounge":"dining bar",
	"checkroom":"checkroom cloakroom coat luggage", "cinema":"films movies", "readyroom":"speaker green room",
	"coursepacks":"course packs textbooks", "information":"help desk", "operations":"watch control",
	"staffhub":"staff communications", "foundation":"stone ceremonial clearance", "well":"purification"

}

func reset_search():
	view_index=0
	typing=false
	query=""
	cursor=0
	scroll=0
	results.clear()
	nav=""

func _listed(id):
	var group=id.get_slice("/",0)
	return group=="stairs" or group in game.site.plan.level_ids[game.site.plan.floor_for(group)]

func _ranked(id):
	var room=game.site.plan.rooms.get(id.get_slice("/",0),{})
	return room.get("access","")=="rank"

func _match_text(value):
	return value.strip_edges().to_lower().replace("é","e").replace("’","").replace("'","").replace("-"," ")

func _find():
	cursor=0
	scroll=0
	view_index=0
	nav=""
	results.clear()
	var needle=_match_text(query)
	if needle=="":return
	var matches=[]
	# Floor listings are authoritative. A room can exist in the 3D scene
	# without having a public tile, a label or a searchable destination.
	var groups=["stairs"]
	for level in game.site.plan.level_ids:groups.append_array(level)
	for group in groups:
		var all=[group] if group!="stairs" else []
		for i in P.SUITES.get(group,[]).size():all.append(group+"/"+str(i))
		for id in all:
			var title=_match_text(P.title(id))
			var rank=0 if title==needle else 1 if title.begins_with(needle) else 2 if needle in title else 3
			var extra=ALIAS.get(group,"") if id==group else ("stairs" if group=="stairs" else "")
			if rank<3 or needle in extra:matches.append([rank,id])
	matches.sort_custom(func(a,b):return a[0]<b[0] if a[0]!=b[0] else P.title(a[1])<P.title(b[1]))
	for item in matches:results.append(item[1])
	if results:plane=game.site.plan.floor_for(results[0])

func select_view(id):
	var index=int(id.right(1))
	if index<0 or index>(4 if plane==1 else 3) or plane==0:return false
	view_index=index
	cursor=0
	nav=""
	hover=""
	typing=false
	return true

func entry(id):
	return ("visit:" if "/" in id else "to:")+id

func search_key(event,k):
	if k==KEY_ESCAPE and (typing or query!=""):
		reset_search()
		return true
	if k==KEY_TAB:return false
	if not typing and plane!=0 and k in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
		return select_view("view:"+str(posmod(view_index+(1 if k==KEY_BRACKETRIGHT else -1),5 if plane==1 else 4)))
	if k in [KEY_UP,KEY_DOWN]:
		var outdoors=view_index==4 and plane==1 and query.strip_edges()==""
		var seq=PARK_IDS if outdoors else (game.site.plan.level_ids[plane] if query.strip_edges()=="" else results)
		if seq.size()>0:
			if not outdoors:view_index=0
			cursor=posmod((cursor if nav!="" or typing else (-1 if k==KEY_DOWN else 0))+(1 if k==KEY_DOWN else -1),seq.size())
			hover=""
			nav=("visit:"+seq[cursor]) if outdoors else entry(seq[cursor])
			plane=game.site.plan.floor_for(seq[cursor])
			scroll=clampi(scroll,cursor-LIMIT+1,cursor)
		return true
	if k in [KEY_ENTER,KEY_KP_ENTER]:
		if view_index==4 and plane==1 and query.strip_edges()=="":
			game.choose("visit:"+PARK_IDS[mini(cursor,PARK_IDS.size()-1)])
			return true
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
		if k in [KEY_M,KEY_N,KEY_P,KEY_R]:return false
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
		var b=r.xf.basis
		# An entrance on a cross passage does not imply a quarter turn.
		var size_xz=Vector2(absf(b.x.x)*r.size.x+absf(b.z.x)*r.size.z,absf(b.x.z)*r.size.x+absf(b.z.z)*r.size.z)
		return Rect2(Vector2(p.x,p.z)-size_xz*.5,size_xz)
	match id:
		"court":return Rect2(-26.5,28.36,53,30)
		"reception":return Rect2(-9.7,-9.7,19.4,19.4)
		"entrance":return Rect2(-7,18,14,10.32)
		"security":return Rect2(-3.68,9.73,7.36,8.21)
		"gallery","atrium":return Rect2(-14,-37,28,27.04)
		"train":return Rect2(-61,3.18,122,11.26)
		"gardens":return Rect2(P.STOPS[3]-21,-43,42,43)
		"goetheanum":return Rect2(P.STOPS[4]-29,-117,58,95)
	return Rect2()

const SHORT={
	"waiting1":"West waiting\nsalon","waiting2":"East waiting\nsalon","tea":"Atrium\ncafé",
	"wardrobe":"Mirror\nroom","study":"Reading\nroom","library":"Library","class":"Public\nclassroom",
	"keynote":"Keynote hall","ceremony":"Ceremonial\nhall","bookshop":"Bookshop",
	"press":"Press\nbriefing","guard":"Security\noffice","entrance":"Entrance",
	"meeting1":"Meeting\nroom I","meeting2":"Meeting\nroom II","office1":"Office I",
	"office2":"Office II","class1":"Seminar\nroom I","class2":"Seminar\nroom II",
	"training":"Staff\nbriefing","office":"WEARD’s\noffice","apartment":"Private\nresidence",
	"atlas":"World\ntable","plant":"Plant & power","assembly":"Circular\nassembly","data":"Data\ncentre",
	"storage":"Reserve\nstorage","treasury":"Treasury","sanctum":"Private\ntemple",
	"council":"Council\nchamber","files":"File\narchive","commons":"Community\nrooms",
	"cinema":"Member\ncinema","well":"Purification\nwell","visiting":"Visiting\nstaff",
	"readyroom":"Speaker’s\nlounge","estates":"Head of\nestates","international":"International\nlinks",
	"staffhub":"Staff\ncommunications","watchhall":"Watch\nceremonial hall","checkroom":"Visitor\nlockers",
	"information":"Visitor\ninformation","dispatch":"Security\nsupport"
}
const BAY_KEY=["coursepacks","checkroom","information","security","dispatch","guard"]
const FIELD=Rect2(49,219,1234,449)
const VIEWS=["Full floor","West wing","Centre","East wing"]
const MAP_INK=Color("354444")
const PASSAGE=Color("ded9cc")
const BOUND=Color("cbc6bb")
const MAP_BG=Color("f0eee7")
const RESTRICTED=Color("fcf8ef")
var anchor=Vector2.ZERO
var scale_plan=Vector2.ONE
var rail_x=[0.,0.,0.,0.,0.]

func _highlight():
	var ref=hover if hover!="" else nav
	if ref.begins_with("to:") or ref.begins_with("visit:"):return ref.get_slice(":",1)
	if query!="" and results.size()>0:return results[cursor]
	return game.route.target

func _layout_plan():
	if view_index==4 and plane!=1:view_index=0
	anchor=[Vector2(488,412),Vector2(591,369),Vector2(713,443),Vector2(713,429)][plane]
	scale_plan=[Vector2(5.48,6.6),Vector2(6.08,4.05),Vector2(7.48,6.05),Vector2(7.48,6.61)][plane]
	if view_index==4 and plane==1:
		anchor=Vector2(363,371)
		scale_plan=Vector2.ONE*2.34
	elif view_index and plane!=0:
		# Overlapping frames preserve context through each wing change.
		var extent=[Rect2(),Rect2(-88,-37,88,74),Rect2(-37,-38,74,76),Rect2(0,-37,79,74)][view_index]
		scale_plan=FIELD.size/extent.size
		anchor=FIELD.position-extent.position*scale_plan
	rail_x=[anchor.x-55*scale_plan.x,anchor.x,anchor.x+55*scale_plan.x,1038.,1199.]

func _xy(p):
	var out=anchor+p*scale_plan
	# Only the long end of the theatre and arrival court use a compressed
	# depth. Marks, doors, players and paths share this exact projection.
	if not view_index and plane==1 and p.y>28.1:out.y-=(p.y-28.1)*1.67
	return out

func _project_rect(rect):
	var p=_xy(rect.position)
	return Rect2(p,_xy(rect.end)-p)

func _project(p:Vector3):
	var point=_xy(Vector2(p.x,p.z))
	if plane==0 and (p.z>3.1 or p.x>80):
		if p.x>76 or p.z>9.58:
			point.y=579.
			for k in range(1,5):
				if p.x<=P.STOPS[k]+.25 or k==4:
					point.x=lerpf(rail_x[k-1],rail_x[k],clampf(inverse_lerp(P.STOPS[k-1],P.STOPS[k],p.x),0.,1.))
					break
			if p.x>118 and p.z<7.1:
				point.y=636.
				point.x=rail_x[4 if p.x>(P.STOPS[3]+P.STOPS[4])*.5 else 3]
		else:point.y=lerpf(anchor.y+3.1*scale_plan.y,579.,clampf(inverse_lerp(3.1,9.57,p.z),0.,1.))
	return point

func _fill_rect(rect,c,r=0):
	box(rect.position.x,rect.position.y,rect.size.x,rect.size.y,c,r)

func _lift_mark(x,y,i):
	if not FIELD.grow(-14.).has_point(Vector2(x,y)):return
	box(x-12,y-9,24,18,SOFT,4)
	draw_text(x,y+5,["A","B","C","D"][i],14,WHITE,font,.5)

func _threshold(id):
	var room=game.site.plan.rooms[id]
	var rect=_room_rect(id)
	var door=Vector2(room.door.x,room.door.z)
	var diff=(door-rect.get_center()).abs()-rect.size*.5
	var side=room.side==0 and absf(diff.x)<absf(diff.y)
	var centre=_xy(door)
	var size2=Vector2(4.6,clampf(room.width*scale_plan.y,7.,40.)) if side else Vector2(clampf(room.width*scale_plan.x,7.,48.),4.6)
	return Rect2(centre-size2*.5,size2)

func _notch(id):
	# Actual lift wells and the curved reception take a corner of six rooms.
	if id in ["international","commons","staffhub","well"]:
		var west=id in ["international","commons"]
		return Rect2(-72 if west else 65.04,-7.94,6.96,5.2)
	if id in ["dispatch","checkroom"]:return Rect2(-10.72 if id=="checkroom" else 4.,7.8,6.72,2.92)
	return Rect2()

func _bay_label(id,mid,selected):
	var i=BAY_KEY.find(id)
	var bg=GLINT if selected else (GOLD if P.private(id) else TEAL)
	var ink=DEEP if selected else WHITE
	box(mid.x-10,mid.y-7.8,20,15.6,bg,4)
	draw_text(mid.x,mid.y+4.8,"%02d"%(i+1),12,ink,number,.5)

# Names are laid out over the final projected path. Keep dots and room
# names separate even when a counter and its entrance are only metres apart.
var _names=[]
var _dots=[]
var _segments=[]
const LABEL_SHIFTS=[Vector2.ZERO,Vector2(0,-.38),Vector2(0,.38),Vector2(-.38,0),Vector2(.38,0),
			Vector2(0,-.68),Vector2(0,.68),Vector2(-.68,0),Vector2(.68,0),
			Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,
			Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]
var _widths={}

func _label_width(text:String,px:int) -> float:
	# Only static room titles use this cache. The address and directory
	# search field are never stored here.
	if not _widths.has(px):_widths[px]={}
	var row:Dictionary=_widths[px]
	if not row.has(text):row[text]=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	return row[text]

func _possible_box(area:Rect2,extent:Vector2):
	if extent.x>area.size.x+.1 or extent.y>area.size.y+.1:return []
	var centre=area.get_center()
	if not _segments and (not _dots or _dots.size()==1 and not area.intersects(_dots[0])):return [centre,false]
	var delta=(area.size-extent)*.5
	var parts=[]
	for line_bounds in _segments:
		if area.intersects(line_bounds,true):parts.append(line_bounds)
	var best=INF
	var spot=Vector2.ZERO
	var crossed=false
	for axis in LABEL_SHIFTS:
		var shift=axis*delta
		var at=centre+shift
		var label=Rect2(at-extent*.5,extent)
		var blocked=false
		for mark in _dots:
			if label.intersects(mark):
				blocked=true
				break
		if blocked:continue
		var crossing=false
		var outside=label.grow(2.1)
		for leg in parts:
			if outside.intersects(leg,true):
				crossing=true
				break
		if not crossing and (axis==Vector2.ZERO or shift.length()<18.):return [at,false]
		var rank=shift.length()+(1000. if crossing else 0.)
		if rank<best:
			best=rank
			spot=at
			crossed=crossing
	return [] if is_inf(best) else [spot,crossed]

func _room_letters(id,area,tone,detail,fill):
	var d=area.size
	var title=SHORT.get(id,P.title(id))
	var rotated=d.y>59 and (d.x<48 or id in ["cloister","sunwalk","winter","music"])
	if rotated:
		d=Vector2(d.y,d.x)
		if d.x>85:title=title.replace("\n"," ")
	var preferred=18 if d.x>=119. else (16 if d.x>75. else 15)
	if id=="reception":preferred=17
	var words=title.split("\n")
	var best=[]
	var rank=_ranked(id) and d.x>155.
	var subtitle="Ceremonial clearance" if rank else ""
	for px in range(preferred,11,-1):
		var width=0.
		for word in words:width=maxf(width,_label_width(word,px))
		if rank:width=maxf(width,_label_width(subtitle,13))
		var text_size=Vector2(width,px*(.98+1.09*(words.size()-1))+(21. if rank else 0.))
		if rotated:text_size=Vector2(text_size.y,text_size.x)
		var gap=(area.size-text_size)*.34
		var mx=clampf(gap.x,1.85,8.5)
		var my=clampf(gap.y,.15,6.)
		var inset=area.grow_individual(-mx,-my,-mx,-my)
		var place=_possible_box(inset,text_size)
		if not place:continue
		if not best or not place[1]:
			best=[place[0],place[1],px,width]
		if not place[1] or px<best[2]-1:break
	# Very small occupied cells retain the position symbol. Current room
	# and destination are also given in full above and below the plan.
	if not best:return false
	var mid=best[0]
	var size_px=best[2]
	var y=-(words.size()-1)*size_px*.56+size_px*.34-(10.5 if rank else 0.)
	if rotated:draw_set_transform((origin+mid).round(),-PI*.5)
	for word in words:
		var w=_label_width(word,size_px)
		var at=(Vector2.ZERO if rotated else origin+mid)+Vector2(-w*.5,y)
		if best[1]:draw_string_outline(font,at.round(),word,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,3,fill)
		draw_string(font,at.round(),word,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,tone)
		y+=size_px*1.11
	if rotated:draw_set_transform(Vector2.ZERO)
	if rank:
		if best[1]:
			var x=mid.x-_label_width(subtitle,13)*.5
			draw_string_outline(font,(origin+Vector2(x,mid.y+15)).round(),subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,13,3,fill)
		draw_text(mid.x,mid.y+15,subtitle,13,GLINT if tone==WHITE else GOLD,font,.5)
	if detail and not rotated and area.end.x>mid.x+best[3]*.5+19:chev(area.end.x-11,mid.y,tone,1.,3.7)
	return true

func _labels():
	for label in _names:
		if label.size()==3:
			var p=_possible_box(label[1],Vector2(20,minf(16.,label[1].size.y)))
			if p:_bay_label(label[0],p[0],label[2])
		else:_room_letters(label[0],label[1],label[2],label[3],label[4])

func _room(id,selected):
	var plan=game.site.plan
	var item=_room_rect(id)
	var raw=_project_rect(item)
	var rect=raw.intersection(FIELD).grow(-1.55)
	if rect.size.x<14 or rect.size.y<11:return
	var mid=rect.get_center()
	var d=rect.size
	var pt=rect.position
	var group=selected==id
	var here=game.where==id
	var restricted=P.private(id)
	var fill=DEEP if group else (Color("dbece8") if here else RESTRICTED if restricted else WHITE)
	var tone=WHITE if group else (TEAL if here else MAP_INK)
	var rim=TEAL if group or here else BOUND
	var r=mini(34,int(minf(d.x,d.y)*.5)) if id=="reception" else 4
	box(pt.x,pt.y,d.x,d.y,fill,r)
	edge(pt.x,pt.y,d.x,d.y,rim,r)
	if group:edge(pt.x-1,pt.y-1,d.x+2,d.y+2,TEAL,r)
	var label=rect
	var cut=_project_rect(_notch(id)).intersection(rect)
	if cut.has_area():
		var left=cut.get_center().x<mid.x
		var north=cut.get_center().y<mid.y
		var x=cut.end.x if left else cut.position.x
		var y=cut.end.y if north else cut.position.y
		_fill_rect(cut.grow(.25),MAP_BG)
		line(x,cut.position.y,x,cut.end.y,rim)
		line(cut.position.x,y,cut.end.x,y,rim)
		var top=rect.position.y if not north else y
		zone(pt.x,top,d.x,d.y-cut.size.y,entry(id),false)
		zone(x if left else pt.x,cut.position.y,d.x-cut.size.x,cut.size.y,entry(id),false)
		if d.y-cut.size.y>=30:label=Rect2(pt.x,top,d.x,d.y-cut.size.y)
	else:zone(pt.x,pt.y,d.x,d.y,entry(id),false)
	if plan.rooms.has(id):
		var aperture=_threshold(id).intersection(FIELD)
		_fill_rect(aperture,TEAL if group else PASSAGE,2)
	var accent=Color(1,1,1,.31) if group else Color("ded9ce")
	var whole=FIELD.encloses(raw)
	match id:
		"gallery","atrium":
			if whole:
				edge(pt.x+8,pt.y+8,d.x-16,d.y-16,accent,4)
				for k in [-1,1]:
					for j in 5:box(mid.x+k*(d.x*.5-18)-5,mid.y-10+j*5,10,1.6,accent,1)
		"keynote":
			if whole:
				label=Rect2(pt.x,pt.y,d.x,91.)
				for i in 7:
					circle(mid.x,pt.y+d.y-36,78+12*i,accent,2.,PI*1.199,PI*1.485)
					circle(mid.x,pt.y+d.y-36,78+12*i,accent,2.,PI*1.515,PI*1.801)
				box(mid.x-76,pt.y+d.y-66,152,26,accent,5)
				draw_text(mid.x,pt.y+d.y-48,"Stage",15,tone,number,.5)
			else:
				label=Rect2(pt.x,pt.y+d.y*.5-32,d.x,29.)
				draw_text(mid.x,mid.y+16,"Seats and galleries",15,GLINT if group else SOFT,font,.5)
		"ceremony","lounge","treasury","relations","council","sanctum","watchhall":
			if d.x>115 and d.y>70:
				for j in [-1,1]:
					for k in 5:box(mid.x+j*(d.x*.5-10)-2,mid.y+(k-2)*d.y*.154,4,6,accent,1)
		"assembly":circle(mid.x,mid.y,minf(d.x,d.y)*.427,accent,1.6)
		"court":
			if d.y>=50 and d.x>=180:
				for i in 3:
					for j in [-1,1]:dot(mid.x+j*(d.x*.5-23),pt.y+d.y*(.225+i*.275),5.8,accent)
	if plane==1 and view_index==0 and id in BAY_KEY:
		_names.append([id,label,group])
		return
	if restricted and label.size.y>51 and d.x>58 and id not in ["winter","music"]:
		var compact=label.size.y<72 and d.x<110
		icon(mid.x if compact else label.position.x+11,label.position.y+10,"lock",GLINT if group else GOLD)
		if compact:
			label.position.y+=15.
			label.size.y-=15.
	if d.x<23 and d.y<54:return
	_names.append([id,label,tone,P.SUITES.has(id),fill])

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
	draw_text(71,701,"Call the train with E. On board, press R to ride or walk to a desk to drive.",17,SOFT)

func _leg(a,b):
	var delta=b-a
	var lower=0.
	var upper=1.
	for k in 2:
		if absf(delta[k])<.01:
			if a[k]<FIELD.position[k] or a[k]>FIELD.end[k]:return
		else:
			var begin=(FIELD.position[k]-a[k])/delta[k]
			var end=(FIELD.end[k]-a[k])/delta[k]
			lower=maxf(lower,minf(begin,end))
			upper=minf(upper,maxf(begin,end))
	if lower>=upper:return
	var first=a+delta*lower
	var last=a+delta*upper
	if first.distance_squared_to(last)<.006:return
	_segments.append(Rect2(first,last-first).abs().grow(.6))
	line(first.x,first.y,last.x,last.y,Color(.014,.49,.63,.92),3.08)

func _shown_here():
	return game.where in ["east","west","stairs"] or _listed(game.where)

func _path():
	var target=game.route.target
	var here=house_level()
	var trail=game.route.points
	var applicable=target!="" and _listed(target)
	if applicable and _shown_here() and here==plane and not game.site.train.aboard:
		for i in range(1,trail.size()):
			var p=trail[i-1]
			var q=trail[i]
			if view_index==4 and (p.x>P.Estate.EAST or q.x>P.Estate.EAST):continue
			if absf(p.y-P.LEVELS[plane])>1.8 or absf(q.y-P.LEVELS[plane])>1.8:
				if not (plane==1 and p.x>44 and p.z>=3.2) and not (plane==0 and p.x>118):continue
			_leg(_project(p),_project(q))
	if applicable and game.site.plan.floor_for(target)==plane and (view_index!=4 or target in PARK_IDS):
		var end=_project(game.site.plan.goal(target))
		var room=_project_rect(_room_rect(target.get_slice("/",0))).intersection(FIELD)
		# Tiny rooms use the dark destination tile itself as the route end.
		# A second symbol would displace the name at normal window sizes.
		var clear_name=view_index==4 or not room.has_area() or room.size.x>224. or (room.size.x>105. and room.size.y>58.) or (room.size.y>102. and room.size.x>64.)
		if clear_name and FIELD.grow(-7.5).has_point(end):
			_dots.append(Rect2(end-Vector2(10,10),Vector2(20,20)))
			dot(end.x,end.y,8.8,WHITE)
			circle(end.x,end.y,7.,TEAL,2.)
			dot(end.x,end.y,3.4,TEAL)
	if here==plane and _shown_here():
		var m=_project(game.player.position)
		if not FIELD.grow(-12.).has_point(m):return
		var look=game.player.rotation.y
		var dir=Vector2(-sin(look),-cos(look))
		var v=dir.orthogonal()
		var a=origin+m
		_dots.append(Rect2(m-Vector2(13.3,13.3),Vector2(26.6,26.6)).expand(m+dir*22.))
		draw_colored_polygon(PackedVector2Array([a,a+dir*22.-v*11.,a+dir*22.+v*11.]),Color(.057,.531,.57,.379))
		dot(m.x,m.y,9,WHITE)
		dot(m.x,m.y,6.6,TEAL)
		circle(m.x,m.y,12+sin(t*2.8)*1.7,Color(.04,.41,.48,.55),1.24)

func _views(selection):
	if plane!=0:
		var views=VIEWS+["Grounds"] if plane==1 else VIEWS
		for i in views.size():
			var x=54+i*118
			var k="view:"+str(i)
			var selected=view_index==i
			var f=zone(x,173,113,38,k,false)
			box(x,173,113,38,DEEP if selected else PAPER.lerp(WHITE,f),6)
			if not selected:edge(x,173,113,38,LINE.lerp(TEAL,f),6)
			draw_text(x+56.5,198,views[i],17,WHITE if selected else MAP_INK,font,.5)
	else:
		cap(66,197,"Service floor",SOFT)
		icon(222,192,"lock",GOLD)
		draw_text(238,198,"Watch access",15,GOLD,font)
	if selection!="" and _listed(selection):
		var x=1205
		var title=P.title(selection)
		var access="Ceremonial clearance" if _ranked(selection) else ("Watch access" if P.private(selection) else "")
		if access:
			var w=font.get_string_size(access,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
			draw_text(x,198,access,15,GOLD,font,1.)
			icon(x-w-14,192,"lock",GOLD)
			x-=w+43
		draw_text(x,199,title,18,TEAL,font,1.,403)
	var c=Vector2(1258,201)
	line(c.x,c.y+6,c.x,c.y-7,SOFT,1.5)
	line(c.x-4,c.y-2,c.x,c.y-8,SOFT,1.5)
	line(c.x+4,c.y-2,c.x,c.y-8,SOFT,1.5)
	draw_text(c.x,c.y-11,"N",13,SOFT,font,.5)

func _bay_key(selection):
	# Small ground-floor bays have a second, full-width target in free
	# space beside the forecourt. Each references the same room ID.
	cap(63,522,"Room key",GOLD,0.,13)
	for i in BAY_KEY.size():
		var id=BAY_KEY[i]
		if not _listed(id):continue
		var x=54+floori(i/3.)*180.
		var y=532+(i%3)*40.
		var on=selection==id
		var f=zone(x,y,175,38,entry(id),false)
		if on or f>.001:box(x,y,175,38,DEEP if on else WHITE,5)
		_bay_label(id,Vector2(x+18,y+19),on)
		draw_text(x+36,y+24,P.title(id),14,WHITE if on else MAP_INK,font,0.,138)

func _plan_base(selection):
	var hall=Rect2(-72,-3.15,157 if plane==1 else 144,6.3)
	_fill_rect(_project_rect(hall).intersection(FIELD),PASSAGE,2)
	var passages=[]
	if plane==2:passages=[Rect2(-2.7,-10,5.4,8),Rect2(-42.25,3.12,2.25,10.75)]
	if plane==1:passages=[Rect2(5,22,6,2),Rect2(-2,8,4,23)]
	for r in passages:_fill_rect(_project_rect(r).intersection(FIELD),PASSAGE)
	var stair_key="stairs/"+str(plane)
	var x=anchor.x-72*scale_plan.x
	var y=anchor.y
	var from=x-51.
	if from>FIELD.position.x+2 and x<=FIELD.end.x:
		var on=selection==stair_key
		box(from,y-23,52,46,DEEP if on else PAPER,4)
		edge(from,y-23,52,46,BOUND,4)
		zone(from-4,y-25,55,76,"visit:"+stair_key,false)
		for i in 5:
			var left=from+10+i*6
			line(left,y+10-i*5,left+6,y+10-i*5,GLINT if on else GOLD,2.)
			if i<4:line(left+6,y+10-i*5,left+6,y+5-i*5,GLINT if on else GOLD,2.)
		draw_text(from+26,y+41,"Stairs",14,MAP_INK,font,.5)
	if plane==0:_rail_plan(selection)
	for id in game.site.plan.level_ids[plane]:
		if id in ["train","gardens","goetheanum"]:continue
		_room(id,selection.get_slice("/",0))
	for i in 4:
		var lr=P.LIFTS[i]
		_lift_mark(anchor.x+lr*scale_plan.x,anchor.y+P.lift_side(lr)*5.55*scale_plan.y,i)

func _legend():
	if plane==0:return
	dot(69,697,5,TEAL)
	draw_text(83,702,"You",16,SOFT)
	box(144,689,18,17,SOFT,3)
	draw_text(153,702,"A",13,WHITE,font,.5)
	draw_text(174,702,"Lift",16,SOFT)
	icon(246,696,"lock",GOLD)
	draw_text(263,702,"Watch access",16,SOFT)
	if plane==1 and view_index==0:_bay_key(_highlight().get_slice("/",0))
	var floor_nav="Select a wing to enlarge" if view_index==0 else "Select Full floor for the whole level"
	draw_text(1265,702,floor_nav,16,SOFT,light_font,1.)

const PARK_NAMES=["Main entrance", "West colonnade", "Sun garden", "Reflecting pond", "East terrace", "Theatre walk"]
const PARK_HINTS=["Reception and visitor services","Water courts below the west gallery","Rill and flowering trees","A view through the grand atrium","The eastern woodland path","South side of the auditorium"]
const PARK_IDS=["court","court/0","court/1","court/2","court/3","court/4"]

func _park_corner(x0,y0,x1,y1,tone,r=1.):
	var pt=_xy(Vector2(x0,y0))
	var d=_xy(Vector2(x1,y1))-pt
	box(pt.x,pt.y,d.x,d.y,tone,r)

func _park_map(selection):
	var left=_xy(Vector2(P.Estate.WEST,P.Estate.NORTH))
	var right=_xy(Vector2(P.Estate.EAST,P.Estate.SOUTH))
	box(left.x,left.y,right.x-left.x,right.y-left.y,Color("e0e7de"),11)
	edge(left.x,left.y,right.x-left.x,right.y-left.y,Color("cad5ca"),11)
	var trees=Color("ccd9c9")
	for i in 24:
		var x=-98.+i*9.35
		for z in [-52.5,115.5]:
			var pos=_xy(Vector2(x,z+sin(i*7.615)*2.))
			dot(pos.x,pos.y,6.+1.2*cos(i),trees)
	for side in [-100.,121.]:
		for j in 16:
			var pt=_xy(Vector2(side,-44.+j*9.6))
			dot(pt.x,pt.y,4.51,trees)
	for i in 8:
		for j in 4:
			var pt=_xy(Vector2(-85.+i*14.8+5.*sin(2.138*j),68.+j*11.2+cos(i*2.11)*5.))
			dot(pt.x,pt.y,8.4+2.22*sin(i*2.+j),trees)
	for offset in [1.25,0.]:
		for part in P.Estate.FOOTPRINT:
			var pt=_xy(Vector2(part[0],part[1]))
			var en=_xy(Vector2(part[2],part[3]))
			box(pt.x-offset,pt.y-offset,en.x-pt.x+offset*2.,en.y-pt.y+offset*2.,BOUND if offset else PAPER,1.8)
	var pond=Color("98c7cc")
	_park_corner(-16.8,28.1,16.8,54.73,WHITE)
	for pair in [[-15.93,38.,-5.,45.], [5.,38.,15.93,45.],[-83.97,9.6,-80.62,28.16],[-2.47,-54.5,2.47,-42.3],
			[-69.,32.65,-56.4,36.5],[-54.3,32.65,-41.7,36.5],[-36.6,23.6,-21.1,27.9],[21.1,23.6,36.6,27.9]]:
		_park_corner(pair[0],pair[1],pair[2],pair[3],pond,2.)
	var home=_xy(Vector2(0,0))
	var hall=_xy(Vector2(78.,51.))
	cap(home.x,home.y+5,"OAM House",MAP_INK,.5,15)
	draw_text(hall.x,hall.y+4,"Keynote hall",17,SOFT,font,.5)
	for i in 4:
		circle(hall.x,hall.y+10,35.+6.*i,BOUND,1.5,PI*1.231,PI*1.769)
	# Continuous centreline and measured direction. Player and actual live
	# route share the same scale, so there is no theatre depth compression.
	var length=0.
	for width in [9.,1.2]:
		for i in P.Estate.WALK.size():
			var a=_xy(P.Estate.WALK[i-1])
			var b=_xy(P.Estate.WALK[i])
			line(a.x,a.y,b.x,b.y,WHITE if width>2 else Color("b8a98d"),width)
			dot(a.x,a.y,width*.5,WHITE if width>2 else Color("b8a98d"))
			if width<2:length+=P.Estate.WALK[i-1].distance_to(P.Estate.WALK[i])
	for item in [["court",0.,28.25],["court/0",-55.33,37.],["court/1",-85.,18.9]]:
		var pt=_xy(Vector2(item[1],item[2]))
		var q=_project(game.site.plan.goal(item[0]))
		line(pt.x,pt.y,q.x,q.y,WHITE,5.)
	# Keep the route underneath the numbers and offset occupied stops.
	_path()
	box(754,233,516,426,PAPER,7)
	cap(779,266,"Grounds",TEAL)
	draw_text(1247,266,"%d m circuit"%roundi(length),17,SOFT,number,1.)
	for i in PARK_IDS.size():
		var id=PARK_IDS[i]
		var key="visit:"+id
		var pos=_project(game.site.plan.goal(id))
		var y=284+60*i
		var f=zone(767,y,490,59,key)
		zone(pos.x-17,pos.y-17,34,34,key,false)
		var selected=selection==id or game.route.target==id
		var tone=TEAL if selected else SOFT
		box(767,y,490,59,PALE if selected else PAPER.lerp(MIST,f),5)
		if i>0:line(779,y,1245,y,LINE)
		var label="0"+str(i+1)
		dot(796,y+29,16.,tone)
		draw_text(796,y+35,label,15,WHITE,number,.5)
		draw_text(831,y+25,PARK_NAMES[i],19,INK,font)
		draw_text(831,y+46,PARK_HINTS[i],16,SOFT,light_font)
		arrow(1224,y+29,tone)
		var busy=house_level()==1 and game.player.position.distance_to(game.site.plan.goal(id))<12.92
		var pt=pos
		if busy or game.route.target==id:
			pt+=[Vector2(-33.,-19.),Vector2(0.,30.),Vector2(36.,0.),Vector2(0.,31.),Vector2(-36.,0.),Vector2(0.,-32.)][i]
			zone(pt.x-16,pt.y-16,32,32,key,false)
			line(pos.x,pos.y,pt.x,pt.y,tone,1.1)
		dot(pt.x,pt.y,15,WHITE)
		dot(pt.x,pt.y,13,tone)
		draw_text(pt.x,pt.y+5,label,14,WHITE,number,.5)
	dot(69,697,5,TEAL)
	draw_text(83,702,"You",16,SOFT)
	line(152,696,152+scale_plan.x*25.,696,SOFT,2.)
	for x in [152.,152+scale_plan.x*25.]:line(x,691,x,701,SOFT)
	draw_text(225,702,"25 m",16,SOFT,number)
	draw_text(1265,702,"Select a stop to light the path",16,SOFT,light_font,1.)

func plan_view():
	_layout_plan()
	var plan=game.site.plan
	var selection=_highlight()
	box(35,165,1262,563,MAP_BG,6)
	_views(selection)
	_names.clear()
	_dots.clear()
	_segments.clear()
	if view_index==4 and plane==1:_park_map(selection)
	else:
		_plan_base(selection)
		_path()
		_labels()
		_legend()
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
				var group=id.get_slice("/",0)
				var extra=P.title(group) if "/" in id and group!="stairs" else P.NAMES[level]
				if _ranked(id):extra="Ceremonial clearance"
				draw_text(944,v+21,name,17,INK,font,0.,257)
				draw_text(944,v+39,extra,14,SOFT,light_font,0.,257)
				if P.private(id):icon(1220,v+24,"lock",GOLD)
			if count>LIMIT:
				box(1254,146,3,50*LIMIT,MIST)
				box(1254,146+(50*LIMIT*scroll/float(count)),3,(50*LIMIT*LIMIT)/float(count),GOLD)

func _location_label():
	if game.where=="court":
		var visitor=game.player.position
		for id in PARK_IDS:
			if visitor.distance_to(game.site.plan.goal(id))<10.:return P.title(id)
		return "Grounds"
	return P.title(game.where) if _shown_here() else P.NAMES[house_level()]

func directory():
	var w=page_size.x
	draw_texture_rect(logo,Rect2(origin+Vector2(35,24),Vector2(34,38)),false,GOLD)
	draw_text(87,55,"Directory",33,INK,light_face)
	dot(285,44,4.25,TEAL)
	draw_text(302,51,_location_label(),18,TEAL,font,0.,290)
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
	if path.target=="" or not _listed(path.target):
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
	header("Directory  /  Level "+P.CODES[plane],P.title(id),"Choose a stop on the grounds." if id=="court" else "Choose where to go. The floor lights continue inside.")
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
		draw_text(102,height+6,("Main entrance" if id=="court" else "Entrance") if i<0 else P.title(dest),18,INK,font)
		arrow(page_size.x-58,height,TEAL)
		line(36,y+rh-1,page_size.x-36,y+rh-1)
	button(35,page_size.y-68,page_size.x-70,42,"directory","Back to directory",3)
