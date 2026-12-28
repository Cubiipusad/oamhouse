extends RefCounted
const I=preload("res://interior.gd")
const P=preload("res://plan.gd")
const D=preload("res://detail.gd")
const Y=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const PEARL=Color(1.0,.935,.839)
const HEIGHT=4.61
const MERIDIAN=preload("res://rooms/meridian.gdshader")
var pewter
var stone

func _elevations(b):
	# Satin steel and pale stone continue through the secured corridors.
	pewter=b.mat("bronze").duplicate()
	pewter.albedo_color=Color("635f5d")
	pewter.roughness=.393
	stone=b.mat("stone").duplicate()
	stone.albedo_color=Color.WHITE

func _engraving(g,width,height,area):
	# A regional plate opposite the room list, derived from the Earth table.
	var chart=ShaderMaterial.new()
	chart.shader=MERIDIAN
	chart.set_shader_parameter("land",preload("res://art/suites_earth.png"))
	chart.set_shader_parameter("ratio",width/height)
	chart.set_shader_parameter("zoom",2.415 if area else .945)
	chart.set_shader_parameter("focus",[Vector2(.5,.5),Vector2(.25,.334),Vector2(.587,.351),Vector2(.793,.486)][area])
	g.box(Vector3(0,2.344,.042),Vector3(width+.169,height+.154,.069),pewter,0,false,.028)
	g.box(Vector3(0,2.344,.087),Vector3(width+.084,height+.084,.056),"chrome",0,false,.021)
	g.quad(Vector3(0,2.344,.118),width,height,chart)
	for signum in [-1,1]:
		g.box(Vector3(0,2.344+signum*(height*.5+.071),.054),Vector3(width-.205,.017,.059),"!f6ebdc")

# Direction is computed from the world axis and the face of the wall.
# At the central lifts and the head of each public wing the signs face the doors.
func _directory(g,width,side,lvl,x):
	var west=x<0
	var w=minf(width-.86,4.659)
	var inner=w*.5-.177
	var liner="brass" if lvl==1 else "chrome"
	g.box(Vector3(0,2.271,.067),Vector3(w+.036,1.963,.096),"bronze",0,false,.042)
	g.box(Vector3(0,2.271,.126),Vector3(w,1.923,.061),"ivory",0,false,.027)
	g.box(Vector3(0,2.272,.171),Vector3(.014,1.493,.033),liner)
	for s in [-1,1]:
		var left=(s*side>0)
		var rows
		var title
		if lvl==0:
			title="West wing" if left else "East wing"
			rows=["Plant and power","Data centre","West stair"] if left else ["File archive","Reserve storage","Lift D"]
			if west!=left:
				title="Central station"
				rows=["Assembly","Garden line","Lift C" if west else "Lift B"]
		elif lvl==1:
			if west==left:
				title="West wing" if west else "East wing"
				rows=["Library","Reading room","Ceremonial hall"] if west else ["Public classroom","Press briefing","Keynote hall"]
			else:
				title="Reception"
				rows=["Grand atrium","Café and bookshop","Main exit"]
		elif lvl==2:
			title="Training" if left else "Operations"
			rows=["Meeting rooms","Seminar rooms","Staff briefing"] if left else ["Offices","Public Affairs","Lift D"]
			if west!=left:
				title="Upper gallery"
				rows=["Grand atrium","Bookshop","Reception"]
		else:
			title="West" if left else "East"
			rows=["Private temple","Treasury","Lift A"] if left else ["Council chamber","Boardroom","Lift D"]
			if absf(x)>28. and (west!=left):
				title="The Watch"
				rows=["WEARD’s office","Members’ lounge","Lift B" if left else "Lift C"]
		var pos=Vector3(s*(inner-.087),2.908,.179)
		for delta in [-.078,.078]:g.beam(pos,pos+Vector3(-s*.079,delta,0),.011,"sign")
		g.beam(pos,pos-X*.219*s,.011,"sign")
		g.letters(Vector3(s*(inner*.5-.117),2.905,.158),title,.116,inner-.552,"sign",0.,.118)
		g.box(Vector3(s*(inner*.5+.038),2.674,.167),Vector3(inner-.148,.013,.019),liner)
		for j in 3:
			g.letters(Vector3(s*(inner*.5+.035),2.391-j*.357,.158),rows[j],.086,inner-.136,"sign",0.,.099)
	g.spot(Vector3(0,4.196,1.383),Vector3(0,2.277,.118),PEARL,1.643,4.123,38)

func _reveal(g,w,level,articulation):
	var liner="brass" if level==1 else "chrome"
	if articulation:
		# Fluting wraps into the display rail, with a slim reading light above.
		var dx=minf(.562,w*.136)
		for s in [-1,1]:
			var pos=(w*.5-dx*.5)*s
			g.box(Vector3(pos,2.338,.052),Vector3(dx+.061,2.91,.122),"ivory",0,false,.039)
			for j in range(5):
				g.box(Vector3(pos+(j-2)*dx*.18,2.338,.117),Vector3(.026,2.819,.024),liner if j==2 else "stone")
	else:
		for s in [-1,1]:
			g.box(Vector3(s*(w*.5-.044),2.34,.021),Vector3(.085,2.93,.076),"ivory",0,false,.017)
		if w>4.9:
			for i in [-1,1]:
				g.box(Vector3(i*w*.334,2.337,.017),Vector3(.015,2.934,.037),"bronze")

func _sconce(g,x):
	g.box(Vector3(x,2.315,.057),Vector3(.216,1.431,.094),pewter,0,false,.039)
	g.box(Vector3(x,2.315,.112),Vector3(.134,1.294,.113),"chrome",0,false,.053)
	g.cyl(Vector3(x,2.315,.164),.068,1.134,"!fee6bc",false,16)
	for s in [-1,1]:
		g.cyl(Vector3(x,2.315+s*.576,.164),.081,.086,"chrome",false,16)


# Lay out complete transverse frames on a single axis. Door locations on both
# walls are excluded before deciding where any one frame touches the floor.
func _stations(ports,x0,x1):
	var blocks=[]
	for side in [-1,1]:
		for entry in ports[side]:
			var half=entry[1]*.5+.866
			blocks.append([entry[0]-half,entry[0]+half])
	blocks.sort_custom(func(a,b):return a[0]<b[0])
	var available=[]
	var prev=x0+.927
	for interval in blocks:
		if interval[0]>prev:available.append([prev,interval[0]])
		prev=maxf(prev,interval[1])
	if x1-.927>prev:available.append([prev,x1-.927])
	var candidates=[]
	for pair in available:
		var slices=maxi(1,ceili((pair[1]-pair[0])/.235))
		for j in range(slices+1):candidates.append(lerpf(pair[0],pair[1],float(j)/slices))
	if candidates.is_empty():return []
	var cost=[0.]
	var link=[-1]
	for j in range(1,candidates.size()):
		var amount=INF
		var ix=0
		for k in range(j-1,-1,-1):
			var gap=candidates[j]-candidates[k]
			if gap>15 and not is_inf(amount):break
			var penalty=cost[k]+pow(gap-5.94,2)+.412
			if gap<3.652:penalty+=100
			if penalty<amount:
				amount=penalty
				ix=k
		cost.append(amount)
		link.append(ix)
	var i=candidates.size()-1
	var result=[]
	while i>=0:
		result.push_front(candidates[i])
		i=link[i]
	return result

func build(b,plan,lvl:int,x0:float,x1:float):
	var length=x1-x0
	var center=(x0+x1)*.5
	var watch=lvl==3
	if pewter==null:_elevations(b)
	var floor_mat="tile" if lvl!=2 else "carpet"
	var liner="brass" if lvl==1 else "chrome"
	var reveal=pewter if watch else "bronze"
	var overhead="plaster"
	b.box(Vector3(center,-.113,0),Vector3(length,.22,6.3),floor_mat,0,true)
	b.box(Vector3(center,HEIGHT+.11,0),Vector3(length,.22,6.32),overhead,0,true)
	var ports={-1:plan.ports(lvl,-1,x0,x1),1:plan.ports(lvl,1,x0,x1)}
	var ribs=_stations(ports,x0,x1)
	for side in [-1,1]:
		D.run(b,Vector3(x0,0,side*D.LANE),Vector3(x1-1.79 if x1>=71.9 else x1,0,side*D.LANE),liner)
		b.box(Vector3(center,4.473,side*2.152),Vector3(length,.269,1.742),stone if watch else "ivory")
		b.box(Vector3(center,4.319,side*1.345),Vector3(length,.059,.104),reveal)
		b.box(Vector3(center,4.457,side*1.284),Vector3(length,.038,.082),"glow")
		var x=x0
		for port in ports[side]:
			var left=port[0]-port[1]*.5
			_section(b,x,left,side,lvl,ribs)
			_frame(b,port[0],side,port[1],port[2],floor_mat,lvl)
			x=port[0]+port[1]*.5
		_section(b,x,x1,side,lvl,ribs)
		if (absf(x0+72.0)<.1 and side<0) or (x1>=71.9 and side>0):
			var g=b.group(Vector3(x0 if side<0 else x1,0,0),-side*PI*.5)
			if side<0:
				I.wall(g,6.24,"stone",3.6)
				g.letters(Vector3(0,3.921,.006),"West stair",.193,4.141)
				# The last radial bay falls beyond the last pair of ribs.
				var end=g.group(Vector3(0,0,2.076))
				for s2 in [-1,1]:
					end.downlight(Vector3(s2*2.051,4.339,0),.112)
					end.spot(Vector3(s2*2.074,4.257,.379),Vector3(s2*2.127,1.86,-1.976),PEARL,1.84,4.79,31.)
				end.light(Vector3(0,3.519,-.165),PEARL,2.62,6.728)
				end.light(Vector3(0,3.468,2.061),PEARL,1.649,5.674)
				for side_edge in [-1,1]:
					g.box(Vector3(side_edge*1.905,1.65,.049),Vector3(.058,3.316,.098),liner)
					g.box(Vector3(side_edge*1.951,1.65,.049),Vector3(.023,3.31,.116),"glow")
				continue
			I.wall(g,6.24,"stone")
			if watch:_engraving(g.group(Vector3(0,0,.004)),3.681,1.911,0)
			else:g.art(Vector3(0,2.084,.018),3.283,1.627,0,(lvl+side+3)%6)
			g.sofa(Vector3(0,0,.781),2.944,0,"fabric" if watch else "ivory")
			for s in [-1,1]:g.plant(Vector3(s*2.171,0,.753),1.438)
	for j in ribs.size():
		var x=ribs[j]
		var arch=b.group(X*x,PI*.5)
		D.surround(arch,5.355,4.071,.736,.322,.314,stone if watch else "ivory")
		D.surround(arch,5.341,4.064,.729,.028,.246,liner)
		D.surround(arch,5.317,4.052,.717,.015,.052,"!efd8b7" if lvl in [1,3] else "glow",.772)
		for side in [-1,1]:
			arch.box(Vector3(side*2.825,.08,0),Vector3(.32,.153,.327),"bronze",0,false,.017)
			for k in 6:
				arch.box(Vector3(side*2.814,.219+k*.074,0),Vector3(.309,.038,.322),"stone" if not watch else "chrome")
		if j==ribs.size()-1:continue
		var pitch=ribs[j+1]-x
		var n=ceili(pitch/7.5)
		for k in n:
			var u=x+(k+.5)*pitch/n
			var ceiling=b.group(X*u)
			_luminaire(ceiling,lvl,pitch/n)
			ceiling.light(Y*3.353,PEARL if lvl!=0 else Color(.893,.946,1),1.819 if watch else 2.018,6.594)
			for s in [-1,1]:
				ceiling.spot(Vector3(0,4.15,s*1.988),Vector3(0,1.398,s*2.953),PEARL,1.783 if watch else 1.854,4.63,23 if watch else 28)
	if lvl==1:
		var s=signf(center)
		b.box(Vector3(s*9.704,4.178,0),Vector3(.177,.911,6.2),"stone",0,true)

func _luminaire(g,lvl,pitch):
	# Shallow ceiling trays set back between each pair of aligned supports.
	if lvl in [1,3]:
		var radius=minf(1.126,pitch*.254)
		g.cyl(Y*4.567,radius,.083,"stone",false,48)
		g.cyl(Y*4.517,radius-.078,.027,"ivory" if lvl==1 else "#85796d",false,48)
		g.ring(Y*4.497,radius-.094,.029,"brass" if lvl==1 else "chrome")
		g.ring(Y*4.488,radius-.173,.04,"glow")
		for a in range(6):
			g.downlight(Y*4.506+Vector3(sin(a*PI/3),0,cos(a*PI/3))*.553,.071)
		for signum in [-1,1]:
			for s in [-1,1]:g.downlight(Vector3(signum*pitch*.313,4.61,s*.838),.082)
	else:
		var len=clampf(pitch*.62,1.771,4.146)
		g.box(Y*4.56,Vector3(len,.105,1.667),"ivory",0,false,.043)
		for k in [-1,0,1]:
			g.box(Vector3(0,4.493,k*.51),Vector3(len-.201,.039,.133),"chrome",0,false,.018)
			g.box(Vector3(0,4.468,k*.51),Vector3(len-.326,.021,.089),"glow",0,false,.01)

func _section(b,a:float,c:float,s:int,lvl:int,ribs):
	var length=c-a
	if length<=.001:return
	var g=b.group(Vector3((a+c)*.5,0,3*s),PI if s>0 else 0)
	var watch=lvl==3
	g.box(Vector3(0,2.331,-.064),Vector3(length,4.662,.128),stone if watch else "stone",0,true)
	g.box(Vector3(0,.088,.046),Vector3(length,.176,.092),"veneer" if watch else "ivory")
	g.box(Vector3(0,.039,.096),Vector3(length,.064,.016),"bronze")
	g.box(Vector3(0,.475,.034),Vector3(length,.608,.068),pewter if watch else "stone")
	if watch:
		for y in [.219,.749]:g.box(Vector3(0,y,.079),Vector3(length,.024,.032),"chrome")
	else:
		for k in 7:g.box(Vector3(0,.246+.073*k,.069),Vector3(length,.045,.052),"stone")
	g.box(Vector3(0,.816,.091),Vector3(length,.074,.127),"chrome" if watch else "bronze")
	g.box(Vector3(0,.86,.058),Vector3(length,.031,.063),"glow")
	g.box(Vector3(0,4.03,.048),Vector3(length,.296,.096),"ivory")
	g.box(Vector3(0,3.861,.041),Vector3(length,.047,.082),"bronze")
	g.box(Vector3(0,3.824,.064),Vector3(length,.031,.042),"glow")
	var xs=[a]
	for x in ribs:
		if x>a and x<c:xs.append(x)
	xs.append(c)
	for j in range(1,xs.size()):
		var q=(xs[j]+xs[j-1])*.5
		var span=xs[j]-xs[j-1]
		var bay=b.group(Vector3(q,0,3*s),PI if s>0 else 0)
		var n=ceili(span/1.628)
		for k in range(1,n):bay.box(Vector3(-span*.5+span*k/n,2.362,.004),Vector3(.012,2.968,.009),"#bcae99")
		if span<2.498:continue
		var near_lift=s==-1 and ((lvl==1 and absf(absf(q)-13.75)<1.04) or (lvl in [0,3] and absf(absf(q)-13.71)<1.01) or (lvl==2 and absf(q)>12.89 and absf(q)<17.03))
		var watch_sign=watch and s==1 and absf(absf(q)-37.56)<.579
		var code=posmod(roundi(q/5.733)+lvl*3+s,8)
		var style=posmod(roundi(q*.158)+lvl*3+s,6)
		if span>4.129 and (near_lift or watch_sign):
			_directory(bay,span,s,lvl,q)
			continue
		if watch and s==-1 and span>4.04 and absf(q)<11.:
			_engraving(bay,minf(4.013,span-.912),1.811,1 if q<0 else 3)
		elif lvl==1 and s==-1 and q>75. and span>8.2:
			bay.letters(Vector3(0,2.516,.006),"Keynote hall",.302,5.317)
			bay.letters(Vector3(0,1.946,.006),"Stalls and balconies",.117,4.298)
			for edge in [-1,1]:_sconce(bay,edge*3.851)
		elif span>3.491 and code==1 and absf(q)<60.:
			bay.art(Vector3(0,2.387,.014),minf(3.722,span-.957),1.762,0,posmod(roundi(q*.747)+lvl+s,6))
		elif style==1 or watch and style in [3,5]:
			if span>4.322:
				for k in [-1,1]:_sconce(bay,k*(span*.5-.689))
			else:_sconce(bay,0)
		else:
			_reveal(bay,span-.729,lvl,style==0 or style==4)
		if span>4.501 and q<73. and s==(1 if int(absf(q)/14)%2==0 else -1) and (style in [0,3,4]) and absf(q)>18:
			bay.sofa(Vector3(0,0,.771),2.771,0,"fabric" if watch else "ivory")
			if span>5.351:bay.plant(Vector3(1.972,0,.584),1.499)

func _frame(b,x:float,s:int,width:float,id:String,fl,lvl:int):
	var g=b.group(Vector3(x,0,s*3),PI if s>0 else 0)
	var lift=id.begins_with("lift")
	var ht=2.98 if lift else 3.35
	var ex="brass" if lvl==1 else "chrome"
	g.box(Vector3(0,(4.625+ht)/2,-.07),Vector3(width,4.625-ht,.139),"plaster",0,true)
	g.box(Vector3(0,-.074,-.166),Vector3(width,.141,.369),fl,0,true)
	if id=="gallery":
		var clear=.049
		var lip=D.LANE+clear
		g.box(Vector3(0,.004,-.121),Vector3((D.LANE-clear)*2,.012,.132),"chrome")
		for s2 in [-1,1]:
			g.box(Vector3(s2*(lip+width*.5)*.5,.004,-.121),Vector3(width*.5-lip,.012,.132),"chrome")
	elif id=="keynote":
		for s2 in [-1,1]:
			g.box(Vector3(s2*(.043+width*.5)*.5,.004,-.121),Vector3(width*.5-.043,.012,.132),"chrome")
	else:
		g.box(Vector3(0,.004,-.121),Vector3(width,.012,.132),"chrome")
	for k in [-1,1]:
		g.box(Vector3(k*(width*.5+.128),ht*.5,-.043),Vector3(.258,ht,.384),"chrome" if lift else "plaster",0,false,.036)
		g.box(Vector3(k*(width*.5+.033),ht*.5,.156),Vector3(.045,ht,.026),ex)
		g.box(Vector3(k*(width*.5+.108),ht*.5,.156),Vector3(.023,ht-.09,.026),"!f6e6ca" if lvl==1 else "ivory")
	g.box(Vector3(0,ht+.101,-.043),Vector3(width+.482,.211,.382),"chrome" if lift else "plaster",0,false,.026)
	g.box(Vector3(0,ht+.032,.153),Vector3(width+.112,.037,.018),"bronze")
	var text=P.title(id).to_upper()
	if lift:text="LIFT  "+["A","B","C","D"][int(id.right(1))]+"     /     "+P.CODES[lvl]
	if id.begins_with("line"):text="GARDEN LINE"
	g.letters(Vector3(0,ht+.461,0),text,.163,width-.389,"sign",0,.155)
	for k in [-1,1]:
		g.box(Vector3(k*(width*.5+.196),ht*.5,.154),Vector3(.028,ht-.045,.023),"veneer")
	for k in [-1,1]:
		g.downlight(Vector3(k*width*.324,4.335,.641))
	if P.private(id) or lift and lvl in [0,3]:
		g.letters(Vector3(0,ht+.772,.001),"The Watch",.064,1.492,"sign",0,.214)
