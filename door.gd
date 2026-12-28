extends Node3D
## Paired pocket doors. The collision shapes travel with their panels.
const Build=preload("res://build.gd")
const Arch=preload("res://rooms/arch_glass.gd")
var satin_glass:ShaderMaterial
var privacy:float=0.0
var mode=""
var title=""
var access=false
var locked=false
var manual=false
var amount=0.0
var target=false
var width=3.6
var height=3.35
var wings=[]
# Saturated signal lenses remain legible at the house's warm exposure.
const GRANTED=Color("09eb2a")
const RESTRICTED=Color("ff0810")
var status:StandardMaterial3D
var finish_closing=false
var open_age=0.0
var crossed=false
var parked=false
var reader:Label3D
var area=""
var sound_open=false
var rank=0

func install(parent:Node3D,origin:Vector3,yaw:float,wide:float,tall:float,kind:String,room_name:String,restricted=false,arched=false):
	parent.add_child(self)
	name="Door "+room_name
	transform=Transform3D(Basis(Vector3.UP,yaw),origin)
	mode=kind
	width=wide
	height=tall
	title=room_name
	access=restricted
	locked=restricted and mode in ["lock","checkpoint","hidden"]
	manual=kind in ["manual","lock","checkpoint","hidden"]
	var opaque=(manual and kind!="checkpoint") or kind=="lift"
	if arched and manual:
		satin_glass=Arch.finish()
		privacy=.35 if mode=="lock" else .0
		satin_glass.set_shader_parameter("privacy",privacy)
	for side in [-1,1]:
		var g=Build.new()
		add_child(g)
		g.init(wide*.5,.1,tall)
		if mode=="hidden":
			_secret(g,side,width*.5,tall)
			g.finish()
			g.anchor_materials()
			wings.append(g)
			continue
		if satin_glass:
			Arch.leaf(g,side,width,tall,satin_glass)
			g.finish()
			wings.append(g)
			continue
		if kind=="checkpoint":
			_checkpoint_leaf(g,side)
			g.finish()
			wings.append(g)
			continue
		var hw=width*.5
		var cladding="plaster" if kind!="lift" else "chrome"
		if opaque:
			g.box(Vector3(0,tall*.5,0),Vector3(hw-.017,tall-.015,.078),cladding,0,true,.015)
		else:
			var pane=preload("res://rooms/handrail.gd").glass(g,Color(.806,.927,.949,.175) if kind!="sensor" else Color(.629,.779,.805,.301))
			g.quad(Vector3(0,tall*.5,0),hw-.021,tall-.015,pane)
			g.collider(Vector3(0,tall*.5,0),Vector3(hw-.017,tall-.015,.06))
		for x in [-1,1]:
			g.box(Vector3(x*(hw*.5-.018),tall*.5,0),Vector3(.036,tall,.093),"chrome")
		for y in [.074,tall-.044]:
			g.box(Vector3(0,y,0),Vector3(hw,.085,.093),"bronze")
		if opaque:
			if kind!="lift":
				for i in 6: g.box(Vector3(0,.284+i*.055,0),Vector3(hw-.083,.023,.094),"stone")
				g.box(Vector3(side*(hw*.5-.175),tall*.5,0),Vector3(.033,tall-.168,.092),"chrome")
				g.box(Vector3(side*(hw*.5-.222),tall*.5,0),Vector3(.019,tall-.168,.089),"glow")
			else:
				g.box(Vector3(-side*(hw*.5-.071),tall*.5,0),Vector3(.025,tall-.137,.095),"bronze")
		else:
			var satin=preload("res://rooms/handrail.gd").glass(g,Color(.939,.931,.865,.449))
			g.quad(Vector3(0,1.206,.003),hw-.056,.172,satin)
			for y in [1.077,1.336]:g.box(Vector3(0,y,0),Vector3(hw-.039,.013,.026),"chrome")
			g.box(Vector3(0,.184,0),Vector3(hw-.042,.143,.057),"chrome")
			var rail=-side*(hw*.5-.061)
			g.box(Vector3(rail,tall*.5,0),Vector3(.048,tall-.133,.094),"bronze")
			if kind in ["gate","sensor"]:
				for edge in [-1,1]:
					g.box(Vector3(side*edge*(hw*.5-.137),tall*.5,0),Vector3(.061,tall-.203,.072),"chrome")
				g.box(Vector3(0,.413,0),Vector3(hw-.251,.319,.038),"plaster")
				g.box(Vector3(0,.582,0),Vector3(hw-.251,.033,.073),"bronze")
				g.box(Vector3(0,tall-.173,0),Vector3(hw-.237,.212,.063),"ivory")
				g.box(Vector3(rail,tall*.5,0),Vector3(.013,tall-.283,.099),"glow")
		if mode in ["manual","lock"]:
			var a=-side*(hw*.5-.172)
			for z in [-1,1]:
				for y in [.879,1.468]:g.beam(Vector3(a,y,0),Vector3(a,y,z*.138),.024,"chrome")
				g.beam(Vector3(a,.843,z*.138),Vector3(a,1.508,z*.138),.025,"chrome")
		g.finish()
		g.anchor_materials()
		wings.append(g)
	var frame=Build.new()
	add_child(frame)
	frame.init(wide,.15,tall)
	status=frame.mat("red" if locked else "green").duplicate()
	status.albedo_color=RESTRICTED if locked else GRANTED
	status.emission=status.albedo_color
	status.emission_energy_multiplier=1.12
	if kind in ["manual","lock","gate"]:
		var x=width/2+(.497 if arched else .228)
		for side in [-1,1]:
			frame.box(Vector3(side*x,1.268,-side*.092),Vector3(.152,.316,.127),"bronze",0,false,.018)
			frame.box(Vector3(side*x,1.268,-side*.154),Vector3(.218,.39,.064),"chrome",0,false,.025)
			frame.box(Vector3(side*x,1.27,-side*.189),Vector3(.183,.348,.016),"ink",0,false,.007)
			frame.box(Vector3(side*x,1.391,-side*.203),Vector3(.137,.014,.011),status)
			for k in 3:
				frame.box(Vector3(side*x,1.201+k*.035,-side*.206),Vector3(.058+.021*k,.006,.009),"ivory")
			if manual: frame.box(Vector3(side*x,1.312,-side*.203),Vector3(.061,.048,.008),"chrome")
	if kind in ["sensor","gate"]:
		frame.box(Vector3(0,tall-.064,0),Vector3(wide-.103,.052,.139),status)
		for j in [-1,1]:
			var pillar=j*(width*.5-.022)
			frame.box(Vector3(pillar,tall*.5,0),Vector3(.152,tall,.246),"bronze",0,false,.026)
			frame.box(Vector3(pillar,tall*.5,0),Vector3(.044,tall-.163,.273),status,0,false,.012)
	elif kind=="auto":
		frame.box(Vector3(0,tall-.032,0),Vector3(.56,.067,.156),"ink",0,false,.018)
		frame.box(Vector3(0,tall-.031,0),Vector3(.257,.021,.168),status)
	frame.finish()
	move(0.0)
	return self

func _checkpoint_leaf(g,side):
	var w=width*.5
	var h=height-.181
	var pane=preload("res://rooms/handrail.gd").glass(g,Color(.639,.793,.792,.294))
	var frit=preload("res://rooms/handrail.gd").glass(g,Color(.932,.975,.962,.623))
	g.quad(Vector3(0,.151+h*.5,0),w-.022,h,pane)
	g.collider(Vector3(0,height*.5,0),Vector3(w-.019,height,.056))
	for y in [.153,height-.025]:
		g.box(Vector3(0,y,0),Vector3(w-.022,.039,.039),"chrome",0,false,.013)
	for s in [-1,1]:
		g.box(Vector3(s*(w*.5-.017),.151+h*.5,0),Vector3(.024,h,.039),"bronze")
	for j in 7:
		g.quad(Vector3(0,1.197-.039*j,.003),w-.046,.021-.0023*j,frit)
	g.box(Vector3(-side*(w*.5-.04),.151+h*.5,0),Vector3(.018,h-.008,.036),"glow")

func _secret(g,s,w,h):
	var bar=title=="Private study"
	var surface="veneer" if bar else "stone"
	g.box(Vector3(0,h*.5,0),Vector3(w-.007,h-.005,.109),surface,0,true,.004)
	for y in [.14,h-.173]:
		g.box(Vector3(0,y,0),Vector3(w-.005,.128,.163),"bronze",0,false,.017)
		g.box(Vector3(0,y+.073,0),Vector3(w-.008,.019,.162),"brass")
	for edge in [-1,1]:
		g.box(Vector3(edge*(w*.5-.024),h*.5,0),Vector3(.041,h-.008,.144),"bronze")
	if not bar:
		# Return the fluted face on the retreat side and use a flush pair
		# of champagne pulls. Both surfaces travel with the sliding panel.
		for face in [-1,1]:
			g.box(Vector3(0,h*.5,.061*face),Vector3(w-.114,h-.53,.012),"stone")
			for j in 11:
				g.box(Vector3(s*(w*.5-.102-j*.081),h*.5,.084*face),Vector3(.044,h-.585,.038),"ivory",0,false,.009)
			g.box(Vector3(-s*(w*.5-.079),1.39,.096*face),Vector3(.056,.454,.039),"bronze",0,false,.011)
			g.box(Vector3(-s*(w*.5-.079),1.39,.119*face),Vector3(.031,.416,.019),"brass",0,false,.008)
		return
	for j in 4:
		var y=.353+j*.581
		g.box(Vector3(0,y,.172),Vector3(w-.052,.054,.321),"oak",0,false,.008)
		g.box(Vector3(0,y+.022,.333),Vector3(w-.057,.027,.029),"brass")
		g.box(Vector3(0,y-.041,.169),Vector3(w-.08,.019,.026),"!ffdea4")
		for i in 5:
			var x=(i-2)*.163
			var a=["#324a43","#95583a","#572f30","#3f5c5d"][(i+j)%4]
			g.cyl(Vector3(x,y+.161,.169),.057,.269,a,false,16)
			g.cyl(Vector3(x,y+.32,.169),.057,.058,a,false,16,.023)
			g.cyl(Vector3(x,y+.393,.169),.022,.098,a,false,16)
			g.cyl(Vector3(x,y+.447,.169),.026,.032,"brass",false,16)
			g.cyl(Vector3(x,y+.152,.169),.058,.114,"ivory" if j%2 else "brass",false,16)
		g.box(Vector3(0,y+.131,.284),Vector3(w-.061,.021,.017),"brass")
	for edge in [-1,1]:
		g.box(Vector3(edge*(w*.5-.031),h*.5,.16),Vector3(.037,h-.014,.343),"veneer")

func distance(p):
	var q=to_local(p)
	return Vector3(maxf(absf(q.x)-width*.45,0.0),q.y,q.z).length()

func move(t):
	amount=clampf(t,0,1)
	var pos=amount*amount*(3.0-2.0*amount)
	for i in 2:
		wings[i].position.x=(2*i-1)*width*(.25+.51*pos)

func park_open():
	move(1.0)
	target=true
	parked=true
	sound_open=true

func update(dt:float,p:Vector3,watch:bool):
	var q=to_local(p)
	var close=absf(q.z)<.67 and absf(q.x)<width*.53 and q.y>-.35 and q.y<height
	var permitted=watch or not access
	if mode in ["auto","gate"]:
		target=permitted and absf(q.z)<3.47 and absf(q.x)<width*.5+1.18 and q.y>-.26 and q.y<height-.27
	# Automatic closer engages beyond the door sweep, including on manual
	# and private leaves. Keep the pair fully open around a passing body.
	if parked and (close or not target):parked=false
	if manual and not parked:
		if target:
			open_age+=dt
			if close:crossed=true
			if not close and ((crossed and absf(q.z)>1.28) or distance(p)>3.42 or open_age>6.25):
				target=false
				if access:locked=true
		else:
			open_age=0.0
			crossed=false
	if manual and not permitted:target=false
	if finish_closing and not close:
		target=false
		finish_closing=false
	if close and amount>.28:
		if manual and not target:finish_closing=true
		target=true
	apply_state(dt,permitted)

# Clients drive the same leaves and indicators from the host's decision.
func apply_state(dt:float,permitted:bool):
	if satin_glass:
		var tint=1.0 if locked and not target else (.35 if mode=="lock" else .0)
		if privacy!=tint:
			privacy=move_toward(privacy,tint,dt*1.75)
			satin_glass.set_shader_parameter("privacy",privacy)
	var c=GRANTED if permitted and not locked else RESTRICTED
	if manual and permitted and not locked and not target:c=Color("75cbfc")
	if mode=="gate" and permitted and not target:c=Color("75abc5")
	if mode=="sensor" and not target:c=Color("f5b54a")
	if status.albedo_color!=c:
		status.albedo_color=c
		status.emission=c
	if target and amount<1: move(amount+dt*(1.93 if mode=="gate" else (.677 if mode=="hidden" else 1.38)))
	elif not target and amount>0:move(amount-dt*(.622 if mode=="hidden" else 1.38))

func toggle(watch:bool,lock_action=false):
	if access and not watch:return "Ceremonial clearance required" if rank>0 else "Watch card required"
	parked=false
	finish_closing=false
	open_age=0.0
	crossed=false
	if lock_action and mode=="lock":
		locked=not locked
		if locked:target=false
		return title+("   ·   Locked" if locked else "   ·   Unlocked")
	if locked:
		if not watch:return "Locked"
		locked=false
		target=true
		return "Card verified   ·   "+title
	target=not target
	return title+("   ·   Opening" if target else "   ·   Closing")

func hint(watch):
	if access and not watch:return "Ceremonial clearance required" if rank>0 else "Watch card required"
	if finish_closing:return "Step clear to close    /    "+title
	if mode=="hidden":return "E    Slide panel" if not target else "E    Close panel"
	if mode=="checkpoint":return ("Gate open" if target else "E    Scan Watch card")+"    /    "+title
	if locked:return "E    Present card    /    "+title+"      L    Unlock"
	var s="E    "+("Close" if target else "Open")+"    /    "+title
	if mode=="lock":s+="       L    Lock"
	return s
