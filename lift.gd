extends Node3D
const B=preload("res://build.gd")
const D=preload("res://door.gd")
const P=preload("res://plan.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var readout:Label3D
var gates=[]
var cabin
var cabin_gate
var idx:int
var level=1
var at=1
var timer=0.0
var duration=0.0
var phase="idle"
var passenger=false
var display:Label3D
var strips=[]
var code=""
var interior_lamp
var landing_labels=[]
var indicators=[]
var stops=[]
var pointers=[]
var live_level=1
var lanterns=[]
var travel_marker
var floor_letter
var speed=0.0
var pulse=0.
var prompt
# Button centres in metres in the moving cabin's coordinate system. Share the
# dimensions between the visible switches and the two touch planes.
const FIRST_KEY=Vector3(1.595,1.066,.522)
const FIRST_TILE=Vector3(.9405,1.292,3.882)
const KEY_STEP=.222
const TILE_STEP=.627
var backplates=[]
var pointing=-1

func install(parent,index):
	idx=index
	code=["A","B","C","D"][idx]
	parent.add_child(self)
	name="Lift "+code
	var x=P.LIFTS[idx]
	var landing_side=P.lift_side(x)
	position=Vector3(x,0,landing_side*3.231)
	rotation.y=0 if landing_side==1 else PI
	var shaft=B.new()
	add_child(shaft)
	shaft.init(4,4,31)
	for i in 4:
		var gate=D.new().install(self,Vector3(0,P.LEVELS[i],0),0,2.4,2.98,"lift","Level "+P.CODES[i])
		gates.append(gate)
		gate.move(1 if i==1 else 0)
		gate.target=i==1
		var g=shaft.group(Vector3(0,P.LEVELS[i],0))
		var lamp=g.mat("green").duplicate()
		lanterns.append(lamp)
		for k in [-1,1]:
			g.box(Vector3(k*1.824,1.505,.143),Vector3(1.242,3.023,.12),"stone",0,true)
			g.box(Vector3(k*1.197,1.488,-.137),Vector3(.049,2.975,.182),"chrome")
			g.box(Vector3(k*1.171,1.488,-.224),Vector3(.016,2.91,.021),lamp)
		g.box(Vector3(0,3.273,.112),Vector3(4.74,.582,.123),"stone",0,true)
		var header=g.group(Vector3(0,3.124,-.438),PI)
		header.box(Vector3.ZERO,Vector3(2.056,.243,.096),"chrome",0,false,.032)
		header.box(Z*.046,Vector3(2.002,.197,.043),"#203137",0,false,.021)
		for s in [-1,1]:
			header.box(Vector3(s*.837,0,.069),Vector3(.196,.026,.018),lamp,0,false,.009)
		var arrival=_label(header,Z*.075,.099,"",0)
		indicators.append(arrival)
		var f=g.group(Vector3(-1.591,1.391,-.431),PI)
		f.box(Vector3.ZERO,Vector3(.284,.747,.087),"chrome",0,false,.033)
		f.box(Z*.042,Vector3(.236,.683,.032),"#212928",0,false,.012)
		for j in [0,1]:
			var sy=-.051 if j==0 else -.225
			f.box(Y*sy+Z*.071,Vector3(.161,.146,.034),"bronze",0,false,.014)
			for l in [-1,1]:
				f.beam(Vector3(0,sy+.029*(1-2*j),.09),Vector3(.054*l,sy-.023*(1-2*j),.09),.006,lamp)
		landing_labels.append(_label(f,Y*.168+Z*.067,.116,"G",0))
	shaft.finish()
	cabin=B.new()
	add_child(cabin)
	cabin.init(4.071,4.05,3.4)
	cabin.box(Vector3(0,-.094,2.11),Vector3(4.18,.19,4.157),"tile",0,true)
	cabin.box(Vector3(0,3.314,2.11),Vector3(4.18,.171,4.18),"plaster",0,true)
	var centre=cabin.group(Vector3(0,0,2.123))
	centre.box(Y*.006,Vector3(3.469,.009,3.163),"bronze")
	centre.box(Y*.011,Vector3(3.428,.008,3.123),"tile")
	centre.box(Y*3.211,Vector3(3.913,.049,3.779),"chrome")
	centre.box(Y*3.191,Vector3(3.724,.044,3.551),"!fff0d8")
	centre.box(Y*3.151,Vector3(3.543,.121,3.376),"plaster",0,false,.047)
	# Flush cross lights sit in shallow nickel slots. Straight reveals return at the ends.
	for i in range(-3,4):
		var x1=.418*i
		var length=2.594-.252*absf(i)
		centre.box(Vector3(x1,3.086,0),Vector3(.106,.027,length+.087),"bronze",0,false,.011)
		centre.box(Vector3(x1,3.068,0),Vector3(.074,.022,length),"glow",0,false,.009)
	for side in [-1,1]:
		var g=cabin.group(Vector3(side*2.007,0,2.092),-side*PI*.5)
		g.box(Vector3(0,1.643,-.045),Vector3(3.943,3.279,.09),"stone",0,true)
		for k in [-1,1]:
			g.box(Vector3(k*1.639,1.61,.034),Vector3(.299,3.219,.077),"ivory",0,false,.016)
			g.box(Vector3(k*1.483,1.61,.047),Vector3(.026,3.219,.099),"glow")
			g.box(Vector3(k*1.444,1.61,.044),Vector3(.051,3.219,.091),"bronze")
			g.box(Vector3(k*.489,1.984,.002),Vector3(.011,2.047,.012),"bronze")
			g.downlight(Vector3(k*1.036,3.061,.507),.077)
		g.box(Vector3(0,.083,.051),Vector3(3.893,.161,.107),"sign")
		g.box(Vector3(0,.171,.034),Vector3(3.893,.061,.073),"!ffe8bc")
		g.box(Vector3(0,.537,.053),Vector3(3.892,.664,.104),"ivory",0,false,.017)
		g.box(Vector3(0,.902,.04),Vector3(3.894,.036,.098),"chrome")
		for y in [.313,.349,.385]:g.box(Vector3(0,y,.109),Vector3(3.843,.012,.012),"bronze")
		_handrail(g,3.417)
		_floor_rail(g)
		var cnr=cabin.group(Vector3(side*1.825,0,3.806),PI+side*PI*.25)
		cnr.box(Vector3(0,1.613,-.043),Vector3(.594,3.226,.109),"chrome")
		cnr.box(Vector3(0,1.611,.02),Vector3(.498,3.222,.037),"ivory")
		cnr.box(Vector3(0,1.611,.043),Vector3(.053,3.222,.018),"!ffebc4")
		cabin.box(Vector3(side*1.639,1.617,.308),Vector3(.889,3.235,.149),"stone",0,true)
		cabin.box(Vector3(side*1.238,1.518,.403),Vector3(.119,3.028,.069),"chrome")
		cabin.box(Vector3(side*1.329,1.519,.401),Vector3(.036,3.027,.066),"!fff1da")
	cabin.box(Vector3(0,3.118,.322),Vector3(2.4,.292,.149),"ivory",0,true)
	cabin.box(Vector3(0,3.012,.40),Vector3(2.59,.064,.114),"chrome")
	var rear=cabin.group(Vector3(0,0,4.027),PI)
	rear.box(Y*1.617-Z*.044,Vector3(4.025,3.237,.098),"stone",0,true)
	rear.box(Y*1.979+Z*.037,Vector3(2.876,2.021,.089),"chrome",0,false,.037)
	rear.box(Y*1.979+Z*.088,Vector3(2.795,1.941,.046),"sign",0,false,.018)
	rear.box(Y*1.979+Z*.114,Vector3(2.744,1.891,.018),"#1c3036",0,false,.008)
	rear.box(Y*.109+Z*.042,Vector3(3.697,.216,.093),"bronze")
	rear.box(Y*.238+Z*.035,Vector3(3.628,.047,.084),"glow")
	for i in 6:rear.box(Y*(.347+i*.082)+Z*.028,Vector3(3.757,.055,.072),"plaster")
	rear.letters(Vector3(-1.029,2.618,.126),"Lift  "+code,.086,.441,"goldlight")
	floor_letter=_label(rear,Vector3(0,2.316,.132),.445,"G",0)
	readout=_label(rear,Vector3(0,1.824,.133),.119,P.NAMES[1],0)
	readout.modulate=Color("d3e7e8")
	_handrail(rear,3.092)
	rear.box(Vector3(0,1.518,.134),Vector3(1.881,.012,.018),"bronze")
	travel_marker=MeshInstance3D.new()
	travel_marker.mesh=SphereMesh.new()
	travel_marker.mesh.radius=.049
	travel_marker.mesh.height=.098
	travel_marker.material_override=rear.mat("!8dddf5")
	rear.add_child(travel_marker)
	travel_marker.position=Vector3(-.313,1.518,.138)
	for i in 4:
		var u=TILE_STEP*i-FIRST_TILE.x
		rear.ball(Vector3(u,1.518,.137),Vector3(.046,.046,.046),"glow")
		var tile=rear.mat("#354b51").duplicate()
		tile.emission_enabled=true
		tile.emission=Color("5597a1")
		backplates.append(tile)
		rear.box(Vector3(u,FIRST_TILE.y,.134),Vector3(.554,.24,.016),tile,0,false,.008)
		var lab=_label(rear,Vector3(u,FIRST_TILE.y,.148),.098,P.CODES[i],0)
		lab.modulate=Color("fff4e2")
	prompt=_label(rear,Vector3(.788,2.633,.142),.057,"E     SELECT LEVEL",0)
	prompt.modulate=Color("cae7ea")
	interior_lamp=cabin.light(Vector3(0,2.821,2.),Color(1,.938,.846),2.124,5.67)
	for s in [-1,1]:
		cabin.spot(Vector3(s*1.34,3.051,2.013),Vector3(s*1.883,1.795,2.012),Color(1,.96,.889),.954,2.903,51)
	# Banks of buttons light up with the destination.
	cabin.box(Vector3(1.595,1.583,.431),Vector3(.387,1.488,.084),"chrome",0,false,.025)
	cabin.box(Vector3(1.595,1.586,.473),Vector3(.348,1.438,.027),"#263a43",0,false,.009)
	display=_label(cabin,Vector3(1.595,2.056,.499),.154,"G",0)
	cabin.letters(Vector3(-1.60,1.817,.384),"Lift",.065,.321)
	cabin.letters(Vector3(-1.60,1.491,.384),code,.261,.322)
	for j in 4:
		var y=FIRST_KEY.y+KEY_STEP*j
		cabin.box(Vector3(FIRST_KEY.x,y,.490),Vector3(.304,.178,.012),backplates[j],0,false,.006)
		_label(cabin,Vector3(1.532,y,.50),.067,P.CODES[j],0)
		var m=cabin.mat("cyan").duplicate()
		m.emission_energy_multiplier=2.66 if j==level else .066
		cabin.box(Vector3(1.657,y,.497),Vector3(.119,.096,.028),"bronze",0,false,.013)
		cabin.box(Vector3(1.657,y,.519),Vector3(.093,.034,.021),m,0,false,.009)
		strips.append(m)
	cabin.finish()
	cabin.anchor_materials()
	cabin_gate=D.new().install(cabin,Vector3(0,0,.187),0,2.4,2.98,"lift","Cabin")
	cabin_gate.move(1.0)
	_refresh()
	return self

# Brass and opal route rulers in the two stone cheeks. The polished
# index travels between etched landing names at the cabin's actual height.
func _floor_rail(g):
	var panel=g.group(Vector3(0,1.982,.037))
	panel.box(Vector3.ZERO,Vector3(2.243,1.746,.058),"bronze",0,false,.028)
	panel.box(Z*.029,Vector3(2.214,1.718,.034),"ivory",0,false,.017)
	panel.box(Vector3(-.846,0,.046),Vector3(.047,1.372,.022),"bronze")
	panel.box(Vector3(-.846,0,.059),Vector3(.017,1.239,.011),"goldlight")
	for i in 4:
		var y=.39*(i-1.5)
		var q=panel.group(Y*y)
		var glow=g.mat("brass").duplicate()
		glow.emission_enabled=true
		glow.emission=Color("ffd9a1")
		stops.append(glow)
		q.box(Vector3(-.846,0,.067),Vector3(.106,.052,.018),glow,0,false,.008)
		q.letters(Vector3(-.563,0,.048),P.CODES[i],.14,.236,"sign")
		q.letters(Vector3(.276,0,.048),P.NAMES[i],.073,1.221,"sign",0.,.083)
		if i!=3:q.box(Vector3(.118,.195,.048),Vector3(1.621,.01,.012),"brass")
	# An actual moving metal shoe, visible in profile and reflected in the glass.
	var shoe=B.new()
	panel.add_child(shoe)
	shoe.init(.18,.04,.178)
	shoe.position=Vector3(-.847,0,.09)
	shoe.box(Vector3.ZERO,Vector3(.17,.163,.039),"bronze",0,false,.019)
	shoe.box(Z*.017,Vector3(.137,.129,.023),"brass",0,false,.011)
	shoe.box(Z*.029,Vector3(.112,.041,.008),"glow",0,false,.004)
	shoe.finish()
	pointers.append(shoe)

func progress():
	var y=cabin.position.y
	for i in range(1,4):
		if y<=P.LEVELS[i]:
			return i-1+clampf(inverse_lerp(P.LEVELS[i-1],P.LEVELS[i],y),0.,1.)
	return 3.

func direction():
	return "Up" if at>level else "Down"

func travel_hint():
	if phase=="close":return "Closing   ·   To "+P.CODES[at]+"   "+P.NAMES[at]
	if phase=="open":return "Arrived   ·   "+P.CODES[level]+"   "+P.NAMES[level]
	return direction()+" to "+P.CODES[at]+"   ·   "+P.NAMES[at]

func _handrail(g,w):
	for k in [-1,1]:
		g.beam(Vector3(k*(w*.5-.082),.958,.006),Vector3(k*(w*.5-.082),.958,.183),.024,"chrome")
		g.ball(Vector3(k*(w*.5),.958,.183),Vector3(.072,.072,.072),"chrome")
	g.beam(Vector3(-w*.5,.958,.183),Vector3(w*.5,.958,.183),.036,"chrome")

func _refresh():
	var k=0
	for i in 4:
		if absf(P.LEVELS[i]-cabin.position.y)<absf(P.LEVELS[k]-cabin.position.y):k=i
		var here=i==level and phase in ["idle","open"]
		var approaching=i==at and not here
		var col=Color("63f8c5") if here else (Color("ffbc59") if approaching else Color("e6e0ce"))
		lanterns[i].albedo_color=col
		lanterns[i].emission=col
		lanterns[i].emission_energy_multiplier=2.167 if here else (1.82+.64*sin(pulse*5.4) if approaching else .18)
		strips[i].emission_energy_multiplier=2.62 if at==i else (1.8 if pointing==i else .12)
		backplates[i].emission_energy_multiplier=.89 if pointing==i else (.34 if at==i else .008)
	display.text=P.CODES[k]
	floor_letter.text=P.CODES[k]
	for l in landing_labels:l.text=P.CODES[k]
	var pos=progress()
	live_level=k
	for i in 4:
		var header=indicators[i]
		var symbol=P.CODES[k]
		if phase=="idle" or phase=="open":
			header.text="HERE    /    "+symbol if i==level else "CAR AT    "+symbol
			header.modulate=Color("9ef1d4") if i==level else Color("f8ead1")
		else:
			header.text=symbol+"    /    "+direction().to_upper()+" TO "+P.CODES[at]
			header.modulate=Color("ffd294") if i==at else Color("fff3dc")
		for j in [i,i+4]:
			stops[j].emission_energy_multiplier=1.53*(1.-smoothstep(.0,.78,absf(pos-i)))+(.574 if at==i and at!=level else .012)
	for shoe in pointers:shoe.position.y=.39*(pos-1.5)
	travel_marker.position.x=.627*(pos-1.5)
	readout.text=P.NAMES[at] if phase in ["open","idle"] else "To "+P.CODES[at]+"   /   "+P.NAMES[at]
	prompt.text={"idle":"E     SELECT LEVEL","open":"ARRIVED","close":"DOORS CLOSING","ride":"ASCENDING" if at>level else "DESCENDING"}[phase]

func _label(g,p,height,txt,yaw):
	var t=Label3D.new()
	t.position=p
	t.rotation.y=yaw
	t.font=B.sign_face(.017,472)
	t.font_size=91
	t.double_sided=false
	t.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	t.pixel_size=height/63.0
	t.outline_size=0
	t.text=txt
	g.add_child(t)
	return t

func level_at(eye:Camera3D)->int:
	if phase!="idle":return -1
	var start=cabin.to_local(eye.global_position)
	var ray=cabin.global_basis.inverse()*-eye.global_basis.z
	if absf(ray.z)<.01:return -1
	var rear=ray.z>0.
	var origin=FIRST_TILE if rear else FIRST_KEY
	var t=(origin.z-start.z)/ray.z
	if t<.02 or t>4.6:return -1
	var offset=start+ray*t-origin
	var button=roundi(-offset.x/TILE_STEP if rear else offset.y/KEY_STEP)
	if button<0 or button>3:return -1
	if rear:
		if absf(offset.x+button*TILE_STEP)>.29 or offset.y<-.145 or offset.y>.265:return -1
	elif absf(offset.y-button*KEY_STEP)>.106 or absf(offset.x)>.174:return -1
	return button

func highlight(button:int):
	if pointing==button:return
	pointing=button
	_refresh()

func inside(p:Vector3):
	var q=cabin.to_local(p)
	return absf(q.x)<2.09 and q.z>.191 and q.z<4.228 and q.y>-.4 and q.y<3.25

func near(p:Vector3):
	var q=to_local(p)
	return absf(q.x)<2.07 and q.z> -2.66 and q.z<.44 and absf(q.y-P.LEVELS[P.near_level(p.y)])<1.53

func request(to:int,ride:bool):
	if phase!="idle" or to==level:return false
	at=to
	timer=0
	duration=1.789+absf(P.LEVELS[level]-P.LEVELS[at])*.193
	phase="close"
	pointing=-1
	passenger=ride
	return true

func tick(dt,player):
	var before=cabin.position.y
	var prev=phase
	if pointing!=-1 and not inside(player.position):highlight(-1)
	if phase=="close":
		var q=cabin.to_local(player.position)
		if absf(q.x)<1.56 and absf(q.z)<.78 and absf(q.y)<2:
			phase="open"
			at=level
			passenger=false
		else:
			gates[level].target=false
			if gates[level].amount<=.001:
				phase="ride"
				passenger=inside(player.position)
				timer=0.0
	elif phase=="ride":
		timer+=dt
		var t=clampf(timer/duration,0,1)
		var dy=lerpf(P.LEVELS[level],P.LEVELS[at],smoothstep(0.0,1.0,t))
		cabin.position.y=dy
		if passenger:
			player.position.y+=dy-before
			var q=cabin.to_local(player.position)
			q.z=clampf(q.z,.632,3.61)
			q.x=clampf(q.x,-1.598,1.598)
			player.position=cabin.to_global(q)
		if t>=1:
			phase="open"
			level=at
			passenger=false
	elif phase=="open":
		gates[level].target=true
		if gates[level].amount>=.999:phase="idle"
	for door in gates:door.update(dt,player.position,true)
	if cabin_gate.amount!=gates[level].amount:
		cabin_gate.move(gates[level].amount)
	pulse+=dt
	if phase!="idle" or prev!="idle":_refresh()
	speed=(cabin.position.y-before)/dt
	return phase=="open" and prev=="ride"
