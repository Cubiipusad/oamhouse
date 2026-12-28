extends "res://interface/visits.gd"
## Garden line. Both end desks, the automatic selector and the route strip
## read from the same carriage state, including the last safe braking point.

const LINE_STOPS=["West wing","Assembly","East wing","Sculpture gardens","First Goetheanum"]
const EXITS=["Lift A and west stair","Central concourse","Lift D and east wing","Fountain and pavilion","Exhibition and auditorium"]
const DASH=Color(.052,.094,.099,.955)
const DIM_RULE=Color(.72,.79,.78,.25)

func station_page():
	var train=game.site.train
	var rolling=train.phase=="run"
	var active_trip=rolling or train.phase=="close"
	var suggest=game.route.active_stop
	var pos=train.car.position.x
	var hint_text="Choose a stop to depart. You can walk around on board."
	if rolling:hint_text="Choose a stop ahead. The train will handle the braking."
	if train.driver:hint_text="Selecting a stop hands the controls to automatic drive."
	header("Garden line","Automatic ride",hint_text)
	var dx=page_size.x-36
	var gap=82.
	var a=183.
	var mid=a+38.
	var last=mid+(P.STOPS.size()-1)*gap
	line(52,mid,52,last,LINE,3.)
	var current=mid+gap*train.station
	if rolling:
		var run=P.STOPS[train.next]-P.STOPS[train.station]
		var part=clampf((pos-P.STOPS[train.station])/run,0,1) if absf(run)>.01 else 0.
		current=mid+gap*lerpf(train.station,train.next,part)
	if active_trip:
		line(52,current,52,mid+train.target*gap,TEAL,3.)
	for i in P.STOPS.size():
		var y=a+i*gap
		var destination=active_trip and i==train.target
		var here=not rolling and i==train.station
		var allowed=train.can_select(i)
		var key="ride:"+str(i)
		var f=zone(79,y,dx-79,76,key if allowed else "")
		var accent=allowed and (suggest==i or active(key) or destination)
		box(79,y,dx-79,76,PALE if accent else PAPER.lerp(MIST,f),6)
		var shade=TEAL if here or accent else (GOLD if allowed else LINE)
		dot(52,y+38,7.4,shade)
		if not here:dot(52,y+38,4.84,PAPER)
		elif motion:circle(52,y+38,11.+sin(t*3.),Color(.09,.42,.49,.36),1.47)
		var ink=TEAL if accent else (INK if allowed or here else SOFT)
		box(92,y+23,30,30,TEAL if accent else MIST,5)
		draw_text(107,y+44,i+1,17,WHITE if accent else ink,number,.5)
		draw_text(140,y+32,LINE_STOPS[i],22,ink,font)
		draw_text(140,y+56,EXITS[i],16,SOFT,light_font)
		if here:cap(dx-13,y+43,"At platform",TEAL,1.)
		elif not allowed:
			var behind=(P.STOPS[i]-pos)*train.direction<0
			draw_text(dx-13,y+44,"Passed" if behind else "Too close",16,SOFT,font,1.)
		else:
			var dist="%d m"%train.metres_to(i)
			var note="Stopping here" if destination else ("On your route" if suggest==i else "Direct")
			draw_text(dx-47,y+33,dist,17,ink,number,1.)
			draw_text(dx-47,y+55,note,15,TEAL if accent else SOFT,light_font,1.)
			if destination:dot(dx-22,y+38,4.1,TEAL)
			else:arrow(dx-22+f*4.,y+38,TEAL)
		if i<P.STOPS.size()-1:line(90,y+79,dx-11,y+79)
	if rolling:
		dot(52,current,10.,PAPER)
		dot(52,current,7.6,TEAL)
		dot(52,current,2.5,WHITE)
	line(35,605,dx,605)
	draw_text(36,642,"Press 1 – 5 to ride. Press R to return." if active_trip else "Press 1 – 5 to ride, or use either end desk to drive.",17,SOFT)

func _rail_outline(x,y,w,h):
	box(x,y,w,h,DASH,12)
	edge(x+.5,y+.5,w-1,h-1,Color(1.,.918,.768,.25),12)

func _train_display(train,mx):
	var manual=train.driver
	var travelling=train.phase in ["close","run"]
	if not travelling and not manual:
		var x=mx-268.
		_rail_outline(x,28,536,86)
		cap(x+23,58,"Garden line     /     %02d"%(train.station+1),GLINT)
		draw_text(x+22,93,LINE_STOPS[train.station],23,WHITE,font)
		line(x+282,44,x+282,98,DIM_RULE)
		keycap(x+309,71,"R",34,true)
		draw_text(x+357,78,"Automatic ride",20,WHITE,font)
		return

	var start=train.departure if travelling else train.station
	# Manual controls toggle the stopping pattern, never the scale. The
	# line stays fixed and the highlighted platform moves when X is used.
	var end=train.end_stop() if manual else train.target
	var remaining=absf(P.STOPS[end]-train.car.position.x)
	var total=maxf(1.,absf(P.STOPS[end]-P.STOPS[start]))
	var progress=clampf(1.-remaining/total,0.,1.)
	var left=mx-(402. if manual else 309.)
	_rail_outline(left,24,804. if manual else 618.,107)
	var cx=left+60.
	# The same 0–60 scale as the cab, with a moving bead over the engraved arc.
	var begin=PI*.765
	var stop=begin+4.62*clampf(train.speed*.06,0.,1.)
	circle(cx,81,38,SLATE,3.,begin,begin+4.62)
	if train.speed>.02:circle(cx,81,38,IVY,3.,begin,stop)
	dot(cx+cos(stop)*38,81+sin(stop)*38,3.8,WHITE)
	draw_text(cx,84,"%02d"%roundi(train.speed*3.6),29,WHITE,number,.5)
	draw_text(cx,105,"km/h",14,STONE,number,.5)
	line(left+116,44,left+116,110,DIM_RULE)
	var from=left+141.
	var to=from+302.
	var label="Manual" if manual else "Automatic"
	if train.phase=="close":label="Doors closing"
	elif train.assist:label="Docking"
	elif not travelling:label="Ready to depart"
	cap(from,55,label,GLINT)
	var simple_leg=manual and not train.will_pass()
	var heading="Eastbound" if train.direction>0 else "Westbound"
	if simple_leg:cap(to,55,"Garden line",STONE,1.)
	else:
		var destination=("Dock in   " if manual else "")+str(train.metres_to(train.target))+" m"
		draw_text(to,55,destination,16,STONE,number,1.)
	draw_text(from,87,heading if simple_leg else LINE_STOPS[train.target],24,WHITE,font)
	var bead=lerpf(from,to,progress)
	line(from,108,to,108,SLATE,3.)
	if progress>0:line(from,108,bead,108,IVY,3.)
	for j in range(mini(start,end),maxi(start,end)+1):
		var point=lerpf(from,to,absf(P.STOPS[j]-P.STOPS[start])/total)
		dot(point,108,4.1,WHITE if j in [start,train.target] else STONE)
		if j not in [start,train.target]:dot(point,108,2.28,DASH)
		if j==train.target and manual:circle(point,108,7.,IVY,1.28)
	dot(bead,108,6.9,DASH)
	dot(bead,108,4.74,IVY)
	line(to+23,44,to+23,110,DIM_RULE)
	if not manual:
		keycap(to+44,78,"R",32)
		draw_text(to+87,84,"Stops",18,WHITE,font)
		return
	var is_end=train.dock_locked()
	var passing=train.will_pass()
	var next_color=GLINT if passing else IVY
	var at=to+47.
	var distance=train.metres_to(train.next)
	cap(at,55,("Passing" if passing else "Stopping at"),next_color)
	draw_text(left+779,55,str(distance)+" m",16,STONE,number,1.)
	draw_text(at,83,LINE_STOPS[train.next],21,WHITE,font)
	if is_end:
		draw_text(at,111,"Automatic stop at terminus",16,STONE,light_font)
	else:
		keycap(at,107,"X",25)
		var action="Pass intermediate stops"
		if train.passing:
			action="Stop at "+P.STATIONS[train.next if train.can_select(train.next) else train.next+train.direction]
		draw_text(at+36,112,action,16,next_color,font)
	_throttle(train,mx)

func _throttle(train,mx):
	var y=size.y-78.
	var value=train.traction if train.assist else train.demand
	var step=roundi(value*5.)
	var tint=GLINT if value<0. else IVY
	var label="Coast" if not step else ("Brake  %d"%-step if step<0 else "Power  %d"%step)
	if train.assist:label="Docking"
	_rail_outline(mx-374,y-45,748,100)
	keycap(mx-350,y-15,"S",29,step<0)
	draw_text(mx-308,y-9,"Brake",17,WHITE,font)
	keycap(mx+321,y-15,"W",29,step>0)
	draw_text(mx+308,y-9,"Power",17,WHITE,font,1.)
	for j in range(-5,6):
		if j==0:continue
		var mark=mx+sign(j)*(47.+abs(j)*35.)
		var hot=(j>0 and j<=step) or (j<0 and j>=step)
		var height=6.+abs(j)*1.5
		box(mark-14,y-15.-height*.5,28.,height,tint if hot else SLATE,2)
	# The two halves mirror the travel of the physical throttle.
	if absf(train.traction)>.03:
		var at=mx+sign(train.traction)*(47.+absf(train.traction)*175.)
		line(at-4,y-31,at,y-27,WHITE,2.)
		line(at+4,y-31,at,y-27,WHITE,2.)
	draw_text(mx,y-9,label,17,tint,font,.5)
	line(mx-350,y+10,mx+350,y+10,DIM_RULE)
	var action=train.pad_command if train.pad_command!="" else train.aim_at_desk(game.player)
	var hints={
		"power":"Set full power. Press Space to coast.",
		"coast":"Return the handle to neutral.",
		"brake":"Apply full brake. Press W to release.",
		"automatic":"Hand over to automatic drive." if train.phase!="idle" else "Select an automatic journey.",
		"service":"Choose a stop for automatic drive.",
		"dock":"Automatic stop at the end of the line." if train.dock_locked() else ("Dock at the next reachable stop." if train.passing else "Run through intermediate stops."),
		"handle":"Drag the lever. Release to hold its position."
	}
	var note="Scroll to adjust        Space   Coast        R   Stops        E   "+("Leave" if train.phase=="idle" else "Automatic")
	if train.braking and train.speed<.12:note="Brake held. Press W to resume or E for automatic drive."
	if train.assist:note="Automatic docking brake engaged"
	draw_text(mx,y+38,hints.get(action,note),16,IVY if action!="" else STONE,font,.5)
	if game.focused and action!="":circle(mx,size.y*.5,8.8,IVY,1.6)
