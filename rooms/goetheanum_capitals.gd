extends RefCounted
## Goetheanum I. One fifth of a carved drum, repeated about its own axis.
## The profiles follow plates 32–44 of GA 288 and the seven historical plinths.
const DRUMS=preload("res://art/goetheanum_drums.res")
const Surface=preload("res://rooms/goetheanum_surface.gd")
const STEP=TAU/5.
const N=40
const NAMES=["Saturn","Sun","Moon","Mars","Mercury","Jupiter","Venus"]
const WOODS=["Hornbeam","Ash","Cherry","Oak","Elm","Maple","Birch"]
static var cache:Dictionary={}
static var finishes:Dictionary={}

static func _tinted(b,id):
	var material:Material=b.mat(id)
	if not material is StandardMaterial3D:return material
	var key=material.get_instance_id()
	if not finishes.has(key):
		var m=material.duplicate()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		finishes[key]=m
	return finishes[key]

static func _polar(u:float,y:float,r:float) -> Vector3:
	var a=u*.5*STEP
	return Vector3(r*sin(a),y,r*cos(a))

static func _drum(surface,sections:Array):
	# Each section gives elevation, radius, darkening of the cut, degree of faceting.
	for i in sections.size():
		var row=sections[i]
		for j in N+1:
			var u=2.*j/N-1.
			var r:float=row[1]*lerpf(1.,cos(STEP*.25)/cos((absf(u)-.5)*.5*STEP),row[3])
			var k=surface.vertex(_polar(u,row[0],r),row[2])
			if i and j:surface.band(k,N+1)

static func _block(surface):
	_drum(surface,[[0,.0001,.54,0],[0,.95,.74,1],[.017,1.21,.95,1],[.025,1.227,1,1],[.226,1.227,1,1],[.239,1.205,.962,1]])
	_drum(surface,[[.785,1.064,.77,1],[.83,1.145,.9,1],[.843,1.164,1,1],[.988,1.164,1,1],[1,1.143,.9,1],[1,.0001,.7,1]])

static func _plinth(surface):
	_drum(surface,[[0,.0001,.42,1],[0,1.25,.64,1],[.024,1.286,.96,1],[.285,1.286,1,1],[.31,1.25,.9,1],[.36,1.06,.72,1]])
	_drum(surface,[[.88,1.00,.84,1],[.957,1.045,.9,1],[.976,1.034,.98,1],[1,.954,.94,1],[1,.0001,.69,1]])

# For the column drums the grain is cut on the circumference. Evaluate each
# stroke in the plane of an unrolled fifth of the column, then wrap that
# surface on the five-sided core. Only one continuous skin is visible.
const M=42
const STRIDE=N+1
const SAMPLE_COUNT=STRIDE*(M+1)
const UNIT=2.3

static func _rib(strokes,points:Array,mirror=false):
	var control=[]
	for a in points:
		var p:float=a[0]*.5*STEP*(-1. if mirror else 1.)
		control.append(Vector4(p,a[1]*UNIT,a[2],a[3] if a.size()==4 else 1.049))
	strokes.append(Surface.curve(control,5))

static func _both(strokes,control):
	_rib(strokes,control)
	_rib(strokes,control,true)

static func _chisel(heights,creases,stroke,y0:float,y1:float):
	var r=PackedFloat32Array()
	r.resize(SAMPLE_COUNT)
	r.fill(2.)
	var h=PackedFloat32Array()
	h.resize(SAMPLE_COUNT)
	var dx:float=STEP/N
	var dy:float=(y1-y0)*UNIT/M
	var offset:float=y0*UNIT
	for k in range(1,stroke.size()):
		var p:Vector4=stroke[k-1]
		var q:Vector4=stroke[k]
		var a:=Vector2(p.x,p.y)
		var b:=Vector2(q.x,q.y)
		var d:=b-a
		var length:=d.length_squared()
		if length<.00000001:continue
		var pad:=maxf(p.z,q.z)*1.95
		var l:=maxi(0,floori((minf(p.x,q.x)+.5*STEP-pad)/dx))
		var end:=mini(N,ceili((maxf(p.x,q.x)+.5*STEP+pad)/dx))
		var low:=maxi(0,floori((minf(p.y,q.y)-offset-pad)/dy))
		var high:=mini(M,ceili((maxf(p.y,q.y)-offset+pad)/dy))
		for i in range(low,high+1):
			var ya:=i*dy+offset-p.y
			for j in range(l,end+1):
				var index:=i*STRIDE+j
				var point:=Vector2(j*dx-.5*STEP-p.x,ya)
				var t:=clampf(d.dot(point)/length,0.,1.)
				var w:=maxf(.009,lerpf(p.z,q.z,t))
				var dist:float=(point-t*d).length()/(w*1.67)
				if dist>=r[index]:continue
				r[index]=dist
				h[index]=maxf(.029,w*1.535+.062+(lerpf(p.w,q.w,t)-1.049)*.669)
	for k in SAMPLE_COUNT:
		var u:float=r[k]
		if u>=1.2:continue
		var ridge:=maxf(0.,1.-u)
		var shoulder:=maxf(0.,1.-u*u)
		var groove:=exp(-54.*(u-.928)*(u-.928))
		heights[k]+=h[k]*(.474*ridge+.566*shoulder*sqrt(shoulder)-.123*groove)
		creases[k]+=groove*minf(1.,h[k]*4.827)

static func _hone(data:PackedFloat32Array):
	# Ease ridges across a single sample. Keep the vertical join of each
	# wedge periodic so that even a foot seen close up reads as one cut.
	for i in M+1:
		var k:=i*STRIDE
		data[k]=.5*(data[k]+data[k+N])
		data[k+N]=data[k]
	for sweep in 3:
		var input:=data.duplicate()
		for i in range(1,M):
			for j in STRIDE:
				var k:=i*STRIDE+j
				var prev:=k-1 if j>0 else k+N-1
				var next:=k+1 if j<N else k-N+1
				data[k]=input[k]*.388+.153*(input[k+STRIDE]+input[k-STRIDE]+input[prev]+input[next])

static func _carve(surface,id:int,foot:bool,strokes:Array):
	var heights:=PackedFloat32Array()
	var creases:=PackedFloat32Array()
	heights.resize(SAMPLE_COUNT)
	creases.resize(SAMPLE_COUNT)
	var y0:=.36 if foot else .239
	var y1:=.88 if foot else .785
	for stroke in strokes:_chisel(heights,creases,stroke,y0,y1)
	_hone(heights)
	_hone(creases)
	for i in M+1:
		var t:=float(i)/M
		var start:=i*STRIDE
		var y:=lerpf(y0,y1,t)
		var edge:=maxf(smoothstep(.81,1.,t),smoothstep(.815,1.,1.-t))
		for j in STRIDE:
			var k:=start+j
			var u:=2.*j/N-1.
			var o:=pow(maxf(0.,1.-u*u*1.04-pow((t-.492)/.474,2.)),.653)
			var face:=cos(STEP*.25)/cos((absf(u)-.5)*STEP*.5)
			var outer:=lerpf(1.06,1.,t) if foot else lerpf(1.205,1.064,t)
			var radius:=lerpf(.984,.944,t) if foot else lerpf(.951,.918,t)
			var shade:=.893-.044*cos(u*PI*2.)
			if foot:
				radius+=.024*cos(PI*u)*sin(PI*t)
			else:
				match id:
					0:
						radius+=.306*o
						shade+=.131*o
					1,2:
						radius+=.075*(1.+cos(PI*u))*sin(PI*t)
					5:
						radius+=.172*o
					6:
						radius+=.129-.267*o
						shade+=.044-.209*o
					_:
						radius+=.021*cos(PI*u*2.)*sin(PI*t)
			var cut:=.389*tanh(heights[k]/.361)
			if not foot and id==1:
				# The second capital has two deeply cut channels around
				# a single raised W, broad at the shoulders.
				var a:=absf(u)
				var line:=.274+(.217*(.399-a)/.399 if a<.399 else .486*(a-.399)/.601)
				cut=cut*.434+.219*_plane(t-line,.164)
				cut-=.211*_plane(t-line-.192,.121)+.17*_plane(t-line+.169,.122)
			elif not foot and id==2:
				# A short central tine projects from the lower return.
				var branch:=smoothstep(.088,.327,t)*(1.-smoothstep(.46,.591,t))
				cut+=branch*(.195*_plane(u,.156)-.084*_plane(absf(u)-.24,.109))
			elif id>=7:cut=_east_cut(u,t,id-7)
			var a:=clampf(shade+.185*tanh(cut*6.1)-.113*creases[k],.664,1.031)
			var r:=lerpf(radius+cut,outer*face,edge)
			var idx=surface.vertex(_polar(u,y,r),lerpf(a,.852,edge))
			if i and j:surface.band(idx,STRIDE)

static func _audience(s,i):
	match i:
		0:
			_both(s,[[.016,.764,.009,1.02],[.412,.744,.046,1.075],[.69,.679,.046,1.05],[.885,.554,.018,.962]])
		1:
			_both(s,[[0,.276,.041,1.035],[.205,.317,.128,1.073],[.539,.416,.19,1.013],[.504,.601,.103,1.071],[.323,.696,.082,1.07],[.13,.602,.023,1.137]])
			_rib(s,[[0,.817,.062,1.04],[0,.712,.112,1.049],[0,.612,.098,1.07],[0,.558,.025,1.117]])
		2:
			_both(s,[[.031,.30,.041,1.026],[.642,.34,.124,1.052],[.504,.496,.14,1.077],[.642,.65,.103,1.071],[.43,.75,.065,1.046],[.131,.769,.033,1.081]])
			_both(s,[[.756,.612,.088,1.055],[.538,.549,.067,1.117],[.256,.619,.079,1.104],[.187,.538,.043,1.103]])
			_rib(s,[[0,.804,.07],[0,.634,.116],[0,.483,.145],[0,.434,.05]])
		3:
			_rib(s,[[-1.01,.729,.111],[-.688,.664,.131],[-.653,.434,.127],[-.464,.337,.118],[0,.31,.136],[.464,.337,.118],[.653,.434,.127],[.688,.664,.131],[1.01,.729,.111]])
			_both(s,[[.554,.788,.055],[.246,.698,.103],[.209,.522,.079],[.396,.48,.042]])
			_rib(s,[[0,.724,.072],[0,.582,.162],[0,.467,.137],[0,.406,.031]])
		4:
			_rib(s,[[-1.,.755,.052],[-.665,.781,.088],[-.389,.77,.107],[0,.732,.102],[.389,.77,.107],[.665,.781,.088],[1.,.755,.052]])
			_rib(s,[[-.514,.261,.074],[-.511,.392,.084],[-.147,.474,.084,1.148],[.39,.54,.099,1.113],[.52,.654,.07],[.44,.702,.039]])
			_rib(s,[[.533,.27,.045],[.124,.388,.102],[-.346,.524,.083],[-.409,.626,.08],[-.223,.668,.055]])
			_rib(s,[[0,.721,.092],[.01,.61,.113],[.058,.487,.063],[.064,.274,.032]])
		5:
			_rib(s,[[-.871,.748,.042],[-.808,.564,.146],[-.48,.39,.096],[0,.292,.078],[.48,.39,.096],[.808,.564,.146],[.871,.748,.042]])
			_both(s,[[.789,.619,.036],[.657,.756,.141],[.519,.566,.081],[.25,.60,.096],[0,.605,.034]])
		6:
			_rib(s,[[-1.,.669,.12],[-.867,.631,.124],[-.715,.467,.117],[-.578,.376,.108],[-.306,.301,.102],[0,.293,.093],[.306,.301,.102],[.578,.376,.108],[.715,.467,.117],[.867,.631,.124],[1.,.669,.12]])
			_both(s,[[0,.814,.048],[.241,.721,.099],[.591,.743,.107],[.769,.676,.052]])
			_rib(s,[[0,.768,.084],[0,.65,.121],[0,.555,.082],[0,.533,.007]])

static func _base(s,i):
	match i:
		0:
			_rib(s,[[-.91,.686,.02],[-.506,.664,.108],[0,.592,.251,1.101],[.506,.664,.108],[.91,.686,.02]])
		1:
			_rib(s,[[-.705,.873,.07],[-.616,.639,.17],[0,.518,.13,1.11],[.616,.639,.17],[.705,.873,.07]])
			_rib(s,[[0,.948,.037],[0,.806,.171],[0,.624,.095,1.126]])
		2:
			_rib(s,[[-.82,.931,.103],[-.51,.714,.115],[0,.617,.098],[.51,.714,.115],[.82,.931,.103]])
			_rib(s,[[-.82,.521,.017],[-.412,.451,.113],[0,.406,.137],[.412,.451,.113],[.82,.521,.017]])
		3:
			_rib(s,[[-1.,.484,.089],[-.512,.422,.091],[0,.611,.102],[.512,.422,.091],[1.,.484,.089]])
			_rib(s,[[-.406,.94,.091],[-.388,.799,.131],[0,.717,.117],[.388,.799,.131],[.406,.94,.091]])
		4:
			_rib(s,[[-.927,.904,.072],[-.826,.681,.13],[-.574,.514,.107],[0,.404,.083],[.574,.514,.107],[.826,.681,.13],[.927,.904,.072]])
			_rib(s,[[0,.955,.063],[0,.812,.123],[0,.609,.126],[0,.54,.027]])
		5:
			_both(s,[[.885,.965,.042],[.726,.781,.143],[.589,.619,.185],[.53,.497,.092,1.131]])
			_rib(s,[[0,.928,.204],[.003,.792,.164],[.003,.733,.028]])
		6:
			_rib(s,[[-1.,.331,.049],[-.713,.41,.073],[0,.553,.161],[.713,.41,.073],[1.,.331,.049]])

static func _plane(d,w):
	return clampf(1.-(absf(d)/w-.31)*1.452,0.,1.)

static func _east_cut(u,t,i):
	# From the stage opening eastwards. Broad planes cut in a single mass
	# between the plain abacus and the foot of the capital.
	var x=absf(u)
	var bloom=sin(t*PI)
	match i:
		0:
			# Deep paired chevron
			var v=.161+.478*x
			return .248*_plane(t-v,.169)+.192*_plane(t-v-.332,.179)-.153*_plane(t-v-.167,.119)
		1:
			# Two rising prongs
			var v=.153+.522*t
			return (.178+.106*t)*_plane(x-v,.298)+.132*_plane(t-.255-.232*x,.208)-.141*_plane(u,.256)*bloom
		2:
			# Broad, sharply incised V
			var v=.184+.753*x
			return .195*_plane(t-v+.184,.248)-.209*_plane(t-v-.081,.141)+.091*_plane(t-v-.347,.129)
		3:
			var v=Vector2(x/.572,maxf(0.,t-.362)/.408).length()
			return .282*_plane(v-.997,.414)*smoothstep(.083,.286,t)-.124*_plane(v,.514)
		4:
			# Rectangular raised mass with bevelled lower sides
			var d=maxf((x-.463)*1.27,absf(t-.502)*1.61-.417)
			return .297*clampf(.62-3.516*d,0.,1.)-.069*_plane(d-.16,.082)
		_:
			# Superposed forks culminating at the back of the stage
			var v=.243+.291*x
			return .171*_plane(t-v,.179)+.211*_plane(t-v-.307,.142)+.167*_plane(u,.19)*(1.-smoothstep(.486,.67,t))-.119*_plane(t-v-.18,.107)

static func _piece(kind:String,index:int) -> Mesh:
	var key=kind+str(index)
	if cache.has(key):return cache[key]
	var s=Surface.new()
	var strokes=[]
	match kind:
		"foot":
			_plinth(s)
			_base(strokes,index)
		"east":
			_block(s)
		_:
			_block(s)
			_audience(strokes,index)
	_carve(s,7+index if kind=="east" else index,kind=="foot",strokes)
	cache[key]=s.mesh()
	return cache[key]

static func apply(b,p:Vector3,scale:Vector3,yaw:float,index:int,kind:String,material):
	var mesh=_piece("head",index) if kind=="modern" else DRUMS.get_meta(kind+str(index))
	var finish=_tinted(b,material)
	var transform=Basis(Vector3.UP,yaw).scaled_local(scale)
	for side in 5:
		b._place(mesh,finish,transform*Basis(Vector3.UP,side*STEP),p)

## The two contemporary, metal-edged versions for the OAM halls.
static func modern(b,p:Vector3,radius:float,height:float,last:bool=false,yaw:float=0.,stone="stone",metal="brass"):
	var g=b.group(p,yaw)
	var shape=Vector3(radius*1.456,height*.881,radius*1.025)
	apply(g,Vector3.UP*height*.058,shape,0.,6 if last else 0,"modern",stone)
	for row in [[.022,.044,1.035,stone],[.061,.038,1.18,metal],[.95,.044,1.22,metal],[.987,.026,1.29,stone]]:
		var axis=Vector3(shape.x*row[2],height*row[1],shape.z*row[2])
		g._place(b._tube(20,1.),row[3],Basis.from_scale(axis),Vector3.UP*height*row[0])
