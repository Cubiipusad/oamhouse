extends MeshInstance3D
## A single lighting clock for every visitor. The local polyline and mesh
## remain independent of shared state, even while riding a lift or a train.
const Lens=preload("res://inlay.gd")
const SPACING=6.56
const SPEED=2.24
const FADE_NEAR=1.86
const FADE_FAR=5.84
# Several low-energy samples spread the spill along the physical diffuser.
# The longer shoulder sits behind the leading edge, even in a bend.
const LOBES=[Vector2(.282,.071),Vector2(-.317,.119),Vector2(-.644,.061)]
const MAX_PEERS=7
const MAX_POINTS=1024
const MAX_LAMPS=96
var lens=ShaderMaterial.new()
var second_lens:ShaderMaterial
var pools=[]
var personal=Lens.Course.new()
var shared={}
var visitors=[]
var other_mesh:MeshInstance3D
var polyline:PackedVector3Array:
	get:return personal.polyline
var marks:PackedFloat32Array:
	get:return personal.marks
var gaps:PackedByteArray:
	get:return personal.gaps
var safe:PackedFloat32Array:
	get:return personal.safe
var length:float:
	get:return personal.length
var phase=0.
var age=0.
var progress=-1.
var destination_mark=-1.
var room
var stock=[]
var lit=[]
var finish:Node3D
var changed=0

func install(site):
	name="Shared illumination"
	room=site.plan.rooms.keynote
	for channel in site.get_tree().get_nodes_in_group(Lens.Stock.NAME):
		if site.is_ancestor_of(channel):stock.append(channel)
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.shader=preload("res://rooms/guide.gdshader")
	lens.set_shader_parameter("pitch",SPACING)
	material_override=lens
	other_mesh=MeshInstance3D.new()
	other_mesh.name="Other visitors"
	second_lens=lens.duplicate()
	other_mesh.material_override=second_lens
	other_mesh.cast_shadow=cast_shadow
	add_child(other_mesh)
	finish=Node3D.new()
	finish.name="Destination reference"
	finish.visible=false
	add_child(finish)
	visible=false

func _exit_tree():
	# The campus can outlive this guide after a session change.
	for channel in lit:
		if is_instance_valid(channel):
			channel.ranges.clear()
			channel.apply()

func clear():
	if polyline.is_empty():return
	personal=Lens.Course.new()
	progress=-1.
	destination_mark=-1.
	changed+=1
	_compose(true)

func share_path(peer:int,line:PackedVector3Array):
	if _replace(peer,line):_compose(false)

func share_batch(changes:Dictionary):
	# Several people may join or leave in the same frame. Release stale
	# slots first, then allocate the new guides and relight the floor once.
	var dirty=false
	for peer in changes:
		if changes[peer].is_empty() and shared.erase(peer):dirty=true
	for peer in changes:
		if not changes[peer].is_empty() and _replace(peer,changes[peer]):dirty=true
	if dirty:_compose(false)

func _replace(peer:int,line:PackedVector3Array) -> bool:
	if peer<=0:return false
	if line.is_empty():return shared.erase(peer)
	if line.size()<2 or line.size()>MAX_POINTS:return false
	if shared.has(peer):
		if shared[peer].polyline==line:return false
	elif shared.size()>=MAX_PEERS:return false
	# Only pedestrian legs reach the renderer. Ignore malformed or extreme
	# positions before any projection or allocation of visual resources.
	var distance=0.
	for i in line.size():
		var p=line[i]
		if not p.is_finite() or p.length_squared()>16777216.:return false
		if i>0:distance+=line[i-1].distance_to(p)
		if distance>4096.:return false
	if distance<.02:return false
	shared[peer]=Lens.survey(line.duplicate(),room,stock)
	return true

func clear_shared():
	if shared.is_empty():return
	shared.clear()
	_compose(false)

func _compose(redraw):
	# Local direction wins on common sections. Remaining sections always
	# use the same peer order, regardless of packet arrival order.
	for channel in lit:
		channel.ranges.clear()
		channel.owned=0
	var occupied={}
	var own_mesh=Lens.paint([personal],occupied,redraw)
	for channel in stock:channel.owned=channel.ranges.size()
	if redraw:mesh=own_mesh
	visitors.clear()
	var ids=shared.keys()
	ids.sort()
	for id in ids:visitors.append(shared[id])
	other_mesh.mesh=Lens.paint(visitors,occupied) if visitors else null
	for channel in lit:
		if channel.ranges.is_empty():channel.apply()
	lit.clear()
	for channel in stock:
		if not channel.ranges.is_empty():
			channel.apply()
			channel.lens.set_shader_parameter("pitch",SPACING)
			lit.append(channel)
	visible=mesh!=null or other_mesh.mesh!=null or not lit.is_empty()
	if not visible:age=0.
	_tick(0.)

func _light():
	var lamp=OmniLight3D.new()
	lamp.name="Blue guide"
	lamp.light_color=Color("3cafff")
	lamp.light_specular=.028
	lamp.omni_range=Lens.THROW
	lamp.omni_attenuation=1.05
	lamp.shadow_enabled=false
	lamp.visible=false
	pools.append(lamp)
	add_child(lamp)

func render(line):
	if line.size()<2:
		if line.size()==1 and not polyline.is_empty() and line[0].distance_to(polyline[-1])<.06:return
		clear()
		return
	if not polyline.is_empty() and line[-1].distance_squared_to(polyline[-1])<.0025 and _continues(line):return
	personal=Lens.survey(line,room,stock)
	progress=-1.
	destination_mark=-1.
	if not polyline.is_empty():finish.position=polyline[-1]
	changed+=1
	_compose(true)

func _continues(line):
	if polyline.size()<line.size():return false
	var start=polyline.size()-line.size()
	for i in range(1,line.size()):
		if line[i].distance_squared_to(polyline[start+i])>.0004:return false
	var a=polyline[start]
	var b=polyline[start+1]
	return Geometry3D.get_closest_point_to_segment(line[0],a,b).distance_squared_to(line[0])<.0025

func _process(dt):
	if visible:_tick(dt)

func follow(p:Vector3):
	# The handset revisits the graph a few times a second. Track progress on
	# the original strip every frame, without ever moving the strip itself.
	if polyline.size()<2:return
	var first=1
	var last=marks.size()
	if destination_mark>=0.:
		# Nearby switches and crossing flights can be on entirely different
		# legs. Keep the cursor on the part of the course just traversed.
		first=maxi(1,marks.bsearch(destination_mark-4.))
		last=mini(last,marks.bsearch(destination_mark+4.)+1)
	var best=INF
	var station=0.
	for i in range(first,last):
		var a=polyline[i-1]
		var b=polyline[i]
		var q=Geometry3D.get_closest_point_to_segment(p,a,b)
		var delta=p-q
		var rank=delta.length_squared()+delta.y*delta.y*2.
		if rank<best:
			best=rank
			station=marks[i-1]+a.distance_to(q)
	destination_mark=clampf(station,0.,length)
	if progress<0.:
		progress=destination_mark
		if age<.001:phase=fposmod(progress-length+1.38,SPACING)

func _tick(dt):
	age+=dt
	# Ease through corners. The bright edge travels ahead of both a walking
	# visitor and a runner, and never changes direction when stepping back.
	var advance=clampf((destination_mark-progress)*(1.-exp(-13.*dt)),-10.*dt,10.*dt)
	progress+=advance
	phase=fposmod(phase+SPEED*dt+maxf(0.,advance),SPACING)
	var energy=.21+.79*smoothstep(0.,.292,age)
	var traveller=length-progress if progress>=0. else -1.
	lens.set_shader_parameter("phase",phase)
	lens.set_shader_parameter("energy",energy)
	lens.set_shader_parameter("traveller",traveller)
	if visitors:
		second_lens.set_shader_parameter("phase",phase)
		second_lens.set_shader_parameter("energy",energy)
	for channel in lit:channel.power(phase,energy,traveller)
	var count=_pulses(personal,0,energy)
	var camera=get_viewport().get_camera_3d() if visitors else null
	for path in visitors:
		count=_pulses(path,count,energy,camera)
	for i in range(count,pools.size()):pools[i].visible=false

func _place(count,p,flux):
	if count==pools.size():_light()
	var lamp=pools[count]
	lamp.position=p+Vector3.UP*.212
	lamp.light_energy=flux
	lamp.visible=true
	return count+1

func _pulses(path,count,energy,camera=null):
	if path.spans.is_empty() or count>=MAX_LAMPS:return count
	var target=path.length-fposmod(-phase,SPACING)
	var end=path.marks.size()-1
	var section=path.spans.size()-1
	var leading=progress if path==personal else -1.
	while target>=maxf(0.,leading-FADE_FAR) and count<MAX_LAMPS:
		while section>=0 and path.spans[section].x>target:section-=1
		if section<0:break
		if target<=path.spans[section].y:
			while end>1 and path.marks[end-1]>target:end-=1
			var lower=path.safe[2*end]
			var upper=path.safe[2*end+1]
			if not path.gaps[end] and target>=lower and target<=upper:
				var u=(target-path.marks[end-1])/maxf(path.marks[end]-path.marks[end-1],.0001)
				var p=path.polyline[end-1].lerp(path.polyline[end],u)
				# The strip itself remains lit at any distance. Only nearby
				# surfaces need the extra soft spill from a remote visitor.
				var fade=1.-smoothstep(25.,36.,p.distance_to(camera.global_position)) if camera else 1.
				if leading>=0.:fade*=1.-smoothstep(FADE_NEAR,FADE_FAR,leading-target)
				if fade>0.:
					var scale=energy*fade*minf(smoothstep(0.,.615,target-lower),smoothstep(0.,.615,upper-target))
					# Merge the samples at a distance to keep the lamp budget
					# bounded, even for a very long itinerary.
					var detail=1.-smoothstep(13.,22.,target-leading) if leading>=0. else 0.
					count=_place(count,p,scale*(.356-detail*.177))
					if detail>0.:
						for lobe in LOBES:
							if count>=MAX_LAMPS:break
							var at=target+lobe.x
							if at<lower or at>upper or at<path.spans[section].x or at>path.spans[section].y:continue
							var index=clampi(path.marks.bsearch(at),1,path.marks.size()-1)
							if path.gaps[index]:continue
							var t=(at-path.marks[index-1])/maxf(.0001,path.marks[index]-path.marks[index-1])
							var sample=path.polyline[index-1].lerp(path.polyline[index],t)
							count=_place(count,sample,detail*scale*lobe.y)
		target-=SPACING
	return count
