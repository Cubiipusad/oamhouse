extends Node3D
## Each pair of leaves folds about a common jamb, including its collision shape.
const B=preload("res://build.gd")
const H=preload("res://rooms/handrail.gd")
const PITCH=1.055
var leaves=[]
var closed=false
var alpha=0.
var lamp
var visitor
var switchpoint=Vector3.ZERO

func install(room,at):
	room.add_child(self)
	position=at
	switchpoint=at+Vector3(.47,0,PITCH*8+.55)
	for j in 8:
		var q=B.new()
		add_child(q)
		q.init(.074,PITCH,3.311)
		q.box(Vector3(0,1.43,PITCH*.5),Vector3(.075,2.83,PITCH-.013),"ivory",0,true,.022)
		q.box(Vector3(0,1.462,PITCH*.5),Vector3(.078,2.499,PITCH-.148),q.textile("c6bdaf"),0,false,.019)
		q.box(Vector3(0,3.067,PITCH*.5),Vector3(.05,.461,PITCH-.045),H.glass(q,Color(.8,.89,.89,.334)))
		q.box(Vector3(0,3.289,PITCH*.5),Vector3(.08,.051,PITCH-.026),"chrome")
		q.box(Vector3(0,.137,PITCH*.5),Vector3(.086,.024,PITCH-.013),"brass")
		q.cyl(Vector3(0,1.675,0),.041,3.293,"bronze")
		q.finish()
		leaves.append(q)
	for row in [[3.885,1.429,"plaster"],[3.239,.156,"bronze"],[3.289,.044,"chrome"]]:
		room.box(at+Vector3(0,row[0],4.331),Vector3(.306,row[1],8.652),row[2])
	room.box(at+Vector3(0,.006,4.256),Vector3(.036,.012,8.485),"bronze")
	var q=room.group(at+Vector3(0,0,8.511))
	q.box(Vector3(0,1.612,0),Vector3(.159,3.224,.182),"bronze",0,true,.029)
	q.box(Vector3(0,1.216,.097),Vector3(.264,.362,.096),"ink",0,false,.026)
	lamp=q.mat("green").duplicate()
	q.box(Vector3(0,1.214,.152),Vector3(.172,.044,.019),lamp)
	q.letters(Vector3(0,1.299,.149),"DIVIDE",.031,.207,"ivory")
	_fold()
	return self

func operate(player):
	visitor=player
	closed=not closed
	if closed and _occupied():
		closed=false
		return "Stand clear of the folding partition"
	return "Two meeting bays" if closed else "Shared meeting room"

func _occupied():
	if not visitor:return false
	var p=to_local(visitor.global_position)
	return p.y>-.41 and p.y<3.31 and p.z>-.1 and p.z<8.82 and absf(p.x)<1.456

func _process(dt):
	if (closed and alpha>=1.) or (not closed and alpha<=0.):return
	if _occupied():return
	alpha=move_toward(alpha,1. if closed else 0.,dt*.315)
	_fold()

func _fold():
	var angle=lerpf(1.454,0.,smoothstep(0.,1.,alpha))
	var z=PITCH*cos(angle)
	for i in 8:
		var d=leaves[i]
		d.position=Vector3(PITCH*sin(angle)*(i%2),0,z*i)
		d.rotation.y=angle if i%2==0 else -angle
	lamp.emission=Color("ffda94") if closed else Color("adf6da")
