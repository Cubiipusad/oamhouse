extends RefCounted

const KITS={
	"wardrobe":preload("res://rooms/wardrobe.gd"),
	"services":preload("res://rooms/services.gd"),
	"halls":preload("res://rooms/halls.gd"),
	"suites":preload("res://rooms/suites.gd"),
	"collection":preload("res://rooms/collection.gd")
}
const CATALOG={
	"wardrobe":["wardrobe"],
	"services":["tea","guard"],
	"halls":["ceremony","keynote","assembly","council","sanctum"],
	"suites":["office","apartment","atlas","treasury","board","meeting1","meeting2","relations","office1","office2","lounge","training"],
	"collection":["library","study","class","class1","class2","press","files","data","plant","storage","waiting1","waiting2","bookshop"]
}
const WARM=Color(1,.907,.797)
const COOL=Color(.825,.924,1.0)

static func environment(parent:Node):
	var world=WorldEnvironment.new()
	var e=Environment.new()
	e.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	var sm=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color("8cbee2")
	sm.sky_horizon_color=Color("fff6e6")
	sm.ground_horizon_color=Color("ffefd5")
	sm.ground_bottom_color=Color("9d836c")
	sm.sun_angle_max=0
	sky.sky_material=sm
	e.sky=sky
	e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution=.28
	e.ambient_light_color=Color("fff4e9")
	e.ambient_light_energy=.34
	e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure=.848
	e.tonemap_white=5.71
	e.adjustment_enabled=true
	e.adjustment_contrast=1.148
	e.adjustment_saturation=1.093
	e.adjustment_brightness=.972
	e.ssao_enabled=true
	# The Compatibility pass otherwise draws a dark outline around every
	# close pair of surfaces, especially the seats and narrow beam cuts.
	var compatibility=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	e.ssao_radius=.37 if compatibility else 1.37
	e.ssao_intensity=.875 if compatibility else 5.33
	e.ssao_power=.98 if compatibility else 2.04
	e.ssao_detail=.74
	e.ssao_light_affect=.91
	e.ssil_enabled=true
	e.ssil_intensity=1.3
	e.ssr_enabled=true
	e.ssr_max_steps=56
	e.glow_enabled=true
	e.glow_intensity=.329
	e.glow_bloom=.035
	e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	e.glow_hdr_threshold=1.39
	world.environment=e
	parent.add_child(world)
	return e

static func size(id:String):
	if id=="wardrobe":return Vector3(9,4.6,7)
	if id=="guard":return Vector3(9,4.6,7.2)
	if id=="tea":return Vector3(11,4.6,11.6)
	if id=="keynote": return Vector3(68,35,100)
	if id in ["ceremony","assembly","council"]: return Vector3(24,9.8,26)
	if id=="treasury":return Vector3(30,4.6,28)
	if id=="relations":return Vector3(26,4.6,31)
	if id=="lounge":return Vector3(24,4.6,28)
	if id=="office":return Vector3(21,4.6,22.8)
	if id=="board":return Vector3(18.8,4.6,18)
	if id=="plant":return Vector3(22,4.6,24)
	if id=="bookshop": return Vector3(12,4.6,12)
	if id.begins_with("waiting"): return Vector3(15.8,4.6,18)
	if id in ["office1","office2","meeting1","meeting2"]: return Vector3(9.8,4.6,10)
	return Vector3(15.8,4.6,16)

static func build(b,id:String):
	var kit
	for key in CATALOG:
		if id in CATALOG[key]:
			kit=KITS[key].new()
			break
	var colors=["stone","tile","plaster"]
	if kit and kit.has_method("finishes"): colors=kit.finishes(id)
	if id=="library":preload("res://rooms/library_floor.gd").lay(b)
	else:b.box(Vector3(0,-.11,0),Vector3(b.w+.12,.22,b.d+.12),colors[1],0,true)
	if id not in ["atlas","lounge","office"]:b.box(Vector3(0,b.h+.08,0),Vector3(b.w+.16,.16,b.d+.16),colors[2],0,true)
	var opening=5.6 if b.h>6 else (6.0 if id in ["bookshop","tea"] else 3.6)
	var windows=kit.windows(id) if kit and kit.has_method("windows") else []
	if id in ["board","council"]:
		var wall_rear=b.group(Vector3(0,0,-b.d*.5))
		var off=6.72 if id=="board" else 11.12
		var clear=2.21 if id=="board" else 1.40
		for s in [-1,1]:
			var x=s*b.w*.25
			wall(wall_rear.group(Vector3(x,0,0)),b.w*.5,colors[0],clear,s*off-x)
			wall_rear.letters(Vector3(s*off,3.687,.009),"Board research" if id=="board" else "Council gallery",.106,clear+.21)
	elif id!="ceremony":_elevation(b.group(Vector3(0,0,-b.d/2)),b.w,colors[0],"rear",windows)
	wall(b.group(Vector3(0,0,b.d/2),PI),b.w,colors[0],opening)
	for s in [-1,1]:
		var gap=[3.60,-s*2.0] if id=="office" else [0.,0.]
		if id=="lounge":gap=[2.45,-s*3.479]
		if s==-1:
			if id=="bookshop":gap=[2.08,-3.011]
			elif id=="training":gap=[1.82,3.375]
			elif id=="guard":gap=[2.03,2.12]
		_elevation(b.group(Vector3(s*b.w/2,0,0),-s*PI*.5),b.d,colors[0],"right" if s>0 else "left",windows,gap[0],gap[1])
	var boost=1.0 if b.h<6 else 1.45
	for x in [-1,1]:
		for z in [-1,1]:
			b.light(Vector3(x*b.w*.238,b.h*.697,z*b.d*.233),Color(1,.913,.809) if z>0 else Color(1,.956,.895),1.69*boost,maxf(b.w,b.d)*.55)
		if b.h<6:
			for j in [-1,0,1]:
				b.spot(Vector3(x*(b.w*.5-1.13),b.h-.18,j*b.d*.309),Vector3(x*(b.w*.5-.14),2.01,j*b.d*.309),Color(1,.921,.826),2.12,4.47,26)
	if kit: kit.build(b,id)

# Return walls only where there is masonry. Framed clear glass is fitted by each kit.
static func _elevation(g,length,m,side:String,windows:Array,door=0.,offset=0.):
	var cuts=[]
	for cut in windows:
		if cut[0]==side:cuts.append([cut[1]*(-1. if side=="left" else 1.),cut[2],cut[3],cut[4]])
	if cuts.is_empty():
		wall(g,length,m,door,offset)
		return
	cuts.sort_custom(func(a,b):return a[0]<b[0])
	var cursor=-length*.5
	for row in cuts:
		var x=row[0]
		var w=row[2]
		var h=row[3]
		var sill=row[1]-h*.5
		var top=row[1]+h*.5
		var diff=x-w*.5-cursor
		if diff>.001:wall_section(g.group(Vector3(cursor+diff*.5,0,0)),diff,m)
		g.box(Vector3(x,.5*sill,-.065),Vector3(w,sill,.13),m,0,true)
		g.box(Vector3(x,g.h-(g.h-top)*.5,-.065),Vector3(w,g.h-top,.13),m,0,true)
		g.collider(Vector3(x,row[1],-.105),Vector3(w,h,.052))
		g.box(Vector3(x,.069,.031),Vector3(w,.138,.061),"bronze")
		for k in 8:g.box(Vector3(x,.165+k*.059,.017),Vector3(w,.043,.039),m)
		g.box(Vector3(x,.636,.021),Vector3(w,.012,.044),"brass")
		cursor=x+w*.5
	var remain=length*.5-cursor
	if remain>.001:wall_section(g.group(Vector3(cursor+remain*.5,0,0)),remain,m)
	g.box(Vector3(0,g.h-.081,.039),Vector3(length,.152,.079),m)
	g.box(Vector3(0,g.h-.168,.067),Vector3(length,.032,.08),"glow")

static func wall(g,length:float,m,door:float=0,offset:float=0):
	var h:float=g.h
	var height=3.35
	if door>0:
		g.box(Vector3(offset,(h+height)/2,-.064),Vector3(door,h-height,.128),m,0,true)
		for signum in [-1,1]:
			var l=length*.5-door/2-offset*signum
			var x=signum*(length-l)*.5
			wall_section(g.group(Vector3(x,0,0)),l,m)
			g.box(Vector3(offset+signum*(door*.5+.066),height*.5,-.044),Vector3(.14,height,.232),"bronze")
			g.box(Vector3(offset+signum*(door*.5+.017),height*.5,.078),Vector3(.023,height,.016),"brass")
		g.box(Vector3(offset,height+.067,-.044),Vector3(door+.271,.134,.232),"bronze")
		g.box(Vector3(offset,height+.022,.077),Vector3(door+.038,.021,.016),"brass")
	else: wall_section(g,length,m)
	g.box(Vector3(0,h-.081,.039),Vector3(length,.152,.079),m)
	g.box(Vector3(0,h-.168,.067),Vector3(length,.032,.08),"glow")

static func wall_section(g,l:float,m):
	var h:float=g.h
	g.box(Vector3(0,h*.5,-.065),Vector3(l,h,.13),m,0,true)
	g.box(Vector3(0,.069,.031),Vector3(l,.138,.061),"bronze")
	for k in 8: g.box(Vector3(0,.165+k*.059,.017),Vector3(l,.043,.039),m)
	g.box(Vector3(0,.636,.021),Vector3(l,.012,.044),"brass")
	var n=ceili(l/1.42)
	for j in range(1,n):
		g.box(Vector3(-l*.5+l*j/n,h*.5+.233,.002),Vector3(.009,h-.82,.005),"#a59481")
