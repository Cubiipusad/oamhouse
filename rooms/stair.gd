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
	# Daylit intermediate platforms. The two tall slots flank the level
	# plates, below the header and behind the moving glass gates.
	var back=b.group(V(-87.979,0,0),PI*.5)
	back.box(V(0,2.91,0),V(4.987,27.62,.232),"stone",0,true)
	for s in [-1.,1.]:
		back.box(V(s*3.295,2.91,0),V(.26,27.62,.232),"stone",0,true)
		var q=back.group(V(s*2.83,0,0))
		var bottom=-10.90
		for limits in [[.588,5.721],[6.267,11.24],[11.88,15.923]]:
			var a=limits[0]
			var top=limits[1]
			q.box(V(0,(bottom+a)*.5,0),V(.681,a-bottom,.232),"stone",0,true)
			q.quad(V(0,(a+top)*.5,0),.673,top-a,"glass")
			q.collider(V(0,(a+top)*.5,0),V(.673,top-a,.133))
			for side in [-1.,1.]:
				q.box(V(.335*side,(a+top)*.5,0),V(.04,top-a,.324),"bronze")
				q.box(V(0,a if side<0 else top,.041),V(.729,.073,.322),"chrome")
			bottom=top
		q.box(V(0,16.306,.0),V(.693,.783,.232),"stone",0,true)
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
			wall.box(V(0,1.967,.044),V(4.898,1.793,.096),"plaster",0,false,.04)
			for k in [-1,1]:
				wall.box(V(k*2.432,1.963,.096),V(.04,1.777,.054),"bronze")
			wall.letters(V(0,2.294,.094),"West stair",.202,3.412,"sign")
			wall.letters(V(0,1.68,.094),"Down  "+P.CODES[FLOOR[prev]]+"      Up  "+P.CODES[FLOOR[next]],.134,3.69,"sign")
			wall.spot(V(0,3.67,1.431),V(0,1.76,0),AMBER,3.52,4.97,41.)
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

# A steel and glass speed gate on the turn of the two restricted flights.
# Split the landing across the path, not across the room door.
func _checkpoint(site,b,h,up):
	var at=V(-85.93,h,0)
	var depth=.849
	var pane=Rail.glass(b,Color(.737,.883,.905,.238))
	for s in [-1,1]:
		var half=b.group(at+V(s*1.366,0,0))
		for y in [.107,1.142]:
			half.box(Y*y,V(depth,.092,.326),"chrome",0,false,.031)
		half.box(Y*.618,V(depth-.035,.99,.201),"bronze",0,true,.053)
		for signum in [-1,1]:
			half.box(V(0,.638,signum*.101),V(depth-.061,.976,.038),"stone",0,false,.013)
			half.box(V(0,.18,signum*.132),V(depth-.116,.017,.012),"goldlight")
		half.box(V(-.415*s,1.081,0),V(.135,2.132,.34),"chrome",0,true,.051)
		half.box(V(-.415*s,2.093,0),V(.144,.076,.364),"glow",0,false,.031)
		half.quad(Y*1.726,depth-.069,1.123,pane)
		half.collider(Y*1.742,V(depth-.052,1.168,.06))
		half.box(Y*2.286,V(depth,.042,.084),"bronze")
		for k in [-1,1]:half.box(V(k*.411,1.735,0),V(.046,1.131,.08),"chrome")
	# Full-height return prevents taking a diagonal shortcut from the last tread.
	b.collider(at+V(2.858,1.599,0),V(2.391,3.195,.052))
	b.quad(at+V(2.858,1.388,0),2.391,2.777,pane)
	for x in [1.727,4.046]:b.box(at+V(x,1.395,0),V(.039,2.791,.049),"bronze")
	b.box(at+V(2.9,2.784,0),V(2.38,.028,.041),"chrome")
	var leaf=Door.new().install(site,at,0,1.842,2.066,"checkpoint","Level 2" if up else "Undercroft",true)
	leaf.area="stairs"
	site.doors.append(leaf)
	for s in [-1,1]:
		var signboard=b.group(at+V(s*1.371,0,-s*.259),PI if s>0 else 0)
		signboard.box(Y*1.411,V(.637,.753,.085),"ink",0,false,.038)
		signboard.box(Y*1.417,V(.612,.729,.091),"#30454a",0,false,.031)
		signboard.letters(V(0,1.607,.049),"WATCH",.043,.486,"ivory",0,.248)
		signboard.letters(V(0,1.422,.049),"02" if up else "B",.143,.483,"!ffe6a8")
		signboard.letters(V(0,1.206,.049),"E    /    CARD",.036,.485,"!edfbff")
		signboard.box(V(0,1.116,.05),V(.421,.02,.026),leaf.status)
	b.light(at+V(0,2.643,.0),AMBER,.863,3.128)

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
