extends Node
## A single 2D atlas supplies all linked panels. Read-only measurements from
## the built scene, with no network, filesystem or personal information.
const Build=preload("res://build.gd")
const ATLAS=Vector2i(2048,1536)
const CUTS=[Rect2(0,0,2048,536),Rect2(0,536,2048,536),Rect2(0,1072,1024,464),Rect2(1024,1072,1024,464)]
var campus
var room_root:Node3D
var boards:Array=[]
var source:SubViewport
var view
var wait:=0.
var numbers:Dictionary={}

func bind(b,site):
	campus=site
	room_root=b
	name="House instruments"
	b.add_child(self)
	for rect in CUTS:
		var material:=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color=Color("19343a")
		material.uv1_scale=Vector3((rect.size.x-1.)/ATLAS.x,(rect.size.y-1.)/ATLAS.y,1.)
		material.uv1_offset=Vector3((rect.position.x+.5)/ATLAS.x,(rect.position.y+.5)/ATLAS.y,0.)
		material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
		boards.append(material)

func panel(g,p:Vector3,w:float,h:float,section:int,category:String):
	g.quad(p,w,h,boards[section])
	var face:Transform3D=g.xf*Transform3D(Basis.IDENTITY,p)
	g.root.terminals.append([face,3,category,Vector2(w,h)])

func _process(delta:float):
	if not room_root or not room_root.is_visible_in_tree():
		wait=0.
		return
	wait-=delta
	if wait>0.:return
	wait=.833
	refresh()

func _render():
	if not source:
		source=SubViewport.new()
		source.size=ATLAS
		source.disable_3d=true
		source.render_target_update_mode=SubViewport.UPDATE_DISABLED
		source.gui_disable_input=true
		source.handle_input_locally=false
		add_child(source)
		view=Sheet.new()
		view.size=Vector2(ATLAS)
		view.mouse_filter=Control.MOUSE_FILTER_IGNORE
		source.add_child(view)
		for material in boards:
			material.albedo_texture=source.get_texture()
			material.albedo_color=Color.WHITE
	view.data=numbers
	view.queue_redraw()
	source.render_target_update_mode=SubViewport.UPDATE_ONCE

func refresh():
	# Occupants and security clearances are never reported on these screens.
	var snapshot:=sample()
	if snapshot==numbers:return
	numbers=snapshot
	if DisplayServer.get_name()!="headless":_render()

func sample()->Dictionary:
	var levels=[]
	for level in 4:levels.append({"index":level,"rooms":0,"seats":0,"terminals":0,"lights":0,"map":[]})
	for id in campus.plan.rooms:
		var room=campus.plan.rooms[id]
		if room.level<0 or room.level>=levels.size():continue
		var item=levels[room.level]
		item.rooms+=1
		if room.get("access","")!="hidden":
			var t:Transform3D=room.xf
			var size:Vector3=room.size
			var ext:Vector3=(t.basis.x*size.x).abs()+(t.basis.z*size.z).abs()
			item.map.append([t.origin.x,t.origin.z,ext.x,ext.z,id in ["board","analysis"]])
		if campus.parts.has(id):
			var built=campus.parts[id]
			item.seats+=built.seats.size()
			item.terminals+=built.terminals.size()
			item.lights+=built.fixtures.size()
	var seats:=0
	var lamps:=0
	var lit:=0
	var displays:=0
	for built in campus.parts.values():
		seats+=built.seats.size()
		displays+=built.terminals.size()
		lamps+=built.fixtures.size()
		for pair in built.fixtures:
			if is_instance_valid(pair[0]) and pair[0].light_energy>.0001:lit+=1
	var opened:=0
	var moving:=0
	var closed:=0
	for door in campus.doors:
		if door.amount>.985:opened+=1
		elif door.amount<.015:closed+=1
		else:moving+=1
	var minute:=posmod(floori(campus.clock_hour*60.),1440)
	return {"floors":levels,"rooms":campus.plan.rooms.size(),"seats":seats,"displays":displays,
			"fixtures":lamps,"lit":lit,"opened":opened,"moving":moving,"closed":closed,
			"doors":opened+moving+closed,"day":roundi(100.*campus.daylight),"dim":roundi(100.*campus.global_power),
			"automatic":campus.automatic,"clock":"%02d:%02d"%[minute/60,minute%60],"minute":minute}

class Sheet extends Control:
	const PAPER=Color("eff5f3")
	const MUTED=Color("acc5c6")
	const TRAIL=Color("87dbd5")
	const COIN=Color("efce97")
	const SLATE=Color("132832")
	const INK=Color("10202b")
	const EDGE=Color("38515b")
	const DEEP=Color("26444e")
	const TITLES=["Basement","Public concourse","Gallery","The Watch"]
	var data:Dictionary

	func font(weight:int,spacing:int=0)->Font:
		return Build.sign_face(.01*spacing,weight)

	func word(x:float,y:float,s:String,sz:int,c:=PAPER,weight:=448,spacing:=0):
		draw_string(font(weight,spacing),Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

	func right(x:float,y:float,s:String,sz:int,c:=PAPER,weight:=448):
		var w:=font(weight).get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		word(x-w,y,s,sz,c,weight)

	func rule(x1:float,y1:float,x2:float,y2:float,c:=EDGE,w:=2.):
		draw_line(Vector2(x1,y1),Vector2(x2,y2),c,w,true)

	func _header(y:float,heading:String,detail:String):
		draw_circle(Vector2(67,y+59),8,TRAIL)
		word(99,y+71,heading,33,PAPER,556,2)
		right(1985,y+71,detail,32,MUTED)
		rule(58,y+102,1990,y+102)

	func _draw():
		if data.is_empty():return
		draw_rect(Rect2(0,0,2048,1536),INK)
		draw_rect(Rect2(0,536,2048,536),SLATE)
		draw_rect(Rect2(1024,1072,1024,464),SLATE)
		_header(0,"HOUSE OVERVIEW","BOARD RESEARCH     /     "+data.clock)
		word(59,175,"Registered rooms",33,MUTED)
		word(48,345,str(data.rooms),177,PAPER,398)
		for item in [[60,data.seats,"Seats"],[405,data.displays,"Displays"],[743,data.fixtures,"Light fittings"]]:
			word(item[0],441,str(item[1]),67,TRAIL,477)
			word(item[0]+3,488,item[2],31,MUTED)
		for x in [357,689]:rule(x,378,x,481)
		rule(1010,147,1010,484)
		word(1081,176,"Rooms by floor",33,MUTED)
		var maximum:=1
		for level in data.floors:maximum=maxi(maximum,level.rooms)
		for j in 4:
			var pos:=227.+79.*j
			var level=data.floors[j]
			word(1081,pos+11,TITLES[j],32)
			rule(1378,pos,1894,pos,DEEP,14.)
			if level.rooms>0:rule(1378,pos,1378+516.*level.rooms/maximum,pos,COIN if j==3 else TRAIL,14.)
			right(1985,pos+12,str(level.rooms),38)
		_header(536,"FLOOR INDEX","REGISTERED ROOMS     /     SEATS     /     DISPLAYS")
		for j in 4:
			var x:=62.+495.*j
			if j>0:rule(x-30,677,x-30,1018)
			word(x,716,TITLES[j],40,PAPER,465)
			var level=data.floors[j]
			_plan(x,741,level.map)
			word(x,1007,"%d     /     %d     /     %d"%[level.rooms,level.seats,level.terminals],35,COIN if j==3 else TRAIL)
		_doors()
		_sun()

	func _plan(x:float,y:float,boxes:Array):
		if boxes.is_empty():return
		var w:=Rect2(boxes[0][0],boxes[0][1],.001,.001)
		for info in boxes:
			w=w.merge(Rect2(info[0]-info[2]*.5,info[1]-info[3]*.5,info[2],info[3]))
		var gain:=minf(424./w.size.x,192./w.size.y)
		var shift:=Vector2(x+211.,y+101.)-gain*w.get_center()
		for info in boxes:
			var origin:=Vector2(info[0],info[1])*gain+shift
			var size_px:=Vector2(info[2],info[3])*gain-Vector2.ONE*2.
			var zone:=Rect2(origin-size_px*.5,size_px)
			draw_rect(zone,COIN if info[4] else DEEP,true)
			draw_rect(zone,COIN if info[4] else TRAIL,false,1.7,true)

	func _doors():
		word(52,1143,"DOOR POSITIONS",32,PAPER,544,2)
		right(953,1142,data.clock,32,MUTED)
		rule(53,1176,963,1176)
		var p:=Vector2(220,1353)
		var s:=-PI*.5
		draw_arc(p,127,0,TAU,96,EDGE,19.,true)
		for row in [[data.opened,TRAIL],[data.moving,COIN],[data.closed,MUTED]]:
			var sweep:float=TAU*row[0]/maxf(1.,data.doors)
			if sweep>.0:draw_arc(p,127,s,s+sweep,72,row[1],19.,true)
			s+=sweep
		draw_string(font(426),Vector2(p.x-101,p.y+25),str(data.doors),HORIZONTAL_ALIGNMENT_CENTER,202,72,PAPER)
		var j:=0
		for line in [["Open",data.opened,TRAIL],["Moving",data.moving,COIN],["Closed",data.closed,MUTED]]:
			var y:=1274.+92.*j
			draw_circle(Vector2(461,y-11.),8,line[2])
			word(492,y,line[0],37)
			right(924,y,str(line[1]),49,line[2])
			j+=1

	func _sun():
		word(1076,1143,"LIGHTING",32,PAPER,544,2)
		right(1985,1142,"AUTOMATIC" if data.automatic else "MANUAL",31,MUTED)
		rule(1076,1176,1985,1176)
		word(1077,1251,"Daylight",33,MUTED)
		word(1071,1353,"%d%%"%data.day,94,COIN,409)
		word(1077,1434,"Master level",32,MUTED)
		word(1077,1490,"%d%%"%data.dim,44)
		rule(1481,1217,1481,1486)
		word(1544,1251,"Fittings on",33,MUTED)
		word(1539,1353,str(data.lit),94,TRAIL,409)
		word(1544,1434,"Installed",32,MUTED)
		word(1544,1490,str(data.fixtures),44)
