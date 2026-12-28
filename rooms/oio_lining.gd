extends "res://rooms/wing.gd"
## One pair of radius and depth dimensions defines both faces of the
## raised briefing gallery. The inner reveal is continuous around the turn.
const FIELD="#28282b"
const BLACKENED="#1b1c1e"
const PROFILE=[.014,.036,.069,.209,.23,.251]
const SPRING=3.164
const RADIUS=.451
const SPAN=1.196
const CENTRE=SPAN-RADIUS
const CROWN=SPRING+RADIUS
const DEPTH=.169

func _haunch(wall):
	# Cut the solid wall to the inner radius instead of putting curved
	# trim in front of a rectangular gap. Keep a few mm behind the liner.
	var skin=SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in SIDES:
		for face_sign in SIDES:
			var a=v(side*CENTRE,CROWN,face_sign*DEPTH)
			for j in 16:
				var angle=(j+1)*HALF/16.
				var b=v(side*(CENTRE+RADIUS*sin(angle)),SPRING+RADIUS*cos(angle),face_sign*DEPTH)
				var n=Vector3.BACK*face_sign
				wall._quad(skin,a,b,v(b.x,CROWN,b.z),v(a.x,CROWN,a.z),n,n)
				a=b
	skin.index()
	wall._place(skin.commit(),"stone",Basis.IDENTITY,Vector3.ZERO)

func _arch(wall):
	# Sit below the stone soffit, including at the horizontal tangent.
	var former=-.018
	var layers=["bronze","chrome",HONEY,"ivory","brass","bronze"]
	for j in PROFILE.size():
		var edge=PROFILE[j]
		var thickness=edge-former
		var depth=[.438,.452,.426,.472,.443,.404][j]
		var centre=(edge+former)*.5
		wall.box(v(0,CROWN+centre,0),v(CENTRE*2.,thickness,depth),layers[j])
		for side in SIDES:
			var bend=_face_on(wall,v(side*CENTRE,SPRING,0))
			bend.arc(Vector3.ZERO,RADIUS+former,RADIUS+edge,depth,.0,side*HALF,layers[j])
			wall.box(v(side*(SPAN+centre),(SPRING+.54)*.5,0),v(thickness,SPRING-.54,depth),layers[j])
		former=edge

func _panel(q,x,w,low,inner):
	# Fluted bronze returns give a shadow line even from the side.
	var y=(3.89+low)*.5
	var h=3.89-low
	var panel=q.group(v(x,y,0))
	panel.box(v(0,0,.024),v(w,h,.048),"bronze",0,false,.022)
	panel.box(v(0,0,.043),v(w-.062,h-.072,.055),FIELD if inner else "ivory",0,false,.022)
	for signum in SIDES:
		for i in 8:
			panel.box(v(signum*(w*.5-.073-i*.053),0,.087),v(.026,h-.139,.043),"brass" if i==7 else ("bronze" if inner else "stone"),0,false,.008)
	# A recessed opal fitting with a ribbed reflector. No exposed bulbs.
	panel.box(v(0,.05,.092),v(.266,h*.655,.063),BLACKENED,0,false,.028)
	panel.box(v(0,.05,.132),v(.147,h*.635,.056),"brass",0,false,.023)
	panel.box(v(0,.05,.17),v(.054,h*.562,.038),HONEY,0,false,.018)
	for s in SIDES:
		for j in 3:
			panel.box(v((.162+.044*j)*s,.05,.096),v(.014,h*(.488-.074*j),.047),"bronze",0,false,.005)
	q.spot(v(x,3.933,.877),v(x,1.548,.139),AMBER,1.627,3.321,34.)

func wall_pair(g,side):
	var wall=g.group(v(7.*side,0,22.94),HALF)
	for s in SIDES:
		var outer=5.313 if s>0 else 5.81
		wall.box(v(s*(outer+SPAN)*.5,2.30,0),v(outer-SPAN,4.6,DEPTH*2.),"stone",0,true)
	wall.box(v(0,(4.6+CROWN)*.5,0),v(SPAN*2.,4.6-CROWN,DEPTH*2.),"stone",0,true)
	wall.box(v(0,.184,0),v(SPAN*2.,.368,DEPTH*2.),"stone")
	_haunch(wall)
	_arch(wall)
	for signum in SIDES:
		var q=wall.group(v(0,0,signum*DEPTH),PI if signum<0 else .0)
		var inner=signum!=side
		var base=.54 if inner else .0
		for arm in SIDES:
			var north=arm*signum>0
			var reach=(4.622 if north else 5.58) if inner else (5.313 if north else 5.81)
			var length=reach-1.493
			var x=(reach+1.493)*.5*arm
			_panel(q,x,length-.329,base+.351,inner)
			q.box(v(x,base+.104,.018),v(length+.091,.208,.036),"bronze")
			q.box(v(x,base+.219,.019),v(length+.091,.024,.038),"brass")
		q.box(v(0,3.934,.039),v(1.536,.124,.078),"ivory",0,false,.018)
		q.letters(v(0,3.934,.081),"Briefing room" if not inner else ("Field instruments" if side<0 else "Orbit table"),.067,1.372,"sign",0,.178)

func entrance(g,side):
	# Face the visitor as the shelves part. Each reveal sits on the same
	# brass centre line as the pump shield in the public house.
	var x=-18.491 if side<0 else 16.491
	var q=g.group(v(x,0,11.271),-side*HALF)
	q.box(v(0,2.249,.079),v(4.298,3.234,.147),"bronze",0,false,.061)
	q.box(v(0,2.251,.145),v(4.239,3.16,.089),BLACKENED,0,false,.035)
	q.box(v(0,2.198,.197),v(3.047,2.958,.049),FIELD,0,false,.022)
	for s in SIDES:
		for j in 9:
			q.box(v(s*(1.578+.061*j),2.256,.217),v(.029,3.008,.048),"bronze",0,false,.013)
		q.box(v(s*1.465,2.24,.233),v(.019,3.032,.046),"brass")
		q.box(v(s*1.411,2.24,.234),v(.027,3.029,.031),HONEY)
		q.box(v(s*.723,2.781,.243),v(.571,.017,.024),"brass")
	q.letters(v(0,2.78,.224),"OIO",.213,1.41,"brass",0,.283)
	q.letters(v(0,2.299,.224),"Office of the",.093,2.353,"sign_light",0,.159)
	q.letters(v(0,2.063,.224),"International Organization",.107,2.542,"sign_light",0,.128)
	q.box(v(0,1.765,.224),v(.59,.016,.016),"brass")
	q.letters(v(0,1.433,.224),"Field instruments" if side<0 else "Orbit table",.078,1.884,"sign_light",0,.199)
	for i in SIDES:
		q.beam(v(side*1.113,1.433,.229),v(side*1.031,1.433+.077*i,.229),.009,"brass")
	q.box(v(0,.67,.246),v(4.37,.112,.443),"ivory",0,false,.029)
	q.box(v(0,.602,.389),v(4.241,.025,.047),HONEY)
	q.box(v(0,.288,.137),v(4.286,.576,.264),"stone",0,true)
	q.box(v(0,.091,.272),v(4.306,.131,.052),"bronze")
	q.spot(v(0,4.381,1.755),v(0,1.964,.23),MILK,3.014,4.548,39.)

func desk_area(g,s):
	# Desk, pair of workstations and overhead tray share the centre
	# of the clock panel. Leave only a service reveal behind the top.
	var q=g.group(v(s*9.657,0,18.594))
	q.shade(Vector3.ZERO,4.256,1.364)
	q.box(U*.084,v(3.516,.162,.754),"bronze",0,true,.071)
	q.box(U*.117,v(3.539,.026,.769),"brass",0,false,.012)
	q.box(v(0,.407,-.196),v(3.602,.513,.496),FIELD,0,true,.112)
	for i in range(-19,20):
		q.box(v(i*.085,.408,-.454),v(.046,.46,.028),"bronze" if abs(i)%6==0 else "#444448",0,false,.011)
	for signum in SIDES:
		q.box(v(1.521*signum,.43,.035),v(.321,.593,.759),"ivory",0,true,.096)
		q.box(v(1.522*signum,.431,.418),v(.217,.394,.047),"bronze",0,false,.022)
	q.box(U*.671,v(3.774,.067,.968),"bronze",0,false,.032)
	q.box(U*.698,v(3.787,.032,.973),HONEY,0,false,.014)
	q.box(U*.74,v(3.926,.058,1.116),"ivory",0,true,.025)
	for j in SIDES:
		q.chair(v(j*.93,0,.993),PI,"ivory")
		q.monitor(v(j*.93,.771,-.161),0,1 if s<0 else 3)
		_folio(q,v(1.564*j,.773,.048),j+1)
	q.box(v(0,.79,-.143),v(.207,.041,.317),"bronze",0,false,.018)
	q.box(v(0,1.056,-.19),v(.053,.517,.057),"brass",0,false,.018)
	q.box(v(0,1.337,-.087),v(.917,.044,.199),"bronze",0,false,.019)
	q.box(v(0,1.312,-.048),v(.856,.021,.087),HONEY,0,false,.009)
	_canopy(q,0,.247,4.361,1.845,4.008)
	for j in SIDES:
		q.downlight(v(j*.911,4.007,.036),.077)
	q.light(v(0,3.064,.048),WARM,1.492,5.282)
	var wall=g.group(v(9.657*s,0,17.679))
	wall.box(v(0,2.185,.07),v(4.54,3.134,.124),"ivory",0,false,.034)
	wall.box(v(0,2.198,.135),v(4.374,2.971,.038),"stone",0,false,.015)
	for side in SIDES:
		for j in 4:
			wall.box(v((1.779+.099*j)*side,2.181,.188),v(.038,2.844,.071),"bronze" if j%2 else "ivory",0,false,.013)
	wash(wall,0,3.8,.27)
	return wall

func _listening_bays(wall):
	# Four absorbent returns frame the two meeting alcoves. Use the actual
	# cinema weave, lamp spacing and dimmer, with a graphite wool dye.
	var pitch=7.288
	var felt=ShaderMaterial.new()
	felt.shader=preload("res://rooms/members_acoustic.gdshader")
	felt.set_shader_parameter("weave",wall.texture("res://art/weave.jpg"))
	felt.set_shader_parameter("cloth_color",Vector3(.047,.048,.051))
	felt.set_shader_parameter("lamp_pitch",pitch)
	var local_wall=wall.global_transform*Transform3D(Basis(Vector3.UP,HALF),v(0,-.122,0))
	felt.set_shader_parameter("local",local_wall.affine_inverse())
	var driver=preload("res://rooms/members.gd").PanelDriver.new()
	driver.panel=felt
	wall.root.add_child(driver)
	for s in SIDES:
		var bay=wall.group(v(s*pitch*.5,0,0))
		bay.box(v(0,2.156,.021),v(1.376,3.782,.068),BLACKENED,0,false,.024)
		for i in [-1,0,1]:
			bay.box(v(i*.448,2.331,.089),v(.438,3.289,.113),felt,0,false,.022)
		bay.box(v(0,.474,.096),v(1.336,.394,.094),"bronze")
		bay.box(v(0,.673,.129),v(1.346,.034,.071),"brass")
		bay.box(v(0,3.999,.118),v(1.35,.052,.159),BLACKENED)
		bay.box(v(0,3.966,.177),v(1.326,.024,.038),HONEY)
		bay.box(v(0,3.417,.16),v(.041,1.085,.041),"bronze")
		var light=_face_on(bay,v(0,2.853,.183))
		light.cyl(Vector3.ZERO,.233,.076,BLACKENED,false,56)
		light.cyl(-U*.042,.204,.035,"chrome",false,56)
		light.cyl(-U*.065,.172,.028,"glow",false,56)
		light.ring(-U*.069,.184,.014,"brass")
		bay.light(v(0,2.853,.511),Color("ffe5c1"),.383,2.245).light_specular=.114

func _profile_path(t,layer,side):
	# A folded mountain silhouette in sheet metal, cut through at the sun.
	var angle=t*TAU+side*.614
	return .131-layer*.157+.181*sin(angle*1.37+layer*.867)+.066*cos(angle*3.14+layer*1.442)+.031*sin(angle*6.17+layer)+.014*sin(angle*13.11)

func landscape(g,s):
	var q=g.group(v(s*11.905,2.349,28.727),PI)
	_listening_bays(g.group(v(s*11.905,0,28.727),PI))
	var finishes=["#ac916a","#8c806f","#71675e","#514a47","#322f2f"] if s<0 else ["#989da5","#858891","#666c77","#494d55","#303138"]
	q.box(Vector3.BACK*.043,v(5.721,2.255,.086),"bronze",0,false,.035)
	q.box(Vector3.BACK*.104,v(5.612,2.119,.054),"ivory",0,false,.021)
	q.box(Vector3.BACK*.137,v(5.251,1.83,.031),"#e1ca9d" if s<0 else "#cacdd0",0,false,.014)
	var sun=_face_on(q,v(s*1.278,.404,.166))
	sun.cyl(Vector3.ZERO,.284,.024,"brass",false,54)
	sun.cyl(Vector3.DOWN*.018,.254,.013,HONEY,false,54)
	for k in 5:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var depth=.203+.015*k
		var a=v(-2.625,_profile_path(0.,k,s),depth)
		for i in 117:
			var t=(i+1.)/117.
			var b=v((t-.5)*5.25,_profile_path(t,k,s),depth)
			q._quad(st,a,b,v(b.x,-.917,depth),v(a.x,-.917,depth),Vector3.BACK,Vector3.BACK)
			var normal=(b-a).cross(Vector3.FORWARD).normalized()
			q._quad(st,a,b,b-Vector3.BACK*.016,a-Vector3.BACK*.016,normal,normal)
			a=b
		st.index()
		q._place(st.commit(),finishes[k],Basis.IDENTITY,Vector3.ZERO)
	for j in SIDES:
		q.box(v(0,j*.928,.201),v(5.299,.046,.144),"brass")
		q.box(v(j*2.644,.0,.201),v(.048,1.816,.144),"brass")
		q.downlight(v(j*1.135,2.208,1.176),.091)
		q.spot(v(j*1.135,2.132,1.176),v(j*1.053,.0,.213),MILK,1.624,3.734,37.)
