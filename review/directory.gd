extends SceneTree
## Standalone directory drawing and input checks. No 3D building or network.
const P=preload("res://plan.gd")
class Preview extends "res://interface/directory.gd":
	var clipped=[]
	var shown=[]
	var absent=[]
	var us=[]
	func _room_letters(id,area,tone,detail,fill):
		var ok=super(id,area,tone,detail,fill)
		if not ok:absent.append(id)
		return ok
	func draw_text(x,y,value,px=18,color=INK,f=null,align=0.,maxw=-1.):
		if f==null:f=light_font
		if maxw>0 and f.get_string_size(str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>maxw:
			clipped.append([value,px,int(maxw)])
		shown.append(str(value))
		super(x,y,value,px,color,f,align,maxw)
	func _draw():
		shown.clear()
		absent.clear()
		clipped.clear()
		origin=((size-page_size)*.5).round()
		controls.clear()
		choices.clear()
		draw_rect(Rect2(Vector2.ZERO,size),Color("393d3b"))
		box(0,0,page_size.x,page_size.y,PAPER,10)
		var before=Time.get_ticks_usec()
		directory()
		us.append(Time.get_ticks_usec()-before)

class Demo extends Node:
	var player=Node3D.new()
	var where="reception"
	var watch=true
	var site={"plan":preload("res://plan.gd").new(),"train":{"car":Node3D.new(),"aboard":false},"clock_hour":12.}
	var route={"target":"","prefer_stairs":false,"points":PackedVector3Array()}
	var chosen=""
	func choose(id):chosen=id

var h=Demo.new()
var ui=Preview.new()
var prefix=""
var failures=0
var checks=0

func _initialize():
	root.disable_3d=true
	var args=OS.get_cmdline_user_args()
	if args.size():prefix=args[0]
	call_deferred("run")

func check(ok,label):
	checks+=1
	if ok:return
	failures+=1
	print("FAILED ",label)

func view(name):
	ui.queue_redraw()
	await process_frame
	await process_frame
	for id in ui.absent:
		if h.where!=id and name!="":print("Hidden label ",name," ",id)
	if ui.clipped:print("Clipped ",name," ",ui.clipped)
	if prefix!="" and name!="":check(root.get_texture().get_image().save_png(prefix+"-"+name+".png")==OK,"capture "+name)

func _overview(i):
	var plan=h.site.plan
	for id in plan.level_ids[i]:
		if id in ["train","gardens","goetheanum"]:continue
		var rect=ui._project_rect(ui._room_rect(id))
		var key=ui.entry(id)
		var at=ui.hit(ui.origin+rect.get_center())
		check(at==key,"centre of "+id+" selected "+at)
		if id in plan.rooms:
			var r=plan.rooms[id]
			var d=ui._threshold(id)
			check(d.get_center().distance_to(ui._project(r.door))<.05,id+" entrance mark")
			for p in [r.xf*(r.size*.5),r.xf*(-r.size*.5)]:
				check(ui._room_rect(id).grow(.001).has_point(Vector2(p.x,p.z)),id+" footprint")
	check(ui.hit(ui.origin+Vector2(992,45))=="search","search control")
	check(ui.hit(ui.origin+Vector2(1273,47))=="close","close control")
	for k in 4:
		check(ui.hit(ui.origin+Vector2(36+315*k+130,113))=="level"+str(k),"floor tab "+str(k))
	if i!=0:
		for k in 4:check(ui.hit(ui.origin+Vector2(111+118*k,188))=="view:"+str(k),"zoom tab "+str(k))
		for v in range(1,4):
			ui.select_view("view:"+str(v))
			await view(str(i)+"-"+str(v))
		ui.select_view("view:0")
	else:
		for k in 5:
			var id=["train/0","train/1","train/2","gardens","goetheanum"][k]
			check(ui.hit(ui.origin+Vector2(ui.rail_x[k],610))==ui.entry(id),"station "+id)

func _search():
	for id in P.Sites.ROOMS:
		ui.query=P.title(id)
		ui._find()
		if P.Sites.ROOMS[id][13]=="hidden":
			check(id not in ui.results,"unlisted "+id)
		else:check(ui.results and ui.results[0]==id,"find "+id)
	for item in [["cafe","to:tea"],["keynote","to:keynote"],["weard","to:office"],["upper circle","visit:keynote/11"],["foundation","to:foundation"]]:
		ui.query=item[0]
		ui._find()
		await view("")
		check(ui.hit(ui.origin+Vector2(1029,174))==item[1],"first match "+item[0])
		ui.search_key(InputEventKey.new(),KEY_ENTER)
		check(h.chosen==item[1],"keyboard result "+item[0])
	ui.query="green room"
	ui._find()
	await view("green")
	check("Public affairs" in ui.shown and "Keynote hall" in ui.shown,"distinguish same-name rooms")
	ui.reset_search()
	for id in ["oio","reserve","regalia"]:
		h.where=id
		h.route.target=id
		ui.plane=h.site.plan.floor_for(id)
		await view("")
		check(P.title(id) not in ui.shown and not ui._listed(id),"hidden room does not print "+id)
	h.where="reception"
	h.route.target=""

func _catalogue():
	# A named destination takes precedence over its locator in a small
	# cell. Current-position symbols can stand in for the source room,
	# which is always written out in the directory header.
	ui.view_index=0
	for i in 4:
		ui.plane=i
		ui.tab_pos=i
		h.player.position=Vector3(-10,P.LEVELS[i],0)
		h.where="west"
		for id in h.site.plan.level_ids[i]:
			h.route.target=id
			await view("")
			check(id not in ui.absent,"readable tile "+id)
			check(P.title(id) in ui.shown and not ui.clipped,"destination title "+id)
	for id in P.SUITES:
		ui.plane=h.site.plan.floor_for(id)
		for i in P.SUITES[id].size():
			h.route.target=id+"/"+str(i)
			await view("")
			check(P.title(h.route.target) in ui.shown and not ui.clipped,"suite title "+h.route.target)
	h.where="reception"
	h.player.position=Vector3(-1.5,0,5.7)
	h.route.target=""

func _live_routes():
	# Use the same route network as the 3D inlays. This catches the
	# projected route crossing labels, including within the enlarged map.
	var graph=preload("res://inlay_network.gd").new()
	graph.install(h.site.plan)
	for row in [
		[1,0,"tea",Vector3(0,0,22.7)],
		[1,2,"dispatch",Vector3(0,0,22.7)],
		[1,1,"waiting1/1",Vector3(-60,0,.8)],
		[1,3,"well",Vector3(21.4,0,-1.2)],
		[2,1,"foundation",Vector3(-7,6.52,-1.27)],
		[2,3,"estates",Vector3(30,6.52,1.32)],
		[3,2,"music",Vector3(29,11.92,1.32)],
		[3,3,"retiring",Vector3(14,11.92,1.32)],
		[3,1,"watchhall",Vector3(-56.98,11.92,.7)],
		[0,0,"train/2",Vector3(-37,-10.8,1.32)]
	]:
		h.player.position=row[3]
		h.where=h.site.plan.location(row[3])
		ui.plane=row[0]
		ui.tab_pos=ui.plane
		ui.view_index=row[1]
		h.route.target=row[2]
		var route=graph.solve(h.player.position,h.where,h.route.target,false)
		check(not route.is_empty(),"live route "+h.route.target)
		if not route:continue
		var path=PackedVector3Array([route[2]])
		for j in route[0].size():
			var a=route[0][j]
			if j>0:
				var b=route[0][j-1]
				var e=graph.lookup[graph.joint(a,b)]
				var points=e.line.duplicate()
				if a==e.a:points.reverse()
				path.append_array(PackedVector3Array(points))
			else:path.append(graph.point(a))
		h.route.points=path
		await view("to-"+row[2].replace("/","_"))
		check(P.title(row[2]) in ui.shown,"destination label "+row[2])
		check(row[2].get_slice("/",0) not in ui.absent,"destination tile "+row[2])
		check(ui.hit(ui.origin+Vector2(411,777))=="clear","clear "+row[2])
		check(ui.hit(ui.origin+Vector2(899,777))=="transport:stairs","transport "+row[2])
		check(not ui.clipped,"unclipped destination "+row[2])
	h.route.target=""
	h.route.points.clear()
	h.where="reception"
	h.player.position=Vector3(-1.5,0,5.7)
	ui.view_index=0

func _grounds():
	ui.reset_search()
	ui.plane=1
	ui.tab_pos=1
	h.where="court"
	h.player.position=Vector3(12,0,49.09)
	check(ui.select_view("view:4"),"Open grounds")
	var graph=preload("res://inlay_network.gd").new()
	graph.install(h.site.plan)
	for i in P.Estate.STATIONS.size():
		var id="court/"+str(i)
		h.route.target=id
		var path=graph.solve(h.player.position,"court",id,false)
		h.route.points=PackedVector3Array([h.player.position,path[2]])
		for j in path[0]:h.route.points.append(graph.point(j))
		await view("grounds" if i==2 else "")
		check(P.title(id) in ui.shown and not ui.clipped,"Grounds label "+id)
		check("visit:"+id in ui.choices,"Grounds choice "+id)
	ui.cursor=3
	ui.search_key(InputEventKey.new(),KEY_ENTER)
	check(h.chosen=="visit:court/2","Enter chooses outdoor marker")
	ui.reset_search()
	h.route.points.clear()
	h.route.target=""
	h.where="reception"
	h.player.position=Vector3(0.,0.,5.)

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()>2:
		await process_frame
		root.mode=Window.MODE_WINDOWED
		await process_frame
		root.size=Vector2i(int(args[1]),int(args[2]))
		await process_frame
		await process_frame
	root.add_child(h)
	h.add_child(h.player)
	h.add_child(h.site.train.car)
	h.add_child(ui)
	ui.attach(h)
	ui.page="map"
	ui.page_size=Vector2(1332,830)
	h.player.position=Vector3(-1.5,0,5.7)
	for i in [1,2,3,0]:
		ui.plane=i
		ui.tab_pos=i
		await view(str(i))
		await _overview(i)
	await _catalogue()
	await _live_routes()
	await _grounds()
	await _search()
	ui.query="pres"
	ui._find()
	ui.tab_pos=ui.plane
	await view("search")
	ui.us.sort()
	print("Directory draw microseconds p50 ",ui.us[ui.us.size()/2]," p95 ",ui.us[floori(ui.us.size()*.95)])
	print("Standalone directory ",root.size," | ",checks," checks | ",failures," failures")
	quit(1 if failures else 0)
