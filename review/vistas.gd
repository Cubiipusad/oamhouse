extends SceneTree
## Render a pair of garden panoramas using the project's actual landscaping.
const B=preload("res://build.gd")
const I=preload("res://interior.gd")
const Garden=preload("res://rooms/garden.gd")
func _initialize():
	call_deferred("run")
func run():
	var space=Node3D.new()
	root.add_child(space)
	current_scene=space
	var env=I.environment(space)
	env.ambient_light_energy=.746
	env.sky.sky_material.sky_top_color=Color("609bd2")
	env.sky.sky_material.sky_horizon_color=Color("f4f4ef")
	env.sky.sky_material.ground_horizon_color=Color("829583")
	env.sky.sky_material.ground_bottom_color=Color("8f9874")
	var site=B.new()
	space.add_child(site)
	site.init(42,43,12)
	var garden=Garden.new()
	garden.build(site)
	site.box(Vector3(0,-.741,-25),Vector3(248,1.37,218),"#799169")
	for i in 68:
		var a=i*TAU/68.
		var pos=Vector3(cos(a)*43,0,sin(a)*39-24)
		garden.tree(site,pos,8.81+sin(i*11)*3.45,i)
		if i%3==0:site.ellipsoid(pos*1.73-Vector3.UP*5.64,Vector3(65,18+9*sin(i*1.11),54),"#708473",Vector3.ZERO)
	for i in range(-5,6):
		garden.tree(site,Vector3(i*4.4,0,5.912+sin(i*2.261)*1.56),6.424+sin(i*.643)*1.31,i+8)
	site.finish()
	for m in site.get_children():
		if m is GeometryInstance3D and not m is Label3D:
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var sun=DirectionalLight3D.new()
	space.add_child(sun)
	sun.rotation_degrees=Vector3(-52,-26,0)
	sun.light_energy=1.351
	sun.light_color=Color("ffedcb")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=52.
	var cam=Camera3D.new()
	space.add_child(cam)
	cam.fov=90
	cam.current=true
	var sky=SubViewport.new()
	sky.size=Vector2i(4096,2048)
	sky.disable_3d=true
	sky.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(sky)
	var cr=ColorRect.new()
	sky.add_child(cr)
	cr.size=sky.size
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type canvas_item;
uniform sampler2D n;
uniform sampler2D w;
uniform sampler2D e;
uniform sampler2D s;
uniform sampler2D t;
uniform sampler2D b;
void fragment(){
 float a=(UV.x-.5)*TAU;
 float h=(.5-UV.y)*PI;
 vec3 d=vec3(sin(a)*cos(h),sin(h),-cos(a)*cos(h));
 vec3 m=abs(d);
 float scale=.49994;
 if(m.x>m.y&&m.x>m.z){
  if(d.x>0.) COLOR=texture(e, vec2(.5)+vec2(d.z,-d.y)/m.x*scale);
  else COLOR=texture(w, vec2(.5)+vec2(-d.z,-d.y)/m.x*scale);
 }else if(m.y>m.z){
  if(d.y>0.) COLOR=texture(t, vec2(.5)+vec2(d.x,-d.z)/m.y*scale);
  else COLOR=texture(b, vec2(.5)+vec2(d.x,d.z)/m.y*scale);
 }else{
  if(d.z>0.) COLOR=texture(s, vec2(.5)+vec2(-d.x,-d.y)/m.z*scale);
  else COLOR=texture(n, vec2(.5)+vec2(d.x,-d.y)/m.z*scale);
 }
 COLOR.a=1.0;
}"""
	cr.material=m
	for index in 2:
		cam.position=[Vector3(2.966,2.223,-12.721),Vector3(-6.43,6.564,-8.98)][index]
		for angle in [["n",0,0],["s",0,180],["w",0,90],["e",0,-90],["t",90,0],["b",-90,0]]:
			cam.rotation_degrees=Vector3(angle[1],angle[2],0)
			for j in 7:await process_frame
			var image=root.get_texture().get_image()
			if image.get_width()!=image.get_height():
				push_error("Please run with a square viewport")
				quit(1)
				return
			m.set_shader_parameter(angle[0],ImageTexture.create_from_image(image))
		sky.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		for j in 3:await process_frame
		var frame=sky.get_texture().get_image()
		frame.convert(Image.FORMAT_RGB8)
		var err=frame.save_webp("res://art/vista_%d.webp"%index,true,.94)
		print("Outlook ",index," saved ",err)
		sky.render_target_update_mode=SubViewport.UPDATE_DISABLED
	quit()
