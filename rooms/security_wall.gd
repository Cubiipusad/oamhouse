extends Node
## Three independent monitors in Security Control. The two wing feeds remain
## fixed while the centre feed follows the operator's choice. No video leaves
## the local visit. Update one camera per interval only when the room is used.
const P=preload("res://plan.gd")
const Monitor=preload("res://rooms/watch_console.gd")
const VIEWS=Monitor.VIEWS+[
	["West wing",Vector3(-12.497,3.91,-2.264),Vector3(-24.6,1.291,1.464)],
	["East wing",Vector3(12.497,3.91,2.264),Vector3(24.6,1.291,-1.464)],
	["Atrium",Vector3(6.128,5.581,-12.634),Vector3(-2.391,1.214,-22.133)],
	["Gallery",Vector3(31.267,10.316,-2.251),Vector3(46.152,7.83,1.7)],
	["Watch",Vector3(-28.367,15.631,2.127),Vector3(-40.152,13.148,-.77)]
]
var house
var feeds=[]
var sensors=[]
var channel=2
const ORDER=[1,0,1,2]
var current=0
var next_frame=0.
var circuits=[[],[],[],[]]
var active=false
var frames=0

func attach(game):
	house=game
	name="Security wall"
	for door in house.site.doors:
		if not door.mode in ["manual","lock"]:continue
		if door.area in ["operations","guard"]:continue
		circuits[P.near_level(door.position.y)].append(door)
	# Allocate the displays while the house is assembling and prime them
	# once. Walking through this door should only resume the camera clock.
	_open()
	if feeds:get_tree().process_frame.connect(_prime,CONNECT_ONE_SHOT)

func _prime():
	# A first compatibility frame may use the renderer's fallback pipelines.
	# Give each actual point of view another frame during the opening.
	for i in ORDER:
		await RenderingServer.frame_post_draw
		if not is_inside_tree() or active:return
		Monitor.capture(feeds[i],sensors[i])

func _open():
	if not feeds.is_empty() or DisplayServer.get_name()=="headless":return
	var wall=house.site.parts.operations
	var glass=wall.get_meta("security_panels")
	for i in 3:
		var view=SubViewport.new()
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		view.world_3d=get_viewport().world_3d
		view.size=Vector2i(1024,576) if i==1 else Vector2i(672,378)
		add_child(view)
		var lens=Camera3D.new()
		view.add_child(lens)
		lens.near=.13
		lens.far=45.
		lens.fov=68.
		Monitor.prepare(view,lens)
		lens.current=true
		feeds.append(view)
		sensors.append(lens)
		glass[i].albedo_texture=view.get_texture()
	aim(0,3)
	aim(1,channel)
	aim(2,4)

func aim(slot,index):
	if slot==1:
		if index<0 or index>=VIEWS.size():return
		channel=index
		current=0
		next_frame=0.
	if sensors.is_empty():return
	var camera=sensors[slot]
	camera.global_position=VIEWS[index][1]
	camera.look_at(VIEWS[index][2])
	if slot==1:
		camera.fov=71. if index<3 else 64.

func tick(dt):
	if house.where!="operations":
		if active:
			active=false
			next_frame=0.
		return
	active=true
	_open()
	if feeds.is_empty():return
	next_frame-=dt
	if next_frame>0.:return
	next_frame=.046 if house.quality else .079
	var i=ORDER[current]
	Monitor.capture(feeds[i],sensors[i])
	frames+=1
	current=(current+1)%ORDER.size()

func status(floor):
	var total=0
	var moving=0
	var locked=0
	var able=0
	for door in circuits[floor]:
		total+=1
		if door.amount>.011 or door.target:moving+=1
		if door.locked:locked+=1
		if door.mode=="lock":able+=1
	return [total,moving,locked,able]

func operate(floor,operation):
	if not house.watch or house.where!="operations":return "Use the desk in Security control"
	return apply_circuit(floor,operation)

# Shared visits validate the remote operator's card and physical console
# position on the host before dispatching this same operation.
func apply_circuit(floor,operation):
	var changed=0
	for door in circuits[floor]:
		# A remote unlock never waives a room's card requirement. Hidden
		# leaves, access gates and the route out are on their own circuits.
		if operation=="close":
			if door.target or door.amount>0.:
				door.parked=false
				door.target=false
				door.finish_closing=true
				changed+=1
		elif door.mode=="lock":
			var secure=operation=="secure"
			if door.locked!=secure:
				door.locked=secure
				changed+=1
			if secure:
				door.target=false
				door.parked=false
			door.update(0.,house.player.position,house._allowed(door))
	var word={"close":"Closing","secure":"Secured","release":"Released"}[operation]
	if changed==0:return "No change needed"
	return word+"   ·   "+str(changed)+(" door" if changed==1 else " doors")

func _exit_tree():
	if feeds.is_empty() or not is_instance_valid(house.site):return
	var wall=house.site.parts.operations
	if is_instance_valid(wall):
		for m in wall.get_meta("security_panels"):m.albedo_texture=null
