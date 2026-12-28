extends RefCounted
## Private light well. The walkable gardens are rendered into a panoramic view
## with a camera-dependent viewing ray so the view moves behind the mullions.
const B=preload("res://build.gd")
const GLASS=preload("res://rooms/vista.gdshader")

static func pane(g,center:Vector3,width:float,height:float,yaw:float=0.0,variant:int=0):
	var key="vista/"+str(variant)
	if not B.palette.has(key):
		var m=ShaderMaterial.new()
		m.shader=GLASS
		m.set_shader_parameter("high",variant==1)
		var path="res://art/vista_%d.webp"%variant
		if ResourceLoader.exists(path):m.set_shader_parameter("outlook",B.texture(path))
		B.palette[key]=m
	g.quad(center,width,height,B.palette[key],Vector3(0,yaw,0))

static func time_of_day(sun:float):
	for k in ["vista/0","vista/1"]:
		if B.palette.has(k):B.palette[k].set_shader_parameter("sun",sun)
