extends RefCounted
## Local paths for sloping surfaces and stacked circulation, which a flat footprint cannot describe.
const Hall=preload("res://rooms/halls_routes.gd")
const DECK=4.11
const START=-10.439
const END=-1.889

static func auditorium(p:Vector3,destination:String="exit",cart:Vector2=Vector2(7.242,-27.22)):
	return Hall.auditorium(p,destination,cart)

static func ceremonial(p:Vector3,small:bool):
	var s=1 if p.x>=0 else -1
	var course=[]
	if not small and (p.y>3.89 or (p.y>.147 and absf(p.x)>8.8 and p.z>START-.08 and p.z<END)):
		course.append(p)
		if p.z>10.15:
			course.append(Vector3(p.x,DECK,10.917))
			course.append(Vector3(s*9.736,DECK,10.917))
		if p.z>END:
			if p.z<=10.15:course.append(Vector3(s*9.736,DECK,p.z))
			course.append(Vector3(s*9.736,DECK,END))
		course.append(Vector3(s*10.226,0,START))
		course.append(Vector3(s*10.226,0,START-.773))
		course.append(Vector3(s*7.981,0,START-.773))
	elif p.y>.153:
		var rise=.327 if small else .493
		var front=-5.141 if small else -8.014
		var off=2.837 if small else 4.299
		var depth=.822 if small else 1.239
		if p.z>front+depth or p.z<front-2.8 or absf(p.x)>(3.441 if small else 5.35):return course
		course.append(p)
		if p.z<front:
			course.append(Vector3(p.x,rise,front-.242))
			course.append(Vector3(s*off,rise,front))
		course.append(Vector3(s*off,0,front+depth+.086))
	return course
