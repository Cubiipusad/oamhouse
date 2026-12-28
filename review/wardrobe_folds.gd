extends "res://review/wardrobe_cast.gd"
## Cloth, gemstone and seated posing proof with the same suit as the mirror.
var bad=0
var checks=0

func check(test,label):
	checks+=1
	if not test:
		print("FAILED  ",label)
		bad+=1

func run():
	var args=OS.get_cmdline_user_args()
	var render=DisplayServer.get_name()!="headless"
	if render:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1920,1080) if "full" in args else Vector2i(1360,866)
	out=args[0] if args.size() else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(out)
	b=Builder.new()
	root.add_child(b)
	b.init(9.,7.,4.62)
	Interiors.environment(b)
	b.box(Vector3(0,-.11,0),Vector3(17,.22,20),"tile")
	b.box(Vector3(0,2.1,2.13),Vector3(15,4.2,.24),"stone")
	b.box(Vector3(0,.144,1.947),Vector3(15,.278,.124),"bronze")
	b.box(Vector3(0,.281,1.938),Vector3(15,.025,.138),"glow")
	for i in 7:
		var x=1.146*(i-3)
		b.box(Vector3(x,1.982,1.955),Vector3(1.136,3.34,.128),"stone")
		b.box(Vector3(x+.571,1.982,1.913),Vector3(.01,3.34,.109),"brass")
	b.light(Vector3(-1.42,2.422,-1.916),Color("ffecd2"),1.96,5.617)
	b.light(Vector3(1.843,1.93,-1.381),Color("fff9ed"),1.296,5.773)
	b.light(Vector3(-.461,2.123,1.121),Color("ffe1bd"),2.412,5.18)
	for i in 3:
		var person=Actor.new()
		b.add_child(person)
		person.fit(4+i)
		person.clock=1.225+i*.38
		person.pose(0.,Vector3((1-i)*1.015,0.,0.),(i-1)*.222,.01,Vector3.ZERO,false)
		cast.append(person)
	b.finish()
	camera=Camera3D.new()
	b.add_child(camera)
	camera.near=.03
	if render:
		await shot("front",Vector3(0,1.304,-4.451),Vector3(0,.951,0),27.5)
		await shot("reverse",Vector3(0,1.161,-4.451),Vector3(0,.912,0),28.1,PI)
		for i in 3:cast[i].rotation.y=1.38
		await shot("side",Vector3(0,1.151,-4.59),Vector3(0,.965,0),28.2)
	for j in 4:
		for i in 3:
			var person=cast[i]
			person.wave_left=0.
			person.attentive=0.
			person.clock=.9
			if j==0:person.wave()
			var speed=Vector3.ZERO if j<2 else Vector3(0.,0.,-3.851)
			for f in 46+4*i:
				person.pose(1./60.,Vector3((1.-i)*1.204,0.,0.),i*.3-.16,.01,speed,j==1,j==3)
			person.rig.force_update_all_bone_transforms()
			check(person.rig.get_bone_count()==26,"joint contract")
			for n in person.rig.get_bone_count():check(person.rig.get_bone_global_pose(n).is_finite(),"pose %d, joint %d"%[j,n])
		if render:await shot(["hello","seated","walk","leap"][j],Vector3(0,1.227,-4.437),Vector3(0,.937,0),31.)
	for i in 3:
		var person=cast[i]
		for x in cast:x.visible=x==person
		person.clock=.74
		person.pose(.838,Vector3.ZERO,.301 if i%2==0 else -.227,.013,Vector3.ZERO,false)
		if render:
			await shot("portrait_%d"%i,Vector3(0,1.539,-1.771),Vector3(0,1.348,0),36.)
			await shot("detail_%d"%i,Vector3(-.07,1.133,-1.508),Vector3(0,.845,0),43.)
	# A custom head, fabric and secondary fabric on all three patterns.
	var styles=[[1,2,1,3,4,3,2],[0,0,0,4,5,1,1],[1,1,0,2,3,2,0]]
	for i in 3:
		var w=cast[i]
		w.visible=true
		w.folded.dress(styles[i])
		w.pose(.41,Vector3((1-i)*1.019,0.,0.),.08-.24*i,.01,Vector3.ZERO,false)
		check(w.folded.settings==styles[i],"combined look %d"%i)
		check(w.material.get_shader_parameter("insert")==Color(w.Fold.HUES[4][styles[i][4]]),"accent colour %d"%i)
	if render:await shot("custom",Vector3(0,1.299,-4.492),Vector3(0,.923,0),27.4)
	for i in 7:
		var w=cast[0]
		w.fit(i)
		# Re-use the same skin when returning from a different joint count.
		check(w.selection==i and w.rig.get_bone_count()==(16 if i<4 else 26),"rig change %d"%i)
		w.pose(.037,Vector3.ZERO,0.,0.,Vector3.ZERO,true)
		if i<4:continue
		check(w.folded.jewel.visible,"jewel visible")
		for head in 3:
			var opts=w.folded.settings.duplicate()
			opts[1]=head
			w.folded.dress(opts)
			check(w.folded.jewel.mesh==w.Fold.CRYSTALS[head],"interchangeable jewel")
		if render:await process_frame
	print("Tailoring rigs ",checks-bad," / ",checks)
	quit(1 if bad else 0)
