extends RefCounted
## Tailored cinema seats. Their sewn upholstery, chamfered aisle cheeks,
## floor shoes and numerals share one draw call per visible bank.
const Plan=preload("res://rooms/halls_routes.gd")
const FABRIC=preload("res://rooms/halls_upholstery.gdshader")
const RANGES=[0.,5.8,11.6,21.,0.]
const ARM_X=.274
const END_SEATS=[1,18,36,54]
const STOP_SEATS=[17,35,53,70]
# The shader's part IDs are constant on individual pieces.
enum { BACK, CUSHION, CHEEK, PAD, REVEAL, SHOE }
const DIGITS = [
	'M50,21 C9,21 9,124 50,124 C91,124 91,21 50,21Z',
	'M29,42 L52,22 L52,121',
	'M21,47 C26,12 76,12 76,46 Q76,60 59,79 L23,121 H80',
	'M23,30 C45,15 77,16 75,45 Q74,67 45,70 C90,66 92,123 52,123 Q30,123 20,107',
	'M68,122 V23 L15,97 H85',
	'M76,24 H32 L26,66 C46,53 80,61 80,90 C80,124 38,134 18,109',
	'M69,23 Q20,53 20,91 C20,133 79,134 79,93 C79,56 31,54 20,88',
	'M18,24 H80 L32,122',
	'M50,68 C82,68 85,22 50,22 C15,22 18,68 50,68 C11,68 6,124 50,124 C94,124 89,68 50,68Z',
	'M28,123 Q79,88 79,53 C79,11 19,11 19,52 C19,89 66,92 79,56'
]
static var frames=[null,null,null,null]
static var numerals:Texture2D
var cover:ShaderMaterial
var serials:=PackedStringArray()
var blocks:={}
var vertices:=PackedVector3Array()
var attributes:=PackedVector2Array()
var indices:=PackedInt32Array()
var normals:=PackedVector3Array()
var shapes:={}
var rows:=PackedVector2Array()
var locations:=PackedVector3Array()
var hall:WeakRef
var highlighted:=Vector2.ZERO

# World-space seat lookups only happen when a route changes. The eyes of
# every occupant see the same actual inlaid numbers catch this blue light.
func mark(world:Vector3=Vector3.INF):
	var target:=Vector2.ZERO
	var room:Node3D=hall.get_ref()
	if world.is_finite() and room:
		var p:=room.to_local(world) if room.is_inside_tree() else room.transform.affine_inverse()*world
		for i in locations.size():
			if locations[i].distance_squared_to(p)<.00025:
				target=rows[i]
				break
	if highlighted==target:return
	highlighted=target
	cover.set_shader_parameter("selection",highlighted)

func _alphabet():
	if numerals:return
	# A single strip of ten digits is sampled using the per-instance serial.
	# Black gutters keep adjacent figures isolated when the arm is oblique.
	var atlas:=Image.new()
	var svg:='<svg width="1000" height="144" viewBox="0 0 1000 144" xmlns="http://www.w3.org/2000/svg"><rect width="1000" height="144" fill="black"/>'
	for i in 10:
		svg+='<path transform="translate(%d,0)" fill="none" stroke="white" stroke-width="11.8" stroke-linecap="round" stroke-linejoin="round" d="%s"/>'%[i*100,DIGITS[i]]
	if atlas.load_svg_from_string(svg+'</svg>')!=OK:
		push_error("The seat number strip could not be built")
		return
	atlas.generate_mipmaps()
	numerals=ImageTexture.create_from_image(atlas)

# Transform analytic cross-section normals by the cofactor of the
# upholstery deformation. Lighting stays smooth over the broad rear panel
# even when viewed from the opposite end of the room on its coarsest mesh.
func _vertex(kind:int,side:float,p:Vector3,n:Vector3)->int:
	var i:=vertices.size()
	vertices.append(_shape(kind,p,side))
	var e:=.001
	var dx:=_shape(kind,p+Vector3.RIGHT*e,side)-_shape(kind,p-Vector3.RIGHT*e,side)
	var dy:=_shape(kind,p+Vector3.UP*e,side)-_shape(kind,p-Vector3.UP*e,side)
	var dz:=_shape(kind,p+Vector3.BACK*e,side)-_shape(kind,p-Vector3.BACK*e,side)
	normals.append((n.x*dy.cross(dz)+n.y*dz.cross(dx)+n.z*dx.cross(dy)).normalized())
	attributes.append(Vector2(kind,side))
	return i

func _face(a:int,b:int,c:int):
	indices.append(a)
	indices.append(b)
	indices.append(c)

# Datum for all upholstered pieces: +Z out of the seat, toward the stage.
# A local X/Y section is lofted to the next one in positive local Z.
func _shape(kind:int,p:Vector3,side:float)->Vector3:
	var x:=p.x
	var y:=p.y
	var z:=p.z
	match kind:
		BACK:
			# Formed over one bowed shell, rolled around a lumbar swell. The
			# top edge drops just slightly at each shoulder.
			var width:=x/.262
			var v:=smoothstep(.292,.774,y)
			var profile:=.91+.09*v
			var crown:=width*width
			var lumbar:=smoothstep(.41,.542,y)*(1.-smoothstep(.54,.735,y))
			y-=.009*crown*smoothstep(.78,.943,y)
			return Vector3(x*profile,y,z-.162-.099*(y-.2)+.043*crown+lumbar*(.017+.12*z))
		CUSHION:
			# Rounded waterfall front and a hollow between the two bolsters.
			# In these sections y is negative seat depth, z is height.
			var bowl:=maxf(0.,1.-pow(absf(x)/.231,2.))
			return Vector3(x,z-.016*bowl+.018*(.093-y),-y)
		PAD:
			return Vector3(ARM_X*side+x,z-.022*y,-y)
		REVEAL, SHOE:
			return Vector3(ARM_X*side+x,z,-y)
		CHEEK:
			# The slab tapers away under the arm. y is vertical and the
			# foremost corner rounds back towards the anchor at the foot.
			return Vector3(ARM_X*side+z,y,-x-.031*(1.-smoothstep(.102,.57,y)))
	return p

func _slope(a:Array,b:Array,axis:Vector2)->Vector2:
	var dw:float=b[1]-a[1]
	var dh:float=b[3]-a[3] if axis.y>=0. else a[2]-b[2]
	var dr:float=b[4]-a[4]
	var increment:=absf(axis.x)*(dw-dr)+absf(axis.y)*(dh-dr)+dr
	return Vector2(b[0]-a[0],-increment).normalized()

func _rim(kind:int,side:float,profile:Array,j:int,pt:Vector2,v:Vector2):
	var before:=Vector2(0,-1) if j==0 else _slope(profile[j-1],profile[j],v)
	var after:=Vector2(0,1) if j==profile.size()-1 else _slope(profile[j],profile[j+1],v)
	var slope:=(before+after).normalized()
	if j==0 or j==profile.size()-1:
		slope=slope.lerp(before if j==0 else after,.6).normalized()
	var normal:=Vector3(v.x*slope.x,v.y*slope.x,slope.y)
	_vertex(kind,side,Vector3(pt.x,pt.y,profile[j][0]),normal)

# One section [extrusion, half-width, low, high, corner radius]. Each side
# of the section is sampled in addition to the four arcs, to capture bow.
func _loft(kind:int,side:float,profile:Array,segments:int,edges:int=0):
	var first:=vertices.size()
	var n:=4*(segments+1+edges)
	for j in profile.size():
		var section:Array=profile[j]
		var w:float=section[1]
		var h:float=(section[3]-section[2])*.5
		var r:float=minf(section[4],minf(w,h)*.994)
		var centre:float=section[2]+h
		for corner in 4:
			var sign_x:= -1. if corner==0 or corner==3 else 1.
			var sign_y:= 1. if corner<2 else -1.
			var axis:=Vector2((w-r)*sign_x,(h-r)*sign_y)
			for k in range(segments+1):
				var pt:Vector2
				var tangent:=Vector2(sign_x,sign_y).normalized()
				if segments==0:pt=Vector2(sign_x*w,sign_y*h)
				else:
					var a:=PI-(float(corner)+float(k)/float(segments))*PI*.5
					tangent=Vector2(cos(a),sin(a))
					pt=axis+r*tangent
				_rim(kind,side,profile,j,pt+Vector2(0.,centre),tangent)
			for k in edges:
				var f:=float(k+1)/float(edges+1)
				var pt:=Vector2((w-r)*sign_x*(1.-2.*f),h*sign_y) if corner%2==0 else Vector2(w*sign_x,(h-r)*sign_y*(1.-2.*f))
				_rim(kind,side,profile,j,pt+Vector2(0.,centre),Vector2(0.,sign_y) if corner%2==0 else Vector2(sign_x,0.))
		if j>0:
			var offset:=first+(j-1)*n
			for i in n:
				var a:=offset+i
				var b:=offset+(i+1)%n
				_face(a,b,b+n)
				_face(a,b+n,a+n)
	# Caps go last so the ring stride stays constant across the entire loft.
	for j in [0,profile.size()-1]:
		var offset:int=first+j*n
		var centre:float=(profile[j][2]+profile[j][3])*.5
		var mid:=_vertex(kind,side,Vector3(0,centre,profile[j][0]),Vector3.FORWARD if j==0 else Vector3.BACK)
		for i in n:
			var a:=offset+i
			var b:=offset+(i+1)%n
			if j==0:_face(a,mid,b)
			else:_face(a,b,mid)

func _back(lod:int):
	var profile=[
		[-.071,.139,.397,.824,.044],
		[-.068,.215,.326,.914,.044],
		[-.063,.235,.297,.931,.047],
		[-.059,.242,.289,.936,.049],
		[-.057,.252,.279,.945,.054],
		[-.043,.261,.268,.954,.061],
		[-.012,.262,.261,.954,.061],
		[.032,.261,.259,.951,.062],
		[.056,.255,.269,.945,.058],
		[.074,.241,.291,.926,.052],
		[.076,.23,.314,.915,.049],
		[.089,.218,.334,.899,.051],
		[.096,.167,.388,.843,.054],
		[.093,.104,.487,.788,.044],
	]
	var levels=[[0,1,2,3,4,5,6,7,8,9,10,11,12,13],[1,3,5,7,9,11,12],[2,5,7,11],[3,6,11]]
	var sections:=[]
	for i in levels[lod]:sections.append(profile[i])
	_loft(BACK,0.,sections,[4,2,1,1][lod],[3,1,1,0][lod])

func _seat(lod:int):
	var sections=[
		[.291,.177,-.211,.113,.046],
		[.314,.213,-.243,.139,.05],
		[.331,.225,-.261,.132,.053],
		[.354,.231,-.274,.135,.058],
		[.397,.233,-.274,.135,.062],
		[.436,.228,-.265,.126,.061],
		[.458,.205,-.242,.108,.059],
		[.465,.158,-.142,.046,.055],
	]
	var levels=[[0,1,2,3,4,5,6,7],[0,2,4,6,7],[1,4,6],[1,5]]
	var profile:=[]
	for i in levels[lod]:profile.append(sections[i])
	_loft(CUSHION,0.,profile,[3,2,1,0][lod],[2,1,0,0][lod])

func _arms(lod:int,side:float):
	# Recessed bronze plinth. Extend into the sloping stone beneath
	# the chair, so the leading edge never floats on the upper circle.
	if lod<=1:
		_loft(SHOE,side,[
			[-.156,.026,-.134,.201,.012],
			[.123,.026,-.134,.201,.012],
			[.128,.022,-.128,.195,.011]
		],1)
	# Sculpted aisle cheeks carry the top pad. On the far mesh the
	# slender return of the plinth and reveal is included in this slab.
	var cabinet=[
		[-.034,.213,.092,.588,.028],[-.033,.223,.076,.604,.032],
		[-.024,.231,.072,.609,.035],[.024,.231,.072,.609,.035],
		[.033,.223,.076,.604,.032],[.034,.213,.092,.588,.028],
	]
	if lod==0:_loft(CHEEK,side,cabinet,3,1)
	elif lod==1:_loft(CHEEK,side,[cabinet[0],cabinet[2],cabinet[3],cabinet[5]],2)
	else:_loft(CHEEK,side,[[-.034,.23,-.158,.66,.04],[.034,.23,-.158,.66,.04]],0)
	if lod<=1:
		_loft(REVEAL,side,[[.59,.0363,-.249,.23,.025],[.612,.0363,-.249,.23,.025]],2)
	elif lod==3:return
	var pad=[
		[.612,.0325,-.251,.232,.023],[.618,.038,-.257,.235,.025],
		[.64,.0385,-.256,.235,.025],[.657,.036,-.252,.229,.023],
		[.664,.029,-.239,.22,.023],[.666,.021,-.23,.203,.019],
	]
	if lod==0:_loft(PAD,side,pad,3,1)
	elif lod==1:_loft(PAD,side,[pad[0],pad[2],pad[4]],1)
	else:_loft(PAD,side,[pad[1],pad[4]],0)

func _mesh(lod:int):
	if frames[lod]:return
	vertices.clear()
	attributes.clear()
	indices.clear()
	normals.clear()
	_back(lod)
	_seat(lod)
	_arms(lod,-1.)
	_arms(lod,1.)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in vertices.size():
		st.set_uv(attributes[i])
		st.set_normal(normals[i])
		st.add_vertex(vertices[i])
	for i in indices:st.add_index(i)
	frames[lod]=st.commit()

func _seat_aim(p:Vector3,angle:float)->float:
	return lerp_angle(angle,PI+atan2(p.x,p.z+31.916),.947)

func _anchor(b,row:int,number:int,is_box:bool):
	var p:=Plan.seat_position(row,number)
	var angle:=PI+asin(p.x/Plan.RADIUS)
	var edge:=1.0 if number in END_SEATS else (-1.0 if number in STOP_SEATS else .0)
	var key:=Vector3i(floori(p.x/5.7),floori(p.y/8.),floori(p.z/6.6))
	if is_box:
		var side:=signf(p.x)
		angle=PI+side*lerpf(1.191,.702,float(number-1)/float(Plan.BOX_COUNT-1))
		edge= -side if number==1 else (side if number==Plan.BOX_COUNT else .0)
		key=Vector3i(row,0,floori((number-1)/7.0))
	var seat:=Transform3D(Basis(Vector3.UP,angle),p)
	var fiber:=fposmod(float(row*1735+number*1641)*.6471,1.)
	var details:=Color(number*.01,row*.01,.5+.5*edge,fiber)
	if not blocks.has(key):blocks[key]=[]
	blocks[key].append([seat,details])
	b.seat(p,_seat_aim(p,angle))
	locations.append(p)
	rows.append(Vector2(row,number))
	serials.append("Row %02d  ·  Seat %02d"%[row,number])

func _obstacle(b,p:Vector3,size:Vector3,yaw:float=.0):
	if not shapes.has(size):
		var shape:=BoxShape3D.new()
		shape.size=size
		shapes[size]=shape
	var piece:=CollisionShape3D.new()
	piece.shape=shapes[size]
	piece.transform=b.xf*Transform3D(Basis(Vector3.UP,yaw),p)
	b.root.shell.add_child(piece)

func _barriers(b,row:int):
	# A six-chair chord is within 13 mm of the fan at either extreme
	# after sharing the sagitta between its middle and ends.
	if Plan.is_box(row):
		for start in range(1,Plan.BOX_COUNT+1,7):
			var end:=mini(start+6,Plan.BOX_COUNT)
			var a:=Plan.seat_position(row,start)
			var z:=Plan.seat_position(row,end)
			var centre:=(a+z)*.5+Vector3.UP*.438
			_obstacle(b,centre,Vector3(.724,.838,(end-start)*Plan.BOX_PITCH+.72))
		return
	for bank in [[1,17],[18,35],[36,53],[54,70]]:
		for start in range(bank[0],bank[1]+1,6):
			var stop:=mini(start+5,bank[1])
			var left:=Plan.seat_position(row,start)
			var right:=Plan.seat_position(row,stop)
			var p:=(left+right)*.5+Vector3.UP*.492
			var a:=asin(p.x/Plan.RADIUS)
			var width:=(stop-start+1)*Plan.SEAT_SPACE/cos(a)
			p.z+=width*width/(16.*Plan.RADIUS*cos(a))
			_obstacle(b,p,Vector3(width-.005,.896,.433),a)

func _block(b,places:Array):
	var centre:=Vector3.ZERO
	for entry in places:centre+=entry[0].origin
	centre/=float(places.size())
	for lod in 4:
		var frame_set:=MultiMesh.new()
		frame_set.transform_format=MultiMesh.TRANSFORM_3D
		frame_set.use_custom_data=true
		frame_set.mesh=frames[lod]
		frame_set.instance_count=places.size()
		for i in places.size():
			var t:Transform3D=places[i][0]
			t.origin-=centre
			frame_set.set_instance_transform(i,t)
			frame_set.set_instance_custom_data(i,places[i][1])
		var group:=MultiMeshInstance3D.new()
		group.multimesh=frame_set
		group.position=centre
		group.material_override=cover
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.visibility_range_begin=RANGES[lod]
		group.visibility_range_end=RANGES[lod+1]
		b.add_child(group)

func build(b):
	_alphabet()
	for lod in 4:_mesh(lod)
	hall=weakref(b)
	cover=ShaderMaterial.new()
	cover.shader=FABRIC
	cover.set_shader_parameter("weave",b.texture("res://art/weave.jpg"))
	cover.set_shader_parameter("numbers",numerals)
	b.get_meta("hall_optics").append(cover)
	for row in range(1,Plan.ROWS_TOTAL+1):
		var is_box:=Plan.is_box(row)
		for number in range(1,Plan.seat_count(row)+1):_anchor(b,row,number,is_box)
		_barriers(b,row)
	for group in blocks.values():_block(b,group)
	b.set_meta("seat_labels",serials)
	b.set_meta("seat_lights",self)
	blocks.clear()
	shapes.clear()
	vertices.clear()
	attributes.clear()
	indices.clear()
	normals.clear()
