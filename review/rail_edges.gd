extends SceneTree
## Reproduce crossing the foot of a banister, then walk both atrium stairs
## close to the glass. Use the exact generated geometry and visitor capsule.
const B=preload("res://build.gd")
const Atrium=preload("res://rooms/rotunda.gd")
const Visitor=preload("res://player.gd")
var p
var failures=0
var checks=0

func _initialize():
	call_deferred("_run")

func _cross(a:Vector3,c:Vector3):
	checks+=1
	p.position=a+Vector3.UP*.023
	p.velocity=Vector3.ZERO
	var last=a
	var stall=0
	for i in 305:
		await physics_frame
		var to=c-p.position
		if Vector2(to.x,to.z).length()<.088 and absf(to.y)<.14:return
		var walk=Vector2(to.x,to.z).normalized()*3.56
		p.velocity=Vector3(walk.x,p.velocity.y-.26,walk.y)
		p.move_and_slide()
		if p.position.distance_to(last)<.001:stall+=1
		else:stall=0
		if stall>12:break
		last=p.position
	print("Blocked from ",a," to ",c," at ",p.position)
	failures+=1

func _guard(mid:Vector3,direction:float):
	checks+=1
	p.position=mid+Vector3.UP*.079
	p.velocity=Vector3.ZERO
	for i in 45:
		await physics_frame
		p.velocity=Vector3(direction*3.56,p.velocity.y-.26,0)
		p.move_and_slide()
	var sideways=(p.position.x-mid.x)*direction
	if sideways<.28 or sideways>.39 or absf(p.position.y-mid.y)>.18:
		print("Guard missed at ",mid," capsule ended at ",p.position)
		failures+=1

func _run():
	var b=B.new()
	root.add_child(b)
	b.init(28.1,27.5,11.4)
	Atrium.new().atrium(b)
	b.finish()
	p=Visitor.new()
	root.add_child(p)
	p.install()
	for side in [-1.,1.]:
		for rail in [-1.,1.]:
			var dx=10.998+rail*1.876
			var a=Vector3((dx+.643*rail)*side,0,-31.66)
			var c=Vector3((dx-.68*rail)*side,0,-31.66)
			await _cross(a,c)
			await _cross(c,a)
			c.z=-32.3
			var top=Vector3(c.x,6.52,-19.5)
			await _cross(c,top)
			await _cross(top,c)
			await _guard(Vector3(c.x,3.26,-25.804),side*rail)
	print("Atrium rail clearance  ",checks," checks  ",failures," failures")
	quit(1 if failures else 0)
