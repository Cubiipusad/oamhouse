extends Node3D
## Local, metric architectural primitives. Static instances and colliders are collected per space.
var w:float
var d:float
var h:float
var root
var xf:=Transform3D.IDENTITY
var batch:Dictionary={}
var fixtures:Array=[]
var structural=false
var seats:Array=[]
var shell:StaticBody3D
var terminals:Array=[]
var luminaires={}
static var palette:Dictionary={}
static var shapes:Dictionary={}
static var typeset:Font
static var cache:Dictionary={}
static var logo_tex:Texture2D
const COLORS={
	"stone":"ffffff","tile":"ffffff","carpet":"ffffff","fabric":"c0c5cb","ivory":"fcf8f5",
	"walnut":"ffffff","veneer":"ffffff","oak":"ffffff","plaster":"f8f5f0","white":"fffdfb","leather":"736154",
	"sign":"544b40","sign_light":"e0d6c1","black":"16181a","ink":"363738","brass":"d9be8f","chrome":"dadce0","bronze":"958e83",
	"glass":"bddce1","teal":"7b929c","navy":"627987","glow":"!fffbf3","cyan":"!b8e6ff",
	"goldlight":"!ffd78c","red":"!fe563e","green":"!62ffaf"
}
const TEXTURES={"stone":["travertine",0.39],"tile":["crema",0.257],"carpet":["carpet",0.36],"fabric":["weave",1.6],"walnut":["ash",0.45],"oak":["ash",0.41],"veneer":["walnut",0.423]}

func init(width,depth,height):
	root=self
	w=width
	d=depth
	h=height
	shell=StaticBody3D.new()
	shell.name="Architecture"
	add_child(shell)
	return self

func group(p:Vector3,yaw:float=0.0):
	var g=get_script().new()
	g.root=root
	g.w=w
	g.d=d
	g.h=h
	add_child(g)
	g.transform=Transform3D(Basis(Vector3.UP,yaw),p)
	g.xf=xf*g.transform
	return g

static func texture(path:String):
	if not cache.has(path):
		var tex:Texture2D
		if ResourceLoader.exists(path):
			tex=load(path)
		elif FileAccess.file_exists(path):
			var im=Image.load_from_file(path)
			im.generate_mipmaps()
			tex=ImageTexture.create_from_image(im)
		else:
			push_warning("Texture missing "+path)
		cache[path]=tex
	return cache[path]

static func ui_face(weight:int=400) -> Font:
	# A portable Linux install may have neither system fonts nor Fontconfig.
	# Use our bundled variable font there, including in the filing room.
	if OS.get_name()=="Linux":
		if ResourceLoader.exists("res://art/Jost.ttf"):return sign_face(0.,weight)
		return ThemeDB.fallback_font
	var result=SystemFont.new()
	result.font_names=PackedStringArray(["Segoe UI","Inter","Noto Sans","DejaVu Sans","Arial"])
	result.font_weight=weight
	return result

static func font():
	if not typeset:typeset=ui_face(600)
	return typeset

func mat(id) -> Material:
	if id is Material: return id
	if palette.has(id): return palette[id]
	var m=StandardMaterial3D.new()
	var col=str(COLORS.get(id,id))
	var lit=col.begins_with("!")
	var c=Color.from_string(col.trim_prefix("!"),Color.WHITE) if not id is Color else id
	m.albedo_color=c
	m.roughness=0.59
	m.metallic_specular=0.31
	if lit:
		m.emission_enabled=true
		m.emission=c
		m.emission_energy_multiplier=2.1 if id in ["glow","goldlight"] else 1.15
	if TEXTURES.has(id):
		var row=TEXTURES[id]
		m.albedo_texture=texture("res://art/"+row[0]+".jpg")
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*row[1]
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if id=="walnut": m.albedo_color=Color("d6d0cd")
		if id=="stone":m.albedo_color=Color(.994,1.002,1.024)
	if id=="ivory":
		m.albedo_color=Color("eee9de")
		m.roughness=.46
		m.metallic_specular=.24
	if id in ["brass","chrome","bronze"]:
		m.metallic=.72
		m.roughness=.235 if id!="bronze" else .32
		m.metallic_specular=.56
	if id in ["sign","sign_light"]:
		m.metallic=.43
		m.metallic_specular=.52
		m.roughness=.344
	if id=="tile":
		m.albedo_color=Color(1.256,1.318,1.556)
		m.roughness=.145
		m.normal_enabled=true
		m.normal_texture=texture("res://art/crema_normal.jpg")
		m.normal_scale=.16
		m.metallic_specular=.79
		m.metallic=.09
	if id in ["walnut","veneer","oak","leather"]:
		m.roughness=.32
	if id=="glass":
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a=.13
		m.roughness=.18
		m.metallic_specular=.145
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if id=="carpet" or id=="fabric": m.roughness=.93
	palette[id]=m
	return m

func _place(mesh:Mesh,m,basis:Basis,pos:Vector3):
	var material=mat(m)
	var key=Vector2i(mesh.get_instance_id(),material.get_instance_id())
	# One tree behind the eye used to keep every leaf in the estate in the
	# draw list, including the distant south orchard. Give each grove bounds
	# of its own. Transforms remain in room coordinates for wind and shadows.
	if root.structural and mesh is ArrayMesh and material is ShaderMaterial and root.w>40.:
		var point=xf*pos
		var cell=Vector2i(floori(point.x/16.),floori(point.z/16.))
		key=Vector3i(key.x,key.y,cell.x*4096+cell.y)
	if not root.batch.has(key):
		root.batch[key]=[mesh,material,[]]
	root.batch[key][2].append(xf*Transform3D(basis,pos))

func _sight_screen(t:Transform3D, vertices:PackedVector3Array, indices:PackedInt32Array):
	# Cut an occlusion surface from the *inside* of the real stonework. No
	# guessed bounding boxes across windows, doors, arches or the balustrade.
	var size=t.basis.get_scale().abs()
	var axis=size.min_axis_index()
	var a=(axis+1)%3
	var b=(axis+2)%3
	if size[axis]<.055 or minf(size[a],size[b])<.68 or maxf(size[a],size[b])<1.38:return
	var u=t.basis[a]*.4999
	var v=t.basis[b]*.4999
	var n=vertices.size()
	vertices.append(t.origin-u-v)
	vertices.append(t.origin+u-v)
	vertices.append(t.origin+u+v)
	vertices.append(t.origin-u+v)
	indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))

func finish():
	var screens=PackedVector3Array()
	var faces=PackedInt32Array()
	for entry in batch.values():
		var transforms:Array=entry[2]
		if structural and entry[0] is BoxMesh and entry[1] is StandardMaterial3D and entry[1].transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
			for pose in transforms:_sight_screen(pose,screens,faces)
		var node:GeometryInstance3D
		if transforms.size()==1:
			node=MeshInstance3D.new()
			node.mesh=entry[0]
			node.transform=transforms[0]
		else:
			node=MultiMeshInstance3D.new()
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=entry[0]
			mm.instance_count=transforms.size()
			for i in transforms.size(): mm.set_instance_transform(i,transforms[i])
			node.multimesh=mm
		node.material_override=entry[1]
		for variant in ["glow","goldlight"]:
			if entry[1]==palette.get(variant):
				if not luminaires.has(variant):luminaires[variant]=entry[1].duplicate()
				node.material_override=luminaires[variant]
				break
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batch.clear()
	if screens.size()>0:
		var shape=ArrayOccluder3D.new()
		shape.set_arrays(screens,faces)
		var screen=OccluderInstance3D.new()
		screen.occluder=shape
		add_child(screen)

func anchor_materials():
	# Wall and stone continuity normally use the world origin. A moving car needs
	# its own local axes or tiles will seem to slide past under the passenger.
	for mesh in get_children():
		if not mesh is GeometryInstance3D:continue
		var m=mesh.material_override
		if not m is StandardMaterial3D or not m.uv1_world_triplanar:continue
		var local=m.duplicate()
		local.uv1_world_triplanar=false
		var stretch=mesh.transform.basis.get_scale()
		if mesh is MultiMeshInstance3D:
			stretch=mesh.multimesh.get_instance_transform(0).basis.get_scale()
		local.uv1_scale=m.uv1_scale*stretch
		mesh.material_override=local

func collider(p:Vector3,size:Vector3,rot:Vector3=Vector3.ZERO):
	var col=CollisionShape3D.new()
	var geom=BoxShape3D.new()
	geom.size=size.abs().max(Vector3.ONE*.005)
	col.shape=geom
	col.transform=xf*Transform3D(Basis.from_euler(rot),p)
	root.shell.add_child(col)

static func _cube():
	if not shapes.has("cube"):
		var mesh=BoxMesh.new()
		mesh.size=Vector3.ONE
		shapes.cube=mesh
	return shapes.cube

static func _round(size:Vector3,r:float) -> Mesh:
	var key=str(size,":",r)
	if shapes.has(key): return shapes[key]
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half=size*.5
	r=minf(r,minf(half.x,minf(half.y,half.z))*.96)
	for face in [Vector3.UP,Vector3.DOWN,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var u:Vector3=Vector3.RIGHT if face.x==0 else Vector3.UP
		var v:Vector3=face.cross(u)
		var a=half.dot(u.abs())
		var b=half.dot(v.abs())
		var xs=[-a,-a+r,a-r,a]
		var ys=[-b,-b+r,b-r,b]
		for x in 3:
			for y in 3:
				for k in [0,2,1,1,2,3]:
					var p:Vector3=face*half+u*xs[x+(k%2)]+v*ys[y+(k>>1)]
					var near=p.clamp(-half+Vector3.ONE*r,half-Vector3.ONE*r)
					var normal=(p-near).normalized()
					s.set_normal(normal)
					s.set_uv(Vector2(.5+p.dot(u)/(2*a),.5-p.dot(v)/(2*b)))
					s.add_vertex(near+normal*r)
	s.index()
	shapes[key]=s.commit()
	return shapes[key]

func box(p:Vector3,size:Vector3,m,yaw:float=0,solid:bool=false,bevel:float=0):
	var b=Basis(Vector3.UP,yaw)
	if bevel>.0005:
		_place(_round(size,bevel),m,b,p)
	else: _place(_cube(),m,b.scaled_local(size),p)
	if solid: collider(p,size,Vector3(0,yaw,0))

func block(p:Vector3,size:Vector3,m,rot:Vector3,solid:bool=false):
	_place(_cube(),m,Basis.from_euler(rot).scaled_local(size),p)
	if solid: collider(p,size,rot)

static func _tube(n,ratio):
	var key=str("cyl",n,":",ratio)
	if not shapes.has(key):
		var geo=CylinderMesh.new()
		geo.top_radius=maxf(0,ratio)
		geo.bottom_radius=1
		geo.height=1
		geo.radial_segments=n
		geo.rings=0
		shapes[key]=geo
	return shapes[key]

func cyl(p:Vector3,r:float,ht:float,m,solid:bool=false,segments:int=32,top_radius:float=-1.0):
	var ratio=1.0 if top_radius<0.0 else top_radius/maxf(r,.00001)
	_place(_tube(segments,ratio),m,Basis.from_scale(Vector3(r,ht,r)),p)
	if solid:
		var col=CollisionShape3D.new()
		var geo=CylinderShape3D.new()
		geo.radius=maxf(r,top_radius)
		geo.height=ht
		col.shape=geo
		col.transform=xf*Transform3D(Basis.IDENTITY,p)
		root.shell.add_child(col)

func ball(p:Vector3,size:Vector3,m):
	ellipsoid(p,size,m,Vector3.ZERO)

func ellipsoid(p:Vector3,size:Vector3,m,rot:Vector3):
	if not shapes.has("ball"):
		var geo=SphereMesh.new()
		geo.radius=.5
		geo.height=1
		geo.radial_segments=14
		geo.rings=7
		shapes.ball=geo
	_place(shapes.ball,m,Basis.from_euler(rot).scaled_local(size),p)

func beam(a:Vector3,b:Vector3,r:float,m):
	var axis=(b-a).normalized()
	if axis.length_squared()<.5: return
	var side=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
	_place(_tube(10,1.0),m,Basis(side*r,b-a,side.cross(axis)*r),(a+b)*.5)

func ring(p:Vector3,r:float,t:float,m,rot:Vector3=Vector3.ZERO):
	var key=str("ring",r,":",t)
	if not shapes.has(key):
		var geo=TorusMesh.new()
		geo.inner_radius=maxf(.001,r-t)
		geo.outer_radius=r+t
		geo.rings=clampi(ceili(58*r),32,144)
		geo.ring_segments=8
		shapes[key]=geo
	_place(shapes[key],m,Basis.from_euler(rot),p)

func arc(p:Vector3,ri:float,ro:float,ht:float,a:float,b:float,m,solid:bool=false):
	var mid=(a+b)/2
	var span=absf(b-a)
	var key=str("arc",ri,",",ro,",",ht,",",snappedf(span,.00001))
	var n=maxi(3,ceili(span*maxf(10.0,ro*2.7)))
	if not shapes.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var u=Vector3.UP*ht*.5
		for j in n:
			var t0=span*(float(j)/n-.5)
			var t1=span*(float(j+1)/n-.5)
			var e0=Vector3(sin(t0),0,cos(t0))
			var e1=Vector3(sin(t1),0,cos(t1))
			_quad(st,e0*ro-u,e0*ro+u,e1*ro+u,e1*ro-u,e0,e1)
			_quad(st,e1*ri-u,e1*ri+u,e0*ri+u,e0*ri-u,-e1,-e0)
			_quad(st,e0*ri+u,e1*ri+u,e1*ro+u,e0*ro+u,Vector3.UP,Vector3.UP)
			_quad(st,e0*ro-u,e1*ro-u,e1*ri-u,e0*ri-u,Vector3.DOWN,Vector3.DOWN)
			if j==0:
				var s=e0.cross(Vector3.UP)
				_quad(st,e0*ri-u,e0*ri+u,e0*ro+u,e0*ro-u,s,s)
			if j==n-1:
				var s=Vector3.UP.cross(e1)
				_quad(st,e1*ro-u,e1*ro+u,e1*ri+u,e1*ri-u,s,s)
		st.index()
		shapes[key]=st.commit()
	_place(shapes[key],m,Basis(Vector3.UP,mid),p)
	if solid:
		var count=maxi(1,ceili(span*ro/.82))
		for i in count:
			var angle=mid+span*((i+.5)/count-.5)
			collider(p+Vector3(sin(angle),0,cos(angle))*(ro+ri)*.5,Vector3(2*ro*tan(span*.5/count),ht,ro-ri),Vector3(0,angle,0))

static func _quad(st,a,b,c,d,n1,n2):
	var pts=[a,b,c,d]
	var order=[0,1,2,0,2,3] if (b-a).cross(c-a).dot(n1)<0 else [0,2,1,0,3,2]
	for idx in order:
		st.set_normal(n1 if idx<2 else n2)
		st.set_uv(Vector2(1 if idx>=2 else 0,1 if idx==0 or idx==3 else 0))
		st.add_vertex(pts[idx])

## Architectural inscriptions use fitted extruded metal type. A separate
## face and cap-height constraint keep room names inside the sign margins.
static func sign_face(tracking:float=.16,weight:int=472) -> FontVariation:
	var key="jost/%d/%d" % [roundi(tracking*1000),weight]
	if not cache.has(key):
		var f=FontVariation.new()
		f.base_font=load("res://art/Jost.ttf") if ResourceLoader.exists("res://art/Jost.ttf") else font()
		var axis=TextServerManager.get_primary_interface().name_to_tag("wght")
		f.variation_opentype={axis:weight}
		f.spacing_glyph=roundi(100*tracking)
		cache[key]=f
	return cache[key]

func letters(p:Vector3,txt:String,height:float,max_width:float,m="sign",yaw:float=0.0,tracking:float=.16):
	var clean=txt.strip_edges().to_upper()
	if clean.length()>3 and clean[1]==" " and clean[3]==" ":
		clean=clean.replace("   ","|").replace(" ","").replace("|"," ")
	if clean.is_empty() or height<=0.0 or max_width<=0.0:return
	if not cache.has("cast_sign_type"):cache["cast_sign_type"]=load("res://art/cast_letters.res")
	var face=cache["cast_sign_type"]
	var parts=[]
	var cursor=0.0
	var previous=""
	var first=INF
	var last=-INF
	for symbol in clean:
		if not face.glyphs.has(symbol):
			cursor+=.42+tracking*.32
			previous=""
			continue
		var glyph=face.glyphs[symbol]
		cursor+=face.pairs.get(previous+symbol,0.0)
		var bounds=glyph[0].get_aabb()
		first=minf(first,cursor+bounds.position.x)
		last=maxf(last,cursor+bounds.end.x)
		parts.append([cursor,glyph[0]])
		cursor+=glyph[1]+tracking
		previous=symbol
	if last<=first:return
	var cap=minf(height,max_width/(last-first))
	var ax=Basis(Vector3.UP,yaw)
	var sizing=ax.scaled_local(Vector3(cap,cap,clampf(cap,.053,.219)))
	var base=p+ax.z*.0015-sizing*Vector3((first+last)*.5,.5,0)
	for item in parts:_place(item[1],m,sizing,base+sizing.x*item[0])

func label(p:Vector3,txt:String,height:float,m="ink",yaw:float=0):
	var l=Label3D.new()
	l.text=txt
	l.font=font()
	l.font_size=80
	l.pixel_size=height/56.0
	l.outline_size=0
	l.modulate=mat(m).albedo_color
	l.shaded=false
	l.double_sided=false
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.transform=xf*Transform3D(Basis(Vector3.UP,yaw),p)
	root.add_child(l)

func quad(p:Vector3,width:float,height:float,m,rot:Vector3=Vector3.ZERO):
	if not shapes.has("quad"): shapes.quad=QuadMesh.new()
	_place(shapes.quad,m,Basis.from_euler(rot).scaled_local(Vector3(width,height,1)),p)

func picture(p:Vector3,width:float,height:float,path:String,yaw:float=0,lit:bool=false):
	var key=path+str(lit)
	if not palette.has(key):
		var m=StandardMaterial3D.new()
		m.albedo_texture=texture(path)
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if lit:
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color=Color(1.13,1.13,1.13)
		palette[key]=m
	quad(p,width,height,palette[key],Vector3(0,yaw,0))

func shade(p:Vector3,width:float,depth:float,yaw:float=0):
	if not palette.has("contact"):
		var m=StandardMaterial3D.new()
		m.albedo_texture=texture("res://art/contact.png")
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color=Color(1,1,1,.68)
		palette.contact=m
	quad(p+Vector3.UP*.027,width*1.55,depth*1.55,palette.contact,Vector3(-PI*.5,yaw,0))

func light(p:Vector3,color:Color,energy:float,r:float):
	var l=OmniLight3D.new()
	l.omni_range=r
	l.omni_attenuation=1.22
	l.light_color=color
	l.light_energy=energy
	l.light_specular=.31
	l.position=xf*p
	root.add_child(l)
	root.fixtures.append([l,energy])
	return l

func spot(p:Vector3,target:Vector3,color:Color,energy:float,r:float,angle:float=40):
	var l=SpotLight3D.new()
	l.spot_range=r
	l.spot_angle=angle
	l.spot_attenuation=1.05
	l.spot_angle_attenuation=1.25
	l.light_specular=.34
	l.light_color=color
	l.light_energy=energy
	l.position=xf*p
	var aim=(xf*target-l.position).normalized()
	l.basis=Basis.looking_at(aim,Vector3.RIGHT if absf(aim.y)>.985 else Vector3.UP)
	root.add_child(l)
	root.fixtures.append([l,energy])
	return l

func seat(p:Vector3,yaw:float=0):
	root.seats.append([xf*p,xf.basis*Vector3(sin(yaw),0,cos(yaw))])

func logo(p:Vector3,height:float,yaw:float=0):
	var normal=Vector3(sin(yaw),0,cos(yaw))
	if not shapes.has("house_logo"):
		shapes.house_logo=load("res://art/suites_oam.obj")
	_place(shapes.house_logo,"brass",Basis(Vector3.UP,yaw).scaled_local(Vector3.ONE*height),p+normal*.025*height)

func downlight(p:Vector3,r:float=.1):
	cyl(p-Vector3.UP*.009,r*1.16,.025,"bronze",false,20)
	cyl(p-Vector3.UP*.024,r*.88,.01,"glow",false,20)

func seal(p:Vector3,diam:float,id:String,yaw:float=0):
	var g=group(p,yaw)
	if id in ["oam","house","reception"]:
		g.logo(Vector3(0,0,.018),diam*.73)
		return
	# Folded metal leaves for the book on the library drum.
	if id=="library":
		for s in [-1,1]:
			for j in 5:
				g.block(Vector3(s*.189*diam,(j*.066-.106)*diam,.031*diam),Vector3(.35*diam,.018*diam,.06*diam),"chrome",Vector3(0,.09*s,s*(.16+j*.025)))

func chair(p:Vector3,yaw:float=0,m="fabric"):
	var g=group(p,yaw)
	g.shade(Vector3.ZERO,.68,.66)
	g.seat(Vector3.ZERO)
	g.box(Vector3(0,.444,0),Vector3(.541,.106,.522),m,0,true,.047)
	g.box(Vector3(0,.392,0),Vector3(.51,.037,.483),"chrome",0,false,.018)
	g.cyl(Vector3(0,.227,0),.036,.327,"chrome",false,12)
	g.cyl(Vector3(0,.154,0),.054,.14,"black",false,12)
	for j in 5:
		var v=Vector3(sin(TAU*j/5),0,cos(TAU*j/5))*.263
		g.beam(Vector3.UP*.133,v+Vector3.UP*.084,.02,"chrome")
		g.ball(v+Vector3.UP*.044,Vector3(.071,.088,.071),"ink")
	for side in [-1,1]:
		var x=side*.274
		g.beam(Vector3(x,.418,-.21),Vector3(x,.865,-.311),.015,"chrome")
		g.beam(Vector3(x,.42,.125),Vector3(x,.643,.1),.016,"chrome")
		g.box(Vector3(x,.642,-.068),Vector3(.048,.042,.374),"chrome",0,false,.016)
		g.box(Vector3(x,.662,-.048),Vector3(.062,.035,.298),m,0,false,.015)
	g.box(Vector3(0,.728,-.269),Vector3(.533,.455,.1),m,0,false,.049)
	g.box(Vector3(0,.71,-.318),Vector3(.449,.34,.021),m,0,false,.009)

static func _pad():
	if shapes.has("seatpad"):return shapes.seatpad
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n=22
	var rings=14
	for i in rings+1:
		var lat=(float(i)/rings-.5)*PI
		var v=sin(lat)
		for j in n+1:
			var lon=TAU*j/n
			var u=sin(lon)*cos(lat)
			var w=cos(lon)*cos(lat)
			var p=Vector3(_pwr(u,.346),_pwr(v,.436),_pwr(w,.346))
			var normal=Vector3(_pwr(u,1.654),_pwr(v,1.564),_pwr(w,1.654)).normalized()
			st.set_normal(normal)
			st.set_uv(Vector2(float(j)/n,float(i)/rings))
			st.add_vertex(p*.5)
			if i<rings and j<n:
				var base=i*(n+1)+j
				for k in [0,n+1,1,n+1,n+2,1]:st.add_index(base+k)
	shapes.seatpad=st.commit()
	return shapes.seatpad

static func _pwr(v:float,power:float):
	return signf(v)*pow(absf(v),power)

func cushion(p:Vector3,size:Vector3,m,rot:Vector3=Vector3.ZERO):
	_place(_pad(),m,Basis.from_euler(rot).scaled_local(size),p)

func textile(colour:String):
	var key="linen_"+colour
	if not palette.has(key):
		var upholstery=ShaderMaterial.new()
		upholstery.shader=preload("res://rooms/linen.gdshader")
		upholstery.set_shader_parameter("dye",Color(colour))
		upholstery.set_shader_parameter("fibre",texture("res://art/weave.jpg"))
		palette[key]=upholstery
	return palette[key]

func sofa(p:Vector3,width:float,yaw:float=0,m="ivory"):
	var g=group(p,yaw)
	var k=maxi(1,roundi((width-.23)/.762))
	var unit=(width-.265)/k
	var cover=m if m is Material else (textile("c9bbaa") if m in ["ivory","plaster","white"] else (textile("988a7f") if m=="fabric" else m))
	var shade_color="#88786a" if m in ["ivory","plaster","white"] else "#635954"
	g.shade(Vector3.ZERO,width,1.08)
	g.shade(Vector3.ZERO,width*.991,.864)
	for s in [-1,1]:
		for t in [-1,1]:
			g.cyl(Vector3(s*(width*.5-.128),.062,t*.333),.037,.125,"chrome",false,12)
			g.cyl(Vector3(s*(width*.5-.128),.019,t*.333),.047,.038,"bronze",false,12)
		g.box(Vector3(s*(width/2-.079),.397,0),Vector3(.157,.529,.938),cover,0,false,.073)
		g.cushion(Vector3(s*(width/2-.082),.648,.009),Vector3(.162,.139,.911),cover)
		g.box(Vector3(s*(width/2-.08),.338,.47),Vector3(.094,.008,.008),shade_color)
	g.box(Vector3(0,.224,0),Vector3(width-.051,.194,.876),shade_color,0,true,.061)
	g.box(Vector3(0,.131,0),Vector3(width-.095,.067,.867),"veneer",0,false,.027)
	g.box(Vector3(0,.17,.433),Vector3(width-.327,.009,.012),"brass")
	g.box(Vector3(0,.521,-.382),Vector3(width-.092,.726,.167),cover,0,false,.078)
	for j in k:
		var x=unit*(j-.5*k+.5)
		g.seat(Vector3(x,0,.075))
		g.cushion(Vector3(x,.397,.106),Vector3(unit*.997,.198,.733),cover)
		g.cushion(Vector3(x,.693,-.231),Vector3(unit*1.001,.561,.223),cover,Vector3(-.139,0,0))
		g.cushion(Vector3(x,.551,-.128),Vector3(unit*.933,.173,.105),cover,Vector3(-.076,0,0))
		g.beam(Vector3(x-unit*.404,.411,.473),Vector3(x+unit*.404,.411,.473),.003,shade_color)
		if j>0:
			g.box(Vector3(x-unit*.5,.538,-.467),Vector3(.005,.545,.006),shade_color)
	g.box(Vector3(0,.352,-.466),Vector3(width-.265,.007,.009),shade_color)
	g.box(Vector3(0,.801,-.465),Vector3(width-.265,.006,.009),shade_color)
	if width>1.54:
		for s in [-1,1]:
			g.cushion(Vector3(s*(width/2-.338),.669,.064),Vector3(.379,.395,.182),textile("586f75" if s==1 else "a48960"),Vector3(-.181,-.44*s,-.172*s))

func desk(p:Vector3,width:float,depth:float,yaw:float=0,m="walnut"):
	var g=group(p,yaw)
	g.shade(Vector3.ZERO,width,depth)
	g.box(Vector3(0,.726,0),Vector3(width,.068,depth),m,0,true,.027)
	g.box(Vector3(0,.691,0),Vector3(width-.055,.016,depth-.055),"bronze")
	for s in [-1,1]:
		var x=s*(width*.5-.105)
		g.box(Vector3(x,.356,0),Vector3(.082,.676,depth*.827),m,0,false,.02)
		g.box(Vector3(x,.027,0),Vector3(.11,.054,depth*.853),"chrome")
	g.box(Vector3(0,.526,-depth*.322),Vector3(width-.24,.375,.057),m)

func monitor(p:Vector3,yaw:float=0,style:int=0):
	var g=group(p,yaw)
	g.box(Vector3(0,.012,0),Vector3(.252,.024,.172),"chrome",0,false,.009)
	g.box(Vector3(0,.144,-.039),Vector3(.088,.274,.036),"chrome")
	g.box(Vector3(0,.294,0),Vector3(.625,.383,.047),"chrome",0,false,.021)
	g.box(Vector3(0,.302,.023),Vector3(.621,.355,.007),"black")
	g.picture(Vector3(0,.302,.027),.595,.332,"res://art/lcd_%d.png"%posmod(style,4),0,true)
	g.box(Vector3(0,.013,.303),Vector3(.403,.026,.136),"chrome",0,false,.009)
	for i in 5:
		g.box(Vector3(0,.027,.254+i*.024),Vector3(.386,.004,.019),"ink")
	g.ellipsoid(Vector3(.266,.019,.308),Vector3(.061,.04,.105),"ivory",Vector3(-.1,-.154,0))
	root.terminals.append([g.xf.translated_local(Vector3(0,.302,.027)),style,"desk",Vector2(.595,.332)])

func panel(p:Vector3,width:float,height:float,yaw:float=0,style:int=0):
	var g=group(p,yaw)
	g.box(Vector3(0,0,.041),Vector3(width,.001+height,.077),"chrome",0,false,.023)
	g.box(Vector3(0,0,.083),Vector3(width-.012,height-.012,.016),"black")
	g.picture(Vector3(0,0,.092),width-.06,height-.06,"res://art/lcd_%d.png"%posmod(style,4),0,true)
	g.box(Vector3(width*.442,-height/2+.016,.094),Vector3(.024,.004,.003),"green")
	root.terminals.append([g.xf.translated_local(Vector3(0,0,.092)),style,"wall",Vector2(width-.06,height-.06)])

func art(p:Vector3,width:float,height:float,yaw:float=0,style:int=0):
	var g=group(p,yaw)
	g.box(Vector3(0,0,.025),Vector3(width,height,.055),"bronze",0,false,.012)
	g.box(Vector3(0,0,.055),Vector3(width-.038,height-.038,.015),"ivory")
	g.picture(Vector3(0,0,.064),width*.884,height*.865,"res://art/land_%d.jpg"%posmod(style,6))

func books(p:Vector3,width:float,height:float,yaw:float=0):
	preload("res://rooms/collection_books.gd").fit(self,p,width,height,yaw)

func plant(p:Vector3,height:float=1.5):
	var g=group(p)
	var r=height*.144
	g.shade(Vector3.ZERO,r*2.6,r*2.6)
	g.cyl(Vector3.UP*height*.155,r*.758,height*.31,"ivory",height>1.15,28,r)
	g.cyl(Vector3.UP*height*.31,r*.949,height*.012,"leather")
	g.ring(Vector3.UP*height*.31,r,.014,"brass")
	g.cyl(Vector3.UP*.036,r*.79,.072,"bronze")
	for j in 24:
		var angle=j*2.39996
		var t=j/24.0
		var v=Vector3(sin(angle),0,cos(angle))
		var base=Vector3.UP*.303*height
		var tip=base+(Vector3.UP*(.3+.396*t)+v*(.315-.19*t))*height
		var a=base.lerp(tip,.51)+Vector3.UP*height*.04
		g.beam(base,a,height*.0042,"#425b34")
		var dir=(tip-a).normalized()
		g.ellipsoid(a.lerp(tip,.395),Vector3(.068,.017,.338)*height,["#355d3f","#829057","#58743f","#284d39"][j%4],Vector3(atan2(Vector2(dir.x,dir.z).length(),dir.y),angle,0)+Vector3(-PI/2,0,0))

func flowers(p:Vector3):
	var g=group(p)
	g.cyl(Vector3.UP*.099,.092,.198,"teal",false,28,.073)
	g.ring(Vector3.UP*.196,.074,.004,"brass")
	for j in 8:
		var a=j*2.39996
		var dir=Vector3(cos(a),0,sin(a))
		g.ellipsoid(Vector3.UP*.222+dir*.084,Vector3(.074,.026,.195),"#406034",Vector3(-.48,PI/2-a,0))
		var tip=dir*(.066+.036*(j%3))+Vector3.UP*(.34+.051*(j%4))
		g.beam(Vector3.UP*.185,tip,.004,"#436037")
		for k in 5:
			var v=Vector3(.034*cos(k*TAU/5),.034*sin(k*TAU/5),0).rotated(Vector3.UP,a)
			g.ball(tip+v,Vector3(.05,.043,.043),["#ae3772","#f2c8da","#a55c8c"][j%3])
		g.ball(tip,Vector3.ONE*.035,"brass")

func lamp(p:Vector3):
	cyl(p+Vector3.UP*.018,.123,.036,"brass")
	cyl(p+Vector3.UP*.215,.014,.415,"bronze",false,12)
	cyl(p+Vector3.UP*.417,.171,.198,"glow",false,32,.114)
	ring(p+Vector3.UP*.318,.172,.005,"brass")
	ring(p+Vector3.UP*.516,.114,.004,"brass")

