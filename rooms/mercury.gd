extends Node3D
## Counter-rotating cast bronze and nickel ribbons suspended above a shallow water table.
var speed=1.0
var parts=[]

func _edge(t:float,track:int,side:float):
	var a=t*TAU
	var turn=sin(a*2.0+track*1.55)*.28
	var shape=.882+.124*cos(a*3.0+track*2.49)
	var width=.14+.076*sin(a*2.0-.45)
	var p=Vector3(1.297*sin(a)*shape,1.787*cos(a),.623*sin(a*2.0+track*2.0))
	var axis=Vector3(sin(a),cos(a)*.85,.748*sin(a*3+track*PI*.66)).normalized()
	return (p+axis*width*side).rotated(Vector3.UP,turn)

func _normal(t:float,k:int):
	var u=_edge(t+.0005,k,0)-_edge(t-.0005,k,0)
	return u.cross(_edge(t,k,1)-_edge(t,k,-1)).normalized()

func construct(b):
	b.add_child(self)
	var bronze=b.mat("brass").duplicate()
	bronze.albedo_color=Color("cd8d4b")
	bronze.metallic=.876
	bronze.roughness=.184
	var satin=b.mat("chrome").duplicate()
	satin.roughness=.19
	for k in 2:
		var form=MeshInstance3D.new()
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 144:
			var t0=j/144.0
			var t1=(j+1)/144.0
			var n=_normal(t0,k)
			var m=_normal(t1,k)
			var a=_edge(t0,k,1)
			var d=_edge(t0,k,-1)
			var u=_edge(t1,k,1)
			var w=_edge(t1,k,-1)
			var r=.029
			b._quad(st,a+n*r,d+n*r,w+m*r,u+m*r,n,m)
			b._quad(st,d-n*r,a-n*r,u-m*r,w-m*r,-n,-m)
			b._quad(st,a-n*r,a+n*r,u+m*r,u-m*r,(a-d).normalized(),(u-w).normalized())
			b._quad(st,d+n*r,d-n*r,w-m*r,w+m*r,(d-a).normalized(),(w-u).normalized())
		st.index()
		form.mesh=st.commit()
		form.material_override=satin if k==0 else bronze
		form.layers=4
		form.rotation.y=1.54*k+.32
		form.position.y=2.831-k*.24
		form.scale=Vector3.ONE*(1.0-.27*k)
		add_child(form)
		parts.append(form)
	b.ball(Vector3(0,2.553,0),Vector3.ONE*.563,"brass")
	b.cyl(Vector3.UP*.519,.684,.275,"bronze",false,48,.52)
	b.ring(Vector3.UP*.628,.547,.026,"goldlight")
	b.cyl(Vector3.UP*.928,.125,.702,"chrome",false,24,.078)

func _process(delta):
	if not is_visible_in_tree():return
	var f=get_parent().get_meta("lights",1.0)
	speed=lerpf(speed,clampf(f,.0,1.38),minf(1.0,delta*2.67))
	parts[0].rotation.y+=delta*.061*speed
	parts[1].rotation.y-=delta*.134*speed
