extends "res://door.gd"
## These cabinet leaves have a deeper sweep than ordinary pocket doors.
## The release is at the bar. The return switch is always available inside.
const CASE_WIDTH=2.194
const CASE_X=11.808
const CASE_Z=11.30
var stay:=0.0
var outbound:=false
var witness:StandardMaterial3D

func fit(site,side:int):
	install(site,Vector3(CASE_X*side,6.52,CASE_Z),-side*PI*.5,CASE_WIDTH,2.862,"hidden","Private study",true)
	area="lantern"
	site.doors.append(self)
	witness=status.duplicate()
	_lamp(false)
	return self

func _secret(g,s,w,h):
	super._secret(g,s,w,h)
	# Include the projecting bottle racks in the moving collision body.
	g.collider(Vector3(0,h*.5,.192),Vector3(w-.019,h-.025,.29))
	# Pale brass-edged fronts on the secure side of the cabinets.
	g.box(Vector3(0,1.425,-.058),Vector3(w-.086,2.30,.034),"ivory",0,false,.014)
	for i in 6:
		g.box(Vector3(s*(w*.5-.109-i*.062),1.422,-.081),Vector3(.026,2.241,.024),"stone",0,false,.009)
	g.box(Vector3(-s*(w*.5-.082),1.417,-.097),Vector3(.038,2.268,.032),"brass",0,false,.012)
	# Rebate at the meeting stile stops a bright slit down the seam.
	if s<0:g.box(Vector3(w*.5,h*.5,-.093),Vector3(.046,h-.02,.019),"bronze")

func _lamp(lit):
	var c=Color("8bdabc") if lit else Color("f0bf75")
	witness.albedo_color=c
	witness.emission=c
	witness.emission_energy_multiplier=1.16 if lit else .49

func distance(p):
	# The ordinary E prompt must not give away the mechanism at the front.
	if to_local(p).z>-.072:return INF
	return super.distance(p)

func release(from_inside:bool):
	target=true
	locked=false
	outbound=from_inside
	parked=false
	crossed=false
	finish_closing=false
	open_age=0.
	# Leave time to set down the handle, turn, and walk around the stools.
	stay=8. if from_inside else 24.
	_lamp(true)

func toggle(_watch:bool,_lock_action=false):
	if target:
		finish_closing=true
		return "Cabinet will close when clear"
	release(true)
	return "The Lantern   ·   Exit opening"

func hint(_watch):
	if finish_closing:return "Step clear of the cabinet"
	return "E    Close cabinet" if target else "E    Exit to The Lantern"

func update(dt:float,p:Vector3,watch:bool):
	var q=to_local(p)
	# Two-sided light curtain. Protect the full radius of the avatar
	# beyond the back lining and beyond the shelf lip on the public side.
	var in_beam=q.z>-.61 and q.z<.925 and absf(q.x)<width*.5+.28 and q.y>-.35 and q.y<height
	if parked and not in_beam and target:return
	parked=false
	if in_beam and amount>.001:
		if not target:finish_closing=true
		crossed=true
		target=true
	if target:
		open_age+=dt
		var clear=crossed and (absf(q.z)>1.34 or absf(q.x)>width*.5+.49)
		if not in_beam and (finish_closing or clear or open_age>stay or (not watch and not outbound)):
			target=false
			finish_closing=false
			locked=true
			_lamp(false)
	var destination=1. if target else 0.
	if amount!=destination:
		move(move_toward(amount,destination,dt*(.693 if target else .621)))
