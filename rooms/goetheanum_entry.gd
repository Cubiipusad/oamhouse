extends RefCounted
## New gallery from the railway, then the red beech vestibule.
const Capitals=preload("res://rooms/goetheanum_capitals.gd")
const Glass=preload("res://rooms/goetheanum_windows.gd")
const Surface=preload("res://rooms/goetheanum_surface.gd")
const FOYER=preload("res://art/goetheanum_foyer.res")
const LEAF=preload("res://art/goetheanum_panel.res")
const SIDES=[-1,1]

func build(b,m,wood):
	m.lettering=b.mat("sign").duplicate()
	m.lettering.roughness=.648
	m.lettering.metallic=.214
	m.lettering.metallic_specular=.221
	_arrival(b,m,wood)
	_beech(b,m)

func _arrival(b,m,wood):
	b.box(Vector3(0,5.184,-6.),Vector3(16.51,.278,12.21),"ivory")
	b.box(Vector3(0,4.068,-.065),Vector3(16.34,2.14,.131),"stone")
	for side in SIDES:
		b.box(Vector3(side*5.345,1.498,-.074),Vector3(5.69,3.028,.146),"stone",0.,true)
		b.box(Vector3(side*8.119,2.518,-6.),Vector3(.32,5.036,12.07),"stone",0.,true)
		b.box(Vector3(side*5.443,2.51,-11.89),Vector3(5.329,5.036,.224),"stone",0.,true)
		for z in [-.161,-11.74]:
			var x=2.442 if z> -1. else 2.79
			b.box(Vector3(side*x,1.603,z),Vector3(.097,3.206,.121),"chrome",0.,false,.019)
			b.box(Vector3(side*(x+.093),1.587,z),Vector3(.035,3.174,.159),"goldlight")
		b.box(Vector3(side*7.93,.091,-5.99),Vector3(.148,.182,11.74),"bronze")
		b.box(Vector3(side*7.93,.248,-5.99),Vector3(.143,.041,11.74),"glow")
		b.box(Vector3(side*7.78,4.711,-5.99),Vector3(.428,.218,11.731),"bronze")
		b.box(Vector3(side*7.861,4.846,-5.99),Vector3(.296,.044,11.731),"goldlight")
		b.box(Vector3(side*5.193,4.997,-5.99),Vector3(.118,.127,11.83),"chrome")
		b.box(Vector3(side*5.193,4.926,-5.99),Vector3(.051,.021,11.79),"glow")
		for z in [-.181,-11.741]:
			var x0=2.803 if z< -1. else 2.566
			var w=7.914-x0
			b.box(Vector3(side*(x0+.5*w),.091,z),Vector3(w,.182,.133),"bronze")
			b.box(Vector3(side*(x0+.5*w),.248,z),Vector3(w,.041,.121),"glow")
		b.box(Vector3(side*1.58,.004,-6.),Vector3(.024,.008,12.),"bronze")
		b.box(Vector3(side*1.66,.004,-6.),Vector3(.016,.008,12.),"brass")
		for j in 6:
			b.box(Vector3(side*7.96,2.449,-1-j*2),Vector3(.037,4.34,.016),"bronze")
			b.downlight(Vector3(side*6.107,4.998,-1-j*2),.094)
		b.light(Vector3(side*3.917,4.158,-6.106),Color("fff4df"),4.23,10.831)
		b.spot(Vector3(side*1.68,4.435,-10.147),Vector3(side*1.474,4.211,-11.82),Color("fff0cf"),2.62,4.34,35.)
	b.box(Vector3(0,4.159,-11.892),Vector3(7.161,1.729,.224),"stone")
	b.box(Vector3(0,3.281,-11.736),Vector3(5.811,.131,.137),"chrome",0.,false,.026)
	b.box(Vector3(0,3.183,-11.739),Vector3(5.59,.027,.143),"goldlight")
	b.box(Vector3(0,3.029,-.156),Vector3(4.977,.118,.137),"chrome",0.,false,.023)
	b.letters(Vector3(0,4.133,-11.759),"First Goetheanum",.272,6.717,m.lettering,0.,.27)
	b.letters(Vector3(0,3.936,-.163),"Garden line",.201,4.56,m.lettering,PI,.24)
	var model=b.group(Vector3(-4.997,0,-6.331),PI*.5)
	_model(model,m)
	var alcove=b.group(Vector3(7.804,0,-6.11),-PI*.5)
	alcove.box(Vector3(0,2.384,.076),Vector3(8.199,4.409,.173),"ivory",0.,false,.062)
	for side in SIDES:
		alcove.box(Vector3(side*4.188,2.386,.115),Vector3(.063,4.318,.221),"bronze")
		alcove.sofa(Vector3(side*1.993,0,.932),3.358,0.,"ivory")
	# Eye-level studies let visitors compare carvings that sit 10–14 m up.
	alcove.box(Vector3(0,1.978,.467),Vector3(8.197,.087,.666),"chrome",0.,false,.024)
	alcove.box(Vector3(0,2.031,.468),Vector3(8.074,.021,.61),"glow")
	alcove.box(Vector3(0,3.423,.467),Vector3(8.187,.157,.694),"ivory",0.,false,.047)
	alcove.box(Vector3(0,3.336,.467),Vector3(8.037,.019,.545),"glow")
	for j in 7:
		var x=(j-3)*1.09
		Capitals.apply(alcove,Vector3(x,2.044,.512),Vector3(.312,.733,.248),0.,j,"head",wood[j])
		alcove.letters(Vector3(x,3.02,.164),Capitals.NAMES[j],.071,.839,m.lettering,0.,.15)
		alcove.letters(Vector3(x,1.737,.164),Capitals.WOODS[j],.054,.84,m.lettering,0.,.124)
	alcove.light(Vector3(0,3.372,2.047),Color("fff8e9"),2.38,7.26)

func _model(g,m):
	# An orientation model reveals the two unequal intercepted domes on arrival.
	g.box(Vector3(0,.403,0),Vector3(5.62,.806,3.124),"stone",0.,true,.124)
	g.box(Vector3(0,.821,0),Vector3(5.774,.043,3.261),"bronze",0.,false,.021)
	g.box(Vector3(0,.854,0),Vector3(5.604,.024,3.109),"glow",0.,false,.011)
	g.box(Vector3(0,.909,0),Vector3(5.763,.109,3.234),"ivory",0.,false,.037)
	g.shade(Vector3.ZERO,6.13,3.82)
	g.letters(Vector3(0,.467,1.564),"Dornach   1913 - 1922",.073,3.92,m.lettering,0.,.24)
	for row in [[-.368,.997,1.512,1.328],[.970,.74,1.464,.959]]:
		var x=row[0]
		var r=row[1]
		var level=row[2]
		g.cyl(Vector3(x,1.056,0),r*1.28,.196,"stone",false,48)
		g.cyl(Vector3(x,1.168,0),r*1.236,.037,"bronze",false,48)
		g.cyl(Vector3(x,level,0),r,.738,m.mid,false,48)
		g.cyl(Vector3(x,level+.346,0),r*1.039,.056,m.edge,false,48)
		g.cyl(Vector3(x,level+.378,0),r*1.053,.029,m.light,false,48)
		_scale_dome(g,Vector3(x,level+.392,0),r*1.064,row[3]*.5)
		for side in SIDES:
			var n=4 if x<0. else 3
			for j in n:
				var angle=PI*(.03+(j-(n-1)*.5)*.115) + (PI if side<0 else 0.)
				var p=Vector3(x,level-.024,0)+Vector3(sin(angle),0,cos(angle))*r
				var bay=g.group(p,angle)
				for k in [-1,0,1]:
					var length=.347-abs(k)*.044
					bay.box(Vector3(.079*k,0,.009),Vector3(.067,length,.026),m.light)
				bay.box(Vector3(0,-.196,.009),Vector3(.247,.031,.063),m.edge)
				bay.box(Vector3(0,.222,.009),Vector3(.252,.044,.055),m.edge,0.,false,.02)
				bay.box(Vector3(.124,.019,.004),Vector3(.022,.457,.041),m.edge)
				bay.box(Vector3(-.124,.019,.004),Vector3(.022,.457,.041),m.edge)
				bay.box(Vector3(0,-.211,.053),Vector3(.257,.018,.039),"bronze")
	g.box(Vector3(-1.651,1.264,0),Vector3(1.394,.423,.752),"stone")
	g.box(Vector3(-1.748,1.584,0),Vector3(.938,.317,.861),m.mid)
	g.box(Vector3(-1.726,1.766,0),Vector3(1.034,.052,.906),"bronze")
	for j in [-1,0,1]:
		g.box(Vector3(-2.231,1.596,.104*j),Vector3(.022,.131,.087),m.light)
		g.box(Vector3(-2.356,1.344,.096*j),Vector3(.019,.183,.083),m.dark)
	for j in SIDES:
		g.box(Vector3(-1.956,1.497,.411*j),Vector3(.413,.117,.146),m.edge)
		g.box(Vector3(-2.244,1.175,.357*j),Vector3(.198,.301,.078),"stone")
	g.box(Vector3(1.661,1.237,0),Vector3(.654,.393,.661),"stone")
	for side in SIDES:
		g.box(Vector3(.439,1.215,side*.824),Vector3(.581,.321,.396),"stone")
		for j in 6:
			g.box(Vector3(-2.705+j*.072,.986+j*.051,side*.162),Vector3(.077,.059,.324),"stone")
	g.spot(Vector3(0,4.8,0),Vector3(0,1.29,0),Color("ffeed5"),5.62,6.68,32.)

func _scale_dome(g,p,r,h):
	var roof=Surface.new()
	var n=72
	for i in 19:
		var a=i*PI/36.
		for j in n+1:
			var t=TAU*j/n
			var pos=Vector3(sin(t)*r*sin(a),h*cos(a),cos(t)*r*sin(a))
			var k=roof.vertex(pos)
			if i and j:roof.band(k,n+1,true)
	g._place(roof.mesh(),"bronze",Basis.IDENTITY,p)
	for i in range(1,14):
		var a=i*PI/28.
		g.ring(p+Vector3.UP*h*cos(a),r*sin(a),.0051,"bronze")

func _beech(b,m):
	# The western triptych is above and behind the visitor on entry.
	b.box(Vector3(0,10.443,-18.122),Vector3(14.33,.324,12.94),m.beech)
	b.box(Vector3(0,6.801,-12.084),Vector3(14.348,7.012,.221),m.beech)
	b.box(Vector3(0,6.763,-23.915),Vector3(14.47,7.087,.897),m.beech)
	var west=b.group(Vector3(0,4.16,-12.264),PI)
	Glass.add(west,0,6.985,5.091,m.mid,m.beech,m.dark)
	_west_return(b.group(Vector3(0,0,-12.242),PI),m)
	_beech_vault(b,m)
	for side in SIDES:
		b.box(Vector3(side*7.128,5.129,-18.193),Vector3(.283,10.453,12.321),m.beech,0.,true)
		b.box(Vector3(side*4.926,1.664,-12.099),Vector3(4.284,3.363,.216),m.beech,0.,true)
		b.box(Vector3(side*5.042,1.623,-23.914),Vector3(4.228,3.246,.888),m.beech,0.,true)
		b.box(Vector3(side*2.941,1.636,-24.059),Vector3(.203,3.286,.677),m.ash,0.,true,.053)
		for j in 4:
			var z=-13.374-j*3.158
			_beech_span(b.group(Vector3(0,0,z)),side,m)
		var panels=b.group(Vector3(side*6.91,0,-18.11),-side*PI*.5)
		for j in 3:
			var x=(j-1)*3.158
			_amber(panels.group(Vector3(x,0,0)),m)
		panels.light(Vector3(0,3.337,1.138),Color("ffb860"),2.43,7.93)
	var portal=b.group(Vector3(0,0,-23.327))
	portal._place(FOYER,m.relief,Basis.IDENTITY,Vector3.ZERO)
	# The forward facing skin continues through the two jambs into the
	# soffit of the organ case. The reveal is open through its full height.
	portal.box(Vector3(0,3.423,-.966),Vector3(5.918,.429,.826),m.mid)
	portal.box(Vector3(0,3.194,-.937),Vector3(5.717,.089,.692),m.ash,0.,false,.019)
	portal.box(Vector3(0,3.153,-1.254),Vector3(5.791,.067,.11),m.dark,0.,false,.022)
	for side in SIDES:
		portal.box(Vector3(2.914*side,1.601,-.731),Vector3(.212,3.202,1.268),m.mid)
		portal.box(Vector3(2.818*side,1.614,-1.248),Vector3(.071,3.219,.128),m.dark,0.,false,.018)
		portal.box(Vector3(2.849*side,1.562,-.793),Vector3(.115,3.124,.127),m.ash,0.,false,.026)
		portal.box(Vector3(2.946*side,1.624,.001),Vector3(.262,3.248,.197),m.dark,0.,false,.049)
		for j in 4:
			var x=side*(4.724+.608*j)
			portal.box(Vector3(x,4.788,-.167),Vector3(.016,9.57,.069),m.edge)
		portal.box(Vector3(5.482*side,.111,-.086),Vector3(2.893,.219,.121),m.dark,0.,false,.021)
		portal.box(Vector3(5.489*side,.238,-.082),Vector3(2.869,.052,.135),m.mid,0.,false,.012)
		_door(portal,m,side)
		portal.spot(Vector3(3.979*side,1.137,1.142),Vector3(2.473*side,5.147,.471),Color("ffe3bb"),2.453,7.778,32.)
	portal.spot(Vector3(.43,7.7,2.485),Vector3(0,3.377,.112),Color("fff0d7"),4.53,10.92,39.)
	b.light(Vector3(0,6.248,-18.817),Color("ffdfbd"),4.96,14.04)

func _door(g,m,side):
	# Both faces of the open doors can be approached. The pulls and hinge
	# barrels meet the stiles, including on the side facing the centre aisle.
	var hinge=g.group(Vector3(side*2.878,0,.126),side*PI*.5)
	var door=hinge.group(Vector3(-side*1.201,0,0))
	door.box(Vector3(0,1.561,0),Vector3(2.402,3.121,.129),m.edge,0.,true,.019)
	for face in SIDES:
		var panel=door.group(Vector3(0,0,face*.068),0. if face==1 else PI)
		panel.box(Vector3(0,1.556,.0),Vector3(2.02,2.846,.027),m.dark,0.,false,.013)
		panel._place(LEAF,m.relief,Basis.IDENTITY,Vector3.ZERO)
		for j in SIDES:
			panel.box(Vector3(1.047*j,1.562,.007),Vector3(.041,3.078,.041),m.mid,0.,false,.013)
			panel.box(Vector3(0,1.556+j*1.455,.019),Vector3(2.122,.057,.063),m.mid,0.,false,.011)
		var x=-1.121*side*face
		for h in [.984,1.753]:
			panel.beam(Vector3(x,h,.002),Vector3(x,h,.031),.066,"bronze")
			panel.beam(Vector3(x,h,.024),Vector3(x,h,.129),.025,"brass")
			panel.cyl(Vector3(x,h,.129),.037,.06,"brass",false,16)
		panel.cyl(Vector3(x,1.368,.129),.031,.728,"bronze",false,18)
	for h in [.242,1.492,2.864]:
		hinge.cyl(Vector3(0,h,0),.066,.343,"bronze",false,20)
		for j in SIDES:
			hinge.cyl(Vector3(0,h+j*.145,0),.07,.019,"brass",false,16)
			hinge.box(Vector3(-side*.068,h+j*.063,-j*.028),Vector3(.089,.069,.026),"bronze")

func _west_return(g,m):
	# Below the red triptych. The lower edge of the deep sill becomes the
	# top face of the opening back to the modern gallery.
	var timber=Surface.new()
	timber.has_uv=true
	var rib=Surface.curve([
		Vector4(-2.784,-.068,-3.997,-.069),
		Vector4(-2.784,1.153,-3.828,1.03),
		Vector4(-2.784,2.437,-3.742,2.338),
		Vector4(-2.77,2.984,-3.99,3.158),
		Vector4(-2.685,3.188,-4.051,3.901),
		Vector4(-2.317,3.233,-3.218,3.942),
		Vector4(-1.21,3.24,-1.523,3.997),
		Vector4(0.,3.24,0.,4.03),
		Vector4(1.21,3.24,1.523,3.997),
		Vector4(2.317,3.233,3.218,3.942),
		Vector4(2.685,3.188,4.051,3.901),
		Vector4(2.77,2.984,3.99,3.158),
		Vector4(2.784,2.437,3.742,2.338),
		Vector4(2.784,1.153,3.828,1.03),
		Vector4(2.784,-.068,3.997,-.069)
	],14)
	for i in 51:
		var t=i/50.
		for j in rib.size():
			var a:Vector4=rib[j]
			var u=j/(rib.size()-1.)
			var x=lerpf(a.x,a.z,t)
			var y=lerpf(a.y,a.w,t)
			var wave=.163*sin(PI*u*4.)*sin(2.*PI*u)*sin(PI*t)
			var edge=t+wave
			var carve=.109*cos(5.2*PI*edge)+.036*cos(10.*PI*edge)
			var relief=.14+carve+.06*cos(12.*PI*u)*sin(PI*t)
			var d=smoothstep(0.,.131,t)*(1.-smoothstep(.83,1.,t))
			var z=lerpf(-.163,relief,d)
			var k=timber.vertex(Vector3(x,y,z),.866+.89*carve,Vector2(x*.617,.337*y+z*.122))
			timber.colours[k]*=Color("e1b68e")
			if i and j:timber.band(k,rib.size())
	g._place(timber.mesh(),m.relief,Basis.IDENTITY,Vector3.ZERO)
	for side in SIDES:
		g.box(Vector3(side*2.782,1.61,-.097),Vector3(.137,3.241,.194),m.dark,0.,false,.022)
		g.box(Vector3(side*5.405,.091,.049),Vector3(3.136,.182,.249),m.edge,0.,false,.043)
		g.box(Vector3(side*5.41,.218,.059),Vector3(3.146,.061,.213),m.mid,0.,false,.019)
	g.box(Vector3(0,3.246,-.147),Vector3(5.599,.134,.262),m.mid,0.,false,.019)

func _beech_vault(b,m):
	# The arch ribs run into the same continuous vault over every bay.
	var shape=Surface.curve([
		Vector2(-7.067,5.179),Vector2(-6.92,5.993),Vector2(-6.721,6.798),
		Vector2(-6.029,7.524),Vector2(-4.464,8.389),Vector2(-2.834,8.981),
		Vector2(-1.057,9.794),Vector2(0,9.951),Vector2(1.057,9.794),
		Vector2(2.834,8.981),Vector2(4.464,8.389),Vector2(6.029,7.524),
		Vector2(6.721,6.798),Vector2(6.92,5.993),Vector2(7.067,5.179)
	],7)
	var vault=Surface.new()
	vault.has_uv=true
	for i in 249:
		var z=lerpf(-12.073,-23.857,i/248.)
		var distance=absf(posmod(z+13.374+1.579,3.158)-1.579)
		var edge=distance/.45
		var crown=.101*exp(-49.*(edge-.641)*(edge-.641))+.078*exp(-102.*(edge-.943)*(edge-.943))
		var arch=.384*exp(-3.12*edge*edge)+crown
		var arris=.08*exp(-69.*(edge-.411)*(edge-.411))
		for j in shape.size():
			var p:Vector2=shape[j]
			var tangent:Vector2=shape[mini(j+1,shape.size()-1)]-shape[maxi(j-1,0)]
			var normal=Vector2(tangent.y,-tangent.x).normalized()
			var depth=arch+.041*cos(PI*p.x*.886)*cos(PI*distance*.639)-arris
			var q=p+normal*depth*smoothstep(5.22,6.366,p.y)
			var k=vault.vertex(Vector3(q.x,q.y,z),.90+.416*depth-arris*1.211,Vector2(z*.37,j*.0683+depth*.014))
			vault.colours[k]*=Color("bc8467").lerp(Color("f6cd99"),1.-smoothstep(.53,.93,edge))
			if i and j:vault.band(k,shape.size(),true)
	b._place(vault.mesh(),m.relief,Basis.IDENTITY,Vector3.ZERO)

func _beech_span(g,side,m):
	# Elliptical piers swell at the floor and break into the vault.
	var s=Surface.new()
	s.has_uv=true
	var shape=Surface.curve([
		Vector4(.002,6.622,.655,.394),Vector4(.16,6.601,.661,.389),
		Vector4(.48,6.62,.499,.316),Vector4(.88,6.604,.385,.263),
		Vector4(1.76,6.716,.322,.212),Vector4(3.136,6.757,.362,.183),
		Vector4(4.905,6.722,.334,.263),Vector4(5.948,6.651,.451,.364),
		Vector4(6.696,6.433,.541,.456),Vector4(7.56,6.08,.833,.561),
		Vector4(7.976,5.947,.688,.484)
	],6)
	var n=46
	for i in shape.size():
		var p:Vector4=shape[i]
		for j in n+1:
			var a=TAU*j/n
			var flute=.094*cos(5.*a-.61*cos(p.x))+.045*cos(9.*a)
			var x=p.y-p.z*cos(a)*(1.+flute)
			var z=p.w*sin(a)*(1.+flute)
			var k=s.vertex(Vector3(x*side,p.x,z),.921+flute*.61,Vector2(.431*a,.441*p.x))
			s.colours[k]*=Color("e0b188")
			if i and j:s.band(k,n+1,side<0)
	g._place(s.mesh(),m.relief,Basis.IDENTITY,Vector3.ZERO)
	g.collider(Vector3(side*6.491,1.54,0),Vector3(1.11,3.08,.827))

func _amber(g,m):
	# Opaque, lit glass in the side bays of the vestibule. The warmer border
	# softens toward the centre of each leaf.
	g.box(Vector3(0,3.19,.055),Vector3(2.103,4.012,.146),m.dark,0.,false,.067)
	var glass=Surface.new()
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var n=15
	for leaf in 3:
		var x=(leaf-1)*.612
		for i in 65:
			var v=i/64.
			for j in n+1:
				var u=j/float(n)
				var top=4.968-.21*absf(x+.281*(u-.5))
				var y=lerpf(1.424,top,v)
				var strand=.014*cos(17.*u+v*13.)+.017*sin(u*31.+.43*cos(v*11.))
				var q=pow(sin(PI*u)*sin(PI*v),.37)
				var tint=Color("8d513a").lerp(Color("ffda9c"),q+strand)
				var idx=glass.vertex(Vector3(x+(u-.5)*.556,y,.143))
				glass.colours[idx]=tint
				if i and j:glass.band(idx,n+1)
		for i in 4:
			g.box(Vector3(x,2.043+.677*i,.161),Vector3(.568,.025,.036),m.edge)
	g._place(glass.mesh(),material,Basis.IDENTITY,Vector3.ZERO)
	for side in SIDES:
		g.box(Vector3(.952*side,3.154,.146),Vector3(.098,3.824,.164),m.mid,0.,false,.027)
		g.box(Vector3(.307*side,3.165,.168),Vector3(.054,3.568,.128),m.mid,0.,false,.019)
		g.beam(Vector3(1.065*side,4.871,.159),Vector3(0,5.131,.159),.117,m.mid)
	g.box(Vector3(0,1.271,.276),Vector3(2.152,.178,.768),m.mid,0.,false,.056)
	g.box(Vector3(0,1.119,.171),Vector3(2.038,.126,.495),m.edge,0.,false,.038)
	g.box(Vector3(0,.611,.069),Vector3(1.892,.797,.221),m.dark,0.,false,.023)
	for j in range(-7,8):
		g.box(Vector3(j*.116,.61,.194),Vector3(.082,.806,.107),m.mid,0.,false,.018)
	g.box(Vector3(0,.173,.077),Vector3(2.044,.153,.409),m.edge,0.,false,.029)
