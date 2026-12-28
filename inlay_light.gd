extends MeshInstance3D
## A single lighting clock for every visitor. The local polyline and mesh
## remain independent of shared state, even while riding a lift or a train.
const Lens=preload("res://inlay.gd")
const SPACING=5.64
const SPEED=1.96
const MAX_PEERS=7
const MAX_POINTS=1024
const MAX_LAMPS=96
var lens=ShaderMaterial.new()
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
	material_override=lens
	other_mesh=MeshInstance3D.new()
	other_mesh.name="Other visitors"
	other_mesh.material_override=lens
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
	for channel in lit:channel.ranges.clear()
	var occupied={}
	var own_mesh=Lens.paint([personal],occupied,redraw)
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
			lit.append(channel)
	visible=mesh!=null or other_mesh.mesh!=null or not lit.is_empty()
	if not visible:age=0.
	_tick(0.)

func _light():
	var lamp=OmniLight3D.new()
	lamp.name="Blue guide"
	lamp.light_color=Color("60beff")
	lamp.light_specular=.026
	lamp.omni_range=Lens.THROW
	lamp.omni_attenuation=1.16
	lamp.light_energy=.151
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
	if not polyline.is_empty():finish.position=polyline[-1]
	changed+=1
	_compose(true)

func _continues(line):
	if polyline.size()<line.size():return false
	var start=polyline.size()-line.size()
	for i in range(1,line.size()):
		if line[i].distance_squared_to(polyline[start+i])>.0004:return false
	if start==0:return line[0].distance_squared_to(polyline[0])<.001
	var a=polyline[start]
	var b=polyline[start+1]
	return Geometry3D.get_closest_point_to_segment(line[0],a,b).distance_squared_to(line[0])<.0025

func _process(dt):
	if visible:_tick(dt)

func _tick(dt):
	age+=dt
	phase=fposmod(phase+SPEED*dt,SPACING)
	var energy=.51+.49*smoothstep(0.,.43,age)
	lens.set_shader_parameter("phase",phase)
	lens.set_shader_parameter("energy",energy)
	for channel in lit:channel.power(phase,energy)
	var count=_pulses(personal,0,energy)
	var camera=get_viewport().get_camera_3d() if visitors else null
	for path in visitors:
		count=_pulses(path,count,energy,camera)
	for i in range(count,pools.size()):pools[i].visible=false

func _pulses(path,count,energy,camera=null):
	if path.spans.is_empty() or count>=MAX_LAMPS:return count
	var target=path.length-fposmod(-phase,SPACING)
	var end=path.marks.size()-1
	var section=path.spans.size()-1
	while target>=0. and count<MAX_LAMPS:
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
				if fade>0.:
					if count==pools.size():_light()
					var lamp=pools[count]
					lamp.position=p+Vector3.UP*.142
					lamp.light_energy=.193*energy*fade*minf(smoothstep(0.,.39,target-lower),smoothstep(0.,.39,upper-target))
					lamp.visible=true
					count+=1
		target-=SPACING
	return count
