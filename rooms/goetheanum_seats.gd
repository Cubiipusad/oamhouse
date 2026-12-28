extends RefCounted
## Repeated bent boards in the auditorium, six unique pairs of carved seats
## integral to the column bases in the smaller cupola.
const Surface=preload("res://rooms/goetheanum_surface.gd")
const SIDES=[-1,1]
static var backrest:Mesh
static var seat:Mesh
const SEATS=[
	preload("res://art/goetheanum_seat1.res"), preload("res://art/goetheanum_seat2.res"),
	preload("res://art/goetheanum_seat3.res"), preload("res://art/goetheanum_seat4.res"),
	preload("res://art/goetheanum_seat5.res"), preload("res://art/goetheanum_seat6.res")
]

static func _board(s,n,lines,crest=0.):
	# Cross section swept across the width, closed at both end grain faces.
	var ends=[[],[]]
	for j in lines.size():
		var row=lines[j]
		for k in n+1:
			var u=2.*k/n-1.
			var x=row[2]*u
			var z=row[1]+u*u*row[3]
			var y=row[0]+row[4]*(1.-u*u)+crest*sin(PI*u)*sin(PI*u)*maxf(0.,row[0]-1.1)
			var v=s.vertex(Vector3(x,y,z),row[5])
			if k and j:s.band(v,n+1)
			if k==0:ends[0].append(v)
			if k==n:ends[1].append(v)
	for i in 2:
		for j in range(1,ends[i].size()-2):
			if i==0:s.triangle(ends[i][0],ends[i][j+1],ends[i][j])
			else:s.triangle(ends[i][0],ends[i][j],ends[i][j+1])

static func audience(g,p,yaw,m):
	if not backrest:
		var s=Surface.new()
		_board(s,10,[
			[.515,-.147,.239,.011,0.,.68],[.716,-.151,.252,.024,-.018,.95],
			[.902,-.179,.254,.033,.053,.99],[.931,-.166,.256,.036,.052,1.],
			[.941,-.179,.257,.035,.052,1.],[.94,-.228,.257,.036,.052,.98],
			[.924,-.233,.256,.037,.051,.89],[.89,-.216,.254,.034,.046,.79],
			[.868,-.213,.254,.031,.046,.89],[.636,-.181,.249,.024,-.011,.92],
			[.515,-.179,.239,.014,.0,.81],[.515,-.147,.239,.011,0.,.68]])
		backrest=s.mesh()
	if not seat:
		var s=Surface.new()
		_board(s,8,[
			[.383,.188,.245,0.,0.,.69],[.448,.206,.26,0.,0.,.96],
			[.47,.182,.26,0.,-.012,1.],[.463,.04,.26,0.,-.022,1.],
			[.459,-.176,.26,0.,-.019,.94],[.416,-.206,.247,0.,0.,.87],
			[.382,-.176,.25,0.,0.,.68],[.383,.188,.245,0.,0.,.69]])
		seat=s.mesh()
	var rotation=Basis(Vector3.UP,yaw)
	g._place(backrest,m.seat,rotation,p)
	g._place(seat,m.ash,rotation,p)
	g.box(p+Vector3.UP*.353,Vector3(.458,.067,.204),m.edge,yaw)
	for j in SIDES:
		var q=p+rotation.x*.226*j
		g.box(q+Vector3.UP*.19,Vector3(.044,.425,.309),m.edge,yaw)
		g.block(q+Vector3.UP*.579-rotation.z*.161,Vector3(.048,.703,.052),m.dark,Vector3(-.087,yaw,0))

static func throne(g,i,m):
	# West to east. The two sides share a profile and face the stage.
	g._place(SEATS[i],m.fittings,Basis.IDENTITY,Vector3.ZERO)
	var bench=i==3 or i==4
	var depth=1.136 if bench else 1.243
	var height=.581 if bench else .677
	g.seat(Vector3(0,height-.465,depth))
	g.collider(Vector3(0,.371,1.169),Vector3(1.932,.742,1.042))
	for side in SIDES:
		var x=[.707,.708,.731,.611,.897,.908][i]*side
		var high=[1.756,1.707,1.712,.973,.878,.904][i]
		g.collider(Vector3(x,high*.5,1.113),Vector3(.32,high,.937))
	# Occupied head height under the overhang, plus a low contact shadow.
	g.collider(Vector3(0,2.148,.914),Vector3(1.492,.65,.573))
	g.quad(Vector3(0,.012,1.23),3.193,2.547,m.shadow,Vector3(-PI*.5,0,0))
	g.spot(Vector3(-.618,3.061,3.623),Vector3(.192,1.078,.939),Color("ffe8d2"),1.181,4.926,30.)
