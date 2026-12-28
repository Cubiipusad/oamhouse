extends "res://interface/palette.gd"
## Stage is up on the audience chart. A box has shorter front-to-back rows,
## shown as pairs in each gallery with the stage end at the left.
const SECTIONS=["Stalls","Dress circle","Upper circle","Left gallery","Right gallery"]
const START_ROWS=[1,37,55,69,71]
const LEFT_BOX=[69,70,51,52,65,66]
const RIGHT_BOX=[71,72,53,54,67,68]
const SPAN=612.
const CHART_CENTRE=341.
const TICK=Color("9faead")
var seat_row=1
var seat_number=1
var edit_field=-1
var typed_digits=""
var chart_points=[]
var chart_rows=[]
var chart_bands=[]
var chart_section=-1
var chart_anchor=Vector2.ZERO

func seat_id():
	return "visit:keynote/seat_%02d_%02d"%[seat_row,seat_number]

func _seat_section():
	if seat_row<=36:return 0
	if seat_row<=50:return 1
	if seat_row in LEFT_BOX:return 3
	if seat_row in RIGHT_BOX:return 4
	return 2

func _chair_count():
	return P.HALL.seat_count(seat_row)

func _update_seat(row:int,seat:int):
	seat_row=clampi(row,1,P.HALL.ROWS_TOTAL)
	seat_number=clampi(seat,1,_chair_count())

func _seat_focus(field:int=-1):
	edit_field=field
	typed_digits=""
	nav=""
	hover=""

func _adjust_seat(field:int,by:int):
	if field==1:
		seat_number=posmod(seat_number-1+by,_chair_count())+1
	else:
		var section=_seat_section()
		_chart(section)
		var n=chart_rows.find(seat_row)+by
		if n>=chart_rows.size():
			_update_seat(START_ROWS[(section+1)%5],seat_number)
		elif n<0:
			_chart(posmod(section-1,5))
			_update_seat(chart_rows[-1],seat_number)
		else:_update_seat(chart_rows[n],seat_number)

func seat_keystroke(k):
	var digit=-1
	if k>=KEY_0 and k<=KEY_9:digit=k-KEY_0
	if k>=KEY_KP_0 and k<=KEY_KP_9:digit=k-KEY_KP_0
	if digit>=0:
		if edit_field<0:_seat_focus(0)
		if typed_digits.length()>=2:_seat_focus(1)
		var bound=P.HALL.ROWS_TOTAL if edit_field==0 else _chair_count()
		var next=typed_digits+str(digit)
		if int(next)>bound:
			alert("Enter "+("a row" if edit_field==0 else "a seat")+" from 1 to "+str(bound),1.65)
			typed_digits=""
			return true
		typed_digits=next
		if int(next)>0:
			if edit_field==0:_update_seat(int(next),seat_number)
			else:seat_number=int(next)
		return true
	if edit_field<0:return false
	if k==KEY_BACKSPACE:
		typed_digits=typed_digits.left(-1)
		if int(typed_digits)>0:
			if edit_field==0:_update_seat(int(typed_digits),seat_number)
			else:seat_number=int(typed_digits)
		return true
	if k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		typed_digits=""
		_adjust_seat(edit_field,1 if k in [KEY_UP,KEY_RIGHT] else -1)
		return true
	if k in [KEY_SLASH,KEY_TAB,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		if edit_field==1 and k in [KEY_ENTER,KEY_KP_ENTER]:
			_seat_focus()
			game.choose(seat_id())
		else:_seat_focus(1-edit_field)
		return true
	if k==KEY_ESCAPE:
		_seat_focus()
		return true
	return false

func seat_action(id):
	if id.begins_with("edit:"):
		_seat_focus(int(id.right(1)))
		return true
	if edit_field!=-1:_seat_focus()
	if id.begins_with("section:"):
		_update_seat(START_ROWS[int(id.right(1))],1)
	elif id in ["row-","row+","seat-","seat+"]:
		_adjust_seat(0 if id.begins_with("row") else 1,1 if id.ends_with("+") else -1)
	elif id.begins_with("position:"):
		_update_seat(seat_row,int(id.get_slice(":",1)))
	elif id.begins_with("chair:"):
		_update_seat(int(id.get_slice(":",1)),int(id.get_slice(":",2)))
	elif id!="chart":return false
	return true

# Build hit points and the drawn rows from the same survey as the auditorium.
# A gap after seats 17, 35 and 53 follows the real aisle spacing.
func _chart(section:int):
	if section==chart_section:return
	chart_section=section
	chart_points.clear()
	chart_bands.clear()
	match section:
		0:chart_rows=range(1,37)
		1:chart_rows=range(37,51)
		2:chart_rows=range(55,65)
		3:chart_rows=LEFT_BOX
		4:chart_rows=RIGHT_BOX
	var side=section>2
	for index in chart_rows.size():
		var row=chart_rows[index]
		var marks=PackedVector2Array()
		var sides=PackedVector2Array()
		var n=P.HALL.seat_count(row)
		var span=maxi(1,chart_rows.size()-1)
		for k in n:
			var x=0.
			var y=0.
			var half=2.35
			if side:
				x=152.+k*461./float(n-1)
				y=303.+(index/2)*66.+(index%2)*21.
				half=6.1
			else:
				var spot=P.HALL.seat_position(row,k+1)
				var m=spot.x/24.73
				x=CHART_CENTRE+m*(239.+38.*index/float(span))
				y=313.+166.*index/float(span)-m*m*30.
			marks.append(Vector2(x,y))
			sides.append(Vector2(x-half,y))
			sides.append(Vector2(x+half,y))
		chart_points.append(marks)
		chart_bands.append(sides)

func chart_target(pos:Vector2):
	var local=pos-chart_anchor
	var pick=Vector2i(-1,-1)
	var nearest=224. if chart_section>2 else 106.
	for j in chart_points.size():
		var band:PackedVector2Array=chart_points[j]
		if local.y<band[0].y-16 or local.y>band[band.size()/2].y+16:continue
		for k in band.size():
			var d=local.distance_squared_to(band[k])
			if d<nearest:
				pick=Vector2i(j,k)
				nearest=d
	return pick

func chart_click(pos:Vector2):
	var ij=chart_target(pos)
	return "chair:%d:%d"%[chart_rows[ij.x],ij.y+1] if ij.x>=0 else "chart"

func _draw_chart(section):
	_chart(section)
	chart_anchor=origin
	var side=section>2
	box(35,236,SPAN,295,Color("eeede7"),8)
	zone(41,276,600,217,"chart",false)
	if side:
		cap(54,268,"Level",SOFT,0.,12)
		cap(150,268,"Seats  01 – %02d"%_chair_count(),SOFT,0.,12)
		for i in 3:
			var y=318.+66*i
			var title=["Lower","Dress","Upper"][i]
			draw_text(54,y,title,17,TEAL if seat_row in [chart_rows[i*2],chart_rows[i*2+1]] else SOFT,font)
			if i:line(53,y-38,626,y-38,LINE)
	else:
		box(222,246,238,29,DEEP,14)
		cap(341,265,"Stage",WHITE,.5,13)
	var pick=chart_target(pointer) if hover=="chart" else Vector2i(-1,-1)
	var width=9.7 if side else (2.8 if section==0 else 4.72)
	draw_set_transform(origin)
	for i in chart_bands.size():
		var ink=TEAL if chart_rows[i]==seat_row else (GOLD if i==pick.x else TICK)
		draw_multiline(chart_bands[i],ink,width,true)
	draw_set_transform(Vector2.ZERO)
	var selected=chart_points[chart_rows.find(seat_row)][seat_number-1]
	dot(selected.x,selected.y,7.54,WHITE)
	dot(selected.x,selected.y,5.28,GOLD)
	if pick.x>=0:
		var pt=chart_points[pick.x][pick.y]
		circle(pt.x,pt.y,7.36,DEEP,1.5)
	var num=pick.y+1 if pick.x>=0 else seat_number
	var row=chart_rows[pick.x] if pick.x>=0 else seat_row
	for i in [0,1]:
		draw_text(54 if not i else 627,516,["Stage end","Rear"][i] if side else ["Left","Right"][i],15,SOFT,font,float(i))
	draw_text(341,516,"Row %02d     ·     Seat %02d"%[row,num],17,TEAL,number,.5)

func seating():
	header("Keynote hall","Find a seat","Select a place on the plan or type a row and seat number.")
	var section=_seat_section()
	for j in 5:
		button(35+j*123.6,174,117.6,46,"section:"+str(j),SECTIONS[j],1 if section==j else 0,17)
	_draw_chart(section)
	for i in 2:
		var x=35+i*318
		var n=seat_row if i==0 else seat_number
		var max_n=P.HALL.ROWS_TOTAL if i==0 else _chair_count()
		var id="row" if i==0 else "seat"
		draw_text(x,581,"Row" if i==0 else "Seat",20,INK,font)
		button(x+64,549,46,47,id+"-","−",0,24)
		button(x+248,549,46,47,id+"+","+",0,24)
		var key="edit:"+str(i)
		var f=zone(x+116,549,126,47,key)
		var on=edit_field==i
		box(x+116,549,126,47,WHITE if on else MIST.lerp(PALE,f),4)
		if on or active(key):edge(x+116,549,126,47,TEAL)
		var txt=typed_digits if on and not typed_digits.is_empty() else "%02d"%n
		draw_text(x+157,580,txt,22,TEAL,number,1.)
		if on and sin(t*5.)>=0:line(x+161,562,x+161,584,TEAL,1.3)
		draw_text(x+173,579,"/   %02d"%max_n,18,SOFT,number)
	var n=_chair_count()
	var pitch=(SPAN-(0 if section>2 else 36.))/n
	var gap=0.
	for k in n:
		if section<3 and k in [17,35,53]:gap+=12.
		var x=35.+k*pitch+gap
		var on=k+1==seat_number
		var key="position:"+str(k+1)
		zone(x,606,pitch,53,key,false)
		box(x+1,621 if on else 628,pitch-2.,26. if on else 13.,GOLD if on else (TEAL if active(key) else Color("bdc9c7")),2)
	var tip="Seat "+str(hover.get_slice(":",1)) if hover.begins_with("position:") else ("Gallery row %02d"%seat_row if section>2 else "Seats in row %02d"%seat_row)
	draw_text(341,673,tip,16,SOFT,light_font,.5)
	button(35,706,153,52,"to:keynote","Back",3)
	button(201,706,446,52,seat_id(),"Guide me to row %02d, seat %02d"%[seat_row,seat_number],1)

func theatre_directory():
	header("Directory  /  Level G","Keynote hall","Choose a destination or find a specific seat.")
	cap(36,208,"Audience",GOLD)
	cap(356,208,"Stage and crew",GOLD)
	var stops=P.SUITES.keynote
	var links={}
	for k in stops.size():
		links[stops[k][4]]="visit:keynote/"+str(k)
	links["entrance"]="visit:keynote"
	var groups=[["entrance","stalls","balcony","upper_circle"],["booth","stage","stage_left","stage_right","green_room","wardrobe","crossover"]]
	for i in 2:
		var x=36+i*320
		for k in groups[i].size():
			var token=groups[i][k]
			var id=links[token]
			var y=225+56*k
			var f=zone(x,y,290,54,id)
			box(x,y,290,54,PALE if active(id) else PAPER.lerp(MIST,f),5)
			draw_text(x+7,y+35,"Entrance" if token=="entrance" else P.title(id.get_slice(":",1)),19,INK,font)
			arrow(x+276,y+28,TEAL)
			line(x,y+55,x+290,y+55)
	line(341,195,341,616)
	cap(36,493,"Side galleries",GOLD)
	for i in 3:
		var y=510+58*i
		draw_text(36,y+30,["Lower","Dress","Upper"][i],19,INK,font)
		var left=["box_left","left_gallery","upper_left"][i]
		var right=["box_right","right_gallery","upper_right"][i]
		button(134,y,92,46,links[left],"Left",0,17)
		button(234,y,92,46,links[right],"Right",0,17)
	var total=0
	for row in range(1,P.HALL.ROWS_TOTAL+1):total+=P.HALL.seat_count(row)
	cap(356,660,"Seating",GOLD)
	draw_text(356,690,"%d,%03d seats across %d rows"%[total/1000,total%1000,P.HALL.ROWS_TOTAL],18,SOFT)
	line(36,718,646,718)
	button(35,737,193,49,"directory","Back",3)
	button(240,737,407,49,"seats","Find a seat",1)
