extends Node
## The three OIO panels are windows on a single briefing graphic. The pin
## positions, city names and links come from the table itself. Redraw only
## when the beacon settles on a new station, never during a pan.
const Suite=preload("res://rooms/suites.gd")
const B=preload("res://build.gd")
const PANEL=Vector2i(896,504)
const LAND=Rect2(957,90,774,387)
var feeds=[]
var output:SubViewport
var face:Board
var active:=-1
var readiness:=0.

func panel(g,point,w,h,index):
	var frame=g.group(point)
	frame.box(Vector3(0,0,.018),Vector3(w,h,.099),"chrome",0,false,.026)
	frame.box(Vector3(0,0,.072),Vector3(w-.025,h-.025,.017),"bronze")
	var surface=StandardMaterial3D.new()
	surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	surface.uv1_scale=Vector3(1./3.,1.,1.)
	surface.uv1_offset=Vector3(index/3.,0,0)
	surface.albedo_color=Color("12333a")
	feeds.append(surface)
	frame.quad(Vector3(0,0,.083),w-.057,h-.057,surface)
	frame.root.terminals.append([frame.xf.translated_local(Vector3(0,0,.083)),index+1,"wall",Vector2(w-.057,h-.057)])

func _start():
	output=SubViewport.new()
	output.name="Situation board"
	output.disable_3d=true
	output.size=PANEL*Vector2i(3,1)
	output.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(output)
	var ink=ColorRect.new()
	ink.color=Color("0d2428")
	ink.size=Vector2(output.size)
	output.add_child(ink)
	var chart=TextureRect.new()
	chart.texture=load(Suite.EARTH)
	chart.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	chart.size=LAND.size
	chart.position=LAND.position
	var palette=Shader.new()
	palette.code="""shader_type canvas_item;
	void fragment() {
		vec3 cover=texture(TEXTURE,UV).rgb;
		vec3 coast=mix(vec3(0.046,0.137,0.151),vec3(0.203,0.398,0.416),cover.r);
		COLOR=vec4(coast+cover.b*vec3(0.119,0.215,0.227),1.0);
	}"""
	var map_ink=ShaderMaterial.new()
	map_ink.shader=palette
	chart.material=map_ink
	output.add_child(chart)
	face=Board.new()
	face.size=ink.size
	output.add_child(face)
	for feed in feeds:
		feed.albedo_texture=output.get_texture()
		feed.albedo_color=Color.WHITE

func _process(dt):
	var room=get_parent()
	if not room.is_visible_in_tree():return
	readiness-=dt
	if readiness>0:return
	readiness=.102
	var pin=room.get_meta("beacon")
	var next:int=0
	if pin.visible:
		var targets=room.get_meta("targets")
		next=-1
		for k in targets.size():
			if pin.position.distance_to(targets[k])<.035:
				next=k
				break
		if next<0:return
	if active==next:return
	active=next
	if DisplayServer.get_name()=="headless":return
	if not output:_start()
	face.focus_id=active
	face.queue_redraw()
	output.render_target_update_mode=SubViewport.UPDATE_ONCE

class Board extends Control:
	const PAPER=Color("f3e8d0")
	const BRASS=Color("e1bb80")
	const MINT=Color("86dacc")
	const ETCH=Color("335359")
	const LANDMARKS=Suite.CITIES
	var focus_id:=0

	func words(x,y,value,px,tone=PAPER,bold=false,track=false):
		draw_string(B.sign_face(.14 if track else .008,523 if bold else 410),Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tone)

	func point(i):
		var city=LANDMARKS[i]
		return LAND.position+LAND.size*Vector2(.5+city[1]/360.,.5-city[2]/180.)

	func distance(a,b):
		var lat1=deg_to_rad(a[2])
		var lat2=deg_to_rad(b[2])
		var arc=sin(lat1)*sin(lat2)+cos(lat1)*cos(lat2)*cos(deg_to_rad(b[1]-a[1]))
		return roundi(6371.*acos(clampf(arc,-1.,1.)))

	func _draw():
		var city=LANDMARKS[focus_id]
		for k in 3:
			var x=PANEL.x*k
			words(x+52,57,["SELECTED CITY","WORLD LINKS","DIRECT LINKS"][k],26,BRASS,true,true)
			words(x+740,57,"%02d   /   03"%(k+1),21,MINT)
			draw_line(Vector2(x+52,81),Vector2(x+844,81),ETCH,2.)
		words(46,241,city[0].capitalize(),108,PAPER,true)
		words(53,329,"%.2f° %s     %.2f° %s"%[absf(city[2]),"N" if city[2]>0 else "S",absf(city[1]),"E" if city[1]>0 else "W"],51,MINT)
		draw_line(Vector2(53,413),Vector2(774,413),ETCH,2.)
		for j in LANDMARKS.size():
			draw_circle(Vector2(59+j*89,413),13 if j==focus_id else 6,BRASS if j==focus_id else MINT,true,-1,true)
		for k in 12:
			var p=LAND.position+Vector2(k*LAND.size.x/12.,0)
			draw_line(p,p+Vector2(0,LAND.size.y),Color(1.,1.,1.,.071))
		for k in 6:
			var p=LAND.position+Vector2(0,k*LAND.size.y/6.)
			draw_line(p,p+Vector2(LAND.size.x,0),Color(1.,1.,1.,.071))
		var rows=[]
		for edge in Suite.LINKS:
			var pick=focus_id in edge
			var a=point(edge[0])
			var b=point(edge[1])
			if pick:
				var other=LANDMARKS[edge[1] if focus_id==edge[0] else edge[0]]
				rows.append([distance(city,other),other[0].capitalize()])
			var mid=(a+b)*.5-Vector2(0,a.distance_to(b)*.269)
			var prev=a
			for j in range(1,25):
				var t=j/24.
				var next=a.lerp(mid,t).lerp(mid.lerp(b,t),t)
				draw_line(prev,next,BRASS if pick else MINT,3. if pick else 1.5,true)
				prev=next
		for j in LANDMARKS.size():draw_circle(point(j),6.,BRASS if j==focus_id else PAPER,true,-1,true)
		draw_arc(point(focus_id),14.,0,TAU,42,BRASS,3.,true)
		rows.sort_custom(func(a,b):return a[0]<b[0])
		var left=1843.
		for j in rows.size():
			var y=157.+j*81.
			words(left,y,rows[j][1],45)
			words(left+523.,y,"%d km"%rows[j][0],37,MINT)
			draw_line(Vector2(left,y+19),Vector2(left+790,y+19),ETCH)
		words(left,467,"GREAT CIRCLE DISTANCE",22,BRASS,false,true)
