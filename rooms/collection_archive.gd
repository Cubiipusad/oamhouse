extends Node3D
## Two independent banks of mechanical shelving share the centre aisle.
## A hand wheel rolls the selected carriage and any adjacent carriages
## towards the open space. The next press reverses a single carriage.

const COUNT = 7
const FRONT = 4.972
const STEP = 1.091
const CLEAR = 1.736
const TRAVEL = 2.19

var banks: Array = []


func add_bank(side: int, aisle: int):
	var bank = {
		"sign": side, "prefix": "A" if side < 0 else "B",
		"gap": aisle, "destination": aisle, "time": 0.0, "paused": false,
		"rows": [], "last_position": Vector3.ZERO
	}
	banks.append(bank)
	set_physics_process(false)
	return bank


func register(bank: Dictionary, carriage: AnimatableBody3D, wheel: Node3D, light: StandardMaterial3D):
	var i = bank.rows.size()
	carriage.position.z = _position(i, bank.gap)
	var code = "%s%02d" % [bank.prefix, i + 1]
	carriage.name = code
	bank.rows.append({"car": carriage, "wheel": wheel, "light": light, "code": code})


func _position(i: int, gap: int) -> float:
	return FRONT - STEP * i - (CLEAR if i >= gap else 0.0)


func _nearest(p: Vector3):
	if absf(p.x) > 2.17 or absf(p.x) < 0.114 or p.y < -0.55 or p.y > 1.19:
		return []
	var bank = banks[0 if p.x < 0 else 1]
	var best = -1
	var distance = 0.897
	for i in bank.rows.size():
		var d = absf(p.z - bank.rows[i].car.position.z)
		if d < distance:
			best = i
			distance = d
	return [] if best == -1 else [bank, best]


func _obstructed(bank: Dictionary, p: Vector3) -> bool:
	# The player must be outside the swept volume, including their capsule.
	# Stop if anyone steps into a closing aisle. The wheels are outside the
	# shelving, so the visitor can turn them from the central walkway.
	if p.x * bank.sign < 1.269 or p.x * bank.sign > 7.19 or p.y > 3.211:
		return false
	var first = mini(bank.destination, bank.gap)
	var last = maxi(bank.destination, bank.gap) - 1
	return p.z >= _position(last, 0) - 0.952 and p.z <= _position(first, COUNT) + 0.952


func hint(p: Vector3) -> String:
	var near = _nearest(p)
	if near.is_empty():
		return ""
	var bank = near[0]
	var i = near[1]
	var code = bank.rows[i].code
	if bank.paused:
		return "Step clear of the moving shelves"
	if bank.gap != bank.destination:
		return "Archive " + bank.prefix + "    ·    Shelves in motion"
	if absf(p.x) > 1.269:
		return "Step back into the centre aisle"
	var next = i + 1 if i >= bank.gap else i
	var detail = "Compact bank" if next in [0, COUNT] else "Open aisle %02d" % next
	return "E    Roll " + code + "    ·    " + detail


func use(p: Vector3) -> bool:
	var near = _nearest(p)
	if near.is_empty() or absf(p.x) > 1.269:
		return false
	var bank = near[0]
	var i = near[1]
	if bank.destination != bank.gap:
		return false
	bank.destination = i + 1 if i >= bank.gap else i
	if has_meta("ticket"):remove_meta("ticket")
	bank.last_position = p
	bank.time = 0.0
	bank.paused = false
	set_physics_process(true)
	return true


func retrieve(which:int, row:int, p:Vector3) -> bool:
	# Open the face of the requested numbered carriage. Retain the
	# occupancy interlock even when the order came from a remote screen.
	if which<0 or which>=banks.size() or row<0 or row>=COUNT:return false
	for bank in banks:
		if bank.destination!=bank.gap:return false
	var chosen=banks[which]
	chosen.destination=row
	chosen.time=0.0
	chosen.paused=false
	chosen.last_position=p
	# The unused bank docks, leaving only the requested aisle illuminated.
	var other=banks[1-which]
	other.destination=COUNT
	other.time=0.0
	other.paused=false
	other.last_position=p
	for bank in banks:
		for i in bank.rows.size():
			var led=bank.rows[i].light
			led.albedo_color=Color("38caff") if bank.sign==chosen.sign and i==row else Color("a3a19a")
			led.emission=led.albedo_color
	set_meta("ticket",Vector2i(which,row))
	set_physics_process(true)
	return true

func moving():
	for bank in banks:
		if bank.gap!=bank.destination:return true
	return false

func _physics_process(dt: float):
	var scene = get_tree().current_scene
	var player = scene.get("player") if scene and "player" in scene else null
	var busy = false
	for bank in banks:
		if bank.destination == bank.gap:
			continue
		busy = true
		if player is Node3D:
			bank.last_position = to_local(player.global_position)
		bank.paused = _obstructed(bank, bank.last_position)
		if not bank.paused:
			bank.time = minf(TRAVEL, bank.time + dt)
		var weight = smoothstep(0.0, TRAVEL, bank.time)
		var color = Color("ff7754") if bank.paused else Color("ffcb69")
		if bank.time >= TRAVEL:
			color = Color("6cc7b3")
		for i in range(mini(bank.destination, bank.gap), maxi(bank.destination, bank.gap)):
			var row = bank.rows[i]
			row.car.position.z = lerpf(_position(i, bank.gap), _position(i, bank.destination), weight)
			row.wheel.rotation.z = -bank.sign * (row.car.position.z - FRONT + STEP * i) * TAU / CLEAR
			row.light.albedo_color = color
			row.light.emission = color
		if bank.time >= TRAVEL:
			bank.gap = bank.destination
	if not busy:
		if has_meta("ticket"):
			var ticket=get_meta("ticket")
			var lamp=banks[ticket.x].rows[ticket.y].light
			lamp.albedo_color=Color("38caff")
			lamp.emission=lamp.albedo_color
		set_physics_process(false)
