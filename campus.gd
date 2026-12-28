extends Node3D
const B=preload("res://build.gd")
const I=preload("res://interior.gd")
const D=preload("res://door.gd")
const P=preload("res://plan.gd")
const R=preload("res://rooms/rotunda.gd")
const Hall=preload("res://rooms/promenade.gd")
const Lift=preload("res://lift.gd")
const Rail=preload("res://rail.gd")
const Heritage=preload("res://rooms/goetheanum.gd")
const WARM=Color(1,.964,.921)
var parts:Dictionary={}
var doors:Array=[]
var lifts:Array=[]
var train
var plan=P.new()
var environment:Environment
var show_reflections=true
var theatre_fill:ReflectionProbe
var relay_live=false
var sun:DirectionalLight3D
var skylight:DirectionalLight3D
var outside
var first
var last
var check_phase="idle"
var check_dir=1
var check_time=0.0
var check_display:Label3D
var outbound_display:Label3D
var scanner=preload("res://rooms/clearance.gd").new()
var clock_hour=10.0
var automatic=true
var paused_clock=false
var global_power=1.0
var power:Dictionary={}
var daylight=1.0
var query={}
var next_cull=0.0
var cove=[]
var zone_id=""
var garden=null
var walk_stats=[]
var lift_screen=""
var time_to_close=0.0

func _space(id,w,d,h,tr=Transform3D.IDENTITY):
	var b=B.new()
	b.name=id
	add_child(b)
	b.init(w,d,h)
	b.transform=tr
	parts[id]=b
	return b

func assemble():
	_public_spaces()
	_circulation()
	for id in plan.rooms:_room(id)
	return _finish_build()

func load_building(panel):
	# Yield at natural room boundaries so Windows stays responsive during construction.
	_public_spaces()
	panel.loading_fraction=.141
	panel.loading_title="Galleries and transport"
	await get_tree().process_frame
	_circulation()
	var i=0
	for id in plan.rooms:
		panel.loading_title=P.title(id)
		panel.loading_fraction=.31+.654*i/plan.rooms.size()
		await get_tree().process_frame
		_room(id)
		i+=1
	panel.loading_fraction=.98
	panel.loading_title="Lighting and displays"
	await get_tree().process_frame
	return _finish_build()

func _public_spaces():
	environment=I.environment(self)
	var rot=R.new()
	var core=_space("reception",20,20,6.24)
	rot.reception(core)
	core.finish()
	var entry=_space("entrance",14,19,6.65)
	rot.entry(entry)
	_scanner(entry)
	entry.finish()
	var south=_space("court",231.,181.,22.21)
	preload("res://rooms/court.gd").new().build(south)
	south.finish()
	_sun_surfaces(south)
	var atrium=_space("atrium",28,27,11.36)
	rot.atrium(atrium)
	atrium.finish()
	_sunlight(atrium)
	var walls=_space("perimeter",230.,180.,35.622)
	preload("res://rooms/perimeter.gd").new().build(walls)
	walls.finish()
	_sun_surfaces(walls)
	var grounds=_space("grounds",231.,180.,30.)
	preload("res://rooms/grounds.gd").new().build(grounds)
	grounds.finish()
	_sun_surfaces(grounds)
	_reveal(core,Vector3(0,3.894,0),Vector3(18.4,7.95,18.4))
	_reveal(atrium,Vector3(0,4.172,-23),Vector3(28.2,12.345,27.187))
	_add_door(Vector3(0,0,-9.814),0,5.694,3.501,"auto","atrium",false)
	_add_door(Vector3(0,0,28.077),0,4.515,4.02,"auto","entrance",false)
	first=D.new().install(self,Vector3(0,0,18),0,4.08,4.009,"sensor","Entry")
	last=D.new().install(self,Vector3(0,0,9.755),0,3.51,3.316,"sensor","Check")

func _circulation():
	var promenade=Hall.new()
	for lvl in 4:
		var spans=[[-72,72]] if lvl!=1 else [[-72,-9.503],[9.503,85]]
		for span in spans:
			var wing=_space("walk%d_%s"%[lvl,str(span[0])],span[1]-span[0],6,4.61,Transform3D(Basis.IDENTITY,Vector3.UP*P.LEVELS[lvl]))
			promenade.build(wing,plan,lvl,span[0],span[1])
			wing.finish()
			walk_stats.append([wing,lvl,span])
	var stairs=_space("stairs",16,6.7,27.5)
	preload("res://rooms/stair.gd").new().build(self,stairs)
	stairs.finish()
	for i in 4:lifts.append(Lift.new().install(self,i))
	train=Rail.new().install(self)
	_outdoors()

func _room(id):
	var r=plan.rooms[id]
	var b=_space(id,r.size.x,r.size.z,r.size.y,r.xf)
	if r.get("annex",false):
		preload("res://rooms/district_builder.gd").new().fit(self,b,id)
		for leaf in b.get_meta("doors",[]):_internal(b,leaf,leaf[4],leaf.size()>5 and leaf[5])
		b.finish()
		return
	I.build(b,id)
	_louvers(b)
	if id not in ["bookshop","tea"]:
		var kind="auto"
		if P.private(id):kind="lock"
		elif id in ["study","press","ceremony","class"]:kind="manual"
		_threshold(b,r,kind)
	if b.has_meta("privacy_door"):
		var leaf=b.get_meta("privacy_door")
		_internal(b,leaf,"Private office",true)
	for leaf in b.get_meta("doors",[]):_internal(b,leaf,leaf[4],leaf.size()>5 and leaf[5])
	b.finish()
	if id=="keynote":
		# Use only the bowl volume. The foyer and the backstage workrooms
		# must retain their own light even when viewed from a dark stage.
		theatre_fill=ReflectionProbe.new()
		theatre_fill.name="House indirect light"
		theatre_fill.position=Vector3(0,16.36,-4.08)
		theatre_fill.size=Vector3(62.4,38.9,76.06)
		theatre_fill.ambient_mode=ReflectionProbe.AMBIENT_COLOR
		theatre_fill.ambient_color=Color("fff4e7")
		theatre_fill.ambient_color_energy=.263
		theatre_fill.blend_distance=1.94
		theatre_fill.interior=true
		theatre_fill.enable_shadows=false
		theatre_fill.box_projection=true
		# Exclude the projection, live TVs and moving scenery from static reflections.
		theatre_fill.cull_mask=0
		theatre_fill.intensity=.2
		b.add_child(theatre_fill)

func _finish_build():
	for book in [parts.bookshop,parts.tea]:
		book.box(Vector3(0,3.493,book.d*.5+.125),Vector3(6.01,.275,.231),"stone",0,true)
		book.finish()
	# Close the wall reveal on the first floor link.
	var d=parts.atrium
	d.box(Vector3(0,P.LEVELS[2]-.062,-3.128),Vector3(5.375,.113,.276),"tile",0,true)
	d.finish()
	update_environment(0,Vector3(0,0,25))
	cull(Vector3(0,0,25))
	return self

func _add_door(pos,yaw,w,h,mode,id,restricted):
	var door=D.new().install(self,pos,yaw,w,h,mode,P.title(id),restricted)
	door.area=id
	doors.append(door)

func _threshold(b,r,kind):
	var auto=kind=="auto"
	var wide=r.width>4
	var opening=4.38 if r.id=="keynote" else (3.188 if wide else (2.892 if auto else 2.546))
	var ht=3.094 if wide else (2.914 if auto else 2.793)
	var side=(r.width-opening)*.5
	var trim="brass" if r.level==1 else "chrome"
	var frame=b.group(Vector3(0,0,b.d*.5+.119))
	frame.box(Vector3.UP*(ht+3.35)*.5,Vector3(r.width,3.35-ht,.127),"stone",0,true)
	frame.box(Vector3.UP*(ht+.036),Vector3(r.width,.072,.207),trim)
	for s in [-1,1]:
		var x=s*(opening+side)*.5
		frame.box(Vector3(x,ht*.5,0),Vector3(side,ht,.128),"stone",0,true)
		frame.box(Vector3(s*(opening+.047)*.5,ht*.5,0),Vector3(.051,ht,.191),"bronze")
		if side>.41:
			frame.box(Vector3(x,ht*.5,0),Vector3(side-.173,ht-.161,.133),"ivory")
		for k in range(7):
			frame.box(Vector3(x,.218+k*.074,0),Vector3(side-.079,.032,.157),trim if k==6 else "stone")
	_add_door(r.door+r.xf.basis.z*.119,r.xf.basis.get_euler().y,opening,ht,kind,r.id,P.private(r.id))

func _internal(b,leaf,title,lockable):
	var d=D.new().install(self,b.to_global(leaf[0]),b.rotation.y+leaf[1],leaf[2],leaf[3],"lock" if lockable else "manual",title,false,leaf.size()>6)
	d.area=b.name
	if leaf.size()>6 and leaf[6]:d.park_open()
	doors.append(d)

func _reveal(b,p,size):
	var mirror=ReflectionProbe.new()
	mirror.position=p
	mirror.size=size
	mirror.origin_offset=Vector3(0,-1.372,0)
	mirror.box_projection=true
	mirror.enable_shadows=false
	mirror.intensity=.912
	mirror.max_distance=42
	mirror.update_mode=ReflectionProbe.UPDATE_ONCE
	b.add_child(mirror)

func _sunlight(b):
	skylight=DirectionalLight3D.new()
	b.add_child(skylight)
	skylight.light_color=Color("ffebc8")
	skylight.light_specular=.32
	skylight.light_energy=1.581
	skylight.light_cull_mask=4
	skylight.shadow_caster_mask=4
	skylight.shadow_enabled=true
	skylight.shadow_opacity=.924
	skylight.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	skylight.directional_shadow_max_distance=49.0
	skylight.shadow_blur=1.83
	skylight.basis=Basis.looking_at(Vector3(.29,-.585,1.0).normalized(),Vector3.UP)
	for v in b.get_children():
		if v is GeometryInstance3D and not v is Label3D:
			v.layers=4
			if v.material_override is StandardMaterial3D and v.material_override.transparency==0:
				v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _scanner(b):
	scanner.build(b)
	check_display=scanner.front
	outbound_display=scanner.back

func scan(dt,p,watch=true):
	var near_gate=absf(p.x)<3.22 and p.y<3.35 and p.y>-.31
	var outer=first if check_dir>0 else last
	var inner=last if check_dir>0 else first
	var old=check_phase
	if check_phase=="idle":
		first.target=false
		last.target=false
		if near_gate and p.z<21.66 and p.z>6.116:
			check_dir=1 if p.z>13.834 else -1
			check_phase="enter"
			check_time=0
	elif check_phase=="enter":
		outer.target=true
		if near_gate and (p.z-13.85)*check_dir<2.271 and (p.z-13.85)*check_dir> -4.3:
			outer.target=false
			check_phase="seal"
		elif not near_gate or p.z>22.199 or p.z<5.74:check_phase="idle"
	elif check_phase=="seal":
		outer.target=false
		if outer.amount<=.002:
			check_phase="scan"
			check_time=0
		elif (p.z-13.85)*check_dir>3.419:check_phase="enter"
	elif check_phase=="scan":
		check_time+=dt
		if check_time>=2.58:
			check_phase="open"
			inner.target=true
	elif check_phase=="open":
		inner.target=true
		if (p.z-13.85)*check_dir < -5.64 or not near_gate and (p.z-13.85)*check_dir < -4.33:
			inner.target=false
			check_phase="reset"
	elif check_phase=="reset":
		inner.target=false
		if inner.amount<.002:check_phase="idle"
		elif (p.z-13.85)*check_dir> -4.746:check_phase="open"
	first.update(dt,p,true)
	last.update(dt,p,true)
	scanner.step(check_phase,check_dir,check_time/2.58,watch,dt)
	if check_phase=="scan":
		for gate in [first,last]:
			gate.status.albedo_color=scanner.READING
			gate.status.emission=scanner.READING
	return old=="scan" and check_phase=="open"

func _outdoors():
	sun=DirectionalLight3D.new()
	sun.light_color=Color("fff0ce")
	sun.light_cull_mask=2
	sun.shadow_caster_mask=2
	sun.rotation_degrees=Vector3(-56,-32,0)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=55.0
	add_child(sun)
	_stair("station",3)
	_stair("museum_stair",4)
	garden=_space("gardens",42,43,12,Transform3D(Basis.IDENTITY,Vector3(P.STOPS[3],0,-22.28)))
	preload("res://rooms/garden.gd").new().build(garden)
	garden.finish()
	_sun_surfaces(garden)
	var historic=_space("goetheanum",58,95,33,Transform3D(Basis.IDENTITY,Vector3(P.STOPS[4],0,-22.28)))
	historic.set_meta("builder",Heritage)
	Heritage.new().build(historic)
	historic.finish()

func _stair(id:String,stop:int):
	var b=_space(id,8,30,12,Transform3D(Basis.IDENTITY,Vector3(P.STOPS[stop],-10.8,0)))
	b.box(Vector3(0,-.107,1.28),Vector3(5.11,.215,4.061),"tile",0,true)
	var total=21.6
	var sl=Vector3(atan2(10.8,total),0,0)
	for i in 64:
		var y=10.8*(i+1)/64.0
		var z=-.693-total*(i+.5)/64
		b.box(Vector3(0,y-.162,z),Vector3(4.999,.324,total/64+.01),"stone")
		b.box(Vector3(0,y-.024,z+.171),Vector3(4.98,.032,.024),"chrome")
		if i%3==0:b.box(Vector3(0,y-.082,z+.171),Vector3(4.98,.022,.021),"glow")
	b.block(Vector3(0,5.209,-11.493),Vector3(5,.191,24.148),"ivory",sl)
	b.collider(Vector3(0,5.326,-11.493),Vector3(5,.146,24.16),sl)
	for s in [-1,1]:
		b.box(Vector3(2.57*s,6.042,-9.539),Vector3(.168,12.818,25.886),"stone",0,true)
		b.box(Vector3(2.57*s,13.542,-9.539),Vector3(.168,2.346,25.886),"glass",0,true)
		b.beam(Vector3(s*2.271,1.071,-.694),Vector3(s*2.271,11.871,-22.294),.046,"chrome")
		b.block(Vector3(2.46*s,5.916,-11.493),Vector3(.077,.101,24.165),"glow",sl)
		for j in 7:
			b.box(Vector3(2.434*s,3.06+1.58*j,-1.74-3.15*j),Vector3(.131,4.312,.113),"plaster")
			b.box(Vector3(2.362*s,3.06+1.58*j,-1.74-3.15*j),Vector3(.026,3.81,.053),"glow")
	for j in 6:
		b.light(Vector3(0,3.766+j*1.631,1.114-j*3.845),WARM,2.362,6.826)
		b.box(Vector3(0,4.8+j*1.62,1.127-j*3.796),Vector3(5.101,.13,.35),"chrome")
	b.block(Vector3(0,9.838,-11.493),Vector3(5.3,.083,24.258),"glass",sl,true)
	b.box(Vector3(0,4.383,1.221),Vector3(5.261,.144,4.177),"plaster",0,true)
	b.finish()

func _sun_surfaces(space):
	for v in space.get_children():
		if v is GeometryInstance3D:
			v.layers=2
			if v.material_override is StandardMaterial3D and v.material_override.transparency!=0:
				v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _louvers(b):
	# Motorized blades on an inset ceiling fixture immediately inside each room.
	var rack=B.new()
	b.add_child(rack)
	rack.init(2.194,.5,.18)
	rack.position=Vector3(0,b.get_meta("soffit",b.h)-.125,b.d*.5-.728)
	rack.box(Vector3(0,0,0),Vector3(2.17,.072,.491),"chrome",0,false,.025)
	rack.box(Vector3(0,-.039,0),Vector3(2.093,.033,.419),"glow")
	for j in 17:
		var blade=MeshInstance3D.new()
		blade.mesh=B._cube()
		blade.scale=Vector3(.111,.016,.424)
		blade.material_override=b.mat("oak")
		blade.position=Vector3(.121*(j-8),-.093,0)
		rack.add_child(blade)
		cove.append([blade,b])
	rack.finish()

func effective(id):
	if id=="gallery":return "atrium"
	if id=="security":return "entrance"
	if id in ["west","east"]:return "promenade"
	return id

func update_environment(dt,p):
	if not paused_clock:clock_hour=fposmod(clock_hour+dt/65.0,24.0)
	daylight=smoothstep(-.19,.34,sin((clock_hour-6)*PI/12))
	var sky:ProceduralSkyMaterial=environment.sky.sky_material
	sky.sky_top_color=Color("0a1729").lerp(Color("75addd"),daylight)
	sky.sky_horizon_color=Color("2c4769").lerp(Color("fffbeb"),daylight)
	sky.ground_horizon_color=Color("556575").lerp(Color("ffecd6"),daylight)
	sky.ground_bottom_color=Color("362e33").lerp(Color("887d76"),daylight)
	sun.light_energy=daylight*1.178
	skylight.light_energy=daylight*1.055
	skylight.basis=Basis.looking_at(Vector3((clock_hour-12)*.138,-.257-.267*daylight,1.0).normalized(),Vector3.UP)
	sun.rotation_degrees=Vector3(-maxf(7,65*sin((clock_hour-6)*PI/12)),(clock_hour-12)*11,0)
	zone_id=plan.location(p)
	var local=effective(zone_id)
	var factor=global_power*power.get(local,1.0)
	var outside_factor=smoothstep(14.0,23.0,-p.z) if zone_id=="gardens" else (smoothstep(25.4,33.0,p.z) if absf(p.x)<7.1 and p.y<4.71 else 0.0)
	if zone_id=="court" and (absf(p.x)>=7.1 or p.z<0.):outside_factor=1.
	# Hold the pale stone below clipping at midday and preserve shadow detail outdoors after dusk.
	var lift_shadows=outside_factor*(1.0-daylight)
	environment.tonemap_exposure=lerpf(.848,1.079,lift_shadows)
	environment.adjustment_contrast=lerpf(1.148,1.0,lift_shadows)
	environment.adjustment_saturation=lerpf(1.093,1.0,outside_factor)
	environment.adjustment_brightness=lerpf(.972,1.0,lift_shadows)
	var base=(.149+.138*daylight)*clampf(factor,.25,1.29)
	# No change in sky, exposure or reflections at the theatre threshold.
	if environment.ssr_enabled!=show_reflections:environment.ssr_enabled=show_reflections
	if theatre_fill:
		var booth=parts.keynote.get_meta("theatre")
		var circuit=global_power*power.get("keynote",1.0)
		theatre_fill.ambient_color_energy=.263*booth.ambient_factor*circuit
		if zone_id=="keynote":base=(.149+.138*daylight)*clampf(global_power,.25,1.29)
	environment.ambient_light_energy=lerpf(environment.ambient_light_energy,lerpf(base,.117+.55*daylight,outside_factor),minf(1,dt*4.3) if dt>0 else 1)
	for key in parts:
		var b=parts[key]
		if not b.visible:continue
		if b.has_meta("haze"):b.get_meta("haze").set_shader_parameter("sun",daylight)
		var logical="promenade" if key.begins_with("walk") else key
		var energy=global_power*power.get(logical,1.0)
		if automatic: energy*=1.0+(1.0-daylight)*.29
		if logical in ["gardens","court","grounds","perimeter"]:energy*=1.0-daylight*.77
		b.set_meta("lights",energy)
		for v in b.fixtures:
			v[0].light_energy=v[1]*energy
		for lamp in b.luminaires.values():
			lamp.emission_energy_multiplier=1.69*clampf(energy,.045,1.35)
	for v in cove:
		if v[1].visible:
			v[0].rotation.z=lerpf(v[0].rotation.z,clampf(v[1].get_meta("lights",1.0)*1.261,.032,1.525),minf(dt*5.0,1.0))

func cull(p):
	var near_level=P.near_level(p.y)
	var current=plan.location(p)
	parts.stairs.visible=p.x< -44 or absf(p.z)<3.1 and p.x< -15
	var courtyard=current=="court"
	var suite=current in ["office","atlas","apartment"]
	var atr=p.x<29 and p.x> -29 and p.z<8.5 and p.y<P.LEVELS[3]-.36 and p.y> -1.5
	parts.atrium.visible=atr or current=="guard" or (p.z<40 and absf(p.x)<10 and p.y>=-.5 and p.y<6.0)
	if courtyard and P.Estate.outside_views("atrium",p):parts.atrium.visible=true
	parts.entrance.visible=absf(p.x)<34 and p.z> -16 and p.y> -1.4 and p.y<6.0
	parts.reception.visible=(near_level==1 and (absf(p.x)<43.5 or absf(p.z)<4.3)) or atr
	for stats in walk_stats:
		var range_x=stats[2]
		stats[0].visible=(p.x< -72. or near_level==stats[1] or stats[1]==2 and atr) and (absf(p.z)<=4.1 or (p.x>=range_x[0]-33.0 and p.x<=range_x[1]+33.0))
	var linked=[]
	for group in P.Sites.JOINED:
		if current in group:linked=group
	for key in plan.rooms:
		var r=plan.rooms[key]
		var q=r.xf.inverse()*p
		var active=(absf(q.x)<r.size.x/2+9.0 and q.z>=-r.size.z*.5-1.35 and q.z<r.size.z*.5+13.0 and q.y> -1.85 and q.y<r.size.y+.32)
		if r.get("annex",false):
			active=absf(q.x)<r.size.x*.5+6.4 and absf(q.z)<r.size.z*.5+8.2 and q.y> -1.45 and q.y<r.size.y+.33
			if key=="foundation":active=active or near_level==2 and absf(p.x+41.125)<13 and p.z>=-6. and p.z<=16.
			if key=="information" and current in ["guard","court","entrance"]:active=true
			if key=="coursepacks" and current=="atrium":active=true
		if key in ["bookshop","tea"]:active=atr
		if key=="guard":active=parts.entrance.visible
		if key in ["office","atlas","apartment"] and suite:active=true
		if key=="keynote":
			active=relay_live or active and (current==key or p.y<5.1 and p.z<3.6)
		if courtyard and P.Estate.outside_views(key,p):
			var extra=Vector2(maxf(0.,absf(q.x)-r.size.x*.5),maxf(0.,absf(q.z)-r.size.z*.5))
			active=extra.length()<41.9
		if current==key or key in linked:active=true
		parts[key].visible=active
	var grounds=courtyard or (current in P.Estate.TERRACE_ROOMS or current in P.Estate.NORTH_ROOMS)
	if near_level>0 and current in ["west","east","reception","security","operations"]:grounds=true
	parts.grounds.visible=grounds
	parts.perimeter.visible=grounds
	parts.court.visible=courtyard or current in P.Estate.TERRACE_ROOMS or current in ["reception","security","oio","west","east","operations"]
	# Keep the visible side of the entrance and the two promenades in the
	# camera frusta while Security Control is occupied.
	if current=="operations":
		for id in ["court","entrance","atrium","reception","grounds","guard","information","tea","bookshop"]:
			parts[id].visible=true
		for info in walk_stats:
			if info[1]>0:info[0].visible=true
	for door in doors:
		var present=parts.has(door.area) and parts[door.area].visible
		door.visible=current=="operations" or present or (absf(p.y-door.position.y)<5.21 and door.position.distance_to(p)<72.0)
	for lift in lifts:lift.visible=absf(lift.position.x-p.x)<39.0
	train.visible=p.y< -3.5 or (p.x>127 and p.z<14.97 and p.z>-28.441)
	parts.station.visible=train.visible or current=="gardens"
	parts.museum_stair.visible=train.visible or current=="goetheanum"
	garden.visible=p.x>127 and p.x<199 and p.z<13
	parts.goetheanum.visible=p.x>199 and p.z<11.3
	sun.visible=garden.visible or parts.court.visible or parts.grounds.visible
