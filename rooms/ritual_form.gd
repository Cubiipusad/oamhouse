extends "res://rooms/halls_common.gd"
## Shared stone, metal and upholstery details for the private halls. The local
## frame of a wall has +Z facing into the room and Y=0 on the finished floor.

var rose:StandardMaterial3D
var satin:StandardMaterial3D
var bronze_dark:StandardMaterial3D
var vellum:StandardMaterial3D
var cream:StandardMaterial3D
var oxblood:StandardMaterial3D
var amber:StandardMaterial3D
var edge_light:StandardMaterial3D
var hearth:StandardMaterial3D
var hide:StandardMaterial3D
var opal:StandardMaterial3D
var slate:StandardMaterial3D
var smoke:StandardMaterial3D

func _prepare_room(b):
	prepare(b)
	rose=tint(b,"brass","cf8762",.276)
	satin=tint(b,"brass","ddc6a2",.293)
	bronze_dark=tint(b,"bronze","675747",.292)
	cream=tint(b,"ivory","f0e6d4",.327)
	vellum=tint(b,"stone","f6efe5",.408)
	oxblood=tint(b,"fabric","834938",.622)
	hide=tint(b,"fabric","d4c4ad",.709)
	slate=tint(b,"tile","514f4d",.344)
	smoke=tint(b,"tile","938875",.298)
	amber=_lamp(b,"ffce92",1.21)
	edge_light=_lamp(b,"fff3db",1.10)
	hearth=_lamp(b,"ffe4b4",.74)
	opal=tint(b,"stone","ffedd1",.38)
	opal.emission_enabled=true
	opal.emission=Color("ffdeb0")
	opal.emission_texture=opal.albedo_texture
	opal.emission_energy_multiplier=.518
	b.get_meta("hall_lamps").append([opal,.518])
	b.box(Vector3(0,-.102,0),Vector3(b.w+.05,.204,b.d+.05),"tile",0,true)

func _wall(g, width:float, height:float, door_x:float=0., opening:float=0., lintel:float=0., finish_mat="stone"):
	if opening<=0.0:
		g.box(Vector3(0,height*.5,-.079),Vector3(width,height,.158),finish_mat,0,true)
		return
	var a:=door_x-opening*.5
	var c:=a+opening
	if a> -width*.5:
		g.box(Vector3(.5*(a-width*.5),height*.5,-.079),Vector3(a+width*.5,height,.158),finish_mat,0,true)
	if c<width*.5:
		g.box(Vector3(.5*(c+width*.5),height*.5,-.079),Vector3(width*.5-c,height,.158),finish_mat,0,true)
	g.box(Vector3(door_x,.5*(height+lintel),-.079),Vector3(opening,height-lintel,.158),finish_mat,0,true)

func _surround(g,width:float,height:float,metal,band:float=.115):
	for side:float in [-1.,1.]:
		g.box(Vector3(side*(width*.5+band*.5),height*.5,.036),Vector3(band,height,.074),metal,0,false,.009)
		g.box(Vector3(side*(width*.5+band*.76),height*.5,.078),Vector3(.011,height,.011),edge_light)
	g.box(Vector3(0,height+band*.5,.036),Vector3(width+band*2.,band,.074),metal,0,false,.009)
	g.box(Vector3(0,height+band*.76,.078),Vector3(width+band*1.52,.011,.011),edge_light)

func _base(g,w:float,x:=0.,z:=0.):
	for row in [[.06,.12,.031,bronze_dark],[.141,.046,.042,satin],[.221,.114,.069,vellum],[.292,.029,.079,nickel]]:
		g.box(Vector3(x,row[0],z+row[2]*.5),Vector3(w,row[1],row[2]),row[3])

func _panels(g,w:float,h:float,qty:int,x:=0.,start:=0.,z:=0.,material=null):
	var pitch:=w/qty
	var face:Material=material if material else vellum
	for j in qty:
		g.box(Vector3(x+pitch*(j+.5)-w*.5,start+h*.5,z+.032),Vector3(pitch-.008,h,.064),face,0,false,.004)
	if start<.10:_base(g,w,x,z+.064)

func _ledge(g,w:float,h:float,x:=0.,z:=0.,r:=.425):
	var spring:=h-r-.146
	_bend(g,Vector3(x,spring,z+.126),w,r,.118,cream)
	for row in [[-.123,.151,.214,vellum],[-.047,.032,.234,satin],[-.019,.026,.218,edge_light]]:
		g.box(Vector3(x,spring+row[0],z+row[2]*.5),Vector3(w,row[1],row[2]),row[3])
	g.box(Vector3(x,h-.073,z+r+.122),Vector3(w,.151,.176),cream)
	g.box(Vector3(x,h-.133,z+r+.22),Vector3(w,.019,.031),hearth)

# Batch all non-repeated cut pieces with the handrail surfaces of halls_common.
# Vertices are transformed into room space before merging. Texture scales remain
# aligned with the stone lining across the joints.
func _pieces(g,m)->SurfaceTool:
	var material:Material=g.mat(m)
	if not handrails.has(material):
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		handrails[material]=tool
	return handrails[material]

func _skin(g,a:PackedVector3Array,c:PackedVector3Array,m,outside:=1.0,hard:=false,close:=false):
	var tool:=_pieces(g,m)
	var xf:Transform3D=g.xf
	var n:=a.size()
	var count:=n if close else n-1
	for j in count:
		var k:=(j+1)%n
		var axis:=(a[k]-a[j])
		var normal:=(c[j]-a[j]).cross(axis).normalized()*outside
		var first:=normal
		var last:=normal
		if not hard:
			var start:=(j-1+n)%n if close else maxi(0,j-1)
			var stop:=(k+1)%n if close else mini(n-1,k+1)
			first=(c[j]-a[j]).cross(a[k]-a[start]).normalized()*outside
			last=(c[k]-a[k]).cross(a[stop]-a[j]).normalized()*outside
		_quad(tool,xf*a[j],xf*c[j],xf*c[k],xf*a[k],xf.basis*first,xf.basis*last)

func _arc_points(rx:float,rz:float,y:float,n:int,start:float,span:float)->PackedVector3Array:
	var row=PackedVector3Array()
	for i in n+1:
		var a:=start+span*i/n
		row.append(Vector3(rx*sin(a),y,rz*cos(a)))
	return row

# Mill a broad, elliptical or faceted return. Profile = [radius x, y, radius z].
# A rising profile faces the centre. Traverse from inside out for the upper face.
func _turned(g,profile:Array,material,n:=96,hard:=false,start:=0.,span:=TAU):
	var prev=PackedVector3Array()
	for pt in profile:
		var row:=_arc_points(pt[0],pt[2],pt[1],n,start,span)
		if not prev.is_empty():_skin(g,prev,row,material,1.,hard)
		prev=row

func _ellipse(g,rx:float,rz:float,y:float,h:float,material,n:=96):
	_turned(g,[[.0001,y+.5*h,.0001],[rx,y+.5*h,rz],[rx,y-.5*h,rz],[.0001,y-.5*h,.0001]],material,n,true)

func _dais(g,r:float,rise:float,qty:int,tread:float,metal,face):
	# The continuous circular walk surface has a gentle slope up to a level
	# platform. Small, full-width turned nosings conceal the change of pitch.
	var run:=tread*qty
	var outer:=r+run
	var h:=rise/qty
	for i in qty:
		var rad:=outer-(i+.5)*tread
		var y:=h*(i+1.)
		g.cyl(Vector3(0,y-.5*h-.003,0),rad+tread*.5,h-.006,face,false,132)
		g.cyl(Vector3(0,y-.04,0),rad+tread*.5+.024,.072,"tile",false,132)
		g.ring(Vector3(0,y-.044,0),rad+tread*.5+.025,.009,metal)
		g.ring(Vector3(0,y-.087,0),rad+tread*.5+.002,.008,amber)
		g.ring(Vector3(0,y,0),rad+tread*.5-.048,.007,metal)
	var slab:=CylinderShape3D.new()
	slab.radius=r
	slab.height=rise
	var col:=CollisionShape3D.new()
	col.shape=slab
	col.transform=g.xf*Transform3D(Basis.IDENTITY,Vector3(0,rise*.5,0))
	g.root.shell.add_child(col)
	var pitch:=atan2(rise,run)
	for i in 64:
		var a:=TAU*i/64
		g.collider(_circle(r+run*.5+sin(pitch)*.063,a,rise*.5-cos(pitch)*.063),Vector3(2.*outer*tan(PI/64)+.01,.126,Vector2(run,rise).length()+.016),Vector3(pitch,a,0))
	g.ring(Vector3(0,rise,0),r-.054,.008,metal)

func _stall(b,p:Vector3,yaw:float,tone:Material,shell:Material,metal:Material):
	# One deep, rolled shell per person, nested onto a shared architectural rail.
	var g=b.group(p,yaw)
	g.seat(Vector3.ZERO)
	g.shade(Vector3.ZERO,.83,.814)
	g.collider(Vector3(0,.365,.012),Vector3(.716,.443,.637))
	g.collider(Vector3(0,.801,-.327),Vector3(.744,.519,.169))
	g.cyl(Vector3(0,.135,0),.221,.243,bronze_dark,false,24,.131)
	g.cyl(Vector3(0,.025,0),.229,.049,metal,false,24,.218)
	g.box(Vector3(0,.306,0),Vector3(.711,.14,.68),shell,0,false,.063)
	g.box(Vector3(0,.366,.015),Vector3(.715,.021,.679),metal,0,false,.010)
	g.cushion(Vector3(0,.442,.04),Vector3(.632,.149,.61),tone)
	_formed(g,Vector3(0,.282,-.347),Vector2(.692,.767),.814,.102,.128,.112,shell,.251,24)
	_formed(g,Vector3(0,.322,-.354),Vector2(.692,.737),.764,.117,.119,.101,metal,.247,22)
	_formed(g,Vector3(0,.346,-.366),Vector2(.677,.718),.724,.119,.113,.099,shell,.257,22)
	_formed(g,Vector3(0,.42,-.28),Vector2(.592,.677),.652,.142,.092,.094,tone,.283,24)
	_formed(g,Vector3(0,.501,-.191),Vector2(.53,.496),.173,.097,.041,.046,tone,.536,16)
	for s:float in [-1.,1.]:
		var x:=s*.348
		g.box(Vector3(x,.48,.028),Vector3(.061,.321,.497),shell,0,false,.028)
		g.box(Vector3(x,.62,.018),Vector3(.092,.038,.538),metal,0,false,.018)
		g.cushion(Vector3(x,.651,.022),Vector3(.096,.071,.526),tone)

func _stalls(g,r:float,angle:float,pitch:float,n:int,tone:Material,shell:Material,metal:Material):
	var delta:=pitch/r
	var a0:=angle-.5*delta*n
	var a1:=angle+.5*delta*n
	g.arc(Vector3(0,.233,0),r-.206,r+.243,.078,a0,a1,shell)
	g.arc(Vector3(0,.246,0),r-.219,r+.253,.016,a0,a1,metal)
	for i in n:
		var a:=a0+(i+.5)*delta
		_stall(g,_circle(r,a),a+PI,tone,shell,metal)
