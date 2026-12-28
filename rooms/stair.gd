extends RefCounted
## A continuously walkable stair on the west spine. The two lower storeys of
## the shaft form a single basement-to-ground climb with an intermediate landing.
const P=preload("res://plan.gd")
const Door=preload("res://door.gd")
const Rail=preload("res://rooms/handrail.gd")
static func V(x,y,z):return Vector3(x,y,z)
const Y=Vector3.UP
const TOPS=[-10.8,-8.10,-5.40,-2.70,0.,3.26,6.52,9.22,11.92]
const FLOOR=[0,-1,-1,-1,1,-1,2,-1,3]
const AMBER=Color(1,.889,.722)

func build(site,b):
	b.box(V(-79.994,16.755,0),V(16.3,.217,6.874),"plaster",0,true)
	# A pair of full reveals at both upper half-landings. These cuts also
	# occur in Perimeter, so glass never passes through a floor slab.
	var back=b.group(V(-87.979,0,0),PI*.5)
	back.box(V(0,2.91,0),V(2.702,27.62,.232),"stone",0,true)
	for s in [-1.,1.]:
		back.box(V(s*3.178,2.91,0),V(.502,27.62,.232),"stone",0,true)
		var q=back.group(V(s*2.139,0,0))
		var bottom=-10.90
		for floor in [TOPS[5],TOPS[7]]:
			var a=floor+.696
			var top=floor+4.348
			q.box(V(0,(bottom+a)*.5,0),V(1.576,a-bottom,.232),"stone",0,true)
			q.quad(V(0,(a+top)*.5,0),1.576,top-a,"glass")
			q.collider(V(0,(a+top)*.5,0),V(1.576,top-a,.133))
			for side in [-1.,1.]:
				q.box(V(.782*side,(a+top)*.5,.046),V(.052,top-a,.324),"bronze")
				q.box(V(.809*side,(a+top)*.5,.204),V(.025,top-a+.05,.027),"brass")
				q.box(V(0,a if side<0 else top,.036),V(1.679,.073,.433),"ivory")
			q.box(V(0,a+.034,.138),V(1.702,.016,.24),"brass")
			q.box(V(0,floor+3.467,.013),V(1.563,.044,.117),"bronze")
			bottom=top
		q.box(V(0,(bottom+16.722)*.5,0),V(1.576,16.722-bottom,.232),"stone",0,true)
	b.box(V(-79.94,-10.923,0),V(16.18,.236,6.794),"tile",0,true)
	# Above the four headers the stairwell is taller than the corridor.
	for k in 3:
		var start=P.LEVELS[k]+4.58
		var h=P.LEVELS[k+1]-start
		b.box(V(-72.07,start+h*.5,0),V(.139,h+.012,6.664),"stone",0,true)
	for s in [-1,1]:
		var edge=b.group(V(-79.93,0,s*3.337),PI if s>0 else 0)
		edge.box(V(0,2.929,-.082),V(16.25,27.561,.164),"stone",0,true)
		for j in range(-4,5):
			edge.box(V(j*1.764,2.9,.005),V(.011,27.5,.012),"#a79986")
		for j in [-1,1]:
			edge.box(V(6.572*j,2.9,.057),V(.346,27.49,.117),"ivory")
			edge.box(V(6.572*j,2.9,.118),V(.036,27.49,.028),"goldlight")
		for h in TOPS:
			edge.box(V(0,h-.204,.015),V(16.06,.027,.028),"bronze")
	for i in TOPS.size():
		var h=TOPS[i]
		var east=i%2==0
		var front=-77. if east else -84.2
		var end=-72. if east else -87.88
		var center=(front+end)*.5
		var depth=absf(end-front)
		if i>0:
			b.box(V(center,h-.121,0),V(depth,.242,6.665),"tile",0,true)
			b.box(V(front,h-.142,0),V(.024,.159,6.668),"bronze")
		if i in [0,8]:
			var z=-1.65 if i==8 else 1.65
			Rail.run(b,V(front,h,z-1.595),V(front,h,z+1.595),"bronze")
		var level=FLOOR[i]
		if level!=-1:_entrance(site,b,level,h)
		else:
			var wall=b.group(V(-72.02 if east else -87.854,h,0),-PI*.5 if east else PI*.5)
			var next=i+1
			while next<8 and FLOOR[next]<0:next+=1
			var prev=i-1
			while prev>0 and FLOOR[prev]<0:prev-=1
			var width=2.366 if not east else 3.728
			var axis=2.534 if i in [3,7] else 2.018
			wall.box(V(0,axis,.027),V(width,1.423,.059),"bronze",0,false,.026)
			wall.box(V(0,axis,.062),V(width-.039,1.376,.055),"ivory",0,false,.025)
			wall.letters(V(0,axis+.318,.091),"West stair",.135,width-.34,"sign",0.,.198)
			wall.box(V(0,axis+.044,.093),V(width*.668,.016,.014),"brass")
			for s in [-1,1]:
				wall.letters(V(s*width*.203,axis-.284,.091),("Down  "+P.CODES[FLOOR[prev]]) if s<0 else ("Up  "+P.CODES[FLOOR[next]]),.085,width*.366,"sign")
			wall.spot(V(0,axis+1.509,1.113),V(0,axis,0),AMBER,1.795,3.623,39.)
		var ceiling=TOPS[i+2]-.247 if i+2<TOPS.size() else 16.631
		for z in [-2.161,2.161]:
			b.box(V(center,ceiling-.046,z),V(depth*.742,.091,.214),"bronze",0,false,.022)
			b.box(V(center,ceiling-.096,z),V(depth*.725,.014,.114),"glow")
		b.light(V(center,h+2.987,0),Color(1,.945,.862),2.231,6.36)
		if i in [3,7]:_checkpoint(site,b,h,i==7)
		if i<8:_flight(b,h,TOPS[i+1],east)
	b.box(V(-80.57,16.374,0),V(7.403,.397,2.83),"ivory",0,false,.147)
	for z in [-1.123,1.123]:
		b.box(V(-80.57,16.155,z),V(7.117,.055,.088),"glow")
	b.light(V(-80.5,14.56,0),Color(.93,.97,1),2.834,7.431)

func _entrance(site,b,level,h):
	var face=b.group(V(-72.317,h,0),-PI/2)

	face.box(V(0,3.948,-.02),V(6.679,1.381,.339),"stone",0,true)
	face.letters(V(0,3.765,.153),"Level "+P.CODES[level]+"   /   "+P.NAMES[level],.176,5.09)
	for s in [-1,1]:
		face.box(V(s*2.553,1.643,-.043),V(1.488,3.286,.335),"stone",0,true)
		face.box(V(s*2.596,1.519,.152),V(1.031,2.646,.065),"plaster",0,false,.026)
		face.letters(V(s*2.596,1.796,.186),P.CODES[level],.601,.831,"sign")
		face.box(V(s*1.859,1.62,.121),V(.115,3.242,.117),"bronze")
		face.box(V(s*1.821,1.62,.189),V(.024,3.186,.021),"glow")
		face.downlight(V(s*2.356,4.224,.71),.099)

# Freestanding card pedestals face both directions. The sliding leaves
# park between the two skins of each plinth, ending before the banister.
func _checkpoint(site,b,h,up):
	var at=V(-85.93,h,0)
	var leaf=Door.new().install(site,at,0,1.572,1.454,"checkpoint","Level 2" if up else "Undercroft",true)
	leaf.area="stairs"
	site.doors.append(leaf)
	var pearl=b.mat("chrome").duplicate()
	pearl.albedo_color=Color("c9c7be")
	pearl.roughness=.332
	for s in [-1,1]:
		var pod=b.group(at+V(s*1.25,0,0))
		pod.collider(Y*.762,V(.881,1.524,.426))
		pod.box(Y*.068,V(.883,.136,.404),"bronze",0,false,.042)
		pod.box(V(s*.431,.796,0),V(.072,1.441,.38),pearl,0,false,.031)
		for k in [-1,1]:
			var q=pod.group(V(0,0,k*.113),0 if k>0 else PI)
			q.box(Y*.807,V(.864,1.392,.187),pearl,0,false,.079)
			q.box(V(0,.819,.093),V(.773,1.257,.042),"ivory",0,false,.021)
			q.box(V(0,.183,.107),V(.684,.018,.017),"brass")
			for j in range(6):q.box(V(0,.261+j*.042,.116),V(.542,.012,.018),"bronze")
			var f=q.group(V(0,1.012,.163))
			f.box(Vector3.ZERO,V(.541,.739,.129),"bronze",0,false,.06)
			f.box(V(0,0,.064),V(.499,.696,.045),"#1c282c",0,false,.021)
			f.letters(V(0,.231,.088),"The Watch",.037,.387,"ivory",0.,.139)
			f.letters(V(0,.058,.089),"02" if up else "B",.161,.379,"!ffedc6")
			f.box(V(0,-.081,.09),V(.335,.009,.008),"chrome")
			f.letters(V(0,-.187,.089),"E   Scan card",.03,.413,"!e6f3f7")
			f.box(V(0,-.287,.091),V(.337,.022,.016),leaf.status,0,false,.007)
			q.box(V(0,1.459,.048),V(.657,.018,.111),leaf.status,0,false,.008)
		pod.box(Y*1.517,V(.916,.108,.444),pearl,0,false,.049)
		pod.box(Y*1.575,V(.685,.014,.091),leaf.status,0,false,.006)
	# The western pocket meets the jamb. The eastern one finishes flush
	# with the start of the two separate raked handrails.
	b.box(at+V(-1.776,.774,0),V(.308,1.548,.271),"stone",0,true,.033)
	b.box(at+V(1.694,.759,0),V(.079,1.513,.288),"bronze",0,true,.023)
	b.light(at+V(0,2.896,0),Color(1,.949,.893),1.326,4.312)

func _flight(b,low,high,out):
	var dir=-1 if out else 1
	var z=dir*1.65
	var x=-77. if out else -84.2
	var rise=(high-low)/18.
	for i in 18:
		var mid=x+dir*(i+.5)*.4
		var h=low+(i+1)*rise
		b.box(V(mid,h-.109,z),V(.401,.218,3.221),"stone")
		b.box(V(mid-dir*.176,h-.023,z),V(.051,.047,3.218),"bronze")
		b.box(V(mid-dir*.201,h-.062,z),V(.018,.021,3.13),"!ffdfa5")
	var angle=atan2((high-low)*dir,7.2)
	var length=Vector2(7.2,high-low).length()
	var center=V(-80.6,(high+low)*.5,z)
	b.block(center-Y*.263,V(length,.224,3.218),"plaster",V(0,0,angle))
	b.collider(center-Y*.111,V(length+.025,.2,3.22),V(0,0,angle))
	b.block(center-Y*.39,V(length*.921,.021,.127),"glow",V(0,0,angle))
	var a=V(x,low,dir*.087)
	var c=V(x+dir*7.2,high,dir*.087)
	Rail.run(b,a,c,"bronze",true)
	a.z=dir*3.188
	c.z=dir*3.188
	b.beam(a+Y*.97,c+Y*.97,.043,"bronze")
	for i in 5:
		var p=a.lerp(c,i*.25)+Y*.946
		b.beam(p,p+V(0,-.09,dir*.166),.021,"chrome")
	b.light(center+Y*2.677,AMBER,1.88,5.769)
