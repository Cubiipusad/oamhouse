extends Node
## A separate orthographic camera keeps the handset legible at different FOVs.
## Pointer rays are intersected with the moving display plane, including while it opens.
const Display=preload("res://interface/phone_screen.gd")
const B=preload("res://build.gd")
const SIZE=Vector2(596,896)
const SURFACE=Vector2(420,758)
var screen
var glass:MeshInstance3D
var viewport:SubViewport
var display:SubViewport
var camera:Camera3D
var object:Node3D
var ui
var shown=false
var home=Vector2.ZERO
var dragging=""
var last_drag=-1.0
var delay=0.

func attach(control):
	ui=control
	display=SubViewport.new()
	add_child(display)
	display.disable_3d=true
	display.size=Vector2i(SURFACE)*2
	display.size_2d_override=Vector2i(SURFACE)
	display.size_2d_override_stretch=true
	display.transparent_bg=false
	display.render_target_update_mode=SubViewport.UPDATE_DISABLED
	screen=Display.new()
	display.add_child(screen)
	screen.attach(ui.game)
	screen.page="phone"
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.size=Vector2i(SIZE*1.5)
	viewport.transparent_bg=true
	viewport.msaa_3d=Viewport.MSAA_4X
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	camera=Camera3D.new()
	viewport.add_child(camera)
	camera.position=Vector3(0,0,14)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=SIZE.y/100.
	camera.current=true
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.81
	camera.environment=env
	for pair in [[Vector3(-.47,-.87,.6),1.82,Color("ffe7bc")],[Vector3(.81,.69,-.5),1.31,Color("e3edff")],[Vector3(.3,2.6,.42),1.42,Color("fffbf2")]]:
		var key=DirectionalLight3D.new()
		viewport.add_child(key)
		key.rotation=pair[0]
		key.light_energy=pair[1]
		key.light_color=pair[2]
	object=Node3D.new()
	viewport.add_child(object)
	var metal=StandardMaterial3D.new()
	metal.albedo_color=Color("d4c2a3")
	metal.roughness=.281
	metal.metallic=.56
	var black=StandardMaterial3D.new()
	black.albedo_color=Color("161b1f")
	black.roughness=.223
	black.metallic=.12
	var trim=metal.duplicate()
	trim.albedo_color=Color("ffecd0")
	trim.metallic=.28
	_shape(4.54,7.94,.469,-.201,.156,metal)
	_shape(4.492,7.891,.449,.156,.183,trim)
	_shape(4.458,7.85,.439,.183,.209,black)
	var body=B.new()
	object.add_child(body)
	body.init(4.6,1.,8.)
	for y in [2.178,1.393]:
		body.box(Vector3(-2.286,y,-.014),Vector3(.087,.615,.133),trim,0,false,.04)
	body.box(Vector3(2.286,1.712,.002),Vector3(.087,.862,.147),trim,0,false,.042)
	for s in [-1,1]:
		for k in [-1,1]:body.box(Vector3(s*2.263,k*3.129,-.017),Vector3(.024,.041,.356),black)
	body.finish()
	glass=MeshInstance3D.new()
	object.add_child(glass)
	var face=QuadMesh.new()
	face.size=SURFACE*.01
	glass.mesh=face
	glass.position.z=.214
	var live=ShaderMaterial.new()
	live.shader=preload("res://interface/display.gdshader")
	live.set_shader_parameter("screen",display.get_texture())
	glass.material_override=live

func _shape(w,h,r,back,front,m):
	var pts=[]
	for corner in 4:
		var angle=corner*PI*.5
		var centre=Vector2((1 if corner in [0,3] else -1)*(w*.5-r),(1 if corner<2 else -1)*(h*.5-r))
		for i in 17:
			var q=centre+Vector2.from_angle(angle+PI*.5*i/16.)*r
			pts.append(Vector3(q.x,q.y,0))
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var a=pts[i]+Vector3.BACK*front
		var b=pts[(i+1)%pts.size()]+Vector3.BACK*front
		var c=b-Vector3.BACK*(front-back)
		var d=a-Vector3.BACK*(front-back)
		st.set_normal(Vector3.BACK)
		for p in [a,Vector3.BACK*front,b]:st.add_vertex(p)
		st.set_normal((b-a).cross(Vector3.BACK).normalized())
		for p in [a,b,c,a,c,d]:st.add_vertex(p)
	var part=MeshInstance3D.new()
	object.add_child(part)
	part.mesh=st.commit()
	part.material_override=m

func present(on:bool):
	if shown!=on:
		shown=on
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		display.render_target_update_mode=viewport.render_target_update_mode
		if not on:dragging=""
		else:
			screen.tab="Home"
			delay=.22

func pose(amount):
	present(true)
	var fall=1.-amount
	var p=ui.get_local_mouse_position()
	var dx=clampf((p.x-ui.size.x+330.)/450.,-1.,1.) if ui.motion else 0.
	var dy=clampf((p.y-ui.size.y*.5)/520.,-1.,1.) if ui.motion else 0.
	home=Vector2(ui.size.x-SIZE.x-10.,(ui.size.y-SIZE.y)*.5+fall*796.).round()
	object.rotation=Vector3(-.067+dy*.039+fall*.61,-.151+dx*.045+fall*.42,-.024+fall*.14)
	if dragging!="":_scrub(p)
	screen.hover=raw_hit(p)
	screen.t=ui.t
	screen.motion=ui.motion
	screen.nav=ui.nav
	screen.queue_redraw()

func display_point(p):
	var ray=(p-home)*Vector2(viewport.size)/SIZE
	var a=glass.to_local(camera.project_ray_origin(ray))
	var v=glass.global_basis.inverse()*camera.project_ray_normal(ray)
	if absf(v.z)<.001:return Vector2(-1000,-1000)
	var q=a-v*a.z/v.z
	return Vector2(q.x,-q.y)*100.+SURFACE*.5

func raw_hit(p):
	if not shown:return ""
	return screen.hit(display_point(p))

func press(p):
	var id=raw_hit(p)
	if id.begins_with("slider-"):
		dragging=id.trim_prefix("slider-")
		last_drag=-1.
		_scrub(p)
		return ""
	return id

func _scrub(p):
	var f=clampf((display_point(p).x-42.)/336.,0.,1.)
	var value=snappedf(f,.01)
	if value==last_drag:return
	last_drag=value
	var h=ui.game
	if h.visitors.mode=="client" and dragging in ["local","power","clock"]:return
	match dragging:
		"local":h.site.power[h.site.effective(h.where)]=1.45*value
		"power":h.site.global_power=1.45*value
		"volume":
			h.audio.volume=value
			h.audio.muted=false
		"machinery":h.audio.machines=value
		"clock":h.site.clock_hour=clampf(f*24.,0.,23.99)
	h.lights_tick=0

func draw_item():
	ui.draw_texture_rect(viewport.get_texture(),Rect2(home,SIZE),false)
