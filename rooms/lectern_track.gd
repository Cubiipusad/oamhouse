extends RefCounted
## Millimetre marks are shared by the physical console, the booth presets
## and the visit protocol. X increases to the right as seen by the audience.
## Depth stops leave room for the speaker, clear of both curtain tracks.
const HOME_X:=7242
const LIMIT:=10000
const DEPTHS:=[-34.4,-32.96,-27.22]
const HOME:=Vector2(7.242,-32.96)
const DROP:=-30.127
const CLEARANCE:=1.01
const MARKS:=[-HOME_X,0,HOME_X]
const ROWS:=["Back","Main","Front"]
enum State {DOCKED, MOVING, OCCUPIED, CURTAIN, HOLD}

var target_x:=HOME_X
var depth:=1
var point:=HOME
var target:=HOME
var state:=State.DOCKED
var obstructed:Callable
var _origin:=HOME
var _step:=1.
var _duration:=1.
var linked:=false
var _follow:=HOME

static func valid(x:int,row:int)->bool:
	return absi(x)<=LIMIT and row>=0 and row<DEPTHS.size()

static func side(x:int)->String:
	if x==0:return "Centre"
	return "%.2f m %s"%[absi(x)/1000.,"left" if x<0 else "right"]

func status()->String:
	match state:
		State.MOVING:return "Moving"
		State.OCCUPIED:return "Waiting for people"
		State.CURTAIN:return "Lifting curtain"
		State.HOLD:return "On hold"
	return "In position"

func aim(x:int,row:int)->bool:
	if not valid(x,row):return false
	if x==target_x and row==depth and state!=State.HOLD:return true
	target_x=x
	depth=row
	target=Vector2(x/1000.,DEPTHS[row])
	_origin=point
	_duration=maxf(1.12,point.distance_to(target)*.809)
	_step=1. if point==target else 0.
	state=State.DOCKED if _step==1. else State.MOVING
	return true

func hold():
	if state!=State.DOCKED:state=State.HOLD

func resume():
	if state==State.HOLD:aim(target_x,depth)

func lift_needed()->bool:
	return absf(point.y-DROP)<CLEARANCE+.01 or state==State.CURTAIN

func _can_move(to:Vector2)->bool:
	return not obstructed.is_valid() or not obstructed.call(point,to)

func advance(dt:float,lift:float):
	if linked:
		# A guest follows actual positions from the host, never a speculative
		# end point. Do not interpolate through the local player on a slow link.
		if point==_follow:return
		var aim_at:=point.lerp(_follow,minf(1.,dt*11.))
		if aim_at.distance_to(_follow)<.003:aim_at=_follow
		if _can_move(aim_at):point=aim_at
		return
	if state in [State.DOCKED,State.HOLD]:return
	var next:=minf(1.,_step+dt/_duration)
	var candidate:=_origin.lerp(target,smoothstep(0.,1.,next)) if next<1. else target
	if not _can_move(candidate):
		state=State.OCCUPIED
		return
	# A closed front cloth lifts automatically just enough for this crossing.
	if lift<.153 and maxf(point.y,candidate.y)>DROP-CLEARANCE and minf(point.y,candidate.y)<DROP+CLEARANCE:
		state=State.CURTAIN
		return
	_step=next
	point=candidate
	state=State.DOCKED if next==1. else State.MOVING

func snapshot()->PackedInt32Array:
	return PackedInt32Array([target_x+LIMIT,depth,roundi(point.x*1000.)+LIMIT,roundi((point.y-DEPTHS[0])*1000.),state])

func follow(data:PackedInt32Array,restoring:bool):
	var fresh:=not linked
	linked=not restoring
	target_x=data[14]-LIMIT
	depth=data[15]
	target=Vector2(target_x/1000.,DEPTHS[depth])
	_follow=Vector2((data[16]-LIMIT)/1000.,DEPTHS[0]+data[17]/1000.)
	state=data[18]
	if state==State.DOCKED:_follow=target
	if fresh or restoring:point=_follow
	if restoring and state!=State.DOCKED:
		var paused:=state==State.HOLD
		state=State.HOLD
		resume()
		if paused:hold()
