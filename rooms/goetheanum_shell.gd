extends RefCounted
## Two linked spaces. Wall bays follow the angles of the historical plan.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const Glass=preload("res://rooms/goetheanum_windows.gd")
const Pigment=preload("res://rooms/goetheanum_pigment.gdshader")
const Laminated=preload("res://rooms/goetheanum_beam.gdshader")
const MAJOR=preload("res://art/goetheanum_major.res")
const MINOR=preload("res://art/goetheanum_minor.res")
const SIDES=[-1,1]
const LARGE_BEAM=preload("res://art/goetheanum_audience.res")
const SMALL_BEAM=preload("res://art/goetheanum_stage.res")
var m
var relief

func _radial(a):
	return Vector3(sin(a),0,cos(a))

func build(b,material,_woods,main,east,r1,r2,tangent,seven,twelve):
	m=material
	# The architraves are continuous, carved on three faces. Grain direction
	# follows the ring via metre-based UVs stored with each timber surface.
	relief=b.mat("oak").duplicate()
	relief.uv1_world_triplanar=false
	relief.uv1_triplanar=false
	relief.uv1_scale=Vector3(1.,1.,1.)
	relief.vertex_color_use_as_albedo=true
	relief.vertex_color_is_srgb=true
	relief.roughness=.447
	relief.metallic_specular=.26
	m.relief=relief
	m.archwood=ShaderMaterial.new()
	m.archwood.shader=Laminated
	m.archwood.set_shader_parameter("stock",relief.albedo_texture)
	var limit=rad_to_deg(acos(-tangent/r1))
	var start=rad_to_deg(acos((21.-tangent)/r2))
	var west=b.group(main)
	var stage=b.group(east)
	for side in SIDES:
		var walls=[11.45,35.20,56.95,78.5,100.2,122.95,limit]
		for i in walls.size()-1:
			var a=deg_to_rad(walls[i])*side
			var d=deg_to_rad(walls[i+1])*side
			_bay(west,a,d,r1,i,side,false)
		for i in 7:
			var a=deg_to_rad(start+(180.-start)*i/7.)*side
			var d=deg_to_rad(start+(180.-start)*(i+1)/7.)*side
			_bay(stage,a,d,r2,i,side,true)
	west._place(LARGE_BEAM,m.archwood,Basis.IDENTITY,Vector3.ZERO)
	stage._place(SMALL_BEAM,m.archwood,Basis.IDENTITY,Vector3.ZERO)
	# Large architrave, small architrave, and the springings of the common arch.
	_header(west,11.52,17.04,14.49,-deg_to_rad(limit),deg_to_rad(limit))
	_header(stage,7.99,11.68,12.94,deg_to_rad(start),TAU-deg_to_rad(start))
	_dome(west,11.63,14.49,7.38,false)
	_dome(stage,8.13,12.94,5.38,true)
	# Solid backing at the organ and the junction of the intersecting drums.
	b.box(Vector3(0,12.143,-24.159),Vector3(7.085,4.832,.234),m.wall)
	b.box(Vector3(0,22.449,-47.34),Vector3(36.,.211,51.341),m.wall)
	_intersection(b,main,east)
	for g in [west,stage]:
		var large=g==west
		var h=14.6 if large else 13.
		var r=10.496 if large else 7.211
		var opening=deg_to_rad(seven[-1] if large else twelve[0])
		var a=-opening if large else opening
		var d=opening if large else TAU-opening
		_crown(g,r,14.49 if large else 12.94,0.,TAU,large)
		_graze(g,r,h,a,d,large)
		g.light(Vector3(0,h-2.97,0),Color("ffedda"),2.81,22.)
		g.light(Vector3(0,h*.412,0),Color("fff9f0"),4.32,19.01)

func _intersection(b,main,east):
	# A concealed closure above the fully carved spanning timber. Its two
	# radial boundaries must overlap the separate drum soffits.
	var s=Surface.new()
	var n=80
	for i in 13:
		var t=i/12.
		for j in n+1:
			var x=lerpf(-9.88,9.88,j/float(n))
			var za=main.z-sqrt(maxf(0.,11.621*11.621-x*x))
			var zb=east.z+sqrt(maxf(0.,8.113*8.113-x*x))
			var h=lerpf(14.59,12.99,t)-.397*sin(t*PI)
			var p=Vector3(x,h,lerpf(za,zb,t))
			var idx=s.vertex(p,.88-.12*sin(PI*t))
			if i and j:s.band(idx,n+1,true)
	b._place(s.mesh(),m.mid,Basis.IDENTITY,Vector3.ZERO)
	_crossing_return(b.group(east))

func _crossing_return(g):
	# The painter's development ends at either side of the proscenium.
	# Turn the rim over into the stage arch here. Its upper boundary
	# follows the painted stage ceiling, then merges into the ring.
	var s=Surface.new()
	s.has_uv=true
	var n=216
	var steps=100
	var aperture=7.27
	var rise=5.23
	var radius=aperture/sin(2.*atan(rise/aperture))
	var apex=18.32
	var rim=7.211
	var angle=deg_to_rad(60.)
	var half=sin(angle)*rim
	for i in steps+1:
		var u=i/float(steps)
		for j in n+1:
			var a=lerpf(-angle,angle,j/float(n))
			var x=sin(a)*rim
			var f=absf(x)/half
			var blend=1.-smoothstep(.544,1.,f)
			var d=cos(a)*rim
			var span=4.247*(1.-f*f)*blend
			var depth=d-span
			var contact=apex-radius+sqrt(maxf(0.,radius*radius-x*x-depth*depth))
			var h=lerpf(13.112,contact+.018,u)
			# Flowing return on the stage side of the proscenium.
			# A narrow groove is cut around the wing before cutting its
			# central ridge. Distinct planes meet at the brow and keystone.
			var wing=1.-smoothstep(.535,.746,f)
			var land=u+.199*pow(f,1.49)*sin(u*PI)
			var wing_y=land-.657+.071*absf(sin(PI*f))
			var width=.154-.087*f
			var line=absf(wing_y)
			var facet=clampf((width-line)*1.23/width,0.,1.)
			var light=1.-smoothstep(0.,.033,line)
			var groove=1.-smoothstep(.008,.042,absf(line-width-.012))
			var tooth=1.-smoothstep(.015,.058,absf(land-.934))
			var cove=exp(-pow((land-.342)/.219,2.))
			var key=maxf(f*7.71,absf(wing_y+.068)*4.25+2.61*f)
			var stone=clampf((1.-key)*2.64,0.,1.)
			var bevel=1.-smoothstep(.02,.147,absf(key-1.))
			var notch=clampf(1.-(absf(wing_y+.047)*8.79+f*8.31),0.,1.)
			var edge=pow(sin(PI*u),2.)
			var cut=wing*(.351*facet+.041*light-.11*groove)+.364*stone-.207*notch-.045*bevel
			cut*=1.11
			var lean=blend*(.278*sin(PI*u)+.091*tooth+cut*edge)
			h-=lean*.853
			var z=lerpf(d+.095,depth-.009,u)-lean*.559
			var shoulder=smoothstep(.837,1.,f)
			h=lerpf(h,13.012,shoulder)
			var p=Vector3(x,h,z+.182*shoulder)
			var shade=.974-.098*cove-.287*groove*wing+.074*light*wing-.137*notch-.218*bevel
			var idx=s.vertex(p,shade,Vector2(x,h))
			s.colours[idx]*=Color("e7b996")
			if i and j:s.band(idx,n+1,true)
	g._place(s.mesh(),m.archwood,Basis.IDENTITY,Vector3.ZERO)

func _bay(b,a,d,r,index,side,east):
	var angle=(a+d)*.5
	var w=2.*r*absf(sin((d-a)*.5))
	var radius=r*cos((d-a)*.5)
	var g=b.group(_radial(angle)*radius,PI+angle)
	var top=13.09 if east else 14.72
	var y=-1.32 if east else minf(0.,(radius*cos(angle)-13.5)*.1)
	if east or index>=4:
		g.box(Vector3(0,(top-3.2)*.5,-.25),Vector3(w+.103,top+3.2,.50),m.wall,0.,true)
	var x=side*w*.5
	g.box(Vector3(x,(top+y)*.5,.074),Vector3(.271,top-y+1.24,.31),m.ash,0.,false,.061)
	var base=y+1.44
	# Beneath each green triptych a short central light rises above a pair
	# of doors. Terminate the dado and the heaters at their actual jambs.
	var green=not east and index==0
	var sections=[Vector2(-.5*w,.5*w)]
	if green:sections=[Vector2(-.5*w,-.962),Vector2(.962,.5*w)]
	for section in sections:
		var span=section.y-section.x
		var mid=(section.x+section.y)*.5
		for row in [[0.,.31,m.dark],[.071,.216,m.mid],[.187,.134,m.light],[.267,.056,m.edge]]:
			g.box(Vector3(mid,base+row[0],.101),Vector3(span+.013,row[1],.213),row[2],0.,false,.017)
		var panels=maxi(3,roundi(span/.52))
		for j in panels:
			g.box(Vector3(section.x+span*(j+.5)/panels,base-.98,.056),Vector3(span/panels-.006,1.89,.11),m.mid if east else m.edge)
	for j in 4:
		g.box(Vector3(0,top-2.14+j*.472,.05),Vector3(w-.027,.446,.116),m.ash)
	if not east and index<4:
		var nr=index*2+(1 if side<0 else 2)
		Glass.add_aisle(g,nr,w+.103,top,m)
		_screens(g,index,angle,y)
	else:
		var offset=base+1.29
		var height=top-3.9-offset
		for j in SIDES:
			var sp=Surface.new()
			for k in 2:
				var x0=(.294+k*.086)*j*w
				var spine=Surface.curve([Vector3(x0,offset-.861,.056),Vector3(x0,offset+.76,.196),Vector3(x0*.903,offset+height*.62,.167),Vector3(x0*.741,offset+height*.901,.17),Vector3(0,offset+height,.089)],4)
				var widths=[]
				for l in spine.size():widths.append(.086+.103*sin(PI*l/(spine.size()-1.)))
				# Constant tint on this grazing fillet avoids bright extrapolated
				# vertex colours at the tiny facets of the upper and lower tips.
				sp.moulding(spine,widths,1.083,Vector3.BACK,6,1.)
			g._place(sp.mesh(),m.ash,Basis.IDENTITY,Vector3.ZERO)
		g.spot(Vector3(0,top-3.99,2.543),Vector3(0,offset+1.13,.052),Color("ffe0bd"),2.36,10.,31.)
		if not east and index==4:_screens(g,index,angle,y)

# Heating on the upper circuit. The known guard in GA 288, plate 26
# is from the storey below. Here its two projecting tips and four feet
# pass through three wooden variations under the coloured windows.
const SHIELDS=preload("res://art/goetheanum_shields.res")
func _screens(g,index,angle,y):
	var span=1.516 if index==0 else (1.572 if index<4 else 1.411)
	var x=1.822 if index==0 else span*.503
	var slope=0. if index==0 else .1
	for hand in SIDES:
		var u=x*hand
		var base=y+u*sin(angle)*slope
		var at=Vector3(u,base-.009-.087*cos(angle)*slope,.087)
		var axes=Basis(Vector3(span,span*sin(angle)*slope,0),Vector3(0,1.178,0),Vector3(0,-slope*cos(angle),1.))
		g._place(SHIELDS.get_meta("shield"+str([0,1,2,1,0][index])),m.ash,axes,at)
		# The dark heating core is visible above and below, but kept back
		# from the skirts of the carved side pieces and the centre ridge.
		var centre=at+axes*Vector3(0,.536,.053)
		g._place(g._cube(),m.dark,axes.scaled_local(Vector3(.797,.727,.057)),centre)
		g.collider(at+Vector3(0,.562,.192),Vector3(span,1.12,.417))


func _header(g,r,ro,y,a,d):
	g.arc(Vector3(0,y-.16,0),r,ro,.336,a,d,m.ash)
	g.arc(Vector3(0,y-.428,0),r+1.88,ro,.249,a,d,m.mid)
	g.arc(Vector3(0,y-.627,0),ro-.891,ro,.196,a,d,m.edge)
	g.arc(Vector3(0,y-.738,0),ro-.88,ro-.783,.039,a,d,m.mid)

# Inner edge of both carved cornices. At the east only the short section
# directly over the niche turns upward, following the carved keystone.
func _keystone(x:float,z:float)->float:
	return .30*(1.-smoothstep(0.,2.,absf(x))) if z<0. else 0.

func _crown(g,r,y,a,d,large):
	var outer=11.79 if large else 8.21
	# An ogee cut into a solid rolled lip. The recess between the two
	# arrises gives a narrow warm return in shade, without exposed lamps.
	var profile=[
		Vector3(outer-r,-.019,.78),Vector3(.517,-.028,.74),
		Vector3(.327,-.063,.67),Vector3(.238,-.123,.75),
		Vector3(.133,-.151,.84),Vector3(.068,-.149,.95),
		Vector3(.029,-.136,1.),Vector3(.003,-.104,1.01),
		Vector3(.005,-.075,.89),Vector3(.032,-.051,.71),
		Vector3(.087,-.026,.58),Vector3(.103,-.008,.51),
		Vector3(.111,.019,.48),Vector3(.108,.033,.57),
		Vector3(.067,.054,.77),Vector3(.012,.076,.99),
		Vector3(-.018,.108,1.04),Vector3(-.029,.144,.97),
		Vector3(-.012,.177,.91),Vector3(.027,.197,.88),
		Vector3(.061,.207,.77),Vector3(.22,.22,.63)]
	var s=Surface.new()
	s.has_uv=true
	var n=320 if large else 288
	for i in profile.size():
		var cut=profile[i]
		for j in n+1:
			var angle=lerpf(a,d,j/float(n))
			var p=_radial(angle)*(r+cut.x)
			p.y=y+cut.y
			if not large:p.y+=_keystone(p.x,p.z)
			elif p.z<0.:
				# The western proscenium beam reaches the painting itself.
				# Follow its rise along the spherical meridian above I A O.
				var t=clampf(absf(angle-PI)/deg_to_rad(34.85),0.,1.)
				var rise=2.27*(1.-t*t)*(1.-smoothstep(.634,1.,t))
				var radius=10.55/sin(2.*atan(7.23/10.55))
				var cutback=10.55-sqrt(maxf(0.,radius*radius-pow(radius-7.23+rise,2.)))
				p-=_radial(angle)*cutback
				p.y+=rise
			# Carry the same metre-space stock over the last moulding.
			# The timber shader bounds vertex tint on these fine arrises.
			var uv=Vector2(r*angle,r+cut.x)
			var idx=s.vertex(p,cut.z,uv)
			s.colours[idx]*=Color("edc39c") if i<10 or i>14 else Color("f0aa69")
			if i and j:s.band(idx,n+1,true)
	g._place(s.mesh(),m.archwood,Basis.IDENTITY,Vector3.ZERO)

func _graze(g,r,y,a,d,large):
	var count=7 if large else 6
	var sweep=(d-a)/count
	for i in count:
		var t=a+(i+.39)*sweep
		var p=_radial(t)*(r-1.327)+Vector3.UP*(y-4.24)
		var q=_radial(t+sweep*.46)*(r+.501)+Vector3.UP*(y-1.416)
		g.spot(p,q,Color("ffebcc"),3.44,10.72,44.)

func _dome(g,r,y,rise,small):
	# The carved lip is inside the roof drum. Fit the visible surface to
	# that lip, carrying a concealed return out to the saddle; leave the
	# crown and the overall apex elevations exactly where they were.
	var opening=7.27 if small else 10.55
	var height=rise-.15
	var angle=2.*atan(height/opening)
	var radius=opening/sin(angle)
	var apex=y+rise
	var s=Surface.new()
	s.has_uv=true
	var n=224
	var rings=60
	var smooth_normals=PackedVector3Array([Vector3.DOWN])
	s.vertex(Vector3.UP*apex,1.,Vector2(.5,.5))
	for i in range(1,rings+2):
		var t=minf(1.,i/float(rings))
		var phi=t*angle
		var rr=radius*sin(phi) if i<=rings else r
		var h=apex-radius*(1.-cos(phi)) if i<=rings else y
		var first=s.vertices.size()
		for j in n:
			var a=j*TAU/n
			# North on the left when looking up facing the stage.
			var uv=Vector2(sin(a),-cos(a))*.499*t+Vector2(.5,.5)
			var radial=_radial(a)
			var p=radial*rr+Vector3.UP*h
			if small:p.y+=_keystone(p.x,p.z)*smoothstep(.754,1.,t)
			s.vertex(p,1.,uv)
			smooth_normals.append(-radial*sin(phi)-Vector3.UP*cos(phi) if i<=rings else Vector3.DOWN)
		for j in n:
			var p=first+j
			var q=first+(j+1)%n
			if i==1:s.triangle(0,p,q)
			else:s.quad(p-n,p,q,q-n)
	# One shared pole and one connected seam. Analytic normals avoid light
	# streaks where the radial triangles converge over the stalls.
	if small:
		for idx in range(1,s.vertices.size()):
			var p=s.vertices[idx]
			if _keystone(p.x,p.z)>0. and p.y<16.:
				smooth_normals[idx]=s.normals[idx].normalized()
	s.normals=smooth_normals
	var paint=ShaderMaterial.new()
	paint.shader=Pigment
	paint.set_shader_parameter("study",MINOR if small else MAJOR)
	g._place(s.mesh(),paint,Basis.IDENTITY,Vector3.ZERO)
