extends RefCounted
## The route contains unbroken walking data including stair flights. Only the
## level stretches produce light. Original metalwork is powered in place.
const Stock=preload("res://inlay_stock.gd")
const Hall=preload("res://rooms/halls_routes.gd")
const Plan=preload("res://plan.gd")
const UP=Vector3.UP
const CHANNEL=.022
const THROW=.922
const CLEARANCE=THROW*1.5
# A sightline through the upper circle has a steeper rake than the stalls.
const MAX_GRADE=(Hall.SKY_DECK-Hall.SKY_RAIL)/((Hall.SKY_ROWS-1)*Hall.PITCH)+.015

# Only the light circuit owns this data. The map keeps its own walking path.
class Course:
	var polyline=PackedVector3Array()
	var marks=PackedFloat32Array()
	var gaps=PackedByteArray()
	var safe=PackedFloat32Array()
	var length=0.
	var pieces=[]
	var spans=[]

# Meter marks on a physical strip and the corresponding marks on a course.
# A branch is identified by its supporting line, not by who requested it.
class Piece:
	var key
	var channel
	var edge:int
	var start:float
	var end:float
	var s:float
	var t:float
	func _init(identity,strip,index,first,last,from,to):
		key=identity
		channel=strip
		edge=index
		start=first
		end=last
		s=from
		t=to

static func append(path,p):
	if path.is_empty() or path[-1].distance_squared_to(p)>.000001:path.append(p)

static func _soft(path):
	# Used by the separate walking-clearance audit.
	return path

static func stair(a,b,room):
	var middle=(a+b)*.5
	if a.x< -72. and b.x< -72.:
		# The west return lands on half-levels with no light circuit.
		if absf(middle.y-Plan.LEVELS[Plan.near_level(middle.y)])>.018:return true
	if absf(b.y-a.y)<.001:return false
	var local=room.xf.inverse()*middle
	if absf(local.x)<room.size.x*.5+.2 and absf(local.z)<room.size.z*.5+.2 and local.y>-.2 and local.y<room.size.y:
		if Hall.is_stair(room.xf.inverse()*a,room.xf.inverse()*b):return true
		# Auditorium seating banks are shallow accessible rakes.
		return absf(a.y-b.y)>MAX_GRADE*Vector2(a.x-b.x,a.z-b.z).length()
	return true

static func _plate(st,a,b,span_a,span_b,remaining,end):
	for j in [0,1,2,1,3,2]:
		var s=1 if j%2 else -1
		st.set_normal(UP)
		st.set_uv(Vector2(s,remaining if j<2 else end))
		st.add_vertex(a+span_a*s if j<2 else b+span_b*s)

static func _sill_lift(p:Vector3):
	# The satin sill across a standard department door tops out at 10 mm.
	# Form the spur through the saddle instead of hiding it under the trim.
	return UP*(.005+.007*(1.-smoothstep(.078,.163,absf(absf(p.z)-3.121))))

static func _joint(a:Vector3,b:Vector3):
	var denom=1.+a.dot(b)
	return (a+b)/denom if denom>.51 else b

static func _branch(st,path,i,a,b,remaining,start,end):
	# Only unmarked final turns and uncut thresholds need a spur. Mitre
	# adjoining strips with a common edge to avoid overlapping triangles.
	var line=path.polyline
	var side=UP.cross(b-a).normalized()
	var left=side
	var right=side
	if i>1 and not path.gaps[i-1] and absf(start-path.marks[i-1])<.0002:
		left=_joint(UP.cross(a-line[i-2]).normalized(),side)
	if i+1<line.size() and not path.gaps[i+1] and absf(end-path.marks[i])<.0002:
		right=_joint(UP.cross(line[i+1]-b).normalized(),side)
	var span=end-start
	var previous=a+_sill_lift(a)
	var station=remaining
	var cuts=[]
	if absf(b.z-a.z)>.01 and minf(absf(a.z),absf(b.z))<3.284 and maxf(absf(a.z),absf(b.z))>2.958:
		for z in [-3.284,-3.199,-3.043,-2.958,2.958,3.043,3.199,3.284]:
			var f=(z-a.z)/(b.z-a.z)
			if f>.0001 and f<.9999:cuts.append(f)
		if b.z<a.z:cuts.reverse()
	for f in cuts:
		var on=a.lerp(b,f)
		var mid=on+_sill_lift(on)
		_plate(st,previous,mid,left*CHANNEL,side*CHANNEL,station,remaining-span*f)
		previous=mid
		station=remaining-span*f
		left=side
	_plate(st,previous,b+_sill_lift(b),left*CHANNEL,right*CHANNEL,station,remaining-span)

static func survey(line,room,stock):
	var path=Course.new()
	path.polyline=PackedVector3Array(line)
	for i in line.size():
		if i>0:path.length+=line[i].distance_to(line[i-1])
		path.marks.append(path.length)
		path.gaps.append(1 if i>0 and stair(line[i-1],line[i],room) else 0)
	if path.length<.02:return Course.new()
	for i in range(2,path.gaps.size()-1):
		if path.gaps[i-1] and path.gaps[i+1] and path.marks[i]-path.marks[i-1]<2.:path.gaps[i]=1
	# Stop the spill before turning onto either side of a flight.
	path.safe.resize(line.size()*2)
	var limit=0.
	for i in range(1,line.size()):
		if path.gaps[i]:limit=path.marks[i]+CLEARANCE
		path.safe[2*i]=limit
	limit=path.length
	for i in range(line.size()-1,0,-1):
		if path.gaps[i]:limit=path.marks[i-1]-CLEARANCE
		path.safe[2*i+1]=limit
	# Survey once per changed packet. Eliminate other storeys and wings
	# from the per-edge loop, especially on densely sampled circular paths.
	var extent=AABB(line[0],Vector3.ZERO)
	for p in line:extent=extent.expand(p)
	extent=extent.grow(.004)
	var nearby=[]
	for channel in stock:
		if channel.bounds.intersects(extent):nearby.append(channel)
	for i in range(1,line.size()):
		if not path.gaps[i]:_survey_edge(path,i,nearby)
	return path

static func _insert(path,i,channel,start,end,s,t):
	# Split a circular lens only at its UV seam.
	if channel.radius>0 and (t<0. or t>channel.length):
		var seam=0. if t<0. else channel.length
		var other=channel.length-seam
		var mid=lerpf(start,end,(seam-s)/(t-s))
		if mid-start>.0001:path.pieces.append(Piece.new(channel,channel,i,start,mid,s,seam))
		if end-mid>.0001:path.pieces.append(Piece.new(channel,channel,i,mid,end,other,t+other-seam))
	else:path.pieces.append(Piece.new(channel,channel,i,start,end,s,t))

static func _unmarked(path,i,a,b,first,last,d):
	if i>1 and path.gaps[i-1] and first<.001:first+=.052
	if i+1<path.gaps.size() and path.gaps[i+1] and d-last<.001:last-=.052
	if last-first<.007:return
	var axis=(b-a)/d
	var facing=signf(axis[axis.abs().max_axis_index()])
	axis*=facing
	var at=a.dot(axis)
	var origin=a-axis*at
	var key=[Vector3i((axis*10000.).round()),Vector3i((origin*500.).round())]
	var mark=path.marks[i-1]
	path.pieces.append(Piece.new(key,null,i,mark+first,mark+last,at+facing*first,at+facing*last))

static func _survey_edge(path,i,stock):
	var a=path.polyline[i-1]
	var b=path.polyline[i]
	var d=a.distance_to(b)
	if d<.001:return
	var extent=AABB(a,Vector3.ZERO).expand(b).grow(.004)
	var covered=[]
	for channel in stock:
		if not channel.bounds.intersects(extent):continue
		var part=channel.measure(a,b,d)
		if part!=null:covered.append([part,channel])
	if covered.size()>1:covered.sort_custom(func(p,q):return p[0].x<q[0].x)
	var start=0.
	var mark=path.marks[i-1]
	for hit in covered:
		var part=hit[0]
		if part.x-start>.025:_unmarked(path,i,a,b,start,part.x,d)
		if part.y>start+.0001:
			var first=maxf(start,part.x)
			var s=lerpf(part.z,part.w,(first-part.x)/(part.y-part.x))
			_insert(path,i,hit[1],mark+first,mark+part.y,s,part.w)
		start=maxf(start,part.y)
	if d-start>.025:_unmarked(path,i,a,b,start,d,d)

# Claim only the uncovered intervals. This treats a reversed run or a long
# line broken into several packets exactly like an identical run.
static func _claim(taken,part):
	var lo=minf(part.s,part.t)
	var hi=maxf(part.s,part.t)
	if not taken.has(part.key):
		taken[part.key]=[Vector2(lo,hi)]
		return [Vector2(lo,hi)]
	var spans=taken[part.key]
	var free=[]
	var cursor=lo
	var first=0
	while first<spans.size() and spans[first].y<lo-.0001:first+=1
	if first<spans.size() and spans[first].x<=lo+.0001 and spans[first].y>=hi-.0001:return []
	while first<spans.size() and spans[first].x<=hi+.0001:
		var old=spans[first]
		if old.x>cursor+.0001:free.append(Vector2(cursor,old.x))
		cursor=maxf(cursor,old.y)
		lo=minf(lo,old.x)
		hi=maxf(hi,old.y)
		spans.remove_at(first)
	if hi>cursor+.0001:free.append(Vector2(cursor,hi))
	spans.insert(first,Vector2(lo,hi))
	if part.s>part.t:free.reverse()
	return free

static func paint(paths,taken,redraw=true):
	var st=SurfaceTool.new() if redraw else null
	if st:st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=0
	for path in paths:
		path.spans.clear()
		for part in path.pieces:
			for free in _claim(taken,part):
				var s=free.x if part.s<part.t else free.y
				var t=free.y if part.s<part.t else free.x
				var start=lerpf(part.start,part.end,(s-part.s)/(part.t-part.s))
				var end=lerpf(part.start,part.end,(t-part.s)/(part.t-part.s))
				if end-start<.0001:continue
				if not path.spans.is_empty() and absf(path.spans[-1].y-start)<.0002:
					path.spans[-1]=Vector2(path.spans[-1].x,end)
				else:path.spans.append(Vector2(start,end))
				if part.channel:
					part.channel.activate(s,t,path.length-start,end-start)
				elif st:
					var i=part.edge
					var a=path.polyline[i-1]
					var dir=(path.polyline[i]-a).normalized()
					var p=a+dir*(start-path.marks[i-1])
					_branch(st,path,i,p,p+dir*(end-start),path.length-start,start,end)
					count+=1
	if not count:return null
	st.index()
	return st.commit()
