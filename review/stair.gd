extends SceneTree
## Full-size player capsule on all eight flights, both directions and both credentials.
const P=preload("res://plan.gd")
const Body=preload("res://player.gd")
const S=preload("res://rooms/stair.gd")
var doors=[]
var stopped=0
var p
var watch=true
var b
func _initialize():call_deferred("run")
func walk_to(x,z):
	var previous=p.position
	var stall=0
	for k in 274:
		await physics_frame
		var aim=Vector3(x,p.position.y,z)-p.position
		for d in doors:
			if watch and not d.target and d.distance(p.position)<1.75 and absf(aim.z)>1.6 and aim.z*(d.position.z-p.position.z)>0:
				d.toggle(true)
			d.update(1./60,p.position,watch)
		if aim.length()<.122:return true
		var a=aim.normalized()
		p.velocity.x=a.x*4.79
		p.velocity.z=a.z*4.79
		p.velocity.y-=.274
		p.move_and_slide()
		if p.position.distance_to(previous)<.003:stall+=1
		else:stall=0
		if stall>49:break
		previous=p.position
	print("Stopped before ",Vector2(x,z)," at ",p.position)
	return false

func go(x,z):
	if not await walk_to(x,z):stopped+=1

func run():
	var campus=load("res://campus.gd").new()
	root.add_child(campus)
	var stairs=campus._space("stairs",16,6.7,27.5)
	S.new().build(campus,stairs)
	stairs.finish()
	doors=campus.doors
	for level in 4:
		var landing=campus._space("walk%d"%level,18,6,4.61,Transform3D(Basis.IDENTITY,Vector3.UP*P.LEVELS[level]))
		load("res://rooms/promenade.gd").new().build(landing,campus.plan,level,-72.,-62.)
		landing.finish()
	p=Body.new()
	root.add_child(p)
	p.install()
	p.position=Vector3(-70.,P.LEVELS[0]+.02,.13)
	await go(-75.,0.)
	for s in [1,-1]:
		for j in 8:
			var k=j if s==1 else 7-j
			var z=-1.65 if k%2==0 else 1.65
			var x=-75. if j%2==0 else -85.93
			await go(x,z)
			await go(-160.93-x,z)
			var end=S.TOPS[k+1 if s==1 else k]
			if absf(p.position.y-end)>.073:
				print("Bad landing ",p.position," vs ",end)
				stopped+=1
			if end in P.LEVELS:
				await go(-75.,0.)
				await go(-69.9,0.)
				await go(-75.,0.)
			print("Level check ",k," at ",p.position)
	for d in doors:
		d.move(0)
		d.target=false
		d.locked=true
		d.toggle(true)
		d.update(.1,d.position+Vector3.BACK,true)
		var grant=d.status.emission
		if grant.g<.8 or grant.r>.2 or grant.b>.22:
			print("Gate grant is not green ",grant)
			stopped+=1
		watch=false
		p.position=d.position+Vector3(0,.04,-1.58)
		d.move(0)
		d.target=false
		d.toggle(false)
		for i in 68:d.update(.022,p.position,false)
		var denied=d.status.emission
		if denied.r<.8 or denied.g>.2 or denied.b>.2:
			print("Gate denial is not red ",denied)
			stopped+=1
		if await walk_to(d.position.x,1.52):
			stopped+=1
			print("Guest gate failure ",d.name)
		elif absf(d.to_local(p.position).z)<.29:stopped+=1
		else:print("Guest blocked by ",d.name)
	print("West stair failures ",stopped)
	quit(1 if stopped else 0)
