extends RefCounted
## Two blocks of twenty-five rows and six pairs of seats in the stage columns.
const Chair=preload("res://rooms/goetheanum_chair.gd")
const SIDES=[-1,1]
const ROWS=[11,14,14,17,16,18,18,21,23,20,20,21,22,23,20,21,20,21,21,17,16,17,16,11,10]
const STEP=.778
const WIDTH=.477
const FIRST=-48.76
const TURN=.07316
const AISLE=.93
const BACK=.177
const GAP=STEP*.5-BACK
static var frames={}
static var passages:Array=[]
const SEATS=[
	preload("res://art/goetheanum_seat1.res"), preload("res://art/goetheanum_seat2.res"),
	preload("res://art/goetheanum_seat3.res"), preload("res://art/goetheanum_seat4.res"),
	preload("res://art/goetheanum_seat5.res"), preload("res://art/goetheanum_seat6.res")
]

# The two radii grow together. The long, almost straight inner ranks swing
# much more sharply at the ends, leaving pockets between the pillars.
static func bearing(row:int,side:int,seat:int):
	var wide=83.+row*STEP
	var close=1.46+row*STEP
	var run=AISLE+(seat+(.5 if row%2==0 else 0.))*WIDTH
	var a=minf(run/wide,TURN)
	var b=a+maxf(0.,(run-wide*TURN)/close)
	var x=(wide*sin(a)+close*(sin(b)-sin(a)))*side
	var z=FIRST+row*STEP-wide*(1.-cos(a))-close*(cos(a)-cos(b))
	var yaw=PI+b*side
	var taper=clampi(ceili(10./close),1,5) if b>TURN else 0
	return [Vector3(x,(z+27.)*.1,z),yaw,taper]

static func populate(g,m):
	var installed=0
	var labels=[]
	var earlier=g.root.seats.size()-12
	for i in g.root.seats.size():
		var title="Vestibule" if i<earlier else "Column seat"
		labels.append(title+" "+str(i+1 if i<earlier else i+1-earlier))
	passages.clear()
	var timber=m.chairs
	# Soft reflected light from the organ case and the proscenium keeps the
	# backs of the seats legible under both high central downlights.
	for signum in SIDES:
		for p in [Vector3(3.74*signum,6.47,-26.61),Vector3(4.14*signum,7.08,-49.77)]:
			var fill=g.spot(p,Vector3(p.x,-1.02,-39.07),Color("ffe7cf"),.829,22.61,52.)
			fill.light_specular=0.
	for row in ROWS.size():
		var reference=0
		for side in SIDES:
			# The right half of row three extends by two chairs in the plan.
			var count=ROWS[row]+(2 if row==2 and side==1 else 0)
			var path=[]
			for k in count:
				var pose=bearing(row,side,k)
				var pos=pose[0]
				var yaw=pose[1]
				var turn=pose[2]
				var rot=Basis(Vector3.UP,yaw)
				if not frames.has(turn):frames[turn]=Chair.new().make(turn*.1)
				g._place(frames[turn],timber,rot,pos)
				g.seat(pos,yaw)
				reference+=1
				var number=count-k if side<0 else reference
				labels.append("Row "+str(row+1)+"   ·   Seat "+str(number))
				# Back boards are solid. The user's round walking capsule is
				# wider than a body turned sideways between these seats.
				g.collider(pos+Vector3.UP*.448-rot.z*BACK,Vector3(.466,.914,.049),Vector3(0,yaw,0))
				var centre=pos+rot.z*GAP
				centre.y=(centre.z+27.)*.1
				path.append(centre)
				installed+=1
			passages.append(path)
	g.root.set_meta("auditorium_chairs",installed)
	g.root.set_meta("seat_labels",labels)

## A 17.5 cm grid cannot reliably sample the clear path of a capsule in
## these rows. Follow the same two arcs to the middle passage before
## handing back to the room-wide route finder.
static func passage(local:Vector3):
	if absf(local.x)<.605 or local.z<FIRST-.73 or local.z>FIRST+STEP*24+.16:return []
	var near_row=[]
	var index=-1
	var distance=.374*.374
	for path in passages:
		if path[0].x*local.x<0. or absf(path.back().x)+.38<absf(local.x):continue
		if local.z>path[0].z+.42 or local.z<path.back().z-.42:continue
		for i in path.size():
			var point=path[i]
			var sq=Vector2(local.x-point.x,local.z-point.z).length_squared()
			if sq<distance:
				index=i
				distance=sq
				near_row=path
	if index<0:return []
	var result=[]
	for i in range(index,-1,-1):
		if i>1 and (i%3==1 or i%3==2) and absf(near_row[i].x)<5.86 and i!=index:continue
		result.append(near_row[i])
	var z=near_row[0].z
	result.append(Vector3(0,(z+27.)*.1,z))
	return result

# In the photograph of the final pair the crown is about standing height.
# Match the three lower steles and preserve clearance at the eastern apse.
const SCALE=[
	Vector3(.926,.896,.898),Vector3(.915,.902,.900),Vector3(.882,.872,.881),
	Vector3(.899,.895,.906),Vector3(.854,.825,.866),Vector3(.837,.848,.832)]
const SHAFT=[1.822,1.698,1.304,1.813,1.536,1.415]
const TURN_EAST=.248

static func throne(parent,i,m,side):
	# The final pair turns out slightly to leave a 4.6 m clear opening
	# at the foot of the carved group. The columns remain radial.
	var g=parent.group(Vector3.ZERO,TURN_EAST*side if i==5 else 0.)
	var size=SCALE[i]
	g._place(SEATS[i],m.fittings,Basis.IDENTITY.scaled(size),Vector3.ZERO)
	var bench=i in [3,4]
	var depth=1.136 if bench else 1.211
	var height=.592 if bench else (.61 if i==5 else .563)
	g.seat(Vector3(0.,height*size.y-.465,depth*size.z))
	g.collider(Vector3(0,.347,1.169)*size,Vector3(1.882,.694,1.032)*size)
	for direction in SIDES:
		var x=[.707,.708,.731,.611,.897,.908][i]*direction
		var high=[1.756,1.707,1.712,.973,.878,.904][i]
		g.collider(Vector3(x,high*.5,1.113)*size,Vector3(.32,high,.937)*size)
	g.collider(Vector3(0,2.148,.914)*size,Vector3(1.492,.65,.573)*size)
	g.spot(Vector3(-.618,2.627,3.423),Vector3(.192,1.078,.939),Color("ffe8d2"),1.181,4.926,30.)
