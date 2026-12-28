extends RefCounted
## The sculpture walk, reflecting court and planted walks occupy one continuous
## surface across the whole house. Every threshold to the gardens is step free.
const G=preload("res://rooms/garden.gd")
const Plan=preload("res://rooms/estate_plan.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WARM=Color(1.,.869,.649)
const COURT_EDGE=55.332
const KERB_WIDTH=.422
const LAMP_LINE=COURT_EDGE-KERB_WIDTH*.5
const LAMP_PITCH=4.82
var nursery=G.new()
var lawn:ShaderMaterial
var water:ShaderMaterial
var pavers
var gravel
var limestone

static func v(x,y,z):return Vector3(x,y,z)

func build(b):
	lawn=nursery._material("lawn")
	water=nursery._material("water")
	pavers=b.mat("tile").duplicate()
	pavers.albedo_color=Color("ece4db")
	pavers.roughness=.586
	pavers.normal_scale=.189
	pavers.uv1_scale=Vector3.ONE*.229
	gravel=b.mat("stone").duplicate()
	gravel.albedo_color=Color("cfc7be")
	gravel.uv1_scale=Vector3.ONE*.71
	limestone=b.mat("stone").duplicate()
	limestone.uv1_scale=Vector3.ONE*.203
	# One ground surface, with a void below the stair and all passenger lifts.
	# Neither the lawn nor its collision plane may bridge the lower flights.
	for span in [[-156.5,-131.5,128.5,-15.],[-156.5,16.,128.5,183.5],
			[-156.5,-15.,-88.045,16.],[-88.045,-15.,-71.503,-3.447],
			[-88.045,3.447,-71.503,16.],[71.513,-15.,128.5,16.]]:
		var centre=v((span[0]+span[2])*.5,-.236,(span[1]+span[3])*.5)
		b.box(centre,v(span[2]-span[0],.358,span[3]-span[1]),lawn,0,true)
	preload("res://rooms/range.gd").plant(b,-67.,-1.)
	_circuit(b)
	_north(b)
	_grove(b)
	_colonnade(b)
	_tree_walk(b)
	_boundary(b)
	_registers(b)
	_roof(b,v(0.,11.629,-31.796),28.504,11.187)
	_roof(b,v(-20.312,5.061,-29.914),11.995,12.541)
	_roof(b,v(32.661,4.982,-16.237),13.424,6.336)

func _pave(b,x0,z0,x1,z1,material=null,y=-.021):
	b.box(v((x0+x1)*.5,y-.087,(z0+z1)*.5),v(x1-x0,.174,z1-z0),material if material else pavers)

func _strip(b,a,c,w,y,t,m):
	var centre=(a+c)*.5
	var size=v(a.distance_to(c),t,w) if a.y==c.y else v(w,t,a.distance_to(c))
	b.box(v(centre.x,y-t*.5,centre.y),size,m)

func _walk(b,i):
	var a=Plan.WALK[i]
	var c=Plan.WALK[i+1]
	var d=(c-a).normalized()
	var normal=Vector2(-d.y,d.x)
	var w=Plan.WIDTHS[i]
	var first=i>0
	var last=i+1<Plan.WIDTHS.size()
	var r=Plan.WIDTHS[i-1]*.5 if first else 0.
	var t=Plan.WIDTHS[i+1]*.5 if last else 0.
	# One slab owns each corner. The two arrises turn with the walking line.
	var signum=1. if d.x!=0. else -1.
	_strip(b,a-d*r*signum,c+d*t*signum,w,-.020,.166,pavers)
	var u=normal.dot((Plan.WALK[i-1]-a).normalized()) if first else 0.
	var j=normal.dot((Plan.WALK[i+2]-c).normalized()) if last else 0.
	for s in [-1.,1.]:
		for trim in [[.09,.172,-.005,.118,limestone],[.235,.047,-.0055,.033,"bronze"]]:
			var margin=trim[0]
			var side=normal*s*(w*.5-margin)
			var st=side+a+d*(s*u*(r-margin)-signum*.5*trim[1] if first else 0.)
			var en=side+c-d*(s*j*(t-margin)-signum*.5*trim[1] if last else 0.)
			_strip(b,st,en,trim[1],trim[2],trim[3],trim[4])
	var start=v(a.x,0,a.y)
	var end=v(c.x,0,c.y)
	var datum=-.012 if d.x!=0. else -.009
	preload("res://inlay_stock.gd").run(b,start,end,"bronze","ivory",datum)
	if first:
		b.cyl(start-Y*.022,.133,.024,"bronze",false,24)
		b.cyl(start-Y*.014,.101,.012,"ivory",false,24)

func _arrival_verge(b):
	# Extend the two aprons to the exact edges of the perimeter walk.
	# The middle already has its own stone floor under the entrance benches.
	var west=Plan.WALK.front()
	var east=Plan.WALK.back()
	var bend=Plan.WALK[-2].x-Plan.WIDTHS[-2]*.5
	var start=-42.378
	_pave(b,start,west.y+Plan.WIDTHS.front()*.5,west.x,COURT_EDGE,gravel,-.023)
	_pave(b,east.x,east.y+Plan.WIDTHS.back()*.5,bend,COURT_EDGE,gravel,-.023)
	var a=Vector2(start,LAMP_LINE)
	var z=Vector2(bend,LAMP_LINE)
	_strip(b,a,z,KERB_WIDTH,.002,.132,limestone)
	var edge=Vector2(0.,-.158)
	_strip(b,a+edge,z+edge,.024,.005,.016,"bronze")
	# One line of lanterns on the garden side of the apron. Beyond the
	# western end, continue on the same axis at half the density.
	for s in [-1.,1.]:
		for j in range(3 if s>0 else 5):
			var p=v(s*(20.48+LAMP_PITCH*j),0.,LAMP_LINE)
			b.cyl(p+Y*.022,.149,.047,"bronze",false,28,.133)
			b.cyl(p+Y*.055,.105,.024,"brass",false,24)
			_bollard(b,p)
			b.collider(p+Y*.422,v(.151,.91,.151))
	for j in range(6,15,2):
		_bollard(b,v(-20.48-LAMP_PITCH*j,0.,LAMP_LINE))

func _circuit(b):
	for i in Plan.WIDTHS.size():_walk(b,i)
	var west_edge=Plan.WALK.front().y-Plan.WIDTHS.front()*.5
	var east_edge=Plan.WALK.back().y-Plan.WIDTHS.back()*.5
	_pave(b,-91.961,-37.753,-26.54,-35.491,gravel)
	_pave(b,13.948,-37.753,93.24,-35.458,gravel)
	_pave(b,-75.233,-24.241,-26.532,-20.704)
	_pave(b,26.294,-24.24,78.136,-20.704)
	_pave(b,-79.925,4.683,-75.231,west_edge)
	_pave(b,-79.928,-35.491,-75.233,-4.601)
	_pave(b,-75.12,4.637,-72.181,29.652,gravel)
	_pave(b,-91.871,4.674,-79.981,8.195)
	_pave(b,-91.815,-8.151,-79.971,-4.567)
	_pave(b,-91.929,-4.567,-88.641,4.664,gravel)
	_pave(b,-75.231,29.652,-42.409,west_edge)
	_pave(b,-42.409,39.611,Plan.WALK.front().x,west_edge)
	_pave(b,Plan.WALK.back().x,39.618,43.479,east_edge)
	_pave(b,Plan.WALK[-2].x+Plan.WIDTHS[-2]*.5,east_edge,43.292,103.981,gravel)
	_arrival_verge(b)
	_pave(b,43.495,103.775,112.701,108.22,gravel)
	_pave(b,112.701,3.06,115.879,108.175,gravel)
	_pave(b,-42.994,22.371,-42.632,29.652)
	_pave(b,71.974,-20.704,75.967,-10.993)
	_pave(b,75.967,-14.772,93.279,-11.018)
	_pave(b,84.178,-10.912,93.269,-4.029)
	_pave(b,85.613,-4.005,93.261,2.761)
	_pave(b,93.276,-.041,115.879,2.764)
	# Air between buildings is a usable path, with lanterns every three bays.
	for i in range(8):
		_bollard(b,v(-97.862,0,-33.681+10.793*i))
		_bollard(b,v(120.926,0,8.558+13.719*i))
	for i in 6:
		_bollard(b,v(43.554+12.47*i,0,113.151))
	for i in 3:_bollard(b,v(92.86,0,-29.998+8.927*i))
	for i in range(-9,10):
		if i==0:continue
		_bollard(b,v(i*9.296,0,-42.053))

func _north(b):
	# Water, side paths and low banks extend the axis of the atrium fountain.
	b.box(v(0.,.087,-48.216),v(4.877,.255,12.166),limestone,0,true,.089)
	b.box(v(0.,.227,-48.216),v(4.481,.04,11.789),water)
	for s in [-1,1]:
		_pave(b,s*3.789-1.25,-54.699,s*3.789+1.25,-41.298)
		b.box(v(s*2.295,.264,-48.234),v(.129,.106,12.014),"ivory")
		for i in 6:
			var pt=v(s*2.216,.262,-42.576-2.273*i)
			b.cyl(pt+Y*.226,.047,.454,"bronze",false,14)
			b.cyl(pt+Y*.489,.061,.12,"glow",false,14)
		for k in range(10):
			var p=v(s*(8.213+9.072*k),-.031,-45.016-1.28*cos(k*2.99))
			nursery.tree(b,p,8.94+sin(k*1.7)*1.82,2 if k%2==0 else 0)
			nursery.tree(b,v(p.x+s*3.47,-.033,-54.-sin(k)*2.),10.+cos(k*2.1)*3.62,1 if k%3==0 else 0)
			nursery._foliage(b,"hedge",p+Z*1.793,v(6.811,.854,1.03),0)
			for i in 5:
				var pt=v(s*(4.787+1.816*i+9.07*k),-.034,-42.414)
				nursery._foliage(b,"azalea" if k%2==0 else "snowbell",pt,v(1.274,.751,1.113),k*1.73+i)
		# Rows of raised planters below the chamber cantilevers. All trunks
		# stay clear of the slab undersides and of the ceremonial glazing.
		for k in 8:
			var pos=v(s*(20.443+8.66*k),0,-32.921+.537*sin(k*4.))
			if s<0 and k==1:pos.x-=1.13
			if s<0 and k==0:continue
			if s<0 and k==7:continue
			_bed(b,pos,5.966,2.687,k+2,6.218+1.944*absf(cos(k*2.195)))
			if k>0 and k<6:
				nursery._bench(b,pos+Z*2.617+X*(.815*s),0.)
				_bed(b,pos+Z*6.855,5.886,1.263,k,.0)
		for i in 5:
			var x=s*(28.395+i*9.732)
			_bollard(b,v(x,0,-24.858))
		for i in range(3):
			var p=v(s*(21.324+i*7.372),0,-36.321)
			if s>0 or i>0:nursery._bench(b,p,PI)
		for i in range(2):
			var g=b.group(v(s*(8.327+i*2.734),-.01,-49.756))
			g.cyl(Y*.332,.942,.718,limestone,true,48,.976)
			nursery._foliage(g,"cypress",Y*.603,v(4.923,5.593,4.809),i*3.646)
	_bed(b,v(20.829,0.,-25.576),7.297,2.585,2,5.423)
	_bed(b,v(-30.382,0.,-26.741),2.134,2.514,0,4.531)

func _bed(b,p,width,depth,i,tree=0.,spread=1.):
	var g=b.group(p)
	var edge=.148
	g.box(Y*.225,v(width,.54,depth),limestone,0,true,.092)
	g.box(Y*.173,v(width+.018,.036,depth+.017),"bronze",0,false,.017)
	g.box(Y*.491,v(width+.071,.092,depth+.059),"ivory",0,false,.045)
	g.box(Y*.54,v(width-edge,.036,depth-edge),"#615635",0,false,.016)
	var n=maxi(1,roundi(width/1.076))
	for j in range(n):
		var dx=width*((j+.5)/n-.5)
		var q=v(dx,.543,.06*sin(j*2.368))
		var shrub="jasmine" if (i+j)%4==1 else ("azalea" if (i+j)%5<2 else "snowbell")
		nursery._foliage(g,shrub,q,v(width/n*1.134,.791+.129*cos(i*.416+j*.664),minf(1.637,depth*1.077)),j*.326)
		if depth>1.913:
			for s in [-1.,1.]:nursery._foliage(g,"grass",q+Z*s*depth*.321,v(width/n,.617,depth*.37),i*.271)
	if tree>1.:
		nursery.tree(g,Y*.55,tree,i,spread)
		if i%2==0:g.spot(v(.261,.735,.888),Y*3.761,WARM,3.977,6.639,32.)

func _colonnade(b):
	# A shared water court outside the east seats of the ceremonial hall.
	for s in [-1.,1.]:
		var g=b.group(v(-55.328+s*7.429,0,34.598))
		g.box(Y*.271,v(12.419,.621,3.79),limestone,0,true,.182)
		g.box(Y*.571,v(12.535,.119,3.828),"ivory",0,false,.049)
		g.box(Y*.652,v(12.143,.056,3.467),water)
		for k in range(-2,3):
			var pt=X*(2.416*k)
			if k%2!=0:
				g.cyl(pt+Y*.812,.747,.364,"stone",false,36,.782)
				g.cyl(pt+Y*1.017,.829,.068,"ivory",false,36)
				nursery.tree(g,pt+Y*1.031,4.421+.735*k,1 if s<0 else 2)
				g.spot(pt+v(0,.889,.907),pt+Y*3.647,WARM,5.449,7.693,37.)
			else:
				g.ring(pt+Y*.693,.478,.033,"glow")
				g.ring(pt+Y*.711,.567,.018,"brass")
				g.cyl(pt+Y*.812,.128,.366,"bronze")
				g.cyl(pt+Y*1.019,.123,.047,"glow")
			for j in [-1.,1.]:nursery._foliage(g,"jasmine",pt+v(0,.719,j*1.475),v(1.435,.43,.791),k*.689)
		_bed(b,v(-55.15+s*7.13,0,44.716),8.331,1.923,2 if s<0 else 0,6.713)
		nursery._bench(b,v(-55.39+s*4.323,0,37.591),0.)
		for i in range(4):
			var point=v(-55.+s*(2.448+i*2.672),0,31.539)
			_bollard(b,point)
		_bed(b,v(s*30.479,0,38.244),12.786,1.954,1,5.442)
		nursery._bench(b,v(s*30.477,0.,39.949),0.)
		for j in 3:
			var p=v(s*(19.888+j*9.641),0.,44.231)
			_bed(b,p,3.791,2.694,j+1,5.614+j*.518)
	for j in 3:_bed(b,v(-80.821+7.663*j,0.,44.318),5.272,1.981,j,5.713)

func _grove(b):
	# Eyes in the Sun gallery see this long water rill and the avenue beyond.
	var pond=b.group(v(-82.284,0,18.921))
	pond.box(Y*.158,v(3.351,.434,18.618),"stone",0,true,.078)
	pond.box(Y*.393,v(3.067,.057,18.316),water)
	for k in range(6):
		var a=Z*(-7.71+k*3.075)
		pond.cyl(a+Y*.481,.302,.146,"bronze")
		pond.cyl(a+Y*.579,.266,.073,"glow")
		pond.ring(a+Y*.43,.722,.029,"ivory")
	for i in range(5):
		var z=8.661+5.014*i
		_bed(b,v(-86.697,0,z),3.662,3.186,i+2,7.382+1.468*cos(2.426*i))
		if i%2==1:nursery._bench(b,v(-79.996,0,z),PI*.5)
		_bollard(b,v(-74.334,0,z))
	for i in range(4):
		var z=-10.21-i*6.529
		_bed(b,v(-85.582,0,z),5.171,3.656,i,6.468+1.823*sin(i*1.73))
		_bed(b,v(83.321,0,-17.717-i*5.643),5.131,3.257,i,7.591+sin(i))
	for j in range(3):
		var t=b.group(v(83.576+.516*sin(j),0,-22.812-j*5.53))
		nursery._foliage(t,"cypress",Vector3.ZERO,v(7.981,8.432,7.94),3.96*j)
	for j in 3:
		var x=-82.091+4.946*j
		nursery._bench(b,v(x,0,33.76),PI)

func _tree_walk(b):
	# Repeated paired blocks give the exceptionally long fly-tower walls
	# a nearer, human scale. The paths continue around all four corners.
	for i in range(13):
		var z=7.541+7.523*i
		var q=b.group(v(114.286,0,z),PI*.5)
		_bed(q,Vector3.ZERO,5.217,1.848,i+2,5.781+1.271*sin(i*1.43),.531)
		if i%3==1:nursery._bench(b,v(114.819,0,z-3.689),PI*.5)
	for i in range(9):
		var x=47.977+i*7.554
		_bed(b,v(x,0,106.448),4.91,2.25,i,6.179+2.104*sin(3.695*i),.592)
		if i%2==1:nursery._bench(b,v(x+3.662,0,106.189),0.)
	for i in range(8):
		var z=51.989+i*7.08
		var t=b.group(v(41.044,0,z),-PI*.5)
		_bed(t,Vector3.ZERO,4.116,2.572,i+1,6.618+.398*i,.462)
		if i>0:nursery._bench(t,v(3.49,0,.004),0.)
		nursery.tree(b,v(31.843,0,z+4.911),9.471+sin(i*1.73)*1.621,i%3)
		var near_end=maxf(COURT_EDGE+.11,z+.501)
		var far_end=z+7.151
		nursery._foliage(b,"hedge",v(32.994,0,(near_end+far_end)*.5),v(2.443,1.065,far_end-near_end),0.)
	for i in 16:
		var p=v(-75.431+6.733*i,0,61.728+cos(i*2.727)*2.99)
		nursery.tree(b,p,9.011+.771*sin(i),i+2)
		nursery._foliage(b,"thicket",p+v(1.68,0,12.),v(12.34,9.256+sin(i)*2.661,11.164),1.637*i)
	for k in range(-3,4):
		var x=k*5.789
		_bed(b,v(x,0,56.291),5.219,1.771,k+7,6.222+1.267*cos(k*.937))
	# The estate remains continuous as the entrance lawn opens onto the meadows.
	for i in 8:
		for j in 3:
			var p=v(-84.772+i*14.808+5.*sin(2.138*j),0.,82.76+j*13.66+cos(i*2.11)*4.91)
			nursery.tree(b,p,8.513+2.124*sin(i*.8+j),j+i*3)
			nursery._foliage(b,"grass",p,v(4.02,1.067,3.166),.469*j)

func _registers(b):
	var labels=["Main entrance"]
	for row in Plan.STATIONS:labels.append(row[0])
	for i in Plan.MARKERS.size():
		var spec=Plan.MARKERS[i]
		var g=b.group(v(spec[0],0.,spec[1]),spec[2])
		# A low honed pedestal with a backlit bronze cap. The two cast
		# pointers name actual neighbouring stops on the measured circuit.
		g.box(Y*.069,v(1.476,.191,.374),"bronze",0,true,.058)
		g.box(Y*.601,v(1.392,.946,.285),limestone,0,true,.047)
		g.box(Y*1.139,v(1.431,.18,.308),"bronze",0,true,.042)
		g.box(Y*1.221,v(1.496,.069,.321),"ivory",0,false,.033)
		g.box(v(0,1.047,.139),v(1.313,.033,.033),"goldlight")
		g.letters(v(-.454,1.141,.155),"0%d"%(i+1),.082,.179,"ivory",0.,.119)
		g.letters(v(.136,1.14,.155),"OAM House",.054,.788,"ivory",0.,.242)
		g.letters(v(0,.843,.144),labels[i],.105,1.182,"sign",0.,.142)
		g.box(v(0,.703,.143),v(1.196,.012,.007),"brass")
		for s in [-1,1]:
			var k=posmod(i+spec[3]*s,labels.size())
			var h=.47-.086*s
			g.letters(v(0,h,.145),labels[k],.058,.863,"sign",0.,.104)
			var tip=v(.572*s,h,.151)
			g.beam(tip-X*.101*s,tip,.006,"bronze")
			for hand in [-1.,1.]:g.beam(tip+v(-.037*s,.035*hand,0),tip,.006,"bronze")
		g.light(v(0,1.212,.647),WARM,.919,1.726)

func _boundary(b):
	for spec in [[v(10.25,0,Plan.NORTH),230.79,0.],[v(10.25,0,Plan.SOUTH),230.79,PI],
			[v(Plan.WEST,0,31),180.6,PI*.5],[v(Plan.EAST,0,31),180.6,-PI*.5]]:
		var g=b.group(spec[0],spec[2])
		var length=spec[1]
		g.box(Y*1.117,v(length,2.389,.362),"stone",0,true)
		g.box(Y*2.347,v(length,.159,.614),"ivory")
		g.box(v(0,1.97,.156),v(length,.053,.163),"bronze")
		var n=ceili(length/4.486)
		for j in n:
			var x=length*((j+.5)/n-.5)
			nursery._foliage(g,"hedge",v(x,.012,1.0),v(length/n+.131,1.667,1.769),0.)
			if j%2==0:
				nursery._foliage(g,"thicket",v(x,0.,-3.819),v(13.933,11.75+sin(j*3.16)*2.691,10.067),j*.726)
				nursery._foliage(g,"cypress",v(x+.637,-.021,.851),v(6.61,7.974+sin(j),5.338),2.18*j)
			if j%5==1:
				g.box(v(x,1.233,.026),v(.54,2.622,.579),"ivory",0,false,.077)
				g.box(v(x,2.558,.095),v(.331,.166,.391),"glow")
		g.collider(v(0,1.492,.813),v(length,3.1,1.594))

func _bollard(b,p):
	b.cyl(p+Y*.371,.068,.752,"bronze",false,16)
	b.cyl(p+Y*.808,.077,.153,"glow",false,16)
	b.cyl(p+Y*.905,.082,.041,"brass",false,16)
	b.light(p+Y*.949,WARM,2.252,5.84)

func _roof(b,p,w:float,d:float):
	var g=b.group(p)
	g.box(-Y*.088,Vector3(w,.196,d),"stone")
	g.box(Y*.013,Vector3(w-.341,.02,d-.325),"#aeab9f")
	var edge=Z*(-d*.5+.07)
	g.box(edge+Y*.231,Vector3(w,.507,.177),"stone")
	g.box(edge+Y*.493,Vector3(w+.111,.061,.246),"ivory",0,false,.018)
	g.box(edge+Y*.186+Z*.612,Vector3(w-.414,.353,.981),"#716957")
	g.box(edge+Y*.219+Z*1.126,Vector3(w-.227,.407,.082),"stone")
	for i in floori(w):
		var a=edge+Vector3(i+.5-floori(w)*.5,.367,.672)
		nursery._foliage(g,"grass" if i%3==0 else "snowbell",a,Vector3(1.074,.438+.108*sin(i),1.087),i*2.071)
	for s in [-1,1]:
		g.box(Vector3((w*.5-.044)*s,.123,0),Vector3(.184,.269,d),"stone")
