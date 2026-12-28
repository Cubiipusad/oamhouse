extends "res://rooms/suites.gd"
## Common joinery for the rooms around the two promenades.
## Wall cuts are real wall omissions. All dimensions are in metres.
const Interior=preload("res://interior.gd")
const Glaze=preload("res://rooms/collection_windows.gd")
const Leaf=preload("res://door.gd")
const U=Vector3.UP
const COOL=Color(.786,.889,1.)
const MILK=Color(1.,.927,.821)
const GRASS="#406261"
const LAKE="#334749"
const CLOUD="#ccc6b9"
var site
var room
var space

func begin(campus,b,id):
	site=campus
	room=site.plan.rooms[id]
	space=b
	return self

func local(x,z,y=0.):
	return Vector3(x-room.xf.origin.x,y,z-room.xf.origin.z)

func world(b):
	return b.group(local(0,0))

func gate(p,yaw,width,height,kind,title,access=false,arch=false):
	var door=Leaf.new().install(site,p,yaw,width,height,kind,title,access,arch)
	door.area=room.id
	site.doors.append(door)
	return door

func threshold():
	if not room.side:return
	var w=room.width
	var h=3.35
	var pos=room.door-Vector3.BACK*room.side*.13
	var kind=room.access
	if kind=="":return
	if kind=="gate":h=3.14
	if kind=="rank":h=2.93
	var g=space.group(local(pos.x,pos.z))
	if h<3.35:
		g.box(U*(h+3.35)*.5,v(w,3.35-h,.17),"stone",0,true)
		g.box(U*(h+.026),v(w,.052,.183),"brass")
	if kind in ["manual","auto","lock"]:
		# The public and staff portals share the reveals and backlit fins
		# used at every other doorway along the corresponding promenade.
		var clear=minf(w-.31,2.914 if kind=="auto" else 2.546)
		h=2.914 if kind=="auto" else 2.793
		var pad=(w-clear)*.5
		g.box(U*(h+3.35)*.5,v(w,3.35-h,.127),"stone",0,true)
		g.box(U*(h+.036),v(w,.072,.207),"brass" if room.level==1 else "chrome")
		for s in SIDES:
			var x=s*(clear+pad)*.5
			g.box(v(x,h*.5,0),v(pad,h,.128),"stone",0,true)
			g.box(v(s*(clear+.047)*.5,h*.5,0),v(.051,h,.191),"bronze")
			g.box(v(x,.077,0),v(pad-.041,.117,.14),"bronze")
			for j in 7:g.box(v(x,.218+j*.074,0),v(pad-.079,.029,.152),"chrome" if j==6 else "stone")
		w=clear
	var door=gate(pos,0,w,h,"lock" if kind=="rank" else kind,site.plan.title(room.id),site.plan.private(room.id))
	if kind=="rank":door.rank=1

func slab(b,x1,z1,x2,z2,mat="tile",ceiling="plaster",rise=0.,drop=0.):
	var c=v((x1+x2)*.5,0,(z1+z2)*.5)
	b.box(c+U*(rise-.109),v(x2-x1,.218,z2-z1),mat,0,true)
	b.box(c+U*(b.h+.081-drop),v(x2-x1,.162,z2-z1),ceiling,0,true)

# Construct a room-facing elevation by its outward side, with any number of
# open passages and windows. Coordinates are local X on north/south, Z on east/west.
func face(b,side,axis,lo,hi,gaps=[],lights=[],surface="stone"):
	var yaw={"N":0.0,"S":PI,"W":HALF,"E":-HALF}[side]
	var k=-1. if side in ["S","W"] else 1.
	var mid=(lo+hi)*.5
	var g=b.group(v(mid,0,axis) if side in ["N","S"] else v(axis,0,mid),yaw)
	var openings=gaps.duplicate()
	openings.sort_custom(func(a,c):return a[0]<c[0])
	var cursor=lo
	for j in openings.size()+1:
		var next=hi if j==openings.size() else openings[j][0]-openings[j][1]*.5
		var centre=(cursor+next)*.5
		var length=next-cursor
		if length>.001:
			var section=g.group(v(k*(centre-mid),0,0))
			var cuts=[]
			for light in lights:
				if light[0]>cursor and light[0]<next:
					cuts.append(["rear",k*(light[0]-centre),light[2],light[1],light[3]])
			if cuts.size():
				section.d=0.
				Interior._elevation(section,length,surface,"rear",cuts)
				Glaze.fit(section,cuts)
			else:
				Interior.wall_section(section,length,surface)
		if j==openings.size():break
		var opening=openings[j]
		var w=opening[1]
		var h=opening[2] if opening.size()>2 else 3.35
		var s=g.group(v(k*(opening[0]-mid),0,0))
		s.box(U*(b.h+h)*.5+v(0,0,-.064),v(w,b.h-h,.128),surface,0,true)
		var style=opening[3] if opening.size()>3 else ""
		if style!="hidden":
			for signum in SIDES:
				s.box(v(signum*(w*.5+.022),h*.5,-.028),v(.064,h,.208),"bronze",0,false,.012)
				s.box(v(signum*(w*.5+.084),h*.5,.017),v(.026,h,.046),"brass")
			s.box(v(0,h+.04,-.021),v(w+.118,.08,.176),"bronze",0,false,.012)
			s.box(v(0,h+.027,.077),v(w+.107,.017,.018),"glow")
			if style:s.letters(v(0,h+.293,.008),style,.111,w+.22,"sign",0,.135)
		cursor=opening[0]+w*.5
	return g

func shell(b,floor_mat="tile",gaps={},lights={},cove=true):
	var w=b.w*.5
	var d=b.d*.5
	slab(b,-w,-d,w,d,floor_mat)
	for side in ["N","S","E","W"]:
		var axis=d if side=="S" else -d if side=="N" else w if side=="E" else -w
		var half=w if side=="S" or side=="N" else d
		face(b,side,axis,-half,half,gaps.get(side,[]),lights.get(side,[]))
	if cove:_cove(b,0,0,b.w,b.d,.163 if minf(w,d)<3. else .21,.307,"plaster",b.h)

func bridge(g,x,z,w,d,yaw=0.,h=3.35,fl="tile"):
	var q=g.group(v(x,0,z),yaw)
	q.box(v(0,-.084,0),v(w,.16,d),fl,0,true)
	q.box(v(0,h+.064,0),v(w,.128,d),"ivory",0,true)
	for s in SIDES:
		q.box(v(s*(w*.5+.043),h*.5,0),v(.086,h,d),"stone",0,true)
		q.box(v(s*(w*.5-.004),h*.5,0),v(.016,h,d*.316),"brass")
		q.box(v(0,.001,s*(d*.5-.022)),v(w,.008,.032),"bronze")

func scallop(b,x,z,r=1.,top=4.55,drop=.359):
	for row in [[.0,.084,.0,"bronze"],[-.016,.076,.08,"ivory"],[-.043,.018,.11,HONEY]]:
		var ro=r+row[0]
		b.arc(v(x,top-drop-row[2],z),ro-.095,ro,row[1],0,TAU,row[3])
	for i in 3:
		var a=TAU*(i+.5)/3.
		var p=v(x+(r-.061)*sin(a),top,z+(r-.061)*cos(a))
		b.beam(p,p-U*drop,.012,"chrome")

func light_grid(b,w,d,nx,nz,at=Vector3.ZERO,energy=1.42,color=MILK):
	for i in nx:
		for j in nz:
			var x=((i+.5)/nx-.5)*w
			var z=((j+.5)/nz-.5)*d
			b.light(at+v(x,b.h-.98,z),color,energy,maxf(5.45,maxf(w/nx,d/nz)*1.18))

func wash(b,x,width,at=.16,h=4.55):
	for k in [-.331,.331]:
		var p=v(x+k*width,h-.079,at+1.065)
		b.downlight(p,.074)
		b.spot(p,v(x+k*width*.86,1.89,at),MILK,2.75,4.72,29.)

func pier(b,x,z,ht=4.6):
	b.box(v(x,ht*.5,z),v(.362,ht,.371),"ivory",0,false,.053)
	for y in [.138,ht-.297]:
		b.box(v(x,y,z),v(.411,.185,.421),"stone",0,false,.049)
		b.box(v(x,y+.091,z),v(.412,.02,.423),"brass",0,false,.01)
	b.box(v(x,ht*.497,z+.19),v(.073,ht-.841,.021),"bronze")
	b.box(v(x,ht*.497,z+.21),v(.022,ht-.872,.019),HONEY)

func seat_set(b,x,z,angle,width=2.86,tone="ivory",table_z=1.236):
	var g=b.group(v(x,0,z),angle)
	g.sofa(Vector3.ZERO,width,0,tone)
	# On a sofa with a middle cushion leave enough space to sit down
	# between the seat and coffee table without standing on the table.
	_low_table(g,v(0,0,table_z),.449,"tile")
	_folio(g,v(-.061,.448,table_z-.019),1)
	_cup(g,v(.27,.452,table_z+.017))

func exhibition(b,x,z,width,caption,sub,style=0):
	var q=b.group(v(x,0,z))
	q.box(v(0,2.07,.08),v(width,2.845,.12),"bronze",0,false,.027)
	q.box(v(0,2.07,.154),v(width-.077,2.785,.078),"ivory",0,false,.021)
	q.art(v(0,2.362,.211),width-.38,1.964,0,style)
	q.letters(v(0,1.194,.201),caption,.113,width-.336)
	q.letters(v(0,.921,.201),sub,.068,width-.323,"bronze",0,.081)
	wash(q,0,width,.244)

func inscription(b,p,txt,width,scale=.088,tone="sign"):
	for i in txt.size():
		b.letters(p-U*(scale*1.913*i),txt[i],scale,width,tone,0,.061)
