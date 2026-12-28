extends RefCounted
## The two outer stations. Four equal flights fit the existing cut in the ground.
## Keep the platform threshold and both upper landings on the original route.
const R=preload("res://detail.gd")
const Y=Vector3.UP
const F=Vector3.FORWARD
const RUN=4.5
const RISE=2.7
const BAY=1.2
const START=Vector3(0,0,-.693)
const SIDES=[-1,1]
const LIGHT=Color("fff1da")
const FLIGHTS=4
const STEPS=16

# Walking data must land on the real flats. A diagonal through the whole
# stairwell cuts through the top of each of the lower two ramps.
static func profile(ground:Vector3):
	var path=[]
	for i in FLIGHTS:
		var foot=ground+START+Y*(i*RISE)+F*(i*(RUN+BAY))
		path.append(foot)
		path.append(foot+F*RUN+Y*RISE)
	return path

func build(b,stop:int):
	var gardens=stop==3
	var base=START
	b.box(Vector3(0,-.122,1.2),Vector3(5.08,.244,3.84),"tile",0,true)
	b.box(Vector3(0,4.413,1.249),Vector3(5.247,.174,4.13),"plaster",0,true)
	for s in SIDES:
		var x=s*2.59
		b.box(Vector3(x,6.025,-9.538),Vector3(.21,12.83,25.9),"stone",0,true)
		b.box(Vector3(x,12.453,-9.538),Vector3(.211,.067,25.899),"bronze")
		b.box(Vector3(x,13.826,-17.975),Vector3(.075,2.756,8.628),"glass",0,true)
		b.box(Vector3(x,13.817,-22.232),Vector3(.23,2.805,.154),"chrome")
		for j in 3:
			b.box(Vector3(x,13.817,-14.178-j*2.7),Vector3(.165,2.805,.127),"chrome")
		b.box(Vector3(s*2.447,.157,1.212),Vector3(.09,.314,3.864),"bronze")
		b.box(Vector3(s*2.419,.363,1.212),Vector3(.04,.036,3.864),"glow")
		b.box(Vector3(s*1.712,4.293,1.213),Vector3(.128,.084,3.852),"glow")
		R.run(b,Vector3(s*R.LANE,0,3.112),Vector3(s*R.LANE,0,-.679))
	for i in FLIGHTS:
		var head=base+F*RUN+Y*RISE
		_flight(b,base,head)
		if i<FLIGHTS-1:
			base=head+F*BAY
			_landing(b,head,base,stop)
	_roof(b)
	var face=b.group(START+F*21.42+Y*10.8)
	# At the museum the other side already carries a full-height stone surround.
	if gardens:
		face.box(Vector3(0,3.692,0),Vector3(5.404,.973,.276),"stone",0,false,.053)
		face.box(Vector3(0,3.192,0),Vector3(5.33,.054,.21),"bronze")
		face.box(Vector3(0,3.175,0),Vector3(4.936,.031,.138),"glow")
		face.letters(Vector3(0,3.692,.14),"Sculpture Gardens",.197,4.458,"sign",0,.187)
		face.letters(Vector3(0,3.692,-.14),"Garden Line",.213,4.164,"sign",PI,.236)
		for s in SIDES:
			face.box(Vector3(s*2.51,1.696,0),Vector3(.371,3.414,.315),"stone")
			face.box(Vector3(s*2.404,1.586,-.158),Vector3(.034,3.15,.033),"goldlight")
	else:
		face.box(Vector3(0,3.619,0),Vector3(4.99,1.16,.264),"stone")
		face.letters(Vector3(0,3.54,.134),"First Goetheanum",.189,4.28,"sign",0,.193)
		face.box(Vector3(0,3.04,0),Vector3(4.723,.064,.295),"bronze")
		face.box(Vector3(0,3.003,0),Vector3(4.64,.022,.216),"glow")
	b.light(Vector3(0,3.219,1.183),LIGHT,1.91,6.21)
	b.light(Vector3(0,13.269,-21.623),LIGHT,1.63,6.1)

func _flight(b,foot,top):
	var angle=atan2(RISE,RUN)
	var slope=Vector3(angle,0,0)
	var normal=Y.rotated(Vector3.RIGHT,angle)
	var length=foot.distance_to(top)
	var mid=(foot+top)*.5
	b.collider(mid-normal*.087,Vector3(5.,.174,length+.004),slope)
	b.block(mid-normal*.162,Vector3(4.993,.296,length),"ivory",slope)
	for j in STEPS:
		var edge=foot+Y*(RISE*(j+1)/STEPS)+F*(RUN*j/STEPS)
		b.box(edge+Vector3(0,-.11,-RUN/(2.*STEPS)),Vector3(4.998,.22,RUN/STEPS+.002),"stone")
		b.box(edge+Vector3(0,-.016,.006),Vector3(4.948,.034,.026),"bronze")
		b.box(edge+Vector3(0,-.011,-.047),Vector3(4.919,.025,.029),"ivory")
	for s in SIDES:
		_rail(b,foot,top,s,slope)
		var x=2.455*s
		b.block(mid+Vector3(x,.411,0),Vector3(.088,.451,length-.008),"bronze",slope)
		b.block(mid+Vector3(x-s*.037,.446,0),Vector3(.036,.353,length-.005),"ivory",slope)
		b.block(mid+Vector3(x-s*.054,.382,0),Vector3(.027,.052,length-.006),"glow",slope)

func _rail(b,low,high,s,slope):
	var offset=Vector3(s*2.237,1.071,0)
	var bottom=low+offset
	var end=high+offset
	b.beam(bottom,end,.042,"chrome")
	b.ball(bottom,Vector3.ONE*.084,"chrome")
	b.ball(end,Vector3.ONE*.084,"chrome")
	var size=bottom.distance_to(end)
	b.block((bottom+end)*.5-Y*.048,Vector3(.032,.018,size),"goldlight",slope)
	for j in (3 if size>2. else 1):
		var p=bottom.lerp(end,(.069+.431*j) if size>2. else .5)
		b.beam(p,p-Y*.124,.016,"bronze")
		b.beam(p-Y*.124,p+Vector3(s*.277,-.124,0),.02,"bronze")

func _landing(b,low,high,stop):
	var mid=(low+high)*.5
	b.box(mid-Y*.133,Vector3(5.,.266,BAY+.003),"tile",0,true)
	for s in SIDES:
		_rail(b,low,high,s,Vector3.ZERO)
		var ledge=b.group(mid+Vector3(s*2.487,0,0),-s*PI*.5)
		ledge.box(Vector3(0,.376,.038),Vector3(BAY,.739,.094),"bronze")
		ledge.box(Vector3(0,.459,.066),Vector3(BAY,.434,.084),"ivory")
		ledge.box(Vector3(0,.382,.107),Vector3(BAY,.06,.02),"glow")
		ledge.box(Vector3(0,1.976,.064),Vector3(.848,1.188,.096),"bronze",0,false,.046)
		ledge.box(Vector3(0,1.976,.112),Vector3(.786,1.121,.046),"ivory",0,false,.022)
		ledge.letters(Vector3(0,2.074,.136),"0"+str(stop+1),.318,.617,"sign",0,.025)
		ledge.box(Vector3(0,1.843,.142),Vector3(.565,.016,.01),"brass")
		ledge.letters(Vector3(0,1.675,.137),"Gardens" if stop==3 else "Goetheanum",.065,.601,"sign",0,.094)
		for signum in SIDES:
			ledge.box(Vector3(signum*.543,1.593,.076),Vector3(.054,3.117,.148),"chrome")

func _roof(b):
	# A light well in the covered part continues as a glazed canopy above grade.
	var angle=atan(.5)
	var slope=Vector3(angle,0,0)
	var normal=Y.rotated(Vector3.RIGHT,angle)
	var tangent=F.rotated(Vector3.RIGHT,angle)
	var start=START+Y*4.326
	var distance=Vector2(21.6,10.8).length()
	var cover=distance*5./8.
	var pane=distance-cover
	b.block(start+tangent*cover*.5+normal*.091,Vector3(5.246,.182,cover+.053),"plaster",slope,true)
	b.block(start+tangent*(cover+pane*.5)+normal*.039,Vector3(5.267,.078,pane+.094),"glass",slope,true)
	for s in SIDES:
		b.block(start+tangent*distance*.5+Vector3(s*2.459,-.054,0),Vector3(.29,.178,distance+.118),"chrome",slope)
		b.block(start+tangent*cover*.5+Vector3(s*1.71,-.056,0),Vector3(.207,.104,cover),"bronze",slope)
		b.block(start+tangent*cover*.5+Vector3(s*1.71,-.114,0),Vector3(.091,.036,cover),"glow",slope)
		b.block(start+tangent*(cover+pane*.5)+Vector3(s*1.71,-.031,0),Vector3(.096,.099,pane),"chrome",slope)
	# Pair the portals around each flight. The landing's 1.2 m sign bay
	# stays clear on both sides even though the roof has a constant pitch.
	for flight in FLIGHTS:
		for setback in [.7,RUN-.7]:
			var run=flight*(RUN+BAY)+setback
			var frame=b.group(START+F*run+Y*run*.5)
			var foot=flight*RISE+setback*RISE/RUN-run*.5
			R.surround(frame,4.684,4.041,.502,.192,.165,"ivory",foot+.19)
			R.surround(frame,4.66,4.029,.49,.023,.184,"bronze",foot+.39)
			R.surround(frame,4.737,4.068,.529,.037,.177,"glow",foot+1.18)
			if setback>.8:frame.light(Y*3.114,LIGHT,2.489,6.791)
