extends RefCounted
## Private floor of OAM House. All coordinates in metres from each room centre.
## Reusable fixtures are authored in front elevation (+Z) then turned in place.

const EARTH = "res://art/suites_earth.png"
const ATLAS_SHADER = "res://art/suites_atlas.gdshader"
const SIGNAL_SHADER = "res://art/suites_signal.gdshader"
const Mill = preload("res://rooms/millwork.gd")
const Inlay = preload("res://inlay_stock.gd")
const SIDES = [-1, 1]
const HALF = PI * 0.5
const WARM = Color(1.0, 0.953, 0.916)
const PEARL = Color(0.97, 0.98, 1.0)
const ICE = Color(0.43, 0.80, 1.0)


func finishes(id: String) -> Array:
	match id:
		"office", "treasury":
			return ["stone", "tile", "plaster"]
		"atlas":
			return ["stone", "oak", "plaster"]
		"apartment", "lounge":
			return ["stone", "oak", "plaster"]
		"board", "training":
			return ["plaster", "carpet", "plaster"]
	return ["stone", "carpet", "plaster"]


## [face, horizontal coordinate on that face, centre height, clear width, clear height].
## Only exterior walls on the campus plan may open. Interior rooms use lit joinery.
static func windows(id: String) -> Array:
	match id:
		"office":
			return [["rear", 7.861, 2.238, 3.961, 2.341]]
		"apartment":
			return [["right", 2.5, 2.253, 3.249, 2.484]]
		"atlas":
			return [["left", 3.318, 2.571, 5.094, 2.279]]
		"office2":
			return [["rear", -2.825, 2.329, 3.101, 2.562], ["rear", 2.825, 2.329, 3.101, 2.562]]
		"treasury", "relations":
			return [["rear", 0.0, 2.293, 4.091, 2.264]]
		"lounge":
			return [["rear", 6.396, 2.237, 7.521, 2.367]]
	return []


func build(b, id: String):
	preload("res://rooms/collection_windows.gd").fit(b, windows(id))
	match id:
		"office":
			_office(b)
		"apartment":
			_apartment(b)
		"atlas":
			_atlas(b)
		"treasury":
			_treasury(b)
		"board":
			_board(b)
		"meeting1", "meeting2":
			_meeting(b, id)
		"relations":
			_relations(b)
		"office1", "office2":
			_small_office(b, id)
		"lounge":
			_lounge(b)
		"training":
			_training(b)
	# The public shell also supplies ambient fixtures. Reduce those evenly while
	# keeping the wall washers and local task lights at their intended ratios.
	var balance = {
		"office": 0.612, "apartment": 0.609, "atlas": 0.668, "treasury": 0.695,
		"board": 0.735, "meeting1": 0.76, "meeting2": 0.77, "relations": 0.82,
		"office1": 0.75, "office2": 0.75, "lounge": 0.64, "training": 0.80,
	}
	for item in b.fixtures:
		var fixture = item[0]
		var factor = balance.get(id, 0.78)
		if fixture is SpotLight3D:
			factor = lerpf(factor, 1.0, 0.51)
		elif id in ["office", "apartment", "lounge", "board", "treasury", "atlas", "relations"]:
			fixture.light_color = fixture.light_color.lerp(Color(1.0, 0.922, 0.817), 0.43)
		item[1] *= factor
		fixture.light_energy = item[1]
	# Nonstandard diffuser colours share the room dimmer. Status LEDs and the
	# projected map remain active independently of the room's house lights.
	for entry in b.batch.values():
		var finish = entry[1]
		if not finish is StandardMaterial3D or not finish.emission_enabled: continue
		for name in [HONEY, "!fff4e8", "!ffefca", "!ffedce", "!f7dfbf", "!fff5e2"]:
			if finish == b.mat(name):
				if not b.luminaires.has(name): b.luminaires[name] = finish.duplicate()
				entry[1] = b.luminaires[name]
				break


func v(x, y, z) -> Vector3:
	return Vector3(x, y, z)


# Carved profiles, expressed as a section swept along a wall. The local +Z
# axis faces into the room. The reveal along the lower edge hides the source.
static var profiles: Dictionary = {}


func _pelmet(b, pos, width, rise, yaw = 0.0, face = "stone", edge = "veneer"):
	var key = Vector2(width, rise)
	if not profiles.has(key):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 18:
			for j in [0, 2, 1, 1, 2, 3]:
				var t = (i + (j >> 1)) * HALF / 18
				var dx = width * (-0.5 if j % 2 == 0 else 0.5)
				st.set_normal(v(0, -sin(t), cos(t)))
				st.add_vertex(v(dx, rise * (sin(t) - 1), rise * (1 - cos(t))))
			for s in SIDES:
				var x = width * s * 0.5
				for j in ([0, 1, 2] if s == 1 else [0, 2, 1]):
					var t = (i + j - 1) * HALF / 18
					st.set_normal(Vector3.RIGHT * s)
					st.add_vertex(v(x, 0, 0) if j == 0 else v(x, rise * (sin(t) - 1), rise * (1 - cos(t))))
		st.index()
		profiles[key] = st.commit()
	var g = b.group(pos, yaw)
	g._place(profiles[key], face, Basis.IDENTITY, Vector3.ZERO)
	g.box(v(0, -rise - 0.054, 0), v(width + 0.003, 0.108, 0.113), edge)
	g.box(v(0, -rise - 0.108, 0.049), v(width, 0.017, 0.066), "chrome")
	g.box(v(0, -rise - 0.117, 0.024), v(width - 0.121, 0.014, 0.026), "glow")
	g.box(v(0, 0.052, rise * 0.5), v(width, 0.102, rise + 0.024), face)
	g.box(v(0, 0.008, rise + 0.032), v(width, 0.021, 0.063), "chrome")
	g.box(v(0, 0.069, rise + 0.047), v(width - 0.065, 0.042, 0.037), "glow")


# A continuous swept section. The four edges share the same bevel vertices
# at each mitre, including the inset lighting channel and its metal reveal.
static var coves: Dictionary = {}


func _cove(b, x, z, width, depth, reach = 0.219, radius = 0.379, ivory = "plaster", cap = 4.6):
	var key = [snappedf(width, 0.001), snappedf(depth, 0.001), reach, radius, ivory, cap]
	if not coves.has(key):
		var crown = cap - 0.157
		var sill = crown - radius
		var steps = [[-0.029, sill - 0.136, ivory], [reach, sill - 0.136, ivory],
				[reach, sill - 0.102, "chrome"], [reach - 0.029, sill - 0.102, "chrome"],
				[reach - 0.029, sill - 0.069, "bronze"], [reach, sill - 0.069, "chrome"],
				[reach, sill, ivory]]
		for i in range(1, 19):
			var a = HALF * float(i) / 18.0
			steps.append([reach + radius * (1.0 - cos(a)), sill + radius * sin(a), ivory])
		var lip = reach + radius
		steps.append_array([[lip + 0.065, crown, ivory], [lip + 0.065, crown + 0.029, "chrome"],
				[lip + 0.149, crown + 0.029, "glow"], [lip + 0.149, crown, "chrome"],
				[lip + 0.181, crown, "chrome"], [lip + 0.181, cap + 0.009, ivory]])
		var builders = {}
		var corners = [Vector2(-1,1), Vector2(1,1), Vector2(1,-1), Vector2(-1,-1)]
		for i in range(1, steps.size()):
			var q = steps[i - 1]
			var k = steps[i]
			if not builders.has(k[2]):
				var tr = SurfaceTool.new()
				tr.begin(Mesh.PRIMITIVE_TRIANGLES)
				builders[k[2]] = tr
			var st = builders[k[2]]
			for j in 4:
				var a = corners[j]
				var c = corners[(j+1)%4]
				var n = (v(-a.x-c.x, 0, -a.y-c.y) * (k[1] - q[1]) / 2 - Vector3.UP * (k[0] - q[0])).normalized()
				for index in [0,1,2,1,3,2]:
					var endpoint = a if index % 2 == 0 else c
					var t = q if index < 2 else k
					st.set_normal(n)
					st.add_vertex(v(endpoint.x * (width / 2 - t[0]), t[1], endpoint.y * (depth / 2 - t[0])))
		coves[key] = {}
		for mat in builders:
			builders[mat].index()
			coves[key][mat] = builders[mat].commit()
	for mat in coves[key]:
		b._place(coves[key][mat], mat, Basis.IDENTITY, v(x, 0, z))


func _strip(b, x, z1, z2, yaw = 0.0):
	# Flush twin strips use the same centreline all the way to the sill.
	var g = b.group(v(x, 0, (z1 + z2) * 0.5), yaw)
	for s in SIDES:
		g.box(v(s * 0.79, 0.007, 0), v(0.019, 0.01, z2 - z1), "bronze")
		g.box(v(s * 0.856, 0.007, 0), v(0.017, 0.01, z2 - z1), "brass")
		# A 46 mm lens fits the 48 mm recess between the bronze and brass.
		var half_run = (z2 - z1) * 0.5
		Inlay.run(g, v(s * 0.823, 0, -half_run), v(s * 0.823, 0, half_run), "bronze", "ivory", 0.011, 0.046, 0.036)
	for end in SIDES:
		g.box(v(0, 0.007, end * ((z2 - z1) * 0.5 - 0.026)), v(1.573, 0.01, 0.024), "bronze")


func _line_sign(g, title, width, y, z, height = 0.128, metal = "sign"):
	# The line is set directly into the transom. There is one name per door.
	g.letters(v(0, y, z), title, height, width, metal, 0.0, 0.145)


func _meeting_camera(b, p):
	# Three fisheye lenses cover the table. The narrow status bar sits
	# underneath the lenses so its light stays out of the glass.
	var body = b.group(p)
	body.cyl(v(0, 0.018, 0), 0.106, 0.035, "bronze", false, 32, 0.091)
	body.cyl(v(0, 0.087, 0), 0.081, 0.127, "chrome", false, 32, 0.06)
	body.cyl(v(0, 0.175, 0), 0.061, 0.055, "ink")
	body.ring(v(0, 0.165, 0), 0.061, 0.005, "!b1ece2")
	body.cyl(v(0, 0.246, 0), 0.092, 0.097, "ink")
	body.cyl(v(0, 0.297, 0), 0.09, 0.015, "chrome", false, 32, 0.081)
	for i in 3:
		var g = body.group(Vector3.ZERO, HALF + i * TAU / 3)
		g.beam(v(0, 0.249, 0.075), v(0, 0.249, 0.102), 0.041, "bronze")
		g.beam(v(0, 0.249, 0.097), v(0, 0.249, 0.106), 0.035, "black")
		g.ball(v(0, 0.249, 0.107), v(0.051, 0.051, 0.017), "#243746")
		g.ball(v(0.009, 0.263, 0.112), Vector3.ONE * 0.006, "chrome")

func _face_on(b, p):
	var section = b.group(p)
	section.rotation.x = -HALF
	section.xf = b.xf * section.transform
	return section


func _frame(b, half_span, top, radius, depth, base = 0.0):
	# The entire rounded portal, including the hardwood and nickel reveals,
	# follows one radius to avoid a stack of square frames at a threshold.
	for row in [[0.0, 0.037, "chrome", 0.94], [0.037, 0.211, "stone", 1.0],
			[0.211, 0.303, "veneer", 0.93], [0.303, 0.332, "glow", 0.87]]:
		var lo = row[0]
		var hi = row[1]
		var finish = row[2]
		var d = depth * row[3]
		var lane = (lo + hi) * 0.5
		var width = hi - lo
		var upper = top - radius
		b.box(v(0, top + lane, 0), v(2 * (half_span - radius), width, d), finish)
		for s in SIDES:
			var arc = _face_on(b, v(s * (half_span - radius), upper, 0))
			arc.arc(Vector3.ZERO, radius + lo, radius + hi, d, 0.0, s * HALF, finish)
			b.box(v(s * (half_span + lane), (upper + base) / 2, 0), v(width, upper - base, d), finish)


func _stool(b, p):
	# Counter-height swivel shell with a cantilever foot ring.
	var c = b.group(p, PI)
	c.seat(v(0, 0.094, 0))
	c.shade(Vector3.ZERO, 0.729, 0.712)
	c.cyl(v(0, 0.039, 0), 0.257, 0.058, "chrome", false, 32, 0.167)
	c.cyl(v(0, 0.286, 0), 0.043, 0.509, "chrome")
	c.cyl(v(0, 0.102, 0), 0.092, 0.084, "bronze", false, 32, 0.057)
	c.ring(v(0, 0.164, 0), 0.225, 0.015, "chrome")
	for j in 3:
		var a = TAU * j / 3
		c.beam(v(0, 0.207, 0), v(0.22 * sin(a), 0.164, 0.22 * cos(a)), 0.011, "chrome")
	c.cyl(v(0, 0.492, 0), 0.241, 0.053, "veneer", false, 32, 0.269)
	c.cyl(v(0, 0.558, 0), 0.277, 0.096, "fabric", true, 40, 0.267)
	c.ball(v(0, 0.598, 0), v(0.527, 0.055, 0.524), "fabric")
	c.arc(v(0, 0.726, 0), 0.264, 0.298, 0.396, PI - 0.982, PI + 0.982, "veneer")
	c.arc(v(0, 0.765, 0), 0.222, 0.266, 0.287, PI - 0.949, PI + 0.949, "ivory")
	c.arc(v(0, 0.917, 0), 0.236, 0.299, 0.021, PI - 0.982, PI + 0.982, "chrome")


func _rug(b, x, z, width, depth, textile = "carpet", border = "bronze"):
	var weft = b.mat("carpet").duplicate()
	if textile == "fabric":
		weft.albedo_color = Color(0.876, 0.922, 0.991)
	weft.uv1_scale = Vector3.ONE * 0.847
	b.box(v(x, 0.008, z), v(width, 0.014, depth), weft)
	for s in SIDES:
		b.box(v(x + s * (width / 2 - 0.1), 0.016, z), v(0.015, 0.004, depth - 0.19), border)
		b.box(v(x, 0.016, z + s * (depth / 2 - 0.1)), v(width - 0.2, 0.004, 0.015), border)
		b.box(v(x + s * (width / 2 - 0.157), 0.016, z), v(0.008, 0.004, depth - 0.308), "stone")
		b.box(v(x, 0.016, z + s * (depth / 2 - 0.157)), v(width - 0.314, 0.004, 0.008), "stone")


# Flush wall lining with fine metal joints and two matching edge reveals.
func _lining(b, x, z, width, bottom, height, finish = "stone"):
	var mid = bottom + height / 2
	b.box(v(x, mid, z + 0.035), v(width, height, 0.07), finish)
	var count = maxi(1, roundi(width / 1.12))
	for i in count - 1:
		var px = x + width * ((i + 1.0) / count - 0.5)
		b.box(v(px, mid, z + 0.074), v(0.015, height, 0.009), "bronze")
	for s in SIDES:
		b.box(v(x + s * (width / 2 - 0.017), mid, z + 0.1), v(0.034, height, 0.041), "brass")


# Made-to-measure sideboard with inset plinth, panel joints, brass pulls and stone cap.
func _cred(b, pos, width, yaw = 0.0, finish = "walnut", cap = "tile"):
	var c = b.group(pos, yaw)
	c.box(v(0, 0.07, 0), v(width - 0.14, 0.14, 0.46), "veneer")
	c.box(v(0, 0.452, 0), v(width, 0.66, 0.56), "chrome", 0, true)
	var count = maxi(2, roundi(width / 0.62))
	var step = width / count
	for i in count:
		var x = (i - (count - 1) * 0.5) * step
		c.box(v(x, 0.45, 0.301), v(step - 0.011, 0.64, 0.05), finish)
		c.box(v(x, 0.683, 0.34), v(step * 0.4, 0.016, 0.037), "brass")
	c.box(v(0, 0.79, 0), v(width + 0.039, 0.024, 0.625), "bronze")
	c.box(v(0, 0.83, 0), v(width + 0.045, 0.06, 0.65), cap, 0, false, 0.014)
	return c


func _paper(b, pos, yaw = 0.0, finish = "leather"):
	var pad = b.group(pos, yaw)
	pad.box(v(0, 0.007, 0), v(0.38, 0.013, 0.282), finish, 0, false, 0.006)
	pad.box(v(0, 0.016, 0), v(0.232, 0.006, 0.235), "white")
	pad.box(v(0, 0.021, -0.083), v(0.174, 0.002, 0.006), "bronze")
	pad.beam(v(0.153, 0.022, 0.083), v(0.153, 0.022, -0.092), 0.007, "brass")
	pad.box(v(0.153, 0.027, -0.059), v(0.008, 0.008, 0.055), "ink")


func _cup(b, pos):
	b.cyl(pos + v(0, 0.006, 0), 0.084, 0.012, "ivory")
	b.cyl(pos + v(0, 0.061, 0), 0.041, 0.097, "plaster", false, 24, 0.055)
	b.cyl(pos + v(0, 0.11, 0), 0.048, 0.004, "leather")
	b.ring(pos + v(0.05, 0.069, 0), 0.027, 0.007, "ivory", v(HALF, 0, 0))


func _folio(b, pos, i = 0):
	var p = b.group(pos, 0.16)
	var finishes_list = ["teal", "ivory", "leather", "navy", "oak"]
	for k in 3:
		var offset = 0.065 * k
		var book = p.group(v(0, offset, 0), -0.09 * k)
		book.box(v(0, 0.032, 0), v(0.32, 0.06, 0.23), finishes_list[(i + k) % 5])
		book.box(v(0, 0.032, -0.007), v(0.323, 0.043, 0.218), "ivory")
		book.box(v(-0.091, 0.032, 0.116), v(0.089, 0.014, 0.003), "brass")


func _low_table(b, pos, radius = 0.6, top = "tile"):
	b.cyl(pos + v(0, 0.049, 0), radius * 0.72, 0.074, "bronze")
	b.cyl(pos + v(0, 0.217, 0), radius * 0.46, 0.32, "walnut", false, 40, radius * 0.33)
	b.cyl(pos + v(0, 0.367, 0), radius * 0.95, 0.028, "brass")
	b.cyl(pos + v(0, 0.41, 0), radius, 0.067, top, true, 56)
	b.ring(pos + v(0, 0.426, 0), radius - 0.009, 0.009, "brass")


func _halo(b, pos, radius, drop, metal = "brass"):
	# Counterweighted suspended annulus with a satin metal outside and diffuser below.
	b.cyl(pos, 0.22, 0.09, metal)
	for j in 4:
		var angle = PI * 0.25 + j * HALF
		var anchor = v(radius * sin(angle), 0, radius * cos(angle))
		b.beam(pos + anchor * 0.07, pos + anchor - v(0, drop, 0), 0.008, "chrome")
	b.ring(pos - v(0, drop - 0.043, 0), radius, 0.062, metal)
	b.ring(pos - v(0, drop + 0.02, 0), radius, 0.045, "glow")


func _pendant(b, pos, drop = 1.32):
	b.cyl(pos, 0.096, 0.078, "brass")
	b.beam(pos, pos - v(0, drop, 0), 0.012, "bronze")
	var base = pos - v(0, drop, 0)
	b.cyl(base, 0.13, 0.112, "brass")
	b.ball(base - v(0, 0.163, 0), v(0.3, 0.34, 0.3), "glow")
	b.ring(base - v(0, 0.17, 0), 0.151, 0.008, "brass")


func _lamp(b, pos, h = 1.56):
	b.cyl(pos + v(0, 0.036, 0), 0.209, 0.057, "bronze")
	b.cyl(pos + v(0, 0.083, 0), 0.092, 0.05, "brass")
	b.beam(pos, pos + v(0, h, 0), 0.023, "brass")
	b.cyl(pos + v(0, h - 0.13, 0), 0.296, 0.35, "ivory", false, 32, 0.209)
	b.cyl(pos + v(0, h - 0.31, 0), 0.281, 0.018, "glow")
	b.ring(pos + v(0, h - 0.3, 0), 0.291, 0.007, "brass")
	b.ball(pos + v(0, h + 0.054, 0), v(0.054, 0.061, 0.054), "brass")


func _coffer(b, x, z, width, depth, base_y, cap = "plaster", trim = "brass"):
	# Thin shadow gap above a stepped floating ceiling. No solid blocking the lights underneath.
	b.box(v(x, base_y + 0.067, z), v(width - 0.21, 0.133, depth - 0.21), "glow")
	b.box(v(x, base_y - 0.037, z), v(width, 0.106, depth), cap, 0, false, 0.044)
	for s in SIDES:
		b.box(v(x + s * (width / 2 - 0.116), base_y - 0.093, z), v(0.021, 0.011, depth - 0.22), trim)
		b.box(v(x, base_y - 0.093, z + s * (depth / 2 - 0.116)), v(width - 0.22, 0.011, 0.021), trim)


func _double_spot(b, x, z, y, aim, power = 2.0):
	b.box(v(x, y + 0.049, z), v(0.457, 0.079, 0.129), "chrome")
	b.box(v(x, y, z), v(0.51, 0.036, 0.177), "bronze", 0, false, 0.018)
	for s in SIDES:
		b.downlight(v(x + s * 0.142, y - 0.017, z), 0.059)
	b.spot(v(x, y - 0.087, z), aim, WARM, power, 5.6, 32.0)


func _club(b, pos, yaw = 0.0, leather = "leather"):
	# Swivel lounge chair with a star foot, wrapped back, arms and piping.
	var c = b.group(pos, yaw)
	for j in 4:
		var angle = (j + 0.5) * HALF
		c.box(v(sin(angle) * 0.19, 0.044, cos(angle) * 0.19), v(0.068, 0.055, 0.384), "chrome", angle)
	c.cyl(v(0, 0.17, 0), 0.066, 0.276, "chrome")
	c.box(v(0, 0.306, 0), v(0.77, 0.133, 0.72), leather, 0, true, 0.061)
	c.box(v(0, 0.408, 0.03), v(0.679, 0.13, 0.66), leather, 0, false, 0.064)
	c.box(v(0, 0.62, -0.324), v(0.83, 0.646, 0.145), leather, 0, true, 0.068)
	c.box(v(0, 0.665, -0.233), v(0.636, 0.475, 0.11), leather, 0, false, 0.052)
	for s in SIDES:
		c.box(v(s * 0.374, 0.495, -0.014), v(0.104, 0.427, 0.693), leather, 0, false, 0.051)
		c.box(v(s * 0.374, 0.341, 0.09), v(0.11, 0.022, 0.44), "chrome")
	c.shade(v(0, 0.016, 0), 1.09, 0.99)
	c.seat(Vector3.ZERO)
	c.box(v(0, 0.344, -0.395), v(0.774, 0.074, 0.039), "veneer", 0, false, 0.018)


func _portable(b, pos, yaw=0., style=1):
	# All desk displays, including the smaller lid, use the same terminal
	# registration and retain a true screen plane for picking.
	var g=b.group(pos,yaw)
	Mill.slab(g,v(0,.008,0),v(.347,.016,.232),.014,"chrome")
	Mill.slab(g,v(0,.017,-.032),v(.317,.004,.118),.009,"sign")
	for j in 5:
		for i in 14:
			if j==4 and i in [5,6,7,8,9]:continue
			g.box(v((i-6.5)*.022+.055*int(j==4 and i==4),.02,-.075+j*.022),v(.129 if j==4 and i==4 else .019,.003,.019),"ink")
	Mill.slab(g,v(0,.0168,.069),v(.123,.002,.067),.006,"bronze")
	Mill.slab(g,v(0,.0179,.069),v(.12,.001,.064),.005,"#d4d1cb")
	var lid=g.group(v(0,.013,-.108))
	lid.rotation.x=-.227
	lid.xf=g.xf*lid.transform
	lid.box(v(0,.106,0),v(.347,.217,.01),"chrome",0,false,.004)
	lid.box(v(0,.107,.0057),v(.343,.209,.003),"ink")
	lid.picture(v(0,.11,.008),.322,.181,"res://art/lcd_%d.png"%posmod(style,4),0,true)
	lid.root.terminals.append([lid.xf.translated_local(v(0,.11,.008)),style,"desk",Vector2(.322,.181)])

func _executive_desk(b, pos):
	# The writing edge, bronze reveal and side pedestals all follow the
	# plan of the ceiling oval. Clear the centre for the two visitors.
	var c=b.group(pos)
	var pearl=c.mat("ivory").duplicate()
	pearl.roughness=.265
	pearl.clearcoat_enabled=true
	pearl.clearcoat=.42
	var satin=c.mat("brass").duplicate()
	satin.albedo_color=Color("d4c1a1")
	satin.roughness=.31
	var opal=c.mat("ivory").duplicate()
	opal.albedo_color=Color("ccc3af")
	opal.emission_enabled=true
	opal.emission=Color("ffe5b9")
	opal.emission_energy_multiplier=.172
	c.shade(v(0,.022,-.015),5.03,1.945)
	# A shallow bowed screen of ribbed opal on a floating metal rail.
	var at=v(0,0,-5.061)
	for strip in [[.424,5.536,5.675,.462,opal],[.192,5.521,5.682,.049,satin],
			[.169,5.549,5.671,.013,HONEY],[.638,5.534,5.678,.062,"chrome"],
			[.594,5.565,5.688,.012,"!fff1d2"]]:
		c.arc(at+v(0,strip[0],0),strip[1],strip[2],strip[3],-.258,.258,strip[4])
	for j in 8:
		c.arc(at+v(0,.249+.042*j,0),5.669,5.692,.013,-.249,.249,pearl)
	c.collider(v(0,.422,.463),v(2.646,.506,.18))
	for s in SIDES:
		var end=c.group(v(1.615*s,0,-.081),s*.262)
		end.shade(v(0,.023,0),1.286,1.448)
		for profile in [[.062,.885,.964,.081,.221,"bronze"],
				[.103,.891,.973,.015,.22,HONEY],
				[.135,.971,1.056,.048,.273,satin],
				[.397,.97,1.056,.488,.273,pearl],
				[.632,1.,1.088,.024,.274,satin],
				[.659,.941,1.023,.041,.26,"bronze"]]:
			Mill.slab(end,v(0,profile[0],0),v(profile[1],profile[3],profile[2]),profile[4],profile[5])
		end.collider(v(0,.378,0),v(.911,.702,.994))
		for j in 3:
			var h=.241+j*.155
			end.box(v(0,h,-.529),v(.497,.148,.024),"#dad3c6",0,false,.011)
			end.box(v(0,h+.026,-.55),v(.186,.014,.019),satin,0,false,.006)
		end.box(v(s*.137,.393,.527),v(.019,.46,.011),satin)
	# A slim bronze shadow line separates the flush inset from its rolled
	# porcelain edge. Three nested laminations leave no coincident faces.
	for strip in [[.687,4.412,1.093,.027,.381,"bronze"],[.709,4.467,1.17,.019,.417,"!ffe8bb"],
			[.754,4.61,1.29,.072,.483,pearl],[.79,4.59,1.266,.015,.471,satin],
			[.809,4.555,1.229,.024,.457,pearl]]:
		Mill.slab(c,v(0,strip[0],.127),v(strip[1],strip[3],strip[2]),strip[4],strip[5],.405,.014)
	for i in range(-2,3):
		var x=i*.866
		c.collider(v(x,.762,.118-.076*x*x),v(.887,.122,1.117),v(0,.151*x,0))
	Mill.slab(c,v(0,.824,-.036),v(1.228,.006,.705),.152,satin)
	Mill.slab(c,v(0,.828,-.036),v(1.209,.004,.687),.144,"#71695d")
	_paper(c,v(.057,.831,-.119),PI+.066,"#968976")
	_cup(c,v(.482,.831,-.145))
	c.monitor(v(-.911,.822,.203),PI+.375,2)
	c.box(v(-.896,1.112,.234),v(.41,.018,.009),satin,.375,false,.002)
	_folio(c,v(-1.746,.822,-.152),1)
	# A projecting task light leaves the line of sight open across the desk.
	var lamp=c.group(v(1.704,.821,-.158),.624)
	lamp.cyl(v(0,.017,0),.129,.032,satin,false,36,.119)
	lamp.cyl(v(0,.037,0),.082,.016,pearl)
	lamp.beam(v(0,.039,0),v(0,.397,0),.014,satin)
	lamp.beam(v(0,.397,0),v(-.356,.56,0),.013,satin)
	lamp.ball(v(0,.396,0),v(.06,.06,.06),"chrome")
	Mill.slab(lamp,v(-.508,.559,0),v(.441,.033,.093),.045,satin)
	Mill.slab(lamp,v(-.508,.538,0),v(.409,.009,.072),.035,"glow")
	c.spot(v(1.327,1.352,.137),v(1.258,.819,.132),WARM,.242,1.37,49.)
	_club(c,v(0,0,-1.038),0.,"ivory")
	for s in SIDES:
		_club(c,v(s*1.103,0,1.523),PI+s*.323,"ivory")

func _armillary(b, pos, r):
	# A tilted celestial sphere with its own foot, equator and meridian.
	var g = b.group(pos)
	g.cyl(v(0, 0.041, 0), r * 0.667, 0.081, "bronze", false, 40, r * 0.551)
	g.cyl(v(0, r * 0.311, 0), r * 0.203, r * 0.534, "brass", false, 32, r * 0.092)
	var ball = g.group(v(0, r * 1.544, 0), 0.232)
	ball.rotation.z = 0.394
	ball.xf = g.xf * ball.transform
	ball.ring(Vector3.ZERO, r, 0.021, "brass", v(HALF, 0, 0))
	ball.ring(Vector3.ZERO, r * 0.923, 0.023, "bronze")
	ball.ring(Vector3.ZERO, r * 0.792, 0.018, "chrome", v(HALF, 1.298, 0.147))
	ball.ring(Vector3.ZERO, r * 0.712, 0.01, "brass", v(0.712, 0.141, 0))
	ball.beam(v(0, -r * 1.201, 0), v(0, r * 1.201, 0), 0.018, "brass")
	ball.ball(Vector3.ZERO, v(r, r, r) * 0.526, "brass")
	for s in SIDES:
		ball.ball(v(0, s * r * 1.14, 0), v(0.061, 0.061, 0.061), "chrome")
		ball.ring(v(0, s * r * 0.386, 0), r * 0.627, 0.011, "brass")
	for i in 24:
		var t = TAU * i / 24.0
		var unit = v(cos(t), 0, sin(t))
		ball.beam(unit * r * 0.842, unit * r * 0.962, 0.006, "brass")


func _apse(b):
	# A U-shaped audience bay. The wall behind the desk rolls into both
	# private wings, carrying its nickel skirting and cove around the curve.
	var rear = -10.943
	var radius = 2.587
	var dx = 2.761
	var dz = rear + radius
	var rim = dx + radius
	for row in [[2.295, 4.589, 0.0, 0.236, "stone"],
			[0.092, 0.179, -0.061, 0.055, "bronze"],
			[0.204, 0.031, -0.088, 0.093, "brass"],
			[3.792, 0.224, -0.149, 0.236, "stone"],
			[3.924, 0.057, -0.172, 0.183, "chrome"],
			[3.987, 0.069, -0.092, 0.157, HONEY],
			[4.306, 0.583, -0.401, 0.241, "plaster"]]:
		var y = row[0]
		var h = row[1]
		var m = row[4]
		var thick = row[3] - row[2]
		var offset = (row[2] + row[3]) * 0.5
		# The return band terminates at the tall central tablet. Cutting
		# its two ends here avoids a second surface behind the light strips.
		if y >= 3.79 and y < 3.96:
			var shoulder = (dx - 2.416) * 0.5
			for s in SIDES:
				b.box(v(s * (dx - shoulder), y, rear - offset), v(2 * shoulder, h, thick), m)
		else:
			b.box(v(0, y, rear - offset), v(2 * dx, h, thick), m, 0, m == "stone")
		for s in SIDES:
			var a = PI if s == -1 else HALF
			b.arc(v(s * dx, y, dz), radius + row[2], radius + row[3], h, a, a + HALF, m, m == "stone")
			b.box(v(s * (rim + offset), y, dz + 0.894), v(thick, h, 1.788), m, 0, m == "stone")
	# Twin flared book ends conceal the structural returns to the study.
	for s in SIDES:
		var x = s * (rim + 0.101)
		b.cyl(v(x, 2.302, -6.568), 0.354, 4.591, "stone", true, 48)
		b.cyl(v(x, 4.104, -6.568), 0.351, 0.977, "stone", false, 48, 0.868)
		b.cyl(v(x, 0.061, -6.568), 0.418, 0.119, "bronze")
		b.ring(v(x, 3.759, -6.568), 0.456, 0.041, "brass")
		b.ring(v(x, 3.688, -6.568), 0.406, 0.023, HONEY)
		# The straight return hides the back of the curved facing up to the
		# round pier. A single recessed skirting follows its full length.
		b.box(v(s * 5.516, 2.298, -8.942), v(0.264, 4.596, 4.748), "stone", 0, true)
		b.box(v(s * 5.645, 0.088, -8.942), v(0.044, 0.176, 4.748), "bronze")
		b.box(v(s * 5.652, 0.181, -8.942), v(0.034, 0.015, 4.748), "chrome")
		for j in range(1, 6):
			var t = PI - s * HALF * float(j) / 6.0
			var u = v(sin(t), 0, cos(t))
			var p = v(s * dx, 1.957, dz) + u * radius
			b.box(p, v(0.017, 3.463, 0.037), "bronze", t)
		var curve = b.group(v(s * dx, 0, dz))
		var t1 = PI - s * 0.164
		var t2 = PI - s * 1.396
		# This is the internal structural return of the apse. Continue the
		# carved stone here with shallow horizontal ribs and grazed shelves.
		curve.arc(v(0, 2.298, 0), radius - 0.048, radius + 0.016, 2.798, t1, t2, FOG)
		for j in 27:
			curve.arc(v(0, 1.037 + j * 0.096, 0), radius - 0.081, radius - 0.044, 0.079, t1, t2, "plaster")
		curve.arc(v(0, 3.624, 0), radius - 0.217, radius, 0.109, t1, t2, "plaster")
		curve.arc(v(0, 3.555, 0), radius - 0.185, radius - 0.112, 0.036, t1, t2, HONEY)
		for t in [t1, t2]:
			curve.box(v(sin(t), 0, cos(t)) * (radius - 0.058) + v(0, 2.301, 0), v(0.034, 2.768, 0.113), "bronze", t)
		for j in 3:
			var t = lerpf(t1, t2, 0.49 + j * 0.155)
			var u = v(sin(t), 0, cos(t))
			var tray = curve.group(u * (radius - 0.324) + v(0, 0.923, 0), t + PI)
			if j == 0:
				_folio(tray, Vector3.ZERO, 0 if s > 0 else 2)
			else:
				tray.box(v(0, 0.134, 0), v(0.392, 0.268, 0.029), "chrome")
				for p in [0, 1, 2]:
					var y = 0.019 + p * 0.085
					tray.box(v(0, y, 0.096), v(0.346, 0.012, 0.241), "bronze")
					tray.box(v(0, y + 0.024, 0.109), v(0.297, 0.036, 0.197), "ivory", -p * 0.038)
		# A continuous, narrow book and correspondence ledge.
		curve.arc(v(0, 0.454, 0), radius - 0.592, radius, 0.807, t1, t2, "ivory", true)
		curve.arc(v(0, 0.872, 0), radius - 0.625, radius, 0.061, t1, t2, "ivory")
		curve.arc(v(0, 0.909, 0), radius - 0.644, radius, 0.029, t1, t2, "brass")
		b.light(v(s * 4.082, 3.411, -9.231), AMBER, 0.861, 3.851)
		_double_spot(b, s * 1.271, -9.361, 4.545, v(s * 0.767, 2.348, rear + 0.224), 1.726)
		# The cream infill, warm light channel and flanking battens meet
		# the same rolled ceiling return across the full height of the bay.
		b.box(v(s * 2.323, 2.238, rear + 0.103), v(0.186, 3.564, 0.211), "bronze")
		b.box(v(s * 2.213, 2.238, rear + 0.176), v(0.034, 3.564, 0.081), "brass")
		b.box(v(s * 2.155, 2.238, rear + 0.172), v(0.083, 3.564, 0.067), HONEY)
	b.box(v(0, 2.238, rear + 0.126), v(4.232, 3.564, 0.199), "plaster", 0, false, 0.019)
	b.logo(v(0, 2.389, rear + 0.225), 1.541)
	_cred(b, v(0, 0, rear + 0.617), 5.731, 0, "ivory", "ivory")
	_armillary(b, v(2.102, 0.863, rear + 0.625), 0.353)
	_folio(b, v(-1.23, 0.863, rear + 0.598), 1)
	_lamp(b, v(-2.172, 0.862, rear + 0.587), 0.79)


func _office(b):
	b.textile("eddfcc") # register the pale linen dye for the sofa builder
	_cove(b, 0, 8.425, b.w, 5.95, 0.317, 0.306)
	_cove(b, 0, -2.975, b.w, 16.85, 0.362, 0.331)
	b.set_meta("privacy_door", [v(0, 0, 5.45), 0.0, 3.5, 3.2])
	_portal(b, 0, 5.45, 3.5, 3.2, "", 0, true)
	_frame(b.group(v(0, 0, 5.45)), 1.75, 3.482, 0.283, 0.321)
	# The waiting area is an enclosed room. The bronze reveal continues
	# around both sides of the pocket door, leaving the central path clear.
	for s in SIDES:
		_wall(b, 6.125 * s, 5.45, 8.75, 0, "stone")
		var side = b.group(v(s * 6.065, 0, 5.593))
		if s < 0:
			_lining(side, 0, 0.031, 5.059, 0.108, 3.545, "plaster")
			_rug(side, 0, 2.694, 6.593, 4.581)
			side.sofa(v(0, 0, 0.688), 3.687, 0, "linen_eddfcc")
			_low_table(side, v(0, 0, 2.627), 0.61, "ivory")
			_folio(side, v(0.112, 0.447, 2.451), 3)
			for t in SIDES:
				_club(side, v(t * 1.995, 0, 3.401), -t * 2.078, "ivory")
				_lamp(side, v(t * 2.317, 0, 0.874))
			side.art(v(0, 2.301, 0.103), 3.845, 1.417, 0, 0)
			_canopy(side, 0, 2.773, 6.184, 4.494)
			_halo(side, v(0, 4.133, 2.464), 1.138, 0.844, "chrome")
			_double_spot(side, 0, 1.638, 4.109, v(0, 2.347, 0.19), 1.751)
		else:
			_intake(b, 5.881, 8.152, "Office of the Weard", 4.262, 1)
		side.plant(v(s * 3.449, 0, 0.973), 1.992)
		var wing = b.group(v(s * 10.5, 0, 8.561), -s * HALF)
		_relief(wing, 0, 0, 3.841, 0.688, 2.896)
		# The return face of the dividing wall is a pair of intimate salons,
		# arranged clear of both side routes.
		var inner = b.group(v(s * 5.871, 0, 5.293), PI)
		_lining(inner, 0, 0.083, 6.428, 0.029, 3.757, "stone")
		if s == -1:
			_cred(inner, v(0, 0, 0.519), 5.806, 0, "ivory", "veneer")
			_screen(inner, v(0, 2.242, 0.162), 4.037, 2.271, 1)
			_folio(inner, v(-2.326, 0.866, 0.54), 3)
			_lamp(inner, v(2.347, 0.866, 0.512), 0.832)
		else:
			inner.art(v(0, 2.329, 0.163), 4.782, 1.626, 0, 2)
			inner.sofa(v(0, 0, 0.71), 4.146, 0, "linen_eddfcc")
			_low_table(inner, v(0, 0, 2.647), 0.562, "ivory")
			_folio(inner, v(0.057, 0.446, 2.523), 2)
			_lamp(inner, v(-2.542, 0, 1.218))
		# Side portal transoms are aligned with the two attached rooms.
		var portal = b.group(v(s * 10.354, 0, -2), -s * HALF)
		_frame(portal, 1.829, 3.263, 0.206, 0.311)
		portal.box(v(0, 3.761, 0.026), v(3.657, 0.336, 0.327), "stone")
		_line_sign(portal, "Residence" if s < 0 else "World table", 3.35, 3.748, 0.19, 0.153)
		b.plant(v(s * 9.527, 0, -4.872), 2.167)
		b.light(v(s * 5.823, 3.111, 8.681), AMBER, 1.357, 5.322)
	_apse(b)
	_rug(b, 0, -5.792, 9.721, 8.067, "carpet", "brass")
	_executive_desk(b, v(0, 0, -6.683))
	preload("res://rooms/office_skylight.gd").fit(b)
	for s in SIDES:
		b.spot(v(1.436 * s, 3.956, -6.387), v(1.112 * s, 0.818, -6.671), AMBER, 1.134, 4.4, 31.0)
	b.light(v(0, 2.869, -5.913), AMBER, 1.536, 6.162)
	# West reference library and east huddle alcove curve off the desk.
	var library = b.group(v(-7.886, 0, -11.214))
	library.books(v(0, 0, 0.264), 3.983, 3.291)
	library.books(v(-2.059, 0, 2.696), 4.029, 3.291, HALF)
	_cred(library, v(1.907, 0, 2.494), 3.753, -HALF, "ivory", "veneer")
	_folio(library, v(1.862, 0.863, 2.214))
	_armillary(library, v(1.898, 0.863, 1.106), 0.268)
	_rug(library, 0, 3.395, 3.754, 4.659)
	_club(library, v(-0.366, 0, 2.526), 0.402, "ivory")
	_low_table(library, v(0.455, 0, 3.842), 0.449, "ivory")
	_folio(library, v(0.431, 0.445, 3.851), 2)
	_lamp(library, v(-1.291, 0, 2.244))
	var huddle = b.group(v(7.861, 0, -11.168))
	_screen(huddle.group(v(2.639, 0, 3.39), -HALF), v(0, 2.104, 0.017), 3.52, 1.98, 2)
	_cred(huddle, v(0, 0, 0.44), 4.149, 0, "ivory", "veneer")
	_round_meeting(huddle, v(0.024, 0, 3.367), 0.919, 4, "ivory", true, true)
	_meeting_camera(huddle, v(0.024, 0.777, 3.367))
	for s in SIDES:
		_canopy(b, s * 8.023, -7.521, 3.011, 5.637)
		_umbrella_light(b, v(s * 8.023, 4.123, -7.733), 1.414)
		b.light(v(s * 7.891, 2.641, -7.51), AMBER, 1.173, 5.487)
		b.box(v(s * 2.089, 0.01, 8.49), v(0.024, 0.007, 5.791), "brass")
		b.downlight(v(s * 1.928, 4.599, 8.532), 0.119)
		b.downlight(v(s * 2.774, 4.599, 1.798), 0.119)
	# Low concentric inlay marks the intersection of the three private paths.
	b.ring(v(0, 0.008, 1.712), 2.037, 0.013, "brass")
	b.ring(v(0, 0.009, 1.712), 1.946, 0.012, "bronze")
	Inlay.circle(b, v(0, 0, 1.712), 1.9915, "bronze", "ivory", 0.011, 0.062, 0.048)
	_halo(b, v(0, 4.583, 1.717), 1.037, 0.737, "brass")


# The table uses an equirectangular projection. The coordinate array is also used
# for the wall relief, pin stems, and the animated great-circle-inspired links.


const CITIES = [
	["LONDON", -0.13, 51.51, 0.53],
	["NEW YORK", -74.0, 40.71, 0.45],
	["SÃO PAULO", -46.63, -23.55, 0.34],
	["VANCOUVER", -123.12, 49.28, 0.61],
	["NAIROBI", 36.82, -1.29, 0.42],
	["TOKYO", 139.69, 35.68, 0.56],
	["SINGAPORE", 103.82, 1.35, 0.38],
	["MELBOURNE", 144.96, -37.81, 0.27],
	["CAIRO", 31.24, 30.04, 0.33],
]
const LINKS = [[0, 1], [1, 2], [1, 3], [0, 4], [0, 5], [5, 6], [6, 7], [6, 8], [8, 0]]


func _chart(p, width, mural: bool):
	if mural:
		return v(p[1], p[2], 0) * (width / 360.0)
	return v(p[1], 0, -p[2]) * (width / 360.0)


func _screen(b, pos, width, height, variant = 0):
	var display = b.group(pos)
	display.box(v(0, 0, -0.009), v(width * 0.782, height * 0.831, 0.029), "bronze")
	display.box(v(0, 0, 0.041), v(width, height, 0.079), "chrome", 0, false, 0.024)
	display.box(v(0, 0, 0.083), v(width - 0.023, height - 0.023, 0.016), "bronze")
	var mat = ShaderMaterial.new()
	mat.shader = load("res://art/suites_silk.gdshader")
	mat.set_shader_parameter("variant", float(variant))
	display.quad(v(0, 0, 0.094), width - 0.057, height - 0.057, mat)
	display.box(v(width * 0.43, -height / 2 + 0.015, 0.094), v(0.023, 0.004, 0.004), "glow")
	display.root.terminals.append([display.xf.translated_local(Vector3(0,0,.094)), variant, "wall",Vector2(width-.057,height-.057)])


func _map(b, center, width, elevation: float, mural: bool, enlarged = false):
	var right = Vector3.RIGHT * (width * 0.5)
	var down = (Vector3.DOWN if mural else Vector3.BACK) * (width * 0.25)
	var map = MeshInstance3D.new()
	map.name = "Territory" if elevation == 0.0 else "Suspended isobaths"
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for uv in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
		st.set_uv(uv)
		st.add_vertex(right * (2 * uv.x - 1) + down * (2 * uv.y - 1))
	map.mesh = st.commit()
	map.position = center
	map.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = ShaderMaterial.new()
	mat.shader = load(ATLAS_SHADER)
	mat.set_shader_parameter("districts", load(EARTH))
	mat.set_shader_parameter("elevation", elevation)
	mat.set_shader_parameter("enlarged", enlarged)
	mat.render_priority = roundi(elevation * 4.0)
	mat.set_shader_parameter("mural", mural)
	map.material_override = mat
	b.add_child(map)
	if elevation == 0.0:
		# Textures published through Information sit above the original map.
		# Pins and raised coastlines stay above a live base-layer replacement.
		var basis = Basis.IDENTITY if mural else Basis(Vector3.RIGHT, -HALF)
		var anchor = b.xf * Transform3D(basis, center)
		b.root.terminals.append([anchor, 0, "chart" if mural else "map", Vector2(width, width * 0.5)])


func _routes(b, center: Vector3, width: float):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LINKS.size():
		var link = LINKS[i]
		var start = _chart(CITIES[link[0]], width, false)
		var end = _chart(CITIES[link[1]], width, false)
		var axis = end - start
		var side = axis.cross(Vector3.UP).normalized()
		var altitude = 0.18 + axis.length() * 0.238
		var prev = []
		for k in 31:
			var t = k / 30.0
			var loc = start + axis * t + Vector3.UP * (0.121 + 4.0 * altitude * t * (1.0 - t))
			var direction = (axis + Vector3.UP * (4.0 * altitude * (1.0 - 2.0 * t))).normalized()
			var normal = direction.cross(side)
			var verts = []
			for j in 6:
				var angle = TAU * j / 6
				verts.append(loc + 0.006 * (cos(angle) * side + sin(angle) * normal))
			if k > 0:
				for j in 6:
					var next = (j + 1) % 6
					for n in [j, next, j + 6, j + 6, next, next + 6]:
						st.set_uv(Vector2(t if n >= 6 else t - 1.0 / 30.0, 0.349 * i))
						st.add_vertex(verts[n - 6] if n >= 6 else prev[n])
			prev = verts
	var routes = MeshInstance3D.new()
	routes.name = "Network arcs"
	routes.mesh = st.commit()
	routes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	routes.position = center
	var mat = ShaderMaterial.new()
	mat.shader = load(SIGNAL_SHADER)
	routes.material_override = mat
	b.add_child(routes)


func _map_table(b):
	# A bank of edge-lit glass vanes, capped by a white crystal work surface.
	var center = v(0, 0.914, 0.54)
	var width = 5.66
	var mount=b.root
	var indicator=preload("res://build.gd").new()
	b.add_child(indicator)
	indicator.init(.48,.48,.25)
	for pair in [[.20,.036],[.155,.049],[.093,.192]]:
		indicator.ring(v(0,pair[1],0),pair[0],.009,"!ffe497")
	indicator.finish()
	indicator.visible=false
	var targets=[]
	for city in CITIES:targets.append(center+_chart(city,width,false))
	mount.set_meta("cities",CITIES)
	mount.set_meta("targets",targets)
	mount.set_meta("beacon",indicator)
	if b==mount:mount.set_meta("briefing",v(0,0,2.936))
	var top = center - v(0, 0.064, 0)
	b.shade(v(0, 0, 0.54), 6.41, 3.468)
	b.box(v(0, 0.071, 0.54), v(5.186, 0.131, 2.324), "chrome", 0, true, 0.061)
	b.box(v(0, 0.421, 0.54), v(5.335, 0.596, 2.482), "!d1ac7b", 0, true, 0.131)
	for k in 8:
		b.box(v(0, 0.169 + k * 0.074, 0.54), v(5.492, 0.058, 2.605), "bronze", 0, false, 0.024)
	for s in SIDES:
		b.box(v(0, 0.437, 0.54 + s * 1.309), v(0.021, 0.628, 0.031), "chrome")
		b.box(v(s * 2.756, 0.437, 0.54), v(0.034, 0.628, 0.019), "chrome")
	b.box(v(0, 0.744, 0.54), v(5.858, 0.103, 3.016), "chrome", 0, true, 0.047)
	b.box(top, v(6.125, 0.109, 3.305), "ivory", 0, true, 0.047)
	b.box(top + v(0, 0.039, 0), v(6.171, 0.058, 3.346), "glass", 0, false, 0.026)
	b.box(center - v(0, 0.009, 0), v(width + 0.055, 0.012, width * 0.5 + 0.055), "chrome")
	for s in SIDES:
		for j in 29:
			var idx = j - 14
			var x = idx * 0.192
			var depth = 0.091 if idx % 5 == 0 else 0.042
			b.box(center + v(x, -0.008, s * 1.517), v(0.008, 0.006, depth), "bronze")
		for j in 15:
			b.box(center + v(s * 2.943, -0.008, (j - 7) * 0.182), v(0.078 if j % 5 == 0 else 0.039, 0.006, 0.008), "bronze")
	_map(b, center + v(0, 0.008, 0), width, 0.0, false)
	for k in 4:
		var level = (k + 1) / 4.0
		_map(b, center + v(0, 0.147 * level, 0), width, level, false)
	_routes(b, center, width)
	for i in CITIES.size():
		var p = CITIES[i]
		var mark = center + _chart(p, width, false)
		var cap = mark + v(0, p[3] + 0.194, 0)
		var pin = Marker3D.new()
		pin.name = "Pin " + p[0].capitalize()
		pin.position = cap
		pin.set_meta("city", p[0])
		pin.set_meta("longitude", p[1])
		pin.set_meta("latitude", p[2])
		pin.add_to_group("oam_atlas_pins")
		b.add_child(pin)
		var metal = "!007EDD" if i != 0 else "!0F589E"
		b.ring(mark + v(0, 0.024, 0), 0.106, 0.008, metal)
		b.ring(mark + v(0, 0.153, 0), 0.058, 0.009, metal)
		b.beam(mark, cap, 0.012, metal)
		b.ball(cap, v(0.078, 0.078, 0.078), metal)
		b.ring(cap, 0.059, 0.007, "cyan")
		if i in [0, 1, 2, 5, 6, 7]:
			var label_width = p[0].length() * 0.042 + 0.086
			b.box(cap + v(0, 0.102, 0), v(label_width, 0.083, 0.013), "#243847")
			b.label(cap + v(0, 0.102, 0.011), p[0], 0.038, "!9ad6ff")
			b.label(cap + v(0, 0.102, -0.011), p[0], 0.038, "!9ad6ff", PI)


func _revolve(b, rings, finish, to_walls = false):
	# Build the shallow vaulted lightwell and its rectangular apron without 
	# crossing adjacent room walls. Normals face down and into the lantern.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count = 144
	for n in rings.size() - 1:
		var r0 = rings[n][0]
		var y0 = rings[n][1]
		var r1 = rings[n + 1][0]
		var y1 = rings[n + 1][1]
		for i in count:
			for k in [0, 2, 1, 1, 2, 3]:
				var angle = TAU * (i + (k % 2)) / count
				var ray = v(sin(angle), 0, cos(angle))
				var r = r0 if k < 2 else r1
				if to_walls and k >= 2:
					r = minf((b.w * 0.5 + 0.146) / maxf(0.0001, absf(ray.x)), (b.d * 0.5 + 0.146) / maxf(0.0001, absf(ray.z)))
				st.set_normal((ray * (y1 - y0) - Vector3.UP * (r1 - r0)).normalized())
				st.add_vertex(ray * r + Vector3.UP * (y0 if k < 2 else y1))
	var shell = MeshInstance3D.new()
	shell.name = "Soffit" if to_walls else "Silver lantern"
	shell.mesh = st.commit()
	var material = b.mat(finish).duplicate()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	shell.material_override = material
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(shell)


func _lantern(b):
	# Silver half-ellipsoid above an actual circular opening in the ceiling.
	# The spring, daylight drum and suspended annulus have three different
	# radii. Their silhouettes separate even when seen from the doorway.
	var radius = 4.57
	var ledge = 4.115
	var spring = 4.68
	var lift = 2.643
	var oc = 1.484
	var top = spring + lift * sqrt(1.0 - oc * oc / (radius * radius))
	b.set_meta("soffit", ledge)
	_revolve(b, [[radius + 0.276, ledge], [radius + 0.6, ledge]], "plaster", true)
	_revolve(b, [[radius - 0.069, ledge + 0.022], [radius, ledge - 0.047],
			[radius + 0.079, ledge - 0.067], [radius + 0.21, ledge - 0.049],
			[radius + 0.278, ledge]], "chrome")
	_revolve(b, [[radius - 0.016, spring + 0.01], [radius - 0.013, ledge + 0.009]], "#d6d7d2")
	b.ring(v(0, ledge + 0.037, 0), radius - 0.065, 0.024, "chrome")
	b.ring(v(0, ledge + 0.084, 0), radius - 0.064, 0.031, "glow")
	b.ring(v(0, spring - 0.038, 0), radius - 0.069, 0.059, "chrome")
	b.ring(v(0, spring - 0.103, 0), radius - 0.045, 0.017, "bronze")
	for i in 16:
		var a = TAU * i / 16.0
		var g = b.group(Vector3.ZERO, a)
		g.box(v(0, 4.406, radius - 0.017), v(0.016, 0.494, 0.016), "chrome")
		if i % 2:
			g = b.group(v(0, 4.403, 0), a + PI / 16)
			for k in 6:
				g.box(v(0, (k - 2.5) * 0.027, radius - 0.071), v(0.284 - absf(k - 2.5) * 0.037, 0.013, 0.015), "bronze")
	var profile = []
	for i in 39:
		var t = lerpf(asin(oc / radius), HALF, float(i) / 38)
		profile.append([radius * sin(t), spring + lift * cos(t)])
	var enamel = b.mat("plaster").duplicate()
	enamel.albedo_color = Color("b6c4cd")
	enamel.roughness = 0.37
	enamel.metallic = 0.147
	enamel.emission_enabled = true
	enamel.emission = Color("667580")
	enamel.emission_energy_multiplier = 0.253
	_revolve(b, profile, enamel)
	b.collider(v(0, top + 0.818, 0), v(2 * radius, 0.142, 2 * radius))
	for index in [15, 32]:
		b.ring(v(0, profile[index][1] - 0.01, 0), profile[index][0], 0.015, "chrome")
	for i in 12:
		var a = TAU * i / 12
		var ray = v(sin(a), 0, cos(a))
		for j in 19:
			var start = profile[2 * j]
			var end = profile[2 * j + 2]
			b.beam(ray * start[0] + v(0, start[1] - 0.009, 0), ray * end[0] + v(0, end[1] - 0.009, 0), 0.015, "chrome")
	# Recessed central lantern, including a recessed, softly luminous lens.
	b.arc(v(0, top + 0.276, 0), oc - 0.078, oc + 0.049, 0.601, 0, TAU, "plaster")
	b.cyl(v(0, top + 0.567, 0), oc, 0.122, "glow", false, 96)
	b.ring(v(0, top - 0.059, 0), oc - 0.013, 0.06, "chrome")
	b.ring(v(0, top - 0.117, 0), oc - 0.013, 0.019, "brass")
	_halo(b, v(0, top + 0.03, 0), oc - 0.231, 1.446, "chrome")
	for i in 12:
		var a = TAU * (i + 0.5) / 12
		b.downlight(v(5.52 * sin(a), ledge - 0.001, 5.52 * cos(a)), 0.076)
	for s in SIDES:
		for j in SIDES:
			b.box(v(s * 6.446, ledge - 0.013, j * 3.413), v(0.134, 0.027, 4.772), "chrome")
			b.box(v(s * 6.446, ledge - 0.042, j * 3.413), v(0.077, 0.036, 4.641), "glow")
			b.box(v(s * 2.756, ledge - 0.013, j * 6.331), v(3.412, 0.028, 0.128), "chrome")
			b.box(v(s * 2.756, ledge - 0.038, j * 6.331), v(3.29, 0.022, 0.081), "glow")
	b.light(v(0, 5.274, 0), Color(0.858, 0.917, 1), 2.691, 6.918)
	b.light(v(0, 3.695, 0), WARM, 1.078, 6.724)


func _frost(b, pos, width, height):
	var glazing = ShaderMaterial.new()
	glazing.shader = load("res://art/suites_glazing.gdshader")
	b.box(pos, v(width, height, 0.081), "chrome")
	b.quad(pos + v(0, 0, 0.047), width - 0.023, height - 0.022, glazing)
	b.box(pos + v(0, 0, 0.068), v(width - 0.021, height - 0.016, 0.033), "glass")
	var bays = maxi(1, roundi(width / 1.545))
	for i in bays + 1:
		var x = width * (float(i) / bays - 0.5)
		var joint = 0.01 if i > 0 and i < bays else 0.023
		b.box(pos + v(x, 0, 0.075), v(joint, height, 0.062), "chrome")
	b.box(pos + v(0, height / 2 - 0.017, 0.091), v(width, 0.032, 0.034), "glow")
	b.box(pos + v(0, -height / 2 + 0.026, 0.091), v(width, 0.053, 0.061), "chrome")
	if width > 1.65:
		for k in 3:
			b.box(pos + v(0, -0.29 * height + k * 0.043, 0.089), v(width - 0.02, 0.014, 0.005), "#DADFE1")


func _print(b, regional):
	# Silver map panels are inset flush between the floor cabinet and the
	# illuminated pelmet. The small trays remain usable below the charts.
	b.box(v(0, 2.061, -0.055), v(5.59, 4.122, 0.24), "stone")
	b.box(v(0, 2.021, 0.093), v(5.541, 2.294, 0.114), "chrome")
	b.box(v(0, 2.021, 0.157), v(5.493, 2.226, 0.022), "#bbbbba")
	_map(b, v(0, 2.018, 0.179), 4.292, 0.0, true, regional)
	for s in SIDES:
		b.box(v(s * 2.416, 2.015, 0.167), v(0.543, 2.175, 0.015), "#c4c5c2")
		for k in 10:
			var width = 0.192 + float((k * 7) % 6) * 0.034
			b.box(v(s * (2.581 - width / 2), 1.391 + k * 0.131, 0.184), v(width, 0.013, 0.012), "ivory")
	_cred(b, v(0, 0, 0.526), 5.544, 0, "#6c6962", "ivory")
	for j in 3:
		var x = 1.517 * (j - 1)
		b.block(v(x, 0.941, 0.593), v(0.504, 0.065, 0.326), "chrome", v(0.312, 0, 0))
		b.block(v(x, 0.979, 0.604), v(0.451, 0.018, 0.288), "#a9c1c8", v(0.312, 0, 0))
	var lamp = b.group(v(0, 3.741, 0.095))
	var face = lamp.group(Vector3.ZERO)
	face.rotation.x = HALF
	face.xf = lamp.xf * face.transform
	face.cyl(Vector3.ZERO, 0.202, 0.076, "chrome", false, 72)
	face.cyl(v(0, 0.052, 0), 0.173, 0.043, "glow", false, 72)
	lamp.ring(v(0, 0, 0.075), 0.157, 0.007, "brass", v(HALF, 0, 0))
	lamp._place(preload("res://art/suites_oam.obj"), "black", Basis.from_scale(Vector3.ONE * 0.195), v(0, 0, 0.082))
	b.box(v(0, 3.231, 0.152), v(5.577, 0.098, 0.192), "plaster")
	b.box(v(0, 3.173, 0.208), v(5.495, 0.018, 0.031), "glow")


# A fluted panel with two end lights. Its stone fins tie the internal bays
# to the rest of the room without suggesting another opening in the wall.
func _relief(b, x, z, width, bottom, height):
	var mid = bottom + height * 0.5
	var frame = b.group(v(x, mid, z))
	frame.box(v(0, 0, 0.047), v(width, height, 0.106), "stone")
	var count = maxi(5, roundi(width / 0.154))
	var pitch = (width - 0.24) / count
	for j in count:
		var t = (j + 0.5) / count - 0.5
		var depth = 0.043 + 0.147 * (1.0 - cos(t * TAU)) * 0.5
		frame.box(v(t * (width - 0.24), 0, 0.091 + depth * 0.5), v(pitch - 0.014, height - 0.072, depth), "ivory", 0, false, 0.011)
	for s in SIDES:
		var x1 = s * (width * 0.5 - 0.058)
		frame.box(v(x1, 0, 0.132), v(0.114, height, 0.156), "chrome")
		frame.box(v(x1, 0, 0.215), v(0.051, height * 0.841, 0.022), HONEY, 0, false, 0.011)
		frame.box(v(0, s * (height * 0.5 - 0.011), 0.152), v(width - 0.212, 0.031, 0.266), "stone")


func _atlas(b):
	b.textile("eddfcc")
	for item in b.fixtures:
		var lamp = item[0]
		if lamp is SpotLight3D:
			lamp.position.y = 3.935
			item[1] *= 0.38
		else:
			lamp.position.y = 3.32
			item[1] *= 0.818
	_lantern(b)
	_map_table(b)
	_rug(b, 0, 0.532, 8.253, 5.464, "carpet", "chrome")
	_lining(b, 0, -7.818, 15.194, 0.039, 4.111, "stone")
	for s in SIDES:
		var side = b.group(v(s * 7.726, 0, 0), -s * HALF)
		var z = -s * 3.318
		_print(side.group(v(z, 0, 0)), s == 1)
		side.spot(v(z, 3.959, 1.604), v(z, 1.862, 0.166), PEARL, 1.256, 3.733, 37)
		var desk = side.group(v(-z, 0, 0))
		_files(desk, v(0, 0, 0.406), 5.367, 0, 3)
		if s > 0:
			desk.art(v(0, 2.613, -0.172), 4.141, 1.541, 0, 3)
		_armillary(desk, v(0.511 * s, 1.221, 0.451), 0.253)
		_folio(desk, v(1.924 * s, 1.219, 0.439))
		_folio(desk, v(-1.423 * s, 1.22, 0.422), 2)
		desk.spot(v(0.461 * s, 3.816, 1.277), v(0.512 * s, 1.371, 0.476), WARM, 1.073, 3.62, 30)
		_lining(side, 0, 0.069, 0.937, 0.023, 4.136, "stone")
		side.box(v(0, 2.054, 0.187), v(0.121, 4.123, 0.086), "chrome")
		side.box(v(0, 2.181, 0.233), v(0.029, 2.817, 0.028), "glow")
		_lamp(b, v(s * 3.922, 0, -6.844), 1.753)
		_club(b, v(s * 3.742, 0, -5.426), -s * 0.824, "ivory")
		b.light(v(s * 3.854, 1.528, -6.761), AMBER, 1.182, 3.646)
		_lining(b, s * 4.693, -7.616, 4.422, 0.033, 4.067, "plaster")
		_relief(b, s * 4.768, -7.54, 3.674, 0.159, 3.818)
		b.box(v(s * 2.518, 2.068, -7.381), v(0.149, 4.132, 0.148), "chrome")
		b.box(v(s * 2.518, 2.181, -7.306), v(0.036, 2.682, 0.029), "glow")
		var console = b.group(v(s * 4.659, 0, 7.242), PI)
		_cred(console, Vector3.ZERO, 4.511, 0, "#696661", "ivory")
		_lining(console, 0, -0.427, 4.717, 0.046, 4.078, "stone")
		for j in SIDES:
			console.monitor(v(j * 1.057, 0.865, -0.104), -j * 0.101, 0 if j == s else 3)
			console.chair(v(j * 1.061, 0, 0.877), PI, "fabric")
			console.box(v(j * 2.114, 2.386, -0.317), v(0.041, 2.427, 0.039), "chrome")
		console.art(v(0, 2.241, -0.352), 3.432, 1.191, 0, 0 if s < 0 else 5)
		b.spot(v(s * 1.223, 3.954, -6.024), v(s * 0.682, 2.027, -7.388), WARM, 1.208, 4.129, 31)
		b.light(v(s * 1.476, 1.621, 0.317), ICE, 1.41, 4.189)
		for j in SIDES:
			var angle = atan2(float(s), float(j))
			var corner = v(s * 6.882, 2.061, j * 6.963)
			b.arc(corner, 0.831, 1.018, 4.122, angle - PI * 0.25, angle + PI * 0.25, "stone", true)
	# An ivory lounge, a dark glazed screen and a low pile rug frame the far wall.
	b.box(v(0, 2.119, -7.509), v(4.514, 2.447, 0.225), "chrome", 0, false, 0.054)
	b.box(v(0, 2.119, -7.371), v(4.351, 2.318, 0.091), "ink")
	b.box(v(0, 2.119, -7.299), v(4.209, 2.209, 0.088), "plaster")
	b.logo(v(0, 2.177, -7.264), 1.167)
	_cred(b, v(0, 0, -7.098), 4.72, 0, "#6c6864", "ivory")
	_rug(b, 0, -5.219, 9.195, 3.587, "carpet", "chrome")
	b.sofa(v(0, 0, -6.071), 3.69, 0, "linen_eddfcc")
	_low_table(b, v(-1.349, 0, -4.401), 0.635, "tile")
	_low_table(b, v(1.349, 0, -4.401), 0.635, "tile")
	_folio(b, v(-1.36, 0.445, -4.393))
	_cup(b, v(1.322, 0.445, -4.427))


func _kitchen(b):
	# Galley origin is at the wall. Set cabinetry into the side of the living area.
	_lining(b, 0, 0, 7.04, 0.04, 4.24, "stone")
	b.box(v(0, 1.47, 0.16), v(4.4, 1.16, 0.08), "ivory")
	_cred(b, v(0, 0, 0.49), 4.39, 0, "ivory", "veneer")
	for i in 6:
		var x = (i - 2.5) * 0.734
		b.box(v(x, 2.47, 0.335), v(0.723, 1.1, 0.404), "ivory")
		b.box(v(x, 1.988, 0.544), v(0.43, 0.015, 0.024), "brass")
	b.box(v(0, 1.908, 0.406), v(4.29, 0.019, 0.045), "glow")
	b.box(v(0, 1.901, 0.54), v(4.402, 0.047, 0.1), "veneer")
	b.box(v(0, 3.127, 0.449), v(6.863, 0.097, 0.654), "veneer", 0, false, 0.039)
	for s in SIDES:
		var x = 2.824 * s
		b.box(v(x, 1.537, 0.476), v(1.218, 3.016, 0.633), "walnut", 0, true)
		if s == 1:
			b.box(v(x, 1.469, 0.814), v(1.156, 2.85, 0.048), "chrome")
			b.box(v(x, 1.469, 0.844), v(0.016, 2.82, 0.018), "ink")
			b.box(v(x, 0.773, 0.844), v(1.161, 0.021, 0.024), "ink")
			for q in SIDES:
				b.box(v(x + q * 0.089, 1.66, 0.879), v(0.025, 1.12, 0.047), "chrome")
		else:
			for j in 2:
				var y = 1.152 + j * 0.857
				b.box(v(x, y, 0.812), v(1.03, 0.792, 0.062), "black")
				b.box(v(x, y - 0.067, 0.847), v(0.848, 0.472, 0.032), "ink")
				b.box(v(x, y + 0.204, 0.903), v(0.872, 0.043, 0.061), "chrome")
				for q in SIDES:
					b.beam(v(x + q * 0.367, y + 0.305, 0.846), v(x + q * 0.367, y + 0.305, 0.888), 0.046, "chrome")
				b.box(v(x, y + 0.303, 0.85), v(0.125, 0.017, 0.014), "cyan")
	b.box(v(-0.96, 0.87, 0.511), v(1.248, 0.023, 0.554), "black")
	for s in SIDES:
		for q in SIDES:
			b.ring(v(-0.96 + q * 0.282, 0.885, 0.511 + s * 0.126), 0.099, 0.004, "chrome")
	b.box(v(0.94, 0.867, 0.549), v(0.905, 0.026, 0.43), "chrome")
	b.box(v(0.94, 0.881, 0.549), v(0.849, 0.009, 0.377), "ink")
	b.beam(v(0.94, 0.871, 0.279), v(0.94, 1.237, 0.279), 0.029, "chrome")
	b.beam(v(0.94, 1.237, 0.279), v(0.94, 1.237, 0.512), 0.024, "chrome")
	b.beam(v(0.94, 1.237, 0.512), v(0.94, 1.17, 0.512), 0.026, "chrome")
	# Breakfast island, waterfall ends, porcelain and a shallow hammered fruit bowl.
	_lining(b, 0, 3.1, 3.943, 0.1, 0.74, "ivory")
	b.box(v(0, 0.782, 2.995), v(4.047, 0.088, 1.066), "veneer", 0, false, 0.028)
	b.box(v(0, 0.423, 2.793), v(3.972, 0.819, 0.641), "walnut", 0, true)
	b.box(v(0, 0.857, 2.991), v(4.213, 0.091, 1.173), "ivory", 0, true, 0.031)
	for s in SIDES:
		b.box(v(s * 2.062, 0.416, 2.991), v(0.086, 0.84, 1.161), "ivory", 0, true)
		_cup(b, v(s * 1.11, 0.906, 3.299))
	for i in 3:
		var x = (i - 1) * 1.12
		_stool(b, v(x, 0, 4.03))
		_pendant(b, v(x, b.h, 3.03), 1.86)
	b.cyl(v(-0.17, 0.96, 2.786), 0.132, 0.112, "brass", false, 32, 0.278)
	for i in 8:
		var angle = TAU * i / 8
		b.ball(v(-0.17 + sin(angle) * 0.151, 1.045, 2.786 + cos(angle) * 0.151), v(0.134, 0.163, 0.124), "#ECA44D" if i % 3 else "#9DAC62")
	b.light(v(0, 1.725, 0.634), AMBER, 0.657, 2.471)


func _linen_point(u, t, rise, start_z, end_z, quilt):
	# Fold a cut of cloth over the mattress and ease the fullness into each corner.
	var x = u * (1.534 + rise)
	var z = lerpf(start_z, end_z, t)
	var extra_x = maxf(0, absf(x) - 1.021)
	var extra_z = maxf(0, z - 2.697)
	var fold = Vector2(extra_x, extra_z)
	var distance = fold.length()
	var rad = 0.156 + rise
	var angle = minf(HALF, distance / rad)
	var roll = rad * sin(angle)
	var height = 0.727 + rise - rad * (1.0 - cos(angle)) - maxf(0, distance - HALF * rad)
	var curl = 0.013 * (sin(x * 7.7 + z) + sin(7.36 * z + x)) * (0.245 + 0.755 * absf(u))
	var crease = 0.009 * sin(x * 19.6 + z * 3.47) + 0.005 * cos(21.17 * z + x * 2.06)
	var fall = smoothstep(0.09, 0.433, distance)
	var outward = fold.normalized()
	x += signf(x) * (outward.x * roll - extra_x + fall * 0.017 * sin(14.2 * z + u * 3.3))
	z += outward.y * roll - extra_z + 0.013 * fall * sin(x * 17.3)
	height += curl + fall * crease
	if quilt:
		height += (0.007 + 0.009 * sin(t * PI)) * sin((x + 0.004 * cos(z)) * 62.28)
	else:
		height += (0.019 * cos(16.7 * x + z * 1.32) + 0.014 * sin(7.193 * x - z * 6.861)) * (1.0 - t)
	return v(x, height, z)


func _linen(b, rise, start_z, end_z, finish, quilt = false):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n = 90
	var m = 21 if quilt else 42
	var rows = []
	for i in m + 1:
		var row = []
		for j in n + 1:
			row.append(_linen_point(2.0 * j / n - 1.0, float(i) / m, rise, start_z, end_z, quilt))
		rows.append(row)
	for i in m:
		for j in n:
			for k in [0, 1, 2, 1, 3, 2]:
				var a = j + k % 2
				var d = i + (k >> 1)
				var side = rows[d][mini(a + 1, n)] - rows[d][maxi(a - 1, 0)]
				var along = rows[mini(d + 1, m)][a] - rows[maxi(d - 1, 0)][a]
				st.set_normal(along.cross(side).normalized())
				st.set_uv(Vector2(a * 3.0 / n, d * (end_z - start_z) / m))
				st.add_vertex(rows[d][a])
	st.index()
	var cloth = b.mat(finish).duplicate()
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.roughness = 0.97
	if quilt:cloth.albedo_color = Color("928171")
	b._place(st.commit(), cloth, Basis.IDENTITY, Vector3.ZERO)
	for i in [0, m]:
		for j in n:
			b.beam(rows[i][j], rows[i][j + 1], 0.009, "ivory" if not quilt else "#b99572")


func _bed(b, x):
	var c = b.group(v(x, 0, -7.695))
	_rug(c, 0, 2.473, 6.182, 4.283, "carpet", "ivory")
	_lining(c, 0, 0, 7.267, 0.044, 4.218, "stone")
	# Headboard, upholstered panels, piping and a continuous backlit reveal.
	c.box(v(0, 1.497, 0.127), v(5.564, 2.907, 0.17), "bronze", 0, false, 0.078)
	c.box(v(0, 1.448, 0.207), v(5.504, 2.736, 0.139), "ivory", 0, false, 0.064)
	c.box(v(0, 2.979, 0.148), v(5.297, 0.046, 0.094), HONEY)
	c.box(v(0, 1.186, 0.317), v(3.493, 1.894, 0.149), "bronze", 0, false, 0.067)
	for i in 8:
		c.cushion(v((i - 3.5) * 0.43, 1.214, 0.389), v(0.442, 1.828, 0.156), "#af9e8d")
	c.box(v(0, 2.158, 0.318), v(3.429, 0.028, 0.152), "brass")
	c.shade(v(0, 0.018, 1.618), 2.756, 3.105)
	c.box(v(0, 0.144, 1.649), v(2.059, 0.218, 2.113), "veneer", 0, true, 0.089)
	c.box(v(0, 0.239, 1.649), v(2.033, 0.019, 2.065), HONEY)
	c.cushion(v(0, 0.318, 1.654), v(2.172, 0.246, 2.224), "leather")
	c.box(v(0, 0.504, 1.651), v(2.205, 0.277, 2.239), "white", 0, true, 0.134)
	c.cushion(v(0, 0.609, 1.629), v(2.207, 0.132, 2.233), "ivory")
	_linen(c, 0.0, 1.134, 3.138, "white")
	_linen(c, 0.046, 2.122, 2.745, "fabric", true)
	c.cushion(v(0, 0.747, 1.335), v(2.357, 0.143, 0.381), "ivory")
	for s in SIDES:
		# Three sizes of pillow, leaning at different angles against the bolsters.
		c.cushion(v(s * 0.566, 0.914, 0.758), v(1.067, 0.269, 0.736), "white", v(0.959, s * 0.087, s * 0.046))
		c.cushion(v(s * 0.537, 0.899, 1.021), v(0.987, 0.299, 0.667), "ivory", v(0.611, s * 0.06, s * -0.052))
		c.cushion(v(s * 0.371, 0.974, 1.223), v(0.524, 0.179, 0.462), "#9e8873", v(1.16, s * 0.213, s * 0.081))
		var nx = s * 2.15
		c.box(v(nx, 0.316, 0.711), v(0.986, 0.458, 0.743), "bronze", 0, true, 0.04)
		for k in 2:
			c.box(v(nx, 0.211 + k * 0.214, 1.09), v(0.962, 0.2, 0.031), "ivory", 0, false, 0.014)
			c.box(v(nx, 0.228 + k * 0.214, 1.127), v(0.291, 0.019, 0.047), "brass")
		c.box(v(nx, 0.574, 0.711), v(1.037, 0.064, 0.783), "veneer", 0, false, 0.028)
		_lamp(c, v(nx, 0.607, 0.677), 0.968)
		c.light(v(nx, 1.174, 0.816), AMBER, 0.886, 2.732)
		c.spot(v(nx, 3.483, 0.631), v(nx * 0.677, 2.111, 0.121), AMBER, 0.842, 3.256, 41)
		c.box(v(2.807 * s, 1.608, 0.186), v(0.052, 2.702, 0.077), HONEY)
		c.box(v(2.88 * s, 1.661, 0.172), v(0.099, 3.191, 0.139), "veneer")
	# Upholstered bench at the foot, kept off the approach from the wardrobe.
	c.box(v(0, 0.232, 3.687), v(1.654, 0.332, 0.476), "bronze", 0, true, 0.061)
	c.cushion(v(0, 0.421, 3.687), v(1.757, 0.178, 0.584), "leather")
	c.seat(v(0, 0, 3.707), 0)
	_canopy(c, 0, 2.913, 7.662, 4.861, 4.025, FOG)
	c.light(v(0, 2.896, 2.213), AMBER, 0.89, 4.778)
	for s in SIDES:
		c.box(v(s * 3.161, 4.012, 2.813), v(0.039, 0.026, 3.242), HONEY)


func _apartment(b):
	# Shared living and dining salon in front of a private sleeping gallery.
	_cove(b, 0, 3.007, b.w, 9.986, 0.332, 0.259)
	_cove(b, 0, -4.993, b.w, 6.014, 0.331, 0.282)
	b.box(v(0, 4.185, -1.986), v(b.w, 0.831, 0.243), "stone")
	var division_z = -1.986
	b.box(v(-2.507, 2.27, division_z), v(10.633, 4.54, 0.223), "stone", 0, true)
	b.box(v(2.805, 2.216, division_z), v(0.208, 4.418, 0.419), "veneer")
	b.box(v(2.91, 2.243, division_z), v(0.022, 4.399, 0.385), "brass")
	_lining(b, -0.345, -1.867, 5.611, 0.026, 4.232, "stone")
	b.box(v(-0.345, 2.159, -1.704), v(4.437, 3.527, 0.211), "ivory")
	_screen(b, v(-0.345, 2.143, -1.58), 3.631, 2.042, 3)
	_cred(b, v(-0.345, 0, -1.254), 5.202, 0, "ivory", "veneer")
	_lamp(b, v(1.807, 0.864, -1.2), 0.806)
	_folio(b, v(-2.471, 0.862, -1.231), 3)
	b.box(v(-0.345, 0.931, -1.216), v(1.715, 0.131, 0.161), "ink", 0, false, 0.048)
	b.art(v(-5.627, 2.414, -1.873), 3.531, 1.451, 0, 0)
	_kitchen(b.group(v(-7.693, 0, 3.453), HALF))
	_rug(b, 0.531, 2.609, 5.767, 5.81)
	b.sofa(v(0.369, 0, 4.486), 4.265, PI, "ivory")
	b.sofa(v(2.866, 0, 2.228), 3.041, -HALF, "fabric")
	_lamp(b, v(2.99, 0, 4.435), 1.938)
	b.plant(v(-2.488, 0, 0.17), 2.153)
	_low_table(b, v(0.211, 0, 2.513), 0.848, "walnut")
	_folio(b, v(-0.104, 0.445, 2.349), 2)
	_cup(b, v(0.509, 0.446, 2.771))
	b.flowers(v(0.659, 0.45, 2.221))
	_coffer(b, 0.445, 2.048, 6.68, 6.64, b.h - 0.191)
	_halo(b, v(0.441, b.h - 0.287, 2.193), 1.42, 0.898)
	b.light(v(0.481, 2.927, 2.384), WARM, 1.316, 6.06)
	b.light(v(-5.209, 3.047, 3.352), WARM, 1.066, 5.621)
	# Writing nook along the outer wall.
	var study = b.group(v(7.682, 0, 2.5), -HALF)
	for s in SIDES:
		study.books(v(s * 2.929, 0, 0.381), 2.226, 2.939)
	study.desk(v(0, 0, 0.742), 3.332, 0.93, 0, "oak")
	study.monitor(v(-0.526, 0.76, 0.633), 0.162, 3)
	study.lamp(v(1.264, 0.76, 0.595))
	study.chair(v(0, 0, 1.731), PI)
	_paper(study, v(0.371, 0.763, 0.935))
	study.spot(v(0, 4.397, 1.725), v(0, 2.267, 0.267), WARM, 2.063, 4.313, 38)
	b.plant(v(6.734, 0, 6.793), 2.28)
	_bed(b, -2.86)
	b.art(v(-7.896, 2.384, -4.853), 3.352, 1.461, HALF, 2)
	b.spot(v(-6.21, 4.018, -4.963), v(-7.719, 2.218, -4.872), AMBER, 1.352, 4.132, 32)
	var bedwall = b.group(v(-2.844, 0, -2.145), PI)
	_screen(bedwall, v(0, 2.053, -0.044), 2.779, 1.55, 1)
	# Dressing and wash areas. A stone pier separates the vanity from the bed.
	b.box(v(1.905, 2.122, -5.89), v(0.151, 4.22, 3.901), "stone", 0, true)
	b.box(v(1.898, 2.115, -3.935), v(0.17, 4.191, 0.043), "brass")
	_frost(b.group(v(2.019, 0, -5.856), HALF), v(0, 2.044, 0.06), 3.267, 3.426)
	var vanity = b.group(v(4.23, 0, -7.784))
	_lining(vanity, 0, 0, 4.056, 0.075, 4.151, "stone")
	_cred(vanity, v(0, 0, 0.49), 3.951, 0, "ivory", "ivory")
	for s in SIDES:
		var x = s * 0.922
		vanity.beam(v(x, 2.15, 0.144), v(x, 2.15, 0.192), 0.79, "chrome")
		vanity.ring(v(x, 2.15, 0.209), 0.787, 0.026, "glow", v(HALF, 0, 0))
		vanity.cyl(v(x, 0.944, 0.553), 0.189, 0.168, "plaster", false, 36, 0.291)
		vanity.cyl(v(x, 1.03, 0.553), 0.255, 0.007, "ivory")
		vanity.beam(v(x, 0.889, 0.301), v(x, 1.169, 0.301), 0.021, "brass")
		vanity.beam(v(x, 1.169, 0.301), v(x, 1.169, 0.452), 0.021, "brass")
	var wardrobe = b.group(v(7.691, 0, -5.46), -HALF)
	wardrobe.box(v(0, 1.685, 0.336), v(4.297, 3.344, 0.636), "bronze", 0, true)
	for i in 6:
		var x = (i - 2.5) * 0.703
		wardrobe.box(v(x, 1.719, 0.673), v(0.694, 3.198, 0.038), "ivory")
		wardrobe.box(v(x + 0.249 * (1 if i % 2 == 0 else -1), 1.467, 0.731), v(0.024, 0.619, 0.045), "brass")
	wardrobe.box(v(0, 3.382, 0.354), v(4.34, 0.087, 0.764), "veneer")
	wardrobe.box(v(0, 3.439, 0.62), v(4.206, 0.048, 0.088), HONEY)
	b.light(v(4.042, 3.016, -5.904), WARM, 1.177, 5.45)
	for j in 4:
		b.downlight(v(4.186, b.h, 5.74 - j * 2.25))
		b.downlight(v(-5.534, b.h, 6.303 - j * 2.099))


# The departments have their own front of house, glazed internal street,
# service counters and lockable director's rooms. All walls are two-sided.
const AMBER = Color(1.0, 0.827, 0.626)
const HONEY = "!ffdfa2"
const FOG = "#d1cdbe"
const SUEDE = "#82766e"



# The glass is a single sheet. Clear and satin zones share a plane so the
# viewing order remains stable as the visitor passes the door.
static var glass_finish: ShaderMaterial


func _wall(b, x, z, width, yaw = 0.0, finish = "stone", glass = false):
	if width < 0.002: return
	var g = b.group(v(x, 0, z), yaw)
	g.collider(v(0, 2.3, 0), v(width, 4.6, 0.196))
	if glass and width > 0.395:
		g.box(v(0, 0.374, 0), v(width, 0.748, 0.194), finish)
		g.box(v(0, 3.9365, 0), v(width, 1.327, 0.194), finish)
		if glass_finish == null:
			glass_finish = ShaderMaterial.new()
			glass_finish.shader = preload("res://rooms/suites_glass.gdshader")
		g.quad(v(0, 2.012, 0), width - 0.024, 2.521, glass_finish)
		for y in [0.746, 3.276]:
			g.box(v(0, y, 0), v(width, 0.064, 0.204), "chrome")
		var panes = ceili(width / 1.806)
		for j in panes + 1:
			g.box(v((width - 0.042) * (float(j) / panes - 0.5), 2.012, 0), v(0.043, 2.524, 0.192), "chrome")
	else:
		g.box(v(0, 2.3, 0), v(width, 4.6, 0.194), finish)
		var n = maxi(1, roundi(width / 1.597))
		for j in range(1, n):
			g.box(v(width * (float(j) / n - 0.5), 2.22, 0), v(0.007, 4.09, 0.197), "bronze")
	g.box(v(0, 0.077, 0), v(width, 0.154, 0.218), "bronze")
	g.box(v(0, 0.163, 0), v(width, 0.018, 0.226), "chrome")
	return g


func _portal(b, x, z, width, height, title = "", yaw = 0.0, closed = false):
	var g = b.group(v(x, 0, z), yaw)
	g.box(v(0, (height + 4.6) / 2, 0), v(width, 4.6 - height, 0.194), "stone")
	if closed:
		for s in SIDES:
			g.box(v(s * (width / 2 + 0.057), height / 2, 0), v(0.114, height, 0.304), "chrome")
			g.box(v(s * (width / 2 + 0.131), height / 2, 0), v(0.034, height, 0.301), "glow")
		g.box(v(0, height + 0.045, 0), v(width + 0.296, 0.09, 0.304), "chrome")
	else:
		_frame(g, width / 2 - 0.009, height - 0.009, 0.184, 0.323)
	if title:
		var max_w = width + 0.228
		var y = (height + (0.099 if closed else 0.339) + 3.955) / 2
		_line_sign(g, title, max_w, y, 0.098, 0.142)
	return g


func _pier(b, x, z):
	# A single cap finishes the corner of every intersecting partition.
	b.box(v(x, 2.3, z), v(0.269, 4.6, 0.269), "stone", 0, false, 0.032)
	b.box(v(x, 0.077, z), v(0.275, 0.154, 0.275), "bronze", 0, false, 0.03)
	b.box(v(x, 0.163, z), v(0.278, 0.018, 0.278), "chrome", 0, false, 0.007)


# Door mode 0 is a permanently open arch, 1 has manual leaves, 2 adds a lock.
# Each sliding leaf retracts into a solid wall pocket clear of the glazing.
func _bay(b, p, yaw, length, title, mode = 1, width = 2.16, glass = true, height = 2.968):
	# One continuous return, even around the privacy doors. The handles
	# disappear into the deep reveal when open and the reader sits beside it.
	var g = b.group(p, yaw)
	var spring = minf(0.423, width * 0.182)
	g.box(v(0, (height + 4.6) / 2, 0), v(width, 4.6 - height, 0.194), "stone")
	# Overlap both cheeks and soffit slightly so the chrome liner is
	# never coplanar with stone, the baseboard or the header.
	_frame(g, width / 2 - 0.009, height - 0.009, spring, 0.487)
	var cap_y = (height + 0.336 + 3.996) / 2
	_line_sign(g, title, width + 0.232, cap_y, 0.098, 0.136)
	var side_length = (length - width) / 2
	var recess = width * 0.535 + 0.055 if mode > 0 else 0.363
	for s in SIDES:
		var pad = minf(side_length, recess)
		if side_length - pad < 0.404 or not glass: pad = side_length
		var reach = (width + pad) / 2
		_wall(g, s * reach, 0, pad)
		if pad < side_length:
			var opening = side_length - pad
			_wall(g, s * (width / 2 + pad + opening / 2), 0, opening, 0, "stone", true)
	if mode:
		var doors = b.get_meta("doors", [])
		# Shared rooms start with their panels parked. The closer only
		# engages once someone actually uses the doorway.
		var shared = mode == 1 or title in ["Media studio", "Production", "Grants", "Payroll", "Budget review"]
		doors.append([p, yaw, width, height, title, mode == 2, shared])
		b.set_meta("doors", doors)
	g.box(v(0, 0.006, 0), v(width, 0.01, 0.142), "chrome")
	return g


func _canopy(b, x, z, width, depth, bottom = 4.121, m = "plaster"):
	# Radius corners are modelled as a continuous perimeter in plan.
	var g = b.group(v(x, bottom, z))
	# The upturned light cove hides a narrower carrier up to the slab.
	var suspension = b.h - bottom - 0.382
	if suspension > 0 and bottom > 3.81:
		g.box(v(0, 0.381 + suspension / 2, 0), v(width - 1.117, suspension + 0.01, depth - 1.117), "plaster")
	var r = minf(0.927, minf(width, depth) * 0.39)
	var dx = width / 2 - r
	var dz = depth / 2 - r
	for course in [[0.0, 0.081, 0.163, m], [-0.043, 0.181, 0.036, "chrome"],
			[-0.108, 0.267, 0.134, "veneer"], [-0.131, 0.364, 0.063, HONEY]]:
		var radius = r + course[0]
		var ht = course[2]
		var y = course[1]
		var finish = course[3]
		g.box(v(0, y, 0), v(dx * 2, ht, dz * 2 + radius * 2), finish)
		for s in SIDES:
			g.box(v(s * (dx + radius / 2), y, 0), v(radius, ht, 2 * dz), finish)
			for t in SIDES:
				var a = atan2(s, t)
				g.arc(v(dx * s, y, dz * t), 0.0005, radius, ht, a - PI / 4, a + PI / 4, finish)
	for s in SIDES:
		g.box(v(0, -0.006, s * (depth / 2 - 0.095)), v(dx * 2, 0.012, 0.022), "brass")
		g.box(v(s * (width / 2 - 0.095), -0.006, 0), v(0.022, 0.012, dz * 2), "brass")
		for t in SIDES:
			var a = atan2(s, t)
			g.arc(v(dx * s, -0.006, dz * t), r - 0.106, r - 0.084, 0.012, a - PI / 4, a + PI / 4, "brass")
	return g


func _service_counter(b, x, z, width, places):
	# Shallow bow with a lowered desk on the staff side and a raised writing lip.
	var c = b.group(v(x, 0, z))
	var r = width * 1.36
	var a = asin(width / (2 * r))
	c.shade(Vector3.ZERO, width, 1.289)
	for entry in [[0.081, 0.161, -0.107, 0.266, "bronze"],
			[0.146, 0.042, -0.087, 0.292, HONEY],
			[0.571, 0.803, -0.025, 0.296, "ivory"],
			[0.928, 0.112, -0.014, 0.316, "veneer"],
			[0.996, 0.024, 0.066, 0.378, "chrome"],
			[1.045, 0.077, 0.09, 0.408, "plaster"]]:
		c.arc(v(0, entry[0], -r + 0.353), r - entry[3], r + entry[2], entry[1], -a, a, entry[4], entry[0] == 0.571)
	c.arc(v(0, 0.747, -r + 0.353), r - 0.995, r - 0.245, 0.069, -a, a, "ivory", true)
	for s in SIDES:
		var end = c.group(v(r * sin(s * a), 0, r * (cos(a) - 1) + 0.353), s * a)
		end.box(v(-s * 0.087, 0.41, -0.528), v(0.162, 0.787, 1.032), "stone", 0, true, 0.058)
		end.box(v(-s * 0.087, 0.827, -0.613), v(0.178, 0.048, 0.921), "chrome")
		end.box(v(-s * 0.101, 0.518, -0.119), v(0.204, 0.942, 0.211), "veneer", 0, false, 0.036)
		for j in 3:
			end.box(v(-s * (0.186 + j * 0.081), 0.494, -0.011), v(0.018, 0.736, 0.043), "chrome")

	for j in places:
		var t = (float(j) - (places - 1) * 0.5) * a * 1.82 / places
		var staff = c.group(v(r * sin(t), 0, r * (cos(t) - 1) + 0.353), t)
		staff.monitor(v(-0.142, 0.781, -0.484), PI, j + 1)
		staff.chair(v(-0.092, 0, -1.419), 0, "ivory")
		_paper(staff, v(0.378, 0.782, -0.702), PI + 0.076)
		_paper(staff, v(0.008, 1.084, -0.154), -0.042, "leather")
	return c


func _files(b, pos, width, yaw = 0.0, drawers = 5):
	var g = b.group(pos, yaw)
	var n = maxi(1, roundi(width / 0.747))
	var step = width / n
	var h = 0.173 + drawers * 0.316
	g.box(v(0, h / 2, 0), v(width, h, 0.537), "bronze", 0, true)
	g.box(v(0, h + 0.048, 0), v(width + 0.05, 0.096, 0.658), "veneer", 0, false, 0.017)
	for i in n:
		var x = (i - (n - 1) / 2.0) * step
		for j in drawers:
			var y = 0.287 + j * 0.316
			g.box(v(x, y, 0.286), v(step - 0.013, 0.305, 0.049), "ivory")
			g.box(v(x, y + 0.081, 0.339), v(0.235, 0.024, 0.066), "chrome")
			g.box(v(x, y - 0.036, 0.313), v(0.129, 0.055, 0.011), "bronze")
			g.box(v(x, y - 0.036, 0.32), v(0.115, 0.042, 0.006), "white")


func _officer(b, x, z, yaw, signing = false):
	var g = b.group(v(x, 0, z), yaw)
	g.desk(Vector3.ZERO, 2.014, 0.983, PI, "ivory")
	g.box(v(0, 0.511, 0.375), v(1.818, 0.384, 0.081), "veneer")
	g.box(v(0, 0.515, 0.418), v(1.705, 0.292, 0.021), "stone")
	g.monitor(v(-0.473, 0.76, 0.143), PI + 0.127, 1 if signing else 3)
	g.chair(v(-0.116, 0, -0.986), 0, "leather")
	g.chair(v(0.549, 0, 1.077), PI + 0.206)
	_paper(g, v(0.223, 0.761, -0.198), PI + 0.084)
	_folio(g, v(-0.817, 0.764, -0.127), 1)
	if signing:
		# Angled signature pad with a docked metal stylus and inlaid writing line.
		var t = g.group(v(0.526, 0.814, 0.276))
		t.rotation.x = 0.216
		t.xf = g.xf * t.transform
		t.box(Vector3.ZERO, v(0.386, 0.04, 0.249), "bronze", 0, false, 0.017)
		t.box(v(0, 0.024, 0), v(0.368, 0.014, 0.226), "ink")
		t.box(v(0, 0.032, 0), v(0.335, 0.004, 0.195), "#b9c5c4")
		t.box(v(0, 0.035, 0.052), v(0.297, 0.002, 0.004), "#586461")
		t.beam(v(0.205, 0.024, 0.083), v(0.205, 0.024, -0.088), 0.009, "chrome")
		var inscription = _face_on(t, v(0, 0.035, -0.061))
		inscription.label(Vector3.ZERO, "SIGNATURE", 0.014, "ink")
		t.root.terminals.append([t.xf.translated_local(v(0, 0.036, 0)).rotated_local(Vector3.RIGHT, -HALF), 1, "desk",Vector2(0.335,0.195)])
	else:
		_cup(g, v(0.879, 0.764, -0.17))
		_paper(g, v(0.641, 0.763, 0.257))


func _director(b, z, width, depth, finance):
	var g = b.group(v(0, 0, z))
	var back = -depth / 2
	_cove(g, 0, 0, width, depth, 0.246, 0.382)
	_cred(g, v(0, 0, back + 0.464), width * 0.61, 0, "ivory", "veneer")
	_lamp(g, v(-2.007, 0.861, back + 0.504), 0.855)
	_folio(g, v(1.75, 0.865, back + 0.551), 2)
	_canopy(g, 0, 0.315, width * 0.547, 4.671)
	for s in SIDES:
		g.box(v(2.282 * s, 2.214, back + 0.089), v(0.173, 4.093, 0.178), "veneer")
		g.box(v(2.197 * s, 2.167, back + 0.164), v(0.022, 3.126, 0.053), "brass")
		_double_spot(g, s * 0.969, back + 1.319, 4.107, v(s * 1.932, 1.008, back + 0.375), 1.675)
	_rug(g, 0, 0.093, 5.661, 4.614)
	_officer(g, 0, -0.355, 0, finance)
	g.chair(v(-0.676, 0, 0.773), PI - 0.197, "fabric")
	if finance:
		_files(g, v(-width / 2 + 0.694, 0, 0.103), 3.931, HALF, 4)
		g.sofa(v(width / 2 - 0.798, 0, 0), 3.279, -HALF)
	else:
		g.books(v(-width / 2 + 0.409, 0, 0), 3.345, 2.751, HALF)
		_screen(g.group(v(width / 2 - 0.307, 0, 0), -HALF), v(0, 2.166, -0.203), 3.713, 2.099, 1)
	g.light(v(0, 3.533, 0.411), AMBER, 1.261, 6.051)


# The communications wing retains its straight editorial corridor and desk,
# now with a third pair of bays and two public-facing rooms in the lobby.
func _newsroom_shell(b):
	var labels = [["Marketing", "Public relations"], ["Editorial", "Partnerships"],
			["Media studio", "Production"]]
	var edges = [7.9, 2.2, -3.45, -9.1]
	var span = 2.17
	var annex = 8.74
	var half = 4.58
	var radius = b.w / 2
	var x = (radius + span) / 2
	_strip(b, 0, edges[-1] + 0.102, b.d / 2 - 0.031)
	_cove(b, 0, -0.6, span * 2, 17.0, 0.175, 0.351)
	_cove(b, 0, 11.7, annex * 2, 7.6, 0.164, 0.319)
	_bay(b, v(0, 0, edges[-1]), 0, half * 2, "Communications director", 2, 2.369, false)
	_director(b, -12.3, half * 2, 6.4, false)
	for s in SIDES:
		var label_index = 0 if s < 0 else 1
		var angle = -s * HALF
		# Each pair shares a centreline. The return at the desk has no isolated
		# rear slat visible from the corridor, even viewed at a grazing angle.
		for j in range(3):
			var l = edges[j] - edges[j + 1]
			var z = (edges[j] + edges[j + 1]) / 2
			var mode = 0 if j == 0 and s < 0 else (2 if j == 2 else 1)
			var gate = 2.476 if mode == 0 else 2.189
			_bay(b, v(span * s, 0, z), angle, l, labels[j][label_index], mode, gate, true)
			if j == 0 and s < 0:
				# Stop the sightline at the interview suite. Marketing stays visible
				# from reception, but the interview artwork has solid backing.
				_wall(b, (span + annex) / -2, edges[j], annex - span, 0, "stone", true)
				_wall(b, -(radius + annex) / 2, edges[j], radius - annex)
			else:
				_wall(b, s * x, edges[j], radius - span)
			_pier(b, span * s, edges[j])
			_cove(b, x * s, z, radius - span, l, 0.179, 0.307)
			b.light(v(7.829 * s, 3.376, z), WARM, 1.37 if j != 2 else 0.94, 6.095)
			if s < 0:
				# Paired recessed spots graze each name in lieu of blade signs.
				for t in SIDES:
					b.spot(v(t * 1.047, 4.305, z), v(t * 2.054, 3.556, z), WARM, 0.79, 2.96, 37)
					for dz in [-0.74, 0.74]:
						b.downlight(v(t * 1.059, 4.599, z + dz), 0.078)
				b.light(v(0, 3.173, z), WARM, 0.952, 4.857)
		_pier(b, span * s, edges[-1])
		_wall(b, half * s, -12.3, 6.4, HALF)
		_pier(b, half * s, edges[-1])
		_pier(b, annex * s, 7.9)
		_bay(b, v(annex * s, 0, 11.7), angle, 7.6, "Interview room" if s < 0 else "Print room", 2 if s < 0 else 1)
		_cove(b, s * 10.87, 11.7, radius - annex, 7.6, 0.188, 0.263)
		b.light(v(10.871 * s, 3.131, 11.652), WARM, 1.312, 5.763)
		var back_x = (radius + half) / 2
		_bay(b, v(s * back_x, 0, edges[-1]), 0, radius - half, "Green room" if s < 0 else "Screening", 1, 2.12, false)
		_cove(b, s * back_x, -12.3, radius - half, 6.4, 0.209, 0.295)
		b.light(v(back_x * s, 3.176, -12.419), PEARL, 1.123, 5.657)
	# Continuous central light well with machined end returns.
	b.box(v(0, 4.476, -0.6), v(0.42, 0.243, 15.4), "plaster", 0, false, 0.073)
	b.box(v(0, 4.342, -0.6), v(0.271, 0.029, 15.16), "chrome", 0, false, 0.014)
	b.box(v(0, 4.319, -0.6), v(0.196, 0.026, 15.059), "glow", 0, false, 0.012)
	b.box(v(0, 4.371, 7.9), v(4.414, 0.452, 0.159), "stone")
	for s in SIDES:
		b.box(v(0, 4.142, 7.9 + s * 0.02), v(4.354, 0.031, 0.039), "chrome")


func _intake(b, x, z, name_text, width, seats):
	_service_counter(b, x, z, width, seats)
	var back = b.group(v(x, 0, z - 2.702))
	_cred(back, v(0, 0, 0.473), width + 0.285, 0, "ivory", "veneer")
	_folio(back, v(width * 0.313, 0.863, 0.488), 2)
	_lamp(back, v(-width * 0.357, 0.861, 0.47), 0.752)
	back.box(v(0, 2.077, 0.174), v(width + 0.414, 4.087, 0.071), "plaster")
	_line_sign(back, name_text, width - 0.518, 2.247, 0.21, 0.186)
	for s in SIDES:
		back.box(v(s * (width / 2 + 0.141), 2.162, 0.219), v(0.194, 4.284, 0.053), "veneer")
		back.box(v(s * (width / 2 + 0.025), 2.162, 0.227), v(0.028, 4.278, 0.067), "brass")
		var course = 0 if s < 0 else 1
		back.box(v(0, 1.821 + 0.056 * course, 0.225), v(width * 0.564 - course * 0.11, 0.014, 0.019), "brass")
		_double_spot(back, s * width * 0.216, 1.683, 4.073, v(s * width * 0.154, 2.214, 0.232), 1.501)
		_pendant(back, v(s * width * 0.382, 4.107, 2.644), 1.512 - 0.119 * s)
	_canopy(b, x, z - 0.701, width + 1.277, 4.516, 4.107)
	b.light(v(x, 3.209, z + 0.593), AMBER, 1.104, 5.739)


func _turnaround(b, pos, width, yaw = 0.0, art_style = 3, soffit = 4.6, wall_z = -0.079):
	var g = b.group(pos, yaw)
	_rug(g, 0, 1.988, width + 0.072, 3.882)
	g.sofa(v(0, 0, 0.711), width - 1.456)
	var offset = -0.336 if width < 4.77 else 0.0
	_low_table(g, v(offset, 0, 2.24), 0.449, "ivory")
	_folio(g, v(offset + 0.04, 0.445, 2.117), 3)
	for s in SIDES:
		if width < 4.77 and s < 0: continue
		_club(g, v(s * (width / 2 - 0.773), 0, 2.911), -s * 2.182, "fabric")
	_lamp(g, v(-width / 2 + 0.294, 0, 0.657))
	g.art(v(0, 2.118, wall_z), width * 0.746, 1.396, 0, art_style)
	_double_spot(g, 0, 1.519, soffit - 0.014, v(0, 2.17, 0.139), 1.692)


func _round_meeting(b, pos, radius, count, finish = "ivory", document = true, pale = false):
	var c = b.group(pos)
	c.shade(v(0, 0.017, 0), radius * 1.9, radius * 1.9)
	c.cyl(v(0, 0.068, 0), radius * 0.557, 0.094, "chrome")
	c.cyl(v(0, 0.381, 0), radius * 0.377, 0.588, "bronze", true, 48, radius * 0.286)
	c.cyl(v(0, 0.682, 0), radius - 0.014, 0.056, "chrome" if pale else "veneer", false, 72)
	c.cyl(v(0, 0.741, 0), radius, 0.071, finish, true, 72)
	c.ring(v(0, 0.776, 0), radius - 0.071, 0.009, "brass")
	for i in count:
		var a = TAU * i / count + PI / count
		var g = c.group(Vector3.ZERO, a)
		g.chair(v(0, 0, radius + 0.449), PI, "ivory" if pale else ("leather" if i % 2 == 0 else "fabric"))
		if document:
			_paper(g, v(0, 0.777, radius - 0.264), 0.009, "leather")
		elif i % 2 == 1:
			_cup(g, v(0, 0.777, radius - 0.235))
	return c


func _treasury(b):
	# The front desk, a staffed payment counter and an enclosed appointment
	# room form one public-facing hall. Behind a separate staff threshold,
	# one shared accounts floor serves the four financial teams.
	var frontage = 5.6
	var divide = -0.55
	var rear = -6.65
	var side = 9.05
	var director = 4.25
	var radius = b.w / 2
	var bay_x = (side + radius) / 2
	var teams = [["Payroll", "Grants"], ["Purchasing", "Audit"]]
	_bay(b, v(0, 0, frontage), 0, 2 * side, "Accounts", 1, 2.864, false, 3.119)
	_bay(b, v(0, 0, rear), 0, 2 * director, "Finance director", 2, 2.376, false, 3.023)
	_director(b, -10.325, director * 2, 7.35, true)
	_strip(b, 0, rear + 0.114, frontage - 0.075)
	_strip(b, 0, frontage + 0.075, b.d * 0.5 - 0.014)
	_cove(b, 0, 9.8, 2 * side, 8.4, 0.314, 0.442)
	_cove(b, 0, -0.525, 2 * side, 12.25, 0.293, 0.337)
	_intake(b, -5.007, 8.383, "Treasury", 4.842, 2)
	_turnaround(b, v(5.264, 0, 5.777), 5.928)
	_halo(b, v(5.348, 4.596, 7.919), 1.292, 0.926, "chrome")
	for s in SIDES:
		var axis = -s * HALF
		var label_id = 0 if s < 0 else 1
		_wall(b, s * bay_x, frontage, radius - side)
		_wall(b, s * side, 6.6, 2.0, HALF)
		_pier(b, s * side, frontage)
		_pier(b, s * side, divide)
		_pier(b, s * side, rear)
		_bay(b, v(s * side, 0, 10.8), axis, 6.4,
				"Payments" if s < 0 else "Consultation", 0 if s < 0 else 2, 2.542 if s < 0 else 2.239)
		_cove(b, s * bay_x, 9.8, radius - side, 8.4, 0.227, 0.346)
		b.light(v(s * bay_x, 3.162, 9.812), WARM, 1.351, 5.923)
		# The entrance ledge holds forms and writing stations before check-in.
		var entrance = b.group(v(s * 5.358, 0, 13.842), PI)
		_cred(entrance, v(0, 0, 0.457), 5.674, 0, "ivory", "chrome")
		if s < 0:
			_lining(entrance, 0, 0.198, 5.614, 1.16, 2.373, "plaster")
			for j in SIDES:
				var x = j * 1.084
				_paper(entrance, v(x, 0.865, 0.488))
				_folio(entrance, v(x - 0.553, 0.866, 0.435), 1 + j)
				_stool(entrance, v(x, 0, 1.311))
				for k in 2:
					var y = 1.298 + k * 0.342
					entrance.box(v(x, y, 0.474), v(1.604, 0.037, 0.244), "chrome")
					for i in 4:
						entrance.block(v(x + (i - 1.5) * 0.349, y + 0.139, 0.484), v(0.219, 0.263, 0.062), "white", v(-0.238, 0, 0))
					entrance.box(v(x, y + 0.07, 0.59), v(1.605, 0.083, 0.032), "bronze")
			_line_sign(entrance, "Forms", 2.099, 2.618, 0.327)
		else:
			entrance.art(v(0, 2.364, -0.156), 4.851, 1.667, 0, 5)
			_lamp(entrance, v(1.966, 0.867, 0.456), 0.845)
			_folio(entrance, v(-1.69, 0.864, 0.45))
		b.plant(v(s * 8.354, 0, 6.249), 1.695)
		# Accounts clerks face each other across low privacy screens. The
		# transverse aisles run clear of all four enclosed department doors.
		var x = s * 4.638
		_workbench(b, v(x, 0, 0.107), 2)
		_canopy(b, x, 0.102, 4.741, 6.817)
		for t in SIDES:
			b.box(v(x + t * 1.093, 4.111, 0.104), v(0.158, 0.044, 5.454), "glow")
			b.light(v(x, 3.075, 0.1 + t * 2.848), WARM, 1.524, 5.446)
		_cred(b, v(3.671 * s, 0, -6.06), 2.618, 0, "ivory", "chrome")
		_folio(b, v(3.046 * s, 0.864, -6.114), label_id)
		_lamp(b, v(s * 4.422, 0.864, -6.059), 0.745)
		_wall(b, s * bay_x, divide, radius - side)
		for j in 2:
			var z = 2.525 if j == 0 else -3.6
			var depth = 6.15 if j == 0 else 6.1
			_bay(b, v(s * side, 0, z), axis, depth, teams[j][label_id], 2 if j == 0 else 1, 2.126, j != 0)
			_cove(b, s * bay_x, z, radius - side, depth, 0.194, 0.351)
			var office = b.group(v(bay_x * s, 0, z), axis)
			_halo(office, v(0, 4.575, 0), 1.101, 1.307, "chrome")
			office.light(v(0, 3.103, 0.333), WARM, 1.342, 5.387)
			if j == 1 and s > 0:
				_round_meeting(office, v(0, 0, -0.336), 0.971, 4)
				_screen(office, v(0, 2.26, -2.972), 3.871, 2.176, 1)
				_cred(office, v(0, 0, -2.42), 4.328, 0, "ivory", "chrome")
			else:
				_officer(office, 0, -0.427, 0, j == 0)
				if j == 0:
					_cred(office, v(0, 0, -2.363), 4.447, 0, "ivory", "chrome")
					_folio(office, v(1.269, 0.867, -2.359), label_id)
					_lamp(office, v(-1.444, 0.864, -2.363), 0.784)
					office.art(v(0, 2.204, -2.972), 3.311, 1.431, 0, 2 + label_id)
				else:
					_files(office, v(0, 0, -2.398), 4.669, 0, 3)
					_pinboard(office, v(0, 2.329, -2.707), 4.012, 1.697, ["ORDERS", " DUE ", "PAID"])
				office.plant(v(-2.162, 0, -0.756), 1.577)
		# Outboard partitions run the full depth of the director's office.
		# No filing units cross this line.
		_wall(b, s * director, -10.325, 7.35, HALF)
		_pier(b, s * director, rear)
		_bay(b, v(s * 7.25, 0, rear), 0, 6.0, "Records" if s < 0 else "Budget review", 2, 2.231, false)
		_wall(b, s * 12.625, rear, 4.75)
		_cove(b, s * 9.625, -10.325, 10.75, 7.35, 0.246, 0.314)
		b.light(v(s * 9.631, 3.287, -10.29), WARM, 1.581, 6.357)
		for j in 5:
			b.downlight(v(1.479 * s, 4.599, -4.833 + 2.171 * j), 0.084)
	# Visitors can approach a cashier or meet a finance officer without
	# crossing the office. The signature screen is built into the pay desk.
	_service_counter(b, -12.06, 8.796, 3.727, 1)
	_cred(b, v(-12.114, 0, 6.208), 4.107, 0, "ivory", "chrome")
	_screen(b, v(-12.096, 2.127, 5.702), 3.133, 1.759, 1)
	_receipt_tray(b, v(-11.273, 1.084, 8.916))
	b.sofa(v(-12.116, 0, 13.166), 3.836, PI, "ivory")
	_halo(b, v(-12.035, 4.571, 8.735), 1.088, 1.083, "chrome")
	_rug(b, 12.115, 8.96, 4.798, 4.59)
	_round_meeting(b, v(12.124, 0, 8.655), 1.073, 4)
	_whiteboard(b, v(12.056, 2.271, 5.855), 3.26, 1.837)
	_cred(b, v(12.058, 0, 13.414), 4.066, PI, "ivory", "chrome")
	_halo(b, v(12.124, 4.579, 8.669), 1.193, 1.193, "chrome")
	# Dated files sit on the outer wall behind the controlled records door.
	for x in [-6.25, -9.625, -13.0]:
		_files(b, v(x, 0, -13.45), 3.328, 0, 8)
	for x in [-13.558, -10.79]:
		for s in SIDES:
			_files(b, v(x + 0.302 * s, 0, -10.164), 3.782, s * HALF, 6)
		b.box(v(x, 1.14, -10.169), v(0.19, 1.914, 3.831), "ivory")
	_officer(b, -6.886, -11.031, 0)
	_printer(b, v(-5.103, 0, -8.423))
	for x in [-6.941, -9.488, -12.215]:
		b.box(v(x, 4.51, -10.352), v(0.447, 0.16, 5.461), "chrome", 0, false, 0.034)
		b.box(v(x, 4.418, -10.352), v(0.391, 0.021, 5.341), "glow")
	# The budget room seats eight around the financial review display.
	var committee = b.group(v(10.154, 0, -10.333), -HALF)
	_rug(committee, 0, 0, 5.81, 6.739)
	_round_meeting(committee, Vector3.ZERO, 1.618, 8)
	_halo(committee, v(0, 4.576, 0), 1.553, 1.034, "chrome")
	_screen(committee, v(0, 2.184, -4.842), 4.169, 2.35, 1)
	_cred(committee, v(0, 0, -4.169), 5.283, 0, "ivory", "chrome")
	_whiteboard(committee.group(v(0, 0, 5.593), PI), v(0, 2.11, 0.117), 4.334, 1.869)
	_canopy(b, 0, 9.791, 3.886, 6.493)
	for s in SIDES:
		for j in 3:
			b.downlight(v(s * 1.36, 4.12, 7.912 + j * 1.833), 0.083)
	b.light(v(0, 3.568, 10.369), WARM, 1.332, 6.619)
	b.light(v(0, 3.402, -3.859), WARM, 1.167, 5.889)


func _receipt_tray(b, p):
	var g = b.group(p)
	g.box(v(0, 0.02, 0), v(0.376, 0.041, 0.292), "chrome", 0, false, 0.014)
	g.box(v(0, 0.045, -0.012), v(0.317, 0.009, 0.196), "ink")
	g.box(v(0, 0.052, -0.012), v(0.283, 0.008, 0.163), "#9fc2c4")
	g.beam(v(0, 0.061, 0.119), v(0.199, 0.061, 0.119), 0.009, "bronze")
	g.root.terminals.append([g.xf.translated_local(v(0, 0.057, -0.012)).rotated_local(Vector3.RIGHT, -HALF), 1, "desk", Vector2(0.283, 0.163)])


func _conference(b, length, width, count, finish = "tile", stations = true):
	# A two-part racecourse table with an inset technology spine.
	var radius = width / 2
	var straight = length - width
	b.shade(v(0, 0.016, 0), width * 1.16, length * 0.96)
	for s in SIDES:
		var foot = v(0, 0, s * straight * 0.379)
		b.cyl(foot + v(0, 0.052, 0), radius * 0.639, 0.079, "chrome")
		b.cyl(foot + v(0, 0.387, 0), radius * 0.45, 0.661, "walnut", true, 40, radius * 0.543)
		b.ring(foot + v(0, 0.133, 0), radius * 0.462, 0.015, "brass")
	for layer in [[0.666, 0.079, "veneer"], [0.712, 0.019, "brass"], [0.755, 0.069, finish]]:
		var y = layer[0]
		var h = layer[1]
		var m = layer[2]
		b.box(v(0, y, 0), v(width, h, straight), m, 0, m == finish)
		for s in SIDES:
			var end = b.group(v(0, y, s * straight / 2), PI if s == -1 else 0)
			# Quarter-millimetre central fill seals the annular helper's apex.
			end.arc(Vector3.ZERO, 0.00025, radius, h, -HALF, HALF, m)
			if m == finish:
				for j in 6:
					var dz = radius / 6
					var extent = sqrt(radius * radius - pow(dz * (j + 0.5), 2))
					end.collider(v(0, 0, (j + 0.5) * dz), v(extent * 2, h, dz))
	b.box(v(0, 0.795, 0), v(0.246, 0.014, straight + 0.376), "brass")
	b.box(v(0, 0.807, 0), v(0.204, 0.015, straight + 0.331), "veneer")
	for j in count:
		var z = straight * ((j + 0.5) / count - 0.5)
		b.box(v(0, 0.818, z), v(0.124, 0.012, 0.289), "chrome")
		for s in SIDES:
			var yaw = -s * HALF
			b.chair(v(s * (radius + 0.455), 0, z), yaw, "fabric")
			b.shade(v(s * (radius + 0.455), 0.015, z), 0.743, 0.709)
			_paper(b, v(s * (radius - 0.317), 0.792, z), -yaw, "leather" if finish == "tile" else "ivory")
			if stations:
				var mic = v(s * (radius - 0.624), 0.79, z + s * 0.216)
				b.box(mic + v(0, 0.021, 0), v(0.138, 0.044, 0.103), "ink", 0, false, 0.014)
				b.beam(mic, mic + v(0, 0.162, 0), 0.009, "chrome")
				b.beam(mic + v(0, 0.162, 0), mic + v(s * 0.148, 0.234, 0), 0.009, "ink")
				b.ball(mic + v(s * 0.15, 0.236, 0), v(0.06, 0.035, 0.035), "black")
				b.box(mic + v(s * 0.069, 0.036, 0), v(0.013, 0.009, 0.032), "green")
	for s in SIDES:
		b.chair(v(0, 0, s * (length / 2 + 0.442)), PI if s == 1 else 0, "leather")
		_paper(b, v(0, 0.792, s * (length / 2 - 0.347)), 0 if s == 1 else PI)


func _slats(b, x, bottom, z, width, height):
	# Indirect light gently washes the horizontal reveals.
	b.box(v(x, bottom + height / 2, z), v(width, height, 0.054), "fabric")
	var n = maxi(2, roundi(height / 0.084))
	for j in n:
		b.box(v(x, bottom + (j + 0.5) * height / n, z + 0.041), v(width, 0.054, 0.086), "ivory")
	b.box(v(x, bottom + height, z + 0.089), v(width, 0.029, 0.036), "glow")


func _minute_book(b, x, z, yaw):
	var pad = b.group(v(x, 0.803, z), yaw)
	pad.box(Vector3.ZERO, v(0.487, 0.023, 0.342), "#333230", 0, false, 0.011)
	pad.box(v(-0.206, 0.013, 0), v(0.004, 0.005, 0.335), "bronze")
	pad.box(v(0.216, 0.013, 0), v(0.004, 0.005, 0.335), "bronze")
	pad.beam(v(0.174, 0.022, -0.072), v(0.174, 0.022, 0.102), 0.008, "chrome")
	pad.beam(v(0.174, 0.023, -0.089), v(0.174, 0.023, -0.041), 0.009, "brass")
	pad.box(v(-0.118, 0.013, -0.119), v(0.114, 0.004, 0.024), "brass")


func _board_chair(b, x, z, yaw, high):
	# The board has deep leather backs on a polished bridge frame.
	var chair = b.group(v(x, 0, z), yaw)
	var upholstery = "#58514b" if high else "#746b63"
	chair.chair(Vector3.ZERO, 0, upholstery)
	var h = 0.796 if high else 0.639
	chair.cushion(v(0, 0.481 + h / 2, -0.298), v(0.604, h, 0.194), upholstery, v(-0.107, 0, 0))
	chair.cushion(v(0, 0.448, 0.027), v(0.552, 0.125, 0.539), upholstery)
	chair.cushion(v(0, 0.645, -0.211), v(0.491, 0.244, 0.094), upholstery)
	chair.box(v(0, 0.489 + h * 0.258, -0.393), v(0.387, h * 0.421, 0.041), upholstery, 0, false, 0.018)
	for s in SIDES:
		chair.beam(v(s * 0.154, 0.421, -0.218), v(s * 0.154, 0.551, -0.413), 0.014, "chrome")
		chair.beam(v(s * 0.154, 0.551, -0.413), v(s * 0.154, 0.725, -0.419), 0.014, "chrome")
		chair.box(v(s * 0.286, 0.677, -0.033), v(0.08, 0.056, 0.354), upholstery, 0, false, 0.025)


func _board_table(b):
	# The large table uses rounded plan corners with a continuous book-matched
	# skirt and a narrow satin cover over the media connections.
	b.shade(v(0, 0.02, 0), 3.241, 10.371)
	var span = 1.074
	var run = 4.841
	for layer in [[0.677, 0.097, 0.416, "veneer"],
			[0.731, 0.018, 0.466, "chrome"], [0.765, 0.053, 0.467, "plaster"]]:
		var y = layer[0]
		var h = layer[1]
		var r = layer[2]
		var m = layer[3]
		b.box(v(0, y, 0), v(2 * (span + r), h, 2 * run), m)
		for s in SIDES:
			b.box(v(0, y, s * (run + r / 2)), v(2 * span, h, r), m)
			for q in SIDES:
				var a = atan2(q, s)
				b.arc(v(q * span, y, s * run), 0.0001, r, h, a - PI / 4, a + PI / 4, m)
	b.collider(v(0, 0.728, 0), v(3.013, 0.172, 10.483))
	for i in 3:
		var z = (i - 1) * 3.978
		b.box(v(0, 0.067, z), v(1.704, 0.091, 0.746), "chrome", 0, false, 0.044)
		b.box(v(0, 0.378, z), v(1.583, 0.56, 0.589), "bronze", 0, true, 0.123)
		for s in SIDES:
			b.box(v(0, 0.364, z + 0.298 * s), v(1.386, 0.418, 0.025), "ivory")
	b.box(v(0, 0.807, 0), v(0.458, 0.024, 9.459), "bronze")
	b.box(v(0, 0.826, 0), v(0.421, 0.035, 9.422), "ivory")
	for j in 8:
		var z = (j - 3.5) * 1.171
		b.box(v(0, 0.848, z), v(0.348, 0.016, 0.596), "chrome")
		b.box(v(0, 0.858, z), v(0.312, 0.011, 0.553), "ivory")
		for s in SIDES:
			var y = -s * HALF
			_board_chair(b, s * 1.991, z, y, false)
			_minute_book(b, s * 1.209, z, -y)
			var p = v(s * 0.791, 0.788, z - s * 0.193)
			b.box(p + v(0, 0.026, 0), v(0.179, 0.051, 0.142), "ink", 0, false, 0.019)
			b.beam(p + v(0, 0.042, 0), p + v(0, 0.174, 0), 0.008, "chrome")
			b.beam(p + v(0, 0.172, 0), p + v(s * 0.128, 0.221, 0), 0.009, "ink")
			b.ball(p + v(s * 0.129, 0.222, 0), v(0.064, 0.037, 0.039), "black")
			if j % 2 == 0:
				_cup(b, v(s * 0.921, 0.795, z + s * 0.307))
	for s in SIDES:
		_board_chair(b, 0, s * 5.791, PI if s > 0 else 0, true)
		_minute_book(b, 0, s * 5.055, 0 if s > 0 else PI)


func _whiteboard(b, p, width, height):
	var g = b.group(p)
	g.box(Vector3.ZERO, v(width, height, 0.123), "chrome", 0, false, 0.049)
	g.box(v(0, 0, 0.086), v(width - 0.061, height - 0.064, 0.059), "white")
	g.box(v(0, 0, 0.117), v(width - 0.071, height - 0.074, 0.012), "glass")
	g.box(v(0, -height / 2, 0.129), v(width + 0.027, 0.049, 0.243), "bronze")
	for i in 4:
		var x = -width * 0.42 + 0.212 * i
		var c = ["navy", "teal", "leather", "ink"][i]
		g.beam(v(x, -height / 2 + 0.042, 0.191), v(x + 0.166, -height / 2 + 0.042, 0.191), 0.014, c)
		g.beam(v(x + 0.134, -height / 2 + 0.042, 0.191), v(x + 0.178, -height / 2 + 0.042, 0.191), 0.016, "chrome")
	g.box(v(width * 0.351, -height / 2 + 0.053, 0.188), v(0.167, 0.059, 0.089), "leather", 0, false, 0.019)


func _board(b):
	# Cabinet room and service galleries. The library wall, white writing wall,
	# curved ceiling spring and thin dark dado follow the boardroom reference.
	b.set_meta("soffit", 4.418)
	var center = -0.414
	_rug(b, 0, center, 6.543, 13.687, "carpet", "bronze")
	_board_table(b.group(v(0, 0, center)))
	var rear = b.group(v(0, 0, -8.681))
	_lining(rear, 0, 0, 9.054, 0.023, 4.463, "plaster")
	rear.box(v(0, 3.581, 0.226), v(7.413, 1.187, 0.357), "veneer", 0, false, 0.049)
	rear.box(v(0, 2.997, 0.417), v(7.311, 0.031, 0.031), "brass")
	rear.box(v(0, 1.857, 0.229), v(3.848, 2.364, 0.402), "ivory", 0, false, 0.069)
	_screen(rear, v(0, 1.943, 0.434), 3.369, 1.896, 0)
	rear.box(v(0, 0.789, 0.514), v(1.365, 0.108, 0.12), "bronze", 0, false, 0.028)
	rear.logo(v(0, 3.556, 0.4), 0.683)
	for s in SIDES:
		rear.books(v(s * 2.811, 0.762, 0.197), 1.743, 2.219)
		_cred(rear, v(s * 2.451, 0, 0.29), 2.549, 0, "ivory", "veneer")
		rear.box(v(s * 3.723, 2.112, 0.183), v(0.133, 4.163, 0.429), "bronze")
		rear.box(v(s * 3.861, 2.108, 0.191), v(0.074, 4.166, 0.269), HONEY)
		_double_spot(rear, s * 2.213, 1.385, 4.394, v(s * 2.685, 1.921, 0.456), 1.068)
	# Tall side galleries are separated by the presentation wall and its
	# opposite picture wall. Both have openings at the front and back.
	for s in SIDES:
		var x = s * 4.689
		var side = b.group(v(x, 0, -0.071), -s * HALF)
		_wall(side, 0, 0, 9.603, 0, "stone")
		for q in SIDES:
			_wall(side, q * 8.209, 0, 1.511, 0, "stone")
			_portal(side, q * 6.123, 0, 2.642, 3.273)
		# Fluted side returns and shallow cabinets over the continuous desk rail.
		_lining(side, 0, 0.118, 9.429, 0.032, 0.955, "veneer")
		for j in 10:
			side.box(v(0, 0.162 + j * 0.081, 0.211), v(9.435, 0.034, 0.069), "bronze")
		if s == 1:
			_whiteboard(side, v(0, 2.056, 0.217), 4.332, 2.159)
			side.box(v(0, 3.567, 0.257), v(4.408, 0.832, 0.313), "veneer", 0, false, 0.044)
			for j in 3:
				var px = (j - 1) * 1.446
				side.downlight(v(px, 3.126, 0.391), 0.068)
				side.spot(v(px, 3.134, 0.719), v(px, 1.563, 0.255), AMBER, 0.733, 3.863, 27)
		else:
			_lining(side, 0, 0.121, 4.514, 0.986, 2.975, "#786c60")
			side.art(v(0, 2.344, 0.193), 3.531, 1.976, 0, 2)
			for j in SIDES:
				_double_spot(side, j * 0.721, 1.429, 3.916, v(j * 0.866, 2.192, 0.328), 1.457)
		for q in SIDES:
			var u = 3.424 * q
			_relief(side, u, 0.141, 1.869, 0.979, 2.58)
			for k in SIDES:
				side.box(v(u + k * 1.009, 1.991, 0.291), v(0.134, 3.958, 0.335), "bronze")
			side.box(v(u, 3.776, 0.291), v(2.073, 0.431, 0.346), "ivory")
		# The plaster stretches from the wall head over a curved spring onto
		# a continuous ceiling. Lateral washes describe the radius.
		side.box(v(0, 4.274, 0.749), v(17.693, 0.591, 1.488), "plaster")
		_pelmet(side, v(0, 4.421, 1.366), 17.492, 0.448, 0, "plaster", "chrome")
		for j in 7:
			var z = (j - 3) * 2.461
			side.downlight(v(z, 3.963, 0.909), 0.074)
			side.spot(v(z, 3.883, 0.936), v(z, 4.273, 1.552), WARM, 0.546, 2.373, 26)
		# One gallery serves as a small review room. The opposite
		# houses the minutes, stationery, drinks service and print station.
		var gallery = b.group(v(9.227 * s, 0, 0), -s * HALF)
		_pelmet(gallery, v(0, 4.443, 0.122), 16.911, 0.612, 0, "plaster", "chrome")
		for y in [-5.557, 0.0, 5.557]:
			gallery.light(v(y, 3.297, 2.279), AMBER, 1.133, 5.254)
			_canopy(gallery, y, 2.13, 4.773, 3.525)
		if s < 0:
			gallery.sofa(v(-2.659, 0, 0.604), 4.279, 0, "leather")
			gallery.art(v(-2.659, 2.261, -0.168), 3.982, 1.497, 0, 4)
			# End table between the lamp and the arm, clear of all five seats and the research route.
			_low_table(gallery, v(-5.321, 0, .966), 0.361, "ivory")
			_folio(gallery, v(-5.285, 0.446, .958))
			_screen(gallery.group(v(-2.395, 0, 4.384), PI), v(0, 2.144, -0.041), 2.443, 1.374, 2)
			gallery.books(v(2.291, 0, 0.28), 4.573, 2.983)
			_round_meeting(gallery, v(6.227, 0, 1.124), 0.481, 4, "ivory", false)
			_lamp(gallery, v(-6.291, 0, 0.848))
		else:
			_files(gallery, v(-3.446, 0, 0.467), 6.604, 0, 4)
			_printer(gallery, v(-7.561, 0, 0.784))
			gallery.art(v(-3.456, 2.57, -0.171), 4.131, 1.274, 0, 1)
			_cred(gallery, v(3.384, 0, 0.49), 6.325, 0, "ivory", "veneer")
			_lining(gallery, 3.392, -0.073, 5.803, 0.716, 2.991, "stone")
			for j in 7:
				_cup(gallery, v(1.282 + 0.287 * j, 0.864, 0.589))
			_armillary(gallery, v(5.197, 0.863, 0.502), 0.295)
			gallery.desk(v(0.83, 0, 3.314), 2.837, 0.704, 0, "ivory")
			gallery.monitor(v(1.367, 0.76, 3.171), 0, 2)
			gallery.chair(v(1.336, 0, 4.031), PI, "leather")
			_paper(gallery, v(0.39, 0.762, 3.326), 0)
		b.light(v(s * 1.162, 3.014, -0.298), WARM, 1.394, 6.81)
	# Narrow integrated tracks in the central ceiling replace hanging lights.
	b.box(v(0, 4.504, 0), v(5.879, 0.174, 17.856), "ivory")
	for j in 5:
		var z = -6.191 + j * 3.116
		b.box(v(0, 4.394, z), v(4.239, 0.042, 0.205), "bronze", 0, false, 0.018)
		for i in 6:
			b.downlight(v((i - 2.5) * 0.728, 4.361, z), 0.065)
		b.spot(v(0, 4.299, z), v(0, 0.768, z), AMBER, 1.611, 5.724, 30)
	b.spot(v(0, 4.109, -7.336), v(0, 3.551, -8.284), AMBER, 1.539, 3.151, 37)


func _screen_pair(wall, span, y, style = 1):
	var b = wall.group(v(0, 0, -0.072))
	var w = (span - 0.064) * 0.5
	for s in SIDES:
		_screen(b, v(s * (w + 0.057) * 0.5, y, 0.151), w, w * 0.5625, style if s == -1 else (style + 1) % 4)
	b.box(v(0, y + w * 0.281 + 0.003, 0.211), v(0.248, 0.037, 0.073), "bronze")
	b.box(v(0, y + w * 0.281 + 0.072, 0.259), v(0.449, 0.123, 0.162), "ink", 0, false, 0.042)
	b.beam(v(0, y + w * 0.281 + 0.072, 0.334), v(0, y + w * 0.281 + 0.072, 0.367), 0.043, "chrome")
	b.ball(v(0, y + w * 0.281 + 0.072, 0.374), v(0.06, 0.06, 0.021), "black")


func _pinboard(b, center, width, depth, columns):
	# Magnetic planning wall with pinned swatches and three-stage editorial cards.
	var board = b.group(center)
	board.box(Vector3.ZERO, v(width, depth, 0.096), "chrome", 0, false, 0.042)
	board.box(v(0, 0, 0.062), v(width - 0.081, depth - 0.081, 0.041), "plaster")
	board.box(v(0, -depth / 2, 0.124), v(width - 0.214, 0.053, 0.203), "chrome")
	var step = (width - 0.201) / columns.size()
	for j in columns.size():
		var x = (j - (columns.size() - 1) / 2.0) * step
		var ink = ["teal", "bronze", "navy", "teal"][j % 4]
		board.label(v(x, depth * 0.349, 0.094), columns[j], 0.093, ink)
		board.box(v(x, depth * 0.24, 0.095), v(step * 0.892, 0.022, 0.023), ink)
		for i in 3 - (j % 2):
			var y = (0.132 - i * 0.213) * depth
			var k = (j + i * 2) % 4
			board.box(v(x, y, 0.109), v(step * 0.817, 0.157 * depth, 0.041), ["#C2DDDF", "#E6D0B1", "#D6DEE6", "#E8C7B7"][k])
			board.beam(v(x - step * 0.33, y, 0.132), v(x - step * 0.33, y, 0.149), 0.024, ink)
			for n in 3:
				var size = (0.342 + (k + n) % 3 * 0.102) * step
				board.box(v(x - step * 0.218 + size / 2, y + (1 - n) * depth * 0.032, 0.134), v(size, 0.012, 0.006), ink)


func _presenter_pad(b, p, yaw):
	# A low folding console beside the chair's papers. The raised edge
	# faces the displays, so the controls face the seated presenter.
	var foot = b.group(p, yaw)
	foot.box(v(0, 0.011, 0), v(0.372, 0.022, 0.219), "bronze", 0, false, 0.01)
	foot.box(v(0, 0.073, -0.063), v(0.251, 0.115, 0.039), "chrome", 0, false, 0.014)
	var face = foot.group(v(0, 0.109, 0))
	face.rotation.x = -0.968
	face.xf = foot.xf * face.transform
	face.box(Vector3.ZERO, v(0.435, 0.268, 0.032), "chrome", 0, false, 0.014)
	face.box(v(0, 0, 0.016), v(0.422, 0.253, 0.006), "ink", 0, false, 0.003)
	var center = v(0, 0, 0.02)
	face.picture(center, 0.396, 0.223, "res://art/lcd_2.png", 0, true)
	face.root.terminals.append([face.xf.translated_local(center), 2, "desk", Vector2(0.396, 0.223)])


func _meeting(b, id):
	if id == "meeting1":
		_round_room(b)
	else:
		_long_meeting(b)


func _round_room(b):
	# A small conference rotunda, with a round table under a recessed halo.
	var center = v(0, 0, -0.258)
	b.cyl(center + v(0, 0.014, 0), 3.078, 0.024, "fabric", false, 72)
	b.ring(center + v(0, 0.026, 0), 2.951, 0.011, "brass")
	b.ring(center + v(0, 0.026, 0), 2.834, 0.008, "ivory")
	var c = _round_meeting(b, center, 1.582, 8, "plaster", true, true)
	_presenter_pad(c, v(0, 0.777, 1.301), -0.324)
	c.cyl(v(0, 0.779, 0), 0.479, 0.024, "brass", false, 48)
	c.cyl(v(0, 0.794, 0), 0.424, 0.03, "bronze", false, 48)
	c.cyl(v(0, 0.824, 0), 0.229, 0.049, "ink", false, 48, 0.187)
	c.ring(v(0, 0.851, 0), 0.142, 0.007, "!9ec0cb")
	for i in 4:
		var g = c.group(Vector3.ZERO, i * HALF)
		g.box(v(0, 0.819, 0.303), v(0.134, 0.029, 0.063), "chrome", 0, false, 0.012)
		_cup(g, v(0.185, 0.779, 0.987))
	for s in SIDES:
		var side = b.group(v(s * 4.476, 0, 0), -s * HALF)
		_lining(side, 0, 0, 5.264, 0.039, 4.329, "stone")
		if s > 0:
			_whiteboard(side, v(0, 2.322, 0.117), 4.206, 2.139)
		else:
			side.art(v(0, 2.346, 0.078), 3.893, 1.468, 0, 4)
		_cred(side, v(0, 0, 0.503), 4.52, 0, "ivory", "chrome")
		_folio(side, v(s * 1.549, 0.864, 0.553), 1)
		_lamp(side, v(-s * 1.729, 0.864, 0.52), 0.753)
		for q in SIDES:
			var x = s * 2.632
			var z = q * 2.632
			var radius = 1.856
			var a = atan2(s, q)
			var t0 = a - PI / 4
			var t1 = a + PI / 4
			b.arc(v(x, 2.301, z), radius, radius + 0.172, 4.597, t0, t1, "stone", true)
			for layer in [[0.136, 0.217, "bronze"], [3.761, 0.124, "chrome"], [3.843, 0.044, HONEY]]:
				b.arc(v(x, layer[0], z), radius - 0.061, radius + 0.093, layer[1], t0, t1, layer[2])
			for j in 3:
				var angle = lerpf(t0, t1, 0.25 * (j + 1))
				var v1 = v(sin(angle), 0, cos(angle))
				var p = v(x, 2.006, z) + v1 * (radius - 0.027)
				b.box(p, v(0.027, 3.613, 0.061), "brass", angle)
				if j == 1:
					b.box(p - v1 * 0.095, v(0.282, 1.103, 0.161), "bronze", angle, false, 0.056)
					b.box(p - v1 * 0.171, v(0.206, 0.941, 0.057), HONEY, angle, false, 0.028)
					b.light(p - v1 * 0.382, AMBER, 0.677, 3.185)
			side.cyl(v(q * 2.461, 2.213, 0.064), 0.142, 4.427, "bronze")
		side.box(v(0, 3.762, 0.047), v(5.272, 0.121, 0.115), "chrome")
		side.box(v(0, 3.846, 0.073), v(5.263, 0.043, 0.042), HONEY)
		side.box(v(0, 4.203, 0.266), v(5.274, 0.612, 0.613), "plaster")
		b.box(v(s * 2.259, 2.203, 4.62), v(0.805, 4.401, 0.393), "stone", 0, true)
		b.box(v(s * 2.566, 2.203, 4.409), v(0.084, 4.389, 0.079), "bronze")
	var rear = b.group(v(0, 0, -4.49))
	_lining(rear, 0, 0, 5.321, 0.019, 4.434, "stone")
	_screen_pair(rear, 4.666, 2.136, 0)
	_cred(rear, v(0, 0, 0.432), 4.703, 0, "ivory", "chrome")
	rear.box(v(0, 4.068, 0.081), v(5.286, 1.058, 0.226), "stone")
	rear.box(v(0, 3.623, 0.198), v(5.28, 0.045, 0.015), "glow")
	b.box(v(0, 4.034, 4.691), v(5.296, 1.136, 0.508), "stone")
	b.box(v(0, 3.762, 4.415), v(5.292, 0.121, 0.087), "chrome")
	b.box(v(0, 3.846, 4.403), v(5.292, 0.043, 0.029), HONEY)
	c.arc(v(0, 4.32, 0), 3.323, 3.736, 0.491, 0.0, TAU, "stone")
	c.ring(v(0, 4.166, 0), 3.34, 0.046, HONEY)
	c.ring(v(0, 4.061, 0), 3.459, 0.023, "brass")
	c.cyl(v(0, 4.349, 0), 3.021, 0.287, "plaster", false, 80, 3.091)
	_halo(c, v(0, 4.208, 0), 1.638, 1.068, "chrome")
	c.light(v(0, 2.924, 0), WARM, 1.219, 5.309)
	for i in 8:
		var t = TAU * (i + 0.5) / 8
		c.downlight(v(sin(t) * 2.582, 4.199, cos(t) * 2.582), 0.078)


func _long_meeting(b):
	# The second meeting room is set for line-of-sight presentations, with
	# a single display, ten inward-facing seats and no workstation monitors.
	_cove(b, 0, 0, b.w, b.d, 0.434, 0.514)
	var rear = b.group(v(0, 0, -4.816))
	_lining(rear, 0, 0, 9.328, 0.027, 4.326, "stone")
	rear.box(v(0, 2.209, 0.138), v(5.112, 3.108, 0.197), "#80766b", 0, false, 0.067)
	_screen(rear, v(0, 2.168, 0.255), 4.529, 2.548, 2)
	_cred(rear, v(0, 0, 0.678), 5.348, 0, "ivory", "veneer")
	var cam = rear.group(v(0, 0.991, 0.642))
	cam.box(Vector3.ZERO, v(1.177, 0.174, 0.194), "ink", 0, false, 0.059)
	cam.beam(v(0, 0, 0.069), v(0, 0, 0.112), 0.069, "chrome")
	cam.ball(v(0, 0, 0.115), v(0.093, 0.093, 0.043), "black")
	cam.box(v(0.433, -0.021, 0.099), v(0.025, 0.008, 0.006), "green")
	var center = b.group(v(0, 0, -0.116))
	_rug(center, 0, 0, 5.351, 7.654)
	_conference(center, 5.318, 1.916, 4, "ivory")
	_meeting_camera(center, v(0, 0.817, 0))
	_presenter_pad(center, v(-0.457, 0.79, 2.191), 0.297)
	# Long, translucent downlight over the cable spine. Travertine baffles and
	# suspended satin end pieces sit above eye level.
	_canopy(b, 0, -0.112, 4.156, 7.754, 4.126, "#b7aea2")
	for s in SIDES:
		b.beam(v(0, 4.111, s * 2.015), v(0, 3.167, s * 2.015), 0.011, "bronze")
		b.box(v(s * 0.151, 3.142, 0), v(0.059, 0.131, 4.926), "chrome", 0, false, 0.026)
		b.box(v(s * 1.126, 4.117, -0.126), v(0.074, 0.032, 5.531), "brass")
		var side = b.group(v(4.747 * s, 0, 0), -s * HALF)
		_lining(side, 0, 0.065, 6.042, 0.11, 3.592, "plaster")
		if s > 0:
			_whiteboard(side, v(0, 2.276, 0.197), 5.136, 2.293)
		else:
			side.art(v(0, 2.312, 0.139), 4.58, 1.761, 0, 2)
			_cred(side, v(0, 0, 0.572), 5.716, 0, "ivory", "veneer")
			_folio(side, v(1.476, 0.866, 0.629), 1)
			_paper(side, v(-1.663, 0.865, 0.617))
		for j in SIDES:
			side.box(v(j * 2.901, 1.906, 0.189), v(0.177, 3.594, 0.156), "veneer")
			side.box(v(j * 2.763, 1.919, 0.125), v(0.034, 3.581, 0.071), HONEY)
			_double_spot(side, j * 1.245, 1.396, 4.589, v(j * 1.227, 2.04, 0.217), 1.326)
		_slats(rear, s * 3.585, 0.591, 0.147, 1.73, 2.883)
		rear.plant(v(s * 3.616, 0, 1.017), 1.731)
		b.light(v(0, 2.84, s * 1.617), WARM, 1.218, 4.936)
	b.box(v(0, 3.118, 0), v(0.281, 0.121, 4.896), "!ffefca", 0, false, 0.049)


func _printer(b, pos):
	var c = b.group(pos)
	c.box(v(0, 0.11, 0), v(0.812, 0.181, 0.671), "ink", 0, false, 0.048)
	c.box(v(0, 0.563, 0), v(0.901, 0.83, 0.711), "ivory", 0, true, 0.049)
	for j in 3:
		c.box(v(0, 0.293 + 0.186 * j, 0.353), v(0.847, 0.179, 0.056), "plaster")
		c.box(v(0, 0.33 + 0.186 * j, 0.386), v(0.308, 0.041, 0.012), "ink")
	c.box(v(0, 0.941, 0.309), v(0.805, 0.17, 0.099), "ink")
	c.box(v(0, 0.878, 0.396), v(0.579, 0.027, 0.259), "white")
	c.box(v(0, 1.073, 0), v(0.942, 0.147, 0.75), "chrome", 0, false, 0.04)
	c.box(v(0, 1.156, 0), v(0.876, 0.064, 0.684), "ink")
	c.box(v(-0.05, 1.214, -0.03), v(0.791, 0.089, 0.532), "plaster", 0, false, 0.03)
	c.block(v(0.21, 1.059, 0.414), v(0.345, 0.18, 0.068), "ink", v(-0.36, 0, 0))
	c.block(v(0.21, 1.069, 0.451), v(0.309, 0.137, 0.014), "teal", v(-0.36, 0, 0))
	c.box(v(0.311, 1.06, 0.481), v(0.03, 0.011, 0.009), "green")


func _workbench(b, pos, n):
	var bank = b.group(pos, HALF)
	var length = 1.843 * n
	bank.desk(Vector3.ZERO, length, 1.841, 0, "ivory")
	bank.box(v(0, 0.954, 0), v(length - 0.043, 0.411, 0.042), "fabric", 0, false, 0.02)
	bank.box(v(0, 1.161, 0), v(length - 0.034, 0.017, 0.051), "chrome")
	for j in n:
		var x = (j - (n - 1) * 0.5) * 1.843
		for s in SIDES:
			var yaw = 0.0 if s == 1 else PI
			bank.monitor(v(x, 0.76, s * 0.332), yaw, (j * 2 + (1 if s > 0 else 0)) % 4)
			bank.chair(v(x + 0.066 * s, 0, s * 1.382), yaw + PI + 0.084 * (j % 3 - 1))
			_paper(bank, v(x - s * 0.548, 0.761, s * 0.657), yaw + 0.161)
			if j % 2 == 1:
				_folio(bank, v(x + s * 0.604, 0.762, s * 0.312), 2)
			else:
				_cup(bank, v(x + s * 0.642, 0.763, s * 0.411))
			var cabinet = bank.group(v(x + s * 0.594, 0, s * 0.464), yaw)
			cabinet.box(v(0, 0.341, 0), v(0.452, 0.652, 0.728), "walnut")
			for i in 3:
				cabinet.box(v(0, 0.147 + i * 0.207, 0.36), v(0.42, 0.194, 0.026), "ivory")
				cabinet.box(v(0, 0.179 + i * 0.207, 0.388), v(0.173, 0.013, 0.041), "bronze")
		if j < n - 1:
			bank.box(v(x + 0.92, 0.917, 0), v(0.032, 0.317, 1.647), "fabric")
			bank.box(v(x + 0.92, 1.083, 0), v(0.041, 0.016, 1.655), "chrome")


func _tripod(b, x, z, yaw, light = false):
	# Adjustable legs, telescoping column, fluid head and a lens hood.
	var rig = b.group(v(x, 0, z), yaw)
	var h = 2.14 if light else 1.402
	rig.shade(Vector3.ZERO, 0.832, 0.832)
	rig.collider(v(0, 0.638, 0), v(0.585, 1.263, 0.585))
	for i in 3:
		var g = rig.group(Vector3.ZERO, TAU * i / 3)
		g.beam(v(0, 0.023, 0.402), v(0, 1.122, 0.065), 0.021, "bronze")
		for s in SIDES:
			g.beam(v(s * 0.023, 0.449, 0.269), v(s * 0.061, 1.225, 0.059), 0.019, "ink")
		g.cyl(v(0, 0.035, 0.401), 0.038, 0.07, "black", false, 12)
		g.beam(v(0, 0.713, 0), v(0, 0.473, 0.265), 0.015, "chrome")
	rig.cyl(v(0, (h + 0.667) / 2, 0), 0.036, h - 0.667, "ink")
	rig.cyl(v(0, 1.156, 0), 0.091, 0.092, "bronze")
	rig.cyl(v(0, h - 0.079, 0), 0.083, 0.126, "bronze")
	if light:
		var box = rig.group(v(0, h + 0.201, 0))
		box.rotation.x = 0.259
		box.xf = rig.xf * box.transform
		box.box(Vector3.ZERO, v(0.574, 0.677, 0.192), "ink", 0, false, 0.042)
		box.box(v(0, 0, 0.077), v(0.698, 0.867, 0.104), "bronze", 0, false, 0.041)
		box.box(v(0, 0, 0.133), v(0.674, 0.832, 0.024), "!fff5e2", 0, false, 0.011)
		box.spot(v(0, 0, 0.182), v(0, -0.457, 3.776), WARM, 1.451, 5.788, 29.3)
	else:
		var camera = rig.group(v(0, h + 0.128, 0))
		camera.box(Vector3.ZERO, v(0.247, 0.274, 0.394), "ink", 0, false, 0.034)
		camera.box(v(0, 0, -0.218), v(0.21, 0.161, 0.066), "black")
		camera.box(v(0, 0, -0.254), v(0.183, 0.127, 0.016), "teal")
		camera.box(v(0, 0.179, 0), v(0.254, 0.052, 0.295), "bronze")
		camera.box(v(0, 0.181, 0.153), v(0.071, 0.033, 0.012), "red")
		camera.beam(v(0, 0, 0.161), v(0, 0, 0.457), 0.104, "black")
		for i in 4:
			camera.beam(v(0, 0, 0.24 + i * 0.032), v(0, 0, 0.26 + i * 0.032), 0.111, "bronze")
		camera.beam(v(0, 0, 0.419), v(0, 0, 0.487), 0.137, "ink")
		camera.beam(v(0, 0, 0.486), v(0, 0, 0.493), 0.098, "#263840")
		camera.beam(v(0.093, -0.119, 0), v(0.18, -0.337, -0.427), 0.017, "chrome")
		camera.beam(v(0.166, -0.296, -0.351), v(0.201, -0.382, -0.529), 0.027, "ink")


func _production(b):
	# Wall monitors and a two-place editing desk. Faders, channel switches,
	# level meters and speaker cones all have physical depth.
	var g = b.group(v(12.781, 0, -6.275), -HALF)
	_lining(g, 0, 0, 5.373, 0.041, 4.137, SUEDE)
	_screen_pair(g, 4.587, 2.587, 1)
	g.desk(v(0, 0, 1.053), 4.091, 1.295, 0, "ivory")
	for s in SIDES:
		g.monitor(v(s * 1.331, 0.761, 1.02), -0.152 * s, 3 if s < 0 else 2)
		g.chair(v(s * 1.137, 0, 2.137), PI - s * 0.067, "leather")
		var speaker = g.group(v(s * 1.774, 1.114, 0.662), -s * 0.293)
		speaker.box(Vector3.ZERO, v(0.409, 0.707, 0.383), "ink", 0, false, 0.047)
		for k in [-1, 1]:
			var r = 0.111 if k < 0 else 0.068
			speaker.beam(v(0, k * 0.144, 0.159), v(0, k * 0.144, 0.217), r, "black")
			speaker.ring(v(0, k * 0.144, 0.208), r, 0.007, "chrome", v(HALF, 0, 0))
			speaker.ball(v(0, k * 0.144, 0.218), v(r, r, r * 0.468), "bronze")
	var mixer = g.group(v(0, 0.876, 1.115))
	mixer.rotation.x = 0.132
	mixer.xf = g.xf * mixer.transform
	mixer.box(Vector3.ZERO, v(1.743, 0.127, 0.896), "ink", 0, false, 0.046)
	mixer.box(v(0, 0.065, 0), v(1.632, 0.01, 0.848), "bronze")
	for i in 20:
		var x = (i - 9.5) * 0.078
		var t = sin(float(i) * 3.114 + 1.77) * 0.5 + cos(i * 1.432) * 0.5
		mixer.box(v(x, 0.072, 0.216), v(0.01, 0.01, 0.325), "ink")
		mixer.box(v(x, 0.091, 0.214 + 0.114 * t), v(0.057, 0.033, 0.038), "ivory")
		for j in 3:
			mixer.cyl(v(x, 0.097, -0.011 - j * 0.069), 0.021, 0.052, "teal" if j == 1 else "ink", false, 12)
		mixer.box(v(x, 0.073, -0.277), v(0.049, 0.015, 0.172), "black")
		mixer.box(v(x, 0.082, -0.233 - t * 0.029), v(0.025, 0.008, 0.078 + t * 0.058), "!a7cbc5")
	_canopy(b, 9.546, -6.275, 5.317, 4.394, 3.944, FOG)
	b.light(v(9.795, 3.236, -6.274), PEARL, 0.78, 4.721)


func _media_reception(b):
	# A radius-end editorial desk. The staff side carries two monitors and the
	# visitors' side a tray of press folders under the illuminated return.
	var desk = b.group(v(5.404, 0, 10.804))
	desk.shade(Vector3.ZERO, 5.187, 1.415)
	for layer in [[0.076, 0.151, 0.421, "bronze"], [0.433, 0.607, 0.512, "ivory"],
			[0.742, 0.049, 0.561, "veneer"], [0.786, 0.061, 0.581, "plaster"]]:
		var y = layer[0]
		var h = layer[1]
		var r = layer[2]
		var m = layer[3]
		desk.box(v(0, y, 0), v(3.726, h, 2 * r), m, 0, m == "ivory")
		for s in SIDES:
			desk.arc(v(s * 1.863, y, 0), 0.0001, r, h, s * HALF - HALF, s * HALF + HALF, m)
			if m == "ivory": desk.collider(v(s * 2.029, 0.41, 0), v(0.478, 0.811, 0.846))
	desk.box(v(0, 0.447, 0.53), v(3.054, 0.493, 0.074), "bronze", 0, false, 0.029)
	desk.box(v(0, 0.447, 0.578), v(2.998, 0.441, 0.032), "stone")
	for s in SIDES:
		desk.box(v(1.794 * s, 0.94, 0.299), v(0.103, 0.254, 0.439), "bronze")
		desk.monitor(v(s * 0.949, 0.818, 0.078), PI - s * 0.167, 2 if s > 0 else 1)
		desk.chair(v(s * 0.849, 0, -1.083), 0, "leather")
		_folio(desk, v(s * 1.859, 0.818, -0.181), 2 + s)
	desk.box(v(0, 1.104, 0.346), v(3.836, 0.092, 0.481), "ivory", 0, false, 0.041)
	desk.box(v(0, 1.055, 0.519), v(3.421, 0.021, 0.042), HONEY)
	_paper(desk, v(0, 1.151, 0.35), 0.127)
	var wall = b.group(v(5.404, 0, 8.023))
	_lining(wall, 0, 0.006, 5.948, 0.024, 4.21, "stone")
	_cred(wall, v(0, 0, 0.485), 5.911, 0, "ivory", "chrome")
	wall.box(v(0, 2.281, 0.126), v(5.154, 2.848, 0.109), "bronze", 0, false, 0.031)
	wall.box(v(0, 2.281, 0.193), v(5.109, 2.801, 0.051), "plaster")
	_line_sign(wall, "Public Affairs", 4.42, 2.358, 0.219, 0.229)
	for s in SIDES:
		wall.box(v(s * 2.702, 2.293, 0.094), v(0.03, 2.766, 0.042), HONEY)
		_double_spot(wall, 1.104 * s, 1.224, 4.094, v(0.943 * s, 2.24, 0.206), 1.647)
		_folio(wall, v(s * 2.161, 0.863, 0.523), s + 2)
		wall.beam(v(1.357 * s, 4.131, 2.816), v(1.357 * s, 2.836, 2.816), 0.011, "chrome")
	wall.box(v(0, 2.796, 2.816), v(3.662, 0.093, 0.229), "bronze", 0, false, 0.044)
	wall.box(v(0, 2.739, 2.816), v(3.581, 0.031, 0.162), "!fff4e8", 0, false, 0.014)
	_canopy(wall, 0, 2.559, 5.984, 4.251)
	wall.light(v(0, 2.572, 2.802), AMBER, 1.202, 5.367)


func _relations(b):
	_newsroom_shell(b)
	_media_reception(b)
	_turnaround(b, v(-5.228, 0, 15.294), 5.817, PI, 3, 4.121, -0.204)
	var wait = b.group(v(5.412, 0, 15.279), PI)
	_lining(wait, 0, -0.053, 5.674, 0.143, 3.68, "plaster")
	_cred(wait, v(0, 0, 0.427), 5.025, 0, "ivory", "chrome")
	_screen(wait, v(0, 2.293, 0.026), 3.493, 1.965, 2)
	_folio(wait, v(1.99, 0.862, 0.411), 3)
	_folio(wait, v(-1.412, 0.862, 0.489), 1)
	b.plant(v(-7.797, 0, 8.997), 1.893)
	b.light(v(-4.816, 3.29, 11.927), WARM, 1.411, 6.173)
	_canopy(b, -5.246, 11.713, 5.891, 5.891)
	_halo(b, v(-5.246, 4.133, 11.713), 1.483, 0.824, "chrome")
	# Two rooms open straight onto the lobby, away from the team desks.
	# Interview seating looks across a small recording table.
	var interview = b.group(v(-10.869, 0, 9.805))
	_rug(interview, 0, 0, 3.454, 2.968)
	for s in SIDES:
		_club(interview, v(s * 1.093, 0, -0.192), -s * 1.095, "ivory")
	_low_table(interview, v(0, 0, 0.324), 0.488)
	_meeting_camera(interview, v(0, 0.444, 0.324))
	interview.art(v(0, 2.229, -1.805), 2.808, 1.337, 0, 3)
	_halo(interview, v(0, 4.574, 0.467), 0.836, 1.103, "chrome")
	_cred(interview, v(0, 0, 5.089), 3.233, PI, "ivory", "chrome")
	_screen(interview.group(v(0, 0, 5.421), PI), v(0, 2.15, -0.27), 2.873, 1.618, 0)
	_tripod(interview, -0.317, 3.736, PI - 0.048)
	var printshop = b.group(v(12.81, 0, 11.71), -HALF)
	_cred(printshop, v(0, 0, 0.461), 6.339, 0, "ivory", "chrome")
	_pinboard(printshop, v(0, 2.056, 0.082), 5.021, 1.873, ["COPY", "LAYOUT", "PRINT"])
	for s in SIDES:
		_lamp(printshop, v(s * 2.558, 0.865, 0.42), 0.761)
		_folio(printshop, v(s * 1.367, 0.868, 0.427), 1 - s)
		_paper(printshop, v(s * 0.679, 0.87, 0.428), s * 0.029)
	_printer(b, v(10.578, 0, 8.842))
	_files(b, v(10.594, 0, 14.958), 2.731, PI, 6)
	_canopy(b, 10.98, 11.733, 2.842, 5.862)
	for s in SIDES:
		b.box(v(11.005 + s * 0.862, 4.113, 11.687), v(0.132, 0.039, 4.67), "glow")
	# Marketing and layout. One central island faces the campaign board.
	var marketing = b.group(v(-12.851, 0, 5.05), HALF)
	_pinboard(marketing, v(0, 2.167, 0.113), 4.587, 1.936, ["BRIEF", "PROOFS", "APPROVED"])
	_cred(marketing, v(0, 0, 0.461), 4.676, 0, "ivory", "chrome")
	_folio(marketing, v(-1.691, 0.866, 0.474), 3)
	_folio(marketing, v(1.229, 0.866, 0.509), 1)
	_workbench(b, v(-7.672, 0, 5.05), 2)
	_printer(b, v(-3.571, 0, 3.008))
	_canopy(b, -7.668, 5.05, 5.676, 4.406)
	for s in SIDES:
		b.box(v(-7.669 + s * 0.804, 4.103, 5.05), v(0.136, 0.041, 3.589), "!fff4e8")
	b.plant(v(-3.363, 0, 6.923), 1.757)
	# Public relations has two interview desks and a waiting bay at the far end.
	for i in 2:
		_officer(b, 6.693, 3.611 + i * 2.883, -HALF)
	_files(b, v(12.397, 0, 5.05), 4.544, -HALF, 3)
	b.art(v(12.998, 2.399, 5.05), 3.86, 1.519, -HALF, 4)
	_canopy(b, 6.711, 5.05, 5.395, 4.399)
	for i in 2:
		_double_spot(b, 9.21, 3.951 + 2.212 * i, 4.119, v(12.64, 2.327, 4.301 + 1.51 * i), 1.616)
	_club(b, v(10.19, 0, 3.175), -0.215, "ivory")
	_club(b, v(10.19, 0, 6.982), -2.853, "ivory")
	_low_table(b, v(10.182, 0, 5.076), 0.534)
	# Editorial. A low drafting bench at the back takes full-page proofs.
	_workbench(b, v(-6.818, 0, -0.625), 2)
	_canopy(b, -6.818, -0.625, 5.338, 4.385)
	var desk = b.group(v(-12.796, 0, -0.625), HALF)
	_screen_pair(desk.group(v(0, 0, -0.278)), 4.512, 2.376, 3)
	desk.desk(v(0, 0, 0.767), 4.397, 1.064, 0, "ivory")
	for s in SIDES:
		desk.chair(v(1.249 * s, 0, 1.79), PI)
		_folio(desk, v(1.799 * s, 0.763, 0.608), s + 2)
		_paper(desk, v(1.103 * s, 0.762, 0.947), 0.06)
		desk.lamp(v(s * 0.427, 0.764, 0.555))
		desk.box(v(s * 0.913, 4.103, 5.978), v(0.135, 0.039, 4.358), "glow")
	# Partnerships is laid out for a small delegation rather than desk work.
	var exchange = b.group(v(7.637, 0, -0.625), -HALF)
	_rug(exchange, 0, 0, 4.585, 6.454)
	_conference(exchange, 4.438, 1.717, 3, "ivory", false)
	_meeting_camera(exchange, v(0, 0.828, 0))
	_canopy(exchange, 0, 0, 3.182, 5.713)
	_halo(exchange, v(0, 4.111, 0), 1.113, 1.019, "chrome")
	_whiteboard(exchange, v(0, 2.096, -5.094), 4.267, 2.079)
	_cred(exchange, v(0, 0, -4.739), 4.271, 0, "ivory", "chrome")
	# Studio, edit bay and monitoring station. Both control-room doorways
	# stay clear of the rear screening and green room approaches.
	var studio = b.group(v(-12.741, 0, -6.275), HALF)
	_lining(studio, 0, 0.024, 5.318, 0.048, 4.372, "#756f67")
	_screen(studio, v(0, 2.249, 0.103), 3.376, 1.894, 2)
	_rug(studio, 0, 1.871, 4.705, 3.401, "fabric")
	for s in SIDES:
		studio.box(v(s * 2.112, 2.147, 0.157), v(0.776, 4.209, 0.15), "fabric", 0, false, 0.067)
		studio.box(v(s * 1.778, 2.244, 0.241), v(0.025, 3.884, 0.022), HONEY)
		_club(studio, v(s * 1.155, 0, 1.351), -s * 0.651, "ivory")
		_tripod(studio, s * 1.986, 2.588, PI + s * 0.594, true)
	_tripod(studio, -0.869, 5.047, PI - 0.196)
	_low_table(studio, v(0, 0, 1.917), 0.552, "ivory")
	_cup(studio, v(-0.221, 0.445, 1.846))
	_cup(studio, v(0.24, 0.445, 1.823))
	_canopy(b, -9.893, -6.275, 4.75, 4.114, 3.955, FOG)
	_cred(b, v(-4.48, 0, -3.989), 3.229, PI, "ivory", "chrome")
	_production(b)
	_files(b, v(4.979, 0, -3.996), 3.664, PI, 4)
	_turnaround(b, v(-8.792, 0, -15.294), 6.911, 0, 4, 4.6, -0.204)
	_cred(b, v(-12.416, 0, -11.501), 3.26, HALF, "ivory", "chrome")
	_cup(b, v(-12.417, 0.865, -11.628))
	_lamp(b, v(-12.378, 0.864, -12.617), 0.804)
	_halo(b, v(-8.792, 4.59, -12.267), 1.315, 1.182, "chrome")
	var cinema = b.group(v(8.79, 0, -15.312))
	_lining(cinema, 0, 0.04, 7.928, 0.087, 4.268, SUEDE)
	_screen(cinema, v(0, 2.278, 0.118), 4.767, 2.681, 0)
	for s in SIDES:
		cinema.box(v(s * 2.786, 0.78, 0.362), v(0.327, 1.551, 0.392), "ink", 0, true, 0.057)
		for y in [0.352, 0.737, 1.122]:
			cinema.beam(v(s * 2.786, y, 0.532), v(s * 2.786, y, 0.572), 0.113, "bronze")
		cinema.box(v(s * 2.248, 4.543, 3.021), v(0.054, 0.108, 4.563), "glow")
	cinema.sofa(v(0, 0, 3.879), 4.485, PI, "fabric")
	_low_table(cinema, v(0, 0, 2.315), 0.562, "ivory")


func _small_office(b, id):
	_cove(b, 0, 0, b.w, b.d, 0.309, 0.437)
	var single = id == "office1"
	var back = b.group(v(0, 0, -4.836))
	if single:
		_lining(back, 0, 0, 9.43, 0.043, 4.193, "stone")
		# Personal study with a continuous filing wall and a single wide desk.
		_lining(back, 0, 0.098, 4.867, 0.046, 3.768, "plaster")
		back.art(v(0, 2.163, 0.173), 3.669, 1.603, 0, 5)
		_cred(back, v(0, 0, 0.601), 4.714, 0, "ivory", "veneer")
		_armillary(back, v(1.634, 0.864, 0.589), 0.285)
		_lamp(back, v(-1.771, 0.864, 0.516), 0.823)
		for s in SIDES:
			back.books(v(s * 3.481, 0, 0.34), 1.693, 3.254)
			back.box(v(s * 2.554, 1.899, 0.269), v(0.088, 3.751, 0.208), "veneer")
			back.box(v(s * 2.453, 1.874, 0.234), v(0.025, 3.713, 0.039), "brass")
			_double_spot(back, s * 1.077, 1.526, 4.525, v(s * 0.816, 2.18, 0.234), 1.455)
			var side = b.group(v(s * 4.722, 0, 0), -s * HALF)
			if s < 0:
				side.sofa(v(0, 0, 0.778), 3.37, 0, "leather")
				_relief(side, 0, -0.17, 4.077, 0.747, 2.819)
				_lamp(side, v(2.127, 0, 0.799))
			else:
				_screen(side, v(0, 2.167, -0.171), 3.474, 1.956, 1)
				_cred(side, v(0, 0, 0.445), 4.511, 0, "ivory", "veneer")
				_folio(side, v(-1.681, 0.866, 0.431), 1)
			b.light(v(s * 1.633, 2.928, -0.232), AMBER, 0.99, 4.764)
		_rug(b, 0, -0.831, 5.567, 5.731)
		b.desk(v(0, 0, -1.652), 3.333, 1.071, PI, "ivory")
		b.box(v(0, 0.427, -1.201), v(3.033, 0.491, 0.161), "bronze")
		b.box(v(0, 0.427, -1.115), v(2.939, 0.424, 0.023), "stone")
		b.box(v(0, 0.599, -1.099), v(2.961, 0.068, 0.029), "veneer")
		b.monitor(v(-0.751, 0.761, -1.477), PI + 0.288, 2)
		b.lamp(v(1.351, 0.763, -1.538))
		_cup(b, v(0.592, 0.764, -1.883))
		_paper(b, v(0.046, 0.761, -1.934), PI)
		_club(b, v(0, 0, -2.736))
		for s in SIDES:
			_club(b, v(s * 0.866, 0, -0.182), PI + s * 0.297, "ivory")
		_canopy(b, 0, -0.619, 5.452, 5.832)
		_umbrella_light(b, v(0, 4.115, -1.056), 0.917)
	else:
		# Two freestanding desks with a document pedestal and a visitor
		# opposite each. Independent lights leave a wide central approach.
		_lining(back, 0, 0.089, 2.152, 0.181, 3.579, "#7e7368")
		back.box(v(0, 2.087, 0.172), v(1.716, 2.779, 0.059), "stone")
		back.books(v(0, 0, 0.392), 1.716, 3.243)
		for s in SIDES:
			var x = 2.362 * s
			_cred(back, v(s * 2.805, 0, 0.531), 3.138, 0, "ivory", "veneer")
			_folio(back, v(s * 2.188, 0.863, 0.604), s + 2)
			_rug(b, x, -0.681, 3.609, 5.717, "fabric" if s > 0 else "carpet")
			var desk = b.group(v(x, 0, -0.979), -s * 0.129)
			desk.desk(Vector3.ZERO, 2.649, 1.026, PI, "ivory")
			desk.box(v(0, 0.657, 0), v(2.61, 0.063, 1.003), "veneer")
			desk.box(v(0, 0.404, 0.376), v(2.335, 0.459, 0.141), "stone")
			desk.box(v(0, 0.412, 0.454), v(2.227, 0.038, 0.033), "chrome")
			desk.box(v(s * 0.874, 0.368, -0.081), v(0.461, 0.61, 0.796), "bronze")
			for i in 3:
				desk.box(v(s * 0.874, 0.178 + i * 0.187, -0.491), v(0.428, 0.169, 0.047), "ivory")
			desk.chair(v(0, 0, -1.129), 0, "leather")
			desk.monitor(v(s * 0.452, 0.761, 0.203), PI - s * 0.259, 3 if s > 0 else 1)
			desk.lamp(v(s * 1.039, 0.761, 0.102))
			_paper(desk, v(-s * 0.251, 0.763, -0.224), PI - s * 0.165)
			_folio(desk, v(-s * 0.926, 0.762, 0.163), 1 + s)
			_club(desk, v(-s * 0.29, 0, 1.484), PI + s * 0.267, "fabric")
			_canopy(b, x, -0.932, 3.342, 6.197)
			_halo(b, v(x, 4.101, -1.133), 0.811, 0.889, "chrome")
			b.light(v(x, 2.97, -0.681), WARM, 1.133, 4.823)
			var side = b.group(v(4.757 * s, 0, 0.138), -s * HALF)
			if s < 0:
				_pinboard(side, v(0, 2.167, 0.142), 3.791, 1.889, ["TODAY", "REVIEW", "NEXT"])
				_printer(b, v(-3.692, 0, 3.734))
			else:
				side.art(v(0, 2.211, -0.141), 3.921, 1.611, 0, 3)
				b.plant(v(3.774, 0, 3.624), 1.955)
			_double_spot(side, 0, 1.283, 4.103, v(0, 2.213, 0.157), 1.584)


func _umbrella_light(b, pos, drop):
	b.cyl(pos, 0.139, 0.052, "brass")
	b.beam(pos, pos - v(0, drop, 0), 0.017, "chrome")
	b.cyl(pos - v(0, drop, 0), 0.771, 0.301, "ivory", false, 48, 0.58)
	b.cyl(pos - v(0, drop + 0.15, 0), 0.748, 0.018, "glow", false, 48)
	b.ring(pos - v(0, drop + 0.143, 0), 0.769, 0.016, "brass")


func _spillway(g, finish, top, radius):
	var holder = g.group(v(0, top, 0.501))
	holder.scale.z = 0.387 / radius
	holder.xf = g.xf * holder.transform
	# Cast travertine bowls on tapered wall brackets, with lit outlet lips.
	g.box(v(0, top - 0.287, 0.356), v(0.448, 0.331, 0.479), "bronze", 0, false, 0.045)
	holder.cyl(v(0, -0.241, 0), radius * 0.31, 0.131, "chrome", false, 64, radius * 0.69)
	holder.cyl(v(0, -0.141, 0), radius * 0.684, 0.107, "tile", false, 64, radius * 0.963)
	holder.cyl(v(0, -0.068, 0), radius * 0.958, 0.054, "chrome", false, 64, radius)
	holder.cyl(v(0, -0.026, 0), radius, 0.031, "glow", false, 64)
	holder.cyl(v(0, -0.001, 0), radius, 0.021, "chrome", false, 64)
	holder.cyl(v(0, 0.011, 0), radius * 0.947, 0.008, "#93b9ac", false, 64)
	# The falling water curves from the outlet to the pool under gravity.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drop = top - 0.416
	for i in range(27):
		for j in range(24):
			for k in [0, 1, 2, 2, 1, 3]:
				var u = float(i + k % 2) / 27.0
				var t = float(j + (k >> 1)) / 24.0
				var a = (u - 0.5) * 1.388
				var x = radius * sin(a) * (1.0 - t * 0.204)
				var y = top + 0.017 - drop * t * t
				var z = 0.5 + 0.381 * cos(a) + 0.412 * t
				st.set_uv(Vector2(u, t))
				st.set_normal(v(t * sin(a) * drop, 0.412, t * 2.0 * drop).normalized())
				st.add_vertex(v(x, y, z))
	st.index()
	g._place(st.commit(), finish, Basis.IDENTITY, Vector3.ZERO)
	g.box(v(0, 0.422, 1.244), v(0.842, 0.031, 0.108), "!fff5e2")
	g.spot(v(0, 0.625, 0.902), v(0, 2.514, 0.188), WARM, 1.235, 4.098, 28)


func _water_wall(b):
	# An inset bronze wall breaks into a shallow rhythm of flutes behind
	# three moving streams, leaving the entire service aisle clear.
	var sheet = ShaderMaterial.new()
	sheet.shader = preload("res://art/suites_water.gdshader")
	var pool = sheet.duplicate()
	sheet.render_priority = 1
	pool.set_shader_parameter("pool", true)
	b.box(v(0, 2.18, 0.071), v(6.607, 4.282, 0.163), "#74695f")
	for n in 65:
		var x = (n - 32) * 0.1
		var reach = 0.087 + 0.046 * cos(3.102 * x)
		b.box(v(x, 2.23, 0.172), v(0.076, 3.835, reach), "bronze", 0, false, 0.034)
	for s in SIDES:
		b.box(v(s * 3.403, 2.19, 0.098), v(0.341, 4.373, 0.354), "stone", 0, false, 0.054)
		b.box(v(s * 3.231, 2.18, 0.232), v(0.054, 3.782, 0.116), "brass")
		b.box(v(s * 3.184, 2.18, 0.221), v(0.042, 3.793, 0.084), HONEY)
	b.box(v(0, 4.338, 0.601), v(7.553, 0.522, 1.304), "plaster")
	b.box(v(0, 4.026, 0.783), v(7.451, 0.103, 1.01), "tile", 0, false, 0.043)
	b.box(v(0, 3.972, 0.462), v(6.536, 0.029, 0.111), "glow")
	# The basin has a recessed plinth and a separate bullnose cap.
	b.shade(v(0, 0, 1.21), 7.221, 1.706)
	b.box(v(0, 0.088, 0.857), v(6.524, 0.161, 1.479), "bronze", 0, true, 0.074)
	b.box(v(0, 0.173, 0.857), v(6.551, 0.029, 1.497), HONEY, 0, false, 0.013)
	b.box(v(0, 0.281, 0.861), v(6.745, 0.197, 1.659), "stone", 0, true, 0.079)
	b.box(v(0, 0.393, 0.898), v(6.421, 0.048, 1.447), "#526761")
	b.quad(v(0, 0.45, 0.898), 6.431, 1.456, pool, v(-HALF, 0, 0))
	b.box(v(0, 0.413, 1.673), v(6.773, 0.163, 0.173), "tile", 0, true, 0.063)
	b.box(v(0, 0.424, 1.761), v(6.603, 0.025, 0.017), "brass")
	for s in SIDES:
		b.box(v(3.272 * s, 0.417, 0.943), v(0.194, 0.154, 1.526), "tile", 0, true, 0.041)
	for i in range(-1, 2):
		_spillway(b.group(v(i * 2.03, 0, 0)), sheet, 2.737 if i == 0 else 1.994, 0.847 if i == 0 else 0.715)
	for n in 45:
		var q = 0.058 + 0.043 * sin(n * 0.723)
		var x = (n - 22) * 0.139
		var z = 0.533 + cos(n * 3.713) * 0.119
		b.ball(v(x, 0.426, z), v(q * 1.418, q * 0.79, q), "ivory" if n % 3 else "stone")


func _espresso(b):
	_lining(b, 0, 0, 7.911, 0.048, 4.141, "stone")
	# A full-depth stone deck carries the machine, group heads and trays.
	b.box(v(0, 0.067, 0.648), v(7.391, 0.134, 0.948), "bronze")
	b.box(v(0, 0.464, 0.668), v(7.498, 0.674, 1.083), "chrome", 0, true)
	for j in 12:
		var cx = (j - 5.5) * 0.624
		b.box(v(cx, 0.466, 1.214), v(0.614, 0.647, 0.048), "ivory")
		b.box(v(cx, 0.718, 1.253), v(0.262, 0.024, 0.038), "brass")
	b.box(v(0, 0.833, 0.702), v(7.559, 0.066, 1.234), "tile", 0, true, 0.019)
	_frost(b, v(0, 2.23, 0.167), 7.051, 2.581)
	b.box(v(0, 1.21, 0.615), v(1.746, 0.688, 0.521), "chrome", 0, false, 0.133)
	b.box(v(0, 1.143, 0.868), v(1.549, 0.477, 0.231), "bronze", 0, false, 0.062)
	b.box(v(0, 0.899, 1.023), v(1.609, 0.066, 0.441), "chrome", 0, false, 0.023)
	b.box(v(0, 0.942, 1.102), v(1.525, 0.021, 0.241), "ink")
	for j in 42:
		b.box(v((j - 20.5) * 0.036, 0.957, 1.104), v(0.022, 0.012, 0.235), "chrome")
	b.box(v(0, 1.464, 0.862), v(1.771, 0.217, 0.492), "chrome", 0, false, 0.06)
	for k in 3:
		var x = (k - 1) * 0.445
		b.cyl(v(x, 1.324, 1.011), 0.089, 0.127, "chrome")
		b.beam(v(x, 1.325, 1.046), v(x + 0.182, 1.315, 1.239), 0.023, "bronze")
		b.beam(v(x, 1.464, 1.103), v(x, 1.464, 1.129), 0.039, "glow")
		_cup(b, v(x, 0.967, 1.057))
	for s in SIDES:
		for i in 3:
			var y = 1.365 + 0.578 * i
			b.box(v(s * 2.336, y, 0.481), v(2.246, 0.071, 0.39), "chrome", 0, false, 0.03)
			b.box(v(s * 2.335, y - 0.041, 0.587), v(2.171, 0.019, 0.041), "glow")
			for j in 6:
				var x = s * (1.546 + 0.315 * j)
				var h = 0.204 + 0.064 * ((i * 6 + j) % 3)
				var mat = "ivory" if (i + j) % 3 else "stone"
				b.cyl(v(x, y + h / 2 + 0.036, 0.464), 0.101, h, mat, false, 18, 0.092)
				b.cyl(v(x, y + h + 0.054, 0.464), 0.094, 0.036, "brass", false, 18)
				b.box(v(x, y + h / 2 + 0.036, 0.554), v(0.111, 0.071, 0.014), "stone")
		for i in 3:
			_cup(b, v(s * (1.756 + i * 0.244), 0.867, 0.914))
		b.flowers(v(s * 2.928, 0.869, 0.747))
	# A small menu, grinder, and a pitcher station sit within reach of the group heads.
	b.letters(v(0, 2.401, 0.267), "Tea & Coffee", 0.143, 1.224, "sign")
	b.box(v(-1.148, 1.038, 0.684), v(0.294, 0.34, 0.349), "chrome", 0, false, 0.029)
	b.box(v(-1.148, 0.891, 0.89), v(0.298, 0.05, 0.254), "bronze")
	b.box(v(-1.148, 1.171, 0.922), v(0.218, 0.103, 0.207), "bronze", 0, false, 0.024)
	b.cyl(v(-1.148, 1.316, 0.686), 0.075, 0.215, "leather", false, 24, 0.162)
	b.cyl(v(-1.148, 1.441, 0.686), 0.167, 0.035, "bronze")
	for i in 2:
		var cx = 1.138 + i * 0.316
		b.cyl(v(cx, 0.953, 0.815), 0.079, 0.172, "chrome", false, 24, 0.067)
		b.ring(v(cx + 0.071, 0.966, 0.815), 0.042, 0.01, "chrome", v(HALF, 0, 0))
	# Rounded, ribbed front to the tea counter.
	b.box(v(0, 0.418, 2.76), v(6.527, 0.823, 0.786), "plaster", 0, true, 0.155)
	b.box(v(0, 0.872, 2.76), v(6.722, 0.099, 1.076), "tile", 0, true, 0.047)
	for j in 9:
		b.box(v(0, 0.119 + j * 0.071, 3.181), v(6.288, 0.041, 0.094), "stone")
	b.box(v(0, 0.77, 3.222), v(6.274, 0.067, 0.076), "veneer")
	b.box(v(0, 0.812, 3.232), v(6.285, 0.019, 0.031), "glow")
	# The central serving spot stays clear for approaching on foot.
	for s in SIDES:
		for dx in [0.866, 2.399]:
			_stool(b, v(s * dx, 0, 3.613))
			_cup(b, v(s * dx, 0.925, 3.052))
	for i in range(-1, 2):
		_pendant(b, v(i * 2.392, b.h, 2.819), 1.772)
	b.box(v(0, 0.937, 3.031), v(0.473, 0.034, 0.299), "bronze", 0, false, 0.016)
	_cup(b, v(0, 0.955, 3.031))
	for j in SIDES:
		b.spot(v(j * 1.927, 4.233, 1.757), v(j * 1.807, 1.863, 0.416), WARM, 1.598, 4.379, 36)


func _crescent(b):
	# Upholstered curved settee on a flush round stone inlay. Each cushion has
	# a separate anchor facing the centre of the curve.
	b.cyl(v(0, 0.013, 0), 2.303, 0.024, "tile", false, 96)
	b.ring(v(0, 0.024, 0), 2.203, 0.011, "brass")
	b.ring(v(0, 0.024, 0), 2.153, 0.004, "bronze")
	var sweep = 1.133
	b.arc(v(0, 0.114, 0), 1.326, 1.931, 0.181, -sweep, sweep, "veneer")
	b.arc(v(0, 0.247, 0), 1.267, 1.997, 0.178, -sweep, sweep, "stone", true)
	b.arc(v(0, 0.551, 0), 1.847, 2.012, 0.619, -sweep, sweep, "ivory", true)
	b.arc(v(0, 0.872, 0), 1.842, 2.016, 0.029, -sweep, sweep, "chrome")
	for i in 5:
		var a = lerpf(-sweep, sweep, i / 5.0)
		var end = lerpf(-sweep, sweep, (i + 1) / 5.0)
		var center = (a + end) / 2
		b.arc(v(0, 0.407, 0), 1.209, 1.847, 0.167, a + 0.007, end - 0.007, "fabric")
		b.arc(v(0, 0.628, 0), 1.738, 1.861, 0.417, a + 0.007, end - 0.007, "fabric")
		var dir = v(sin(center), 0, cos(center))
		b.seat(dir * 1.509, center + PI)
		b.shade(dir * 1.637 + v(0, 0.012, 0), 0.912, 0.915, center)
		b.box(dir * 1.688 + v(0, 0.546, 0), v(0.623, 0.158, 0.108), "ivory", center, false, 0.051)
	_low_table(b, Vector3.ZERO, 0.676)
	_folio(b, v(-0.266, 0.449, 0.066), 1)
	b.flowers(v(0.241, 0.448, -0.061))
	b.cyl(v(0, 3.742, 0), 1.646, 0.047, "ivory", false, 72)
	b.ring(v(0, 3.721, 0), 1.607, 0.021, HONEY)
	b.ring(v(0, 3.721, 0), 1.495, 0.009, "brass")
	for i in 5:
		var a = TAU * i / 5.0
		b.downlight(v(1.024 * sin(a), 3.718, 1.024 * cos(a)), 0.076)
	b.light(v(0, 3.111, 0), AMBER, 0.831, 3.739)


func _dining_chair(b, pos, yaw):
	# Splayed satin legs and a wrap-around upholstered shell.
	var c = b.group(pos, yaw)
	c.shade(v(0, 0.016, 0), 0.672, 0.667)
	for s in SIDES:
		for t in SIDES:
			c.beam(v(0.241 * s, 0.017, 0.229 * t), v(0.187 * s, 0.421, 0.161 * t), 0.021, "bronze")
			c.cyl(v(0.241 * s, 0.025, 0.229 * t), 0.024, 0.041, "brass", false, 12)
	c.box(v(0, 0.394, 0.049), v(0.504, 0.066, 0.401), "veneer", 0, true, 0.032)
	c.cushion(v(0, 0.454, 0.079), v(0.512, 0.123, 0.418), "ivory")
	c.arc(v(0, 0.648, -0.025), 0.256, 0.319, 0.472, PI - 1.321, PI + 1.321, "leather")
	c.arc(v(0, 0.894, -0.025), 0.256, 0.319, 0.026, PI - 1.321, PI + 1.321, "brass")
	c.cushion(v(0, 0.719, -0.209), v(0.304, 0.317, 0.102), "ivory", v(-0.107, 0, 0))
	c.collider(v(0, 0.65, -0.212), v(0.517, 0.447, 0.161))
	c.seat(Vector3.ZERO)


func _place_setting(b, x, z, yaw):
	var p = b.group(v(x, 0.778, z), yaw)
	p.box(v(0, 0.001, 0), v(0.483, 0.006, 0.36), "fabric")
	p.cyl(v(0, 0.014, 0), 0.144, 0.022, "ivory", false, 28, 0.16)
	p.cyl(v(0, 0.029, 0), 0.134, 0.013, "white", false, 28, 0.145)
	p.ring(v(0, 0.036, 0), 0.132, 0.0035, "brass")
	p.box(v(0, 0.047, 0), v(0.097, 0.022, 0.216), "ivory", 0, false, 0.011)
	p.box(v(0, 0.059, -0.038), v(0.097, 0.007, 0.037), "brass")
	for s in SIDES:
		p.box(v(s * 0.197, 0.015, 0.032), v(0.016, 0.013, 0.205), "chrome")
	p.box(v(0.201, 0.015, -0.071), v(0.026, 0.008, 0.114), "chrome")
	for i in 4:
		p.box(v(-0.215 + 0.011 * i, 0.013, -0.083), v(0.006, 0.009, 0.049), "chrome")
	p.cyl(v(0.171, 0.005, -0.249), 0.042, 0.009, "chrome", false, 16)
	p.cyl(v(0.171, 0.058, -0.249), 0.006, 0.103, "chrome", false, 10)
	p.cyl(v(0.171, 0.153, -0.249), 0.026, 0.104, "glass", false, 18, 0.054)
	p.cyl(v(0.171, 0.128, -0.249), 0.025, 0.049, "#997358", false, 18, 0.038)
	p.ring(v(0.171, 0.204, -0.249), 0.054, 0.0025, "chrome")


func _candle(b, pos):
	var c = b.group(pos)
	c.cyl(v(0, 0.018, 0), 0.102, 0.035, "bronze")
	c.cyl(v(0, 0.118, 0), 0.088, 0.184, "ivory", false, 24, 0.069)
	c.cyl(v(0, 0.222, 0), 0.07, 0.023, HONEY)
	c.ball(v(0, 0.243, 0), v(0.069, 0.118, 0.069), HONEY)
	c.cyl(v(0, 0.194, 0), 0.107, 0.367, "glass", false, 28, 0.113)
	c.ring(v(0, 0.377, 0), 0.112, 0.007, "brass")


func _restaurant_table(b, x, z):
	var c = b.group(v(x, 0, z))
	_round_meeting(c, Vector3.ZERO, 0.922, 0, "plaster")
	for i in 4:
		var settee = c.group(Vector3.ZERO, PI * 0.25 + HALF * i)
		_dining_chair(settee, v(0, 0, 1.307), PI)
		_place_setting(settee, 0, 0.649, 0)
	_candle(c, v(0, 0.779, 0))
	_umbrella_light(c, v(0, 4.088, 0), 1.514)
	c.spot(v(0, 2.389, 0), v(0, 0.774, 0), AMBER, 1.124, 3.361, 41)


func _booth(b, x, z, yaw):
	var c = b.group(v(x, 0, z), yaw)
	c.shade(v(0, 0.01, 1.806), 3.179, 3.639)
	_relief(c, 0, -0.152, 3.331, 0.676, 2.927)
	c.sofa(v(0, 0, 0.635), 3.205, 0, "leather")
	for s in SIDES:
		c.box(v(1.709 * s, 0.708, 1.714), v(0.124, 1.401, 2.891), "stone", 0, true, 0.047)
		c.box(v(1.709 * s, 1.425, 1.714), v(0.151, 0.068, 2.903), "veneer", 0, false, 0.031)
		c.box(v(1.709 * s, 1.47, 1.714), v(0.106, 0.034, 2.881), "brass")
		_dining_chair(c, v(0.998 * s, 0, 3.139), PI)
		_place_setting(c, 0.998 * s, 2.576, 0)
		_place_setting(c, 0.998 * s, 2.128, PI)
		c.cyl(v(0.998 * s, 0.063, 2.352), 0.314, 0.091, "chrome")
		c.cyl(v(0.998 * s, 0.379, 2.352), 0.073, 0.631, "bronze")
		c.box(v(0.998 * s, 0.701, 2.352), v(0.932, 0.067, 0.897), "veneer", 0, true, 0.032)
		c.box(v(0.998 * s, 0.748, 2.352), v(0.952, 0.06, 0.937), "ivory", 0, false, 0.027)
		_candle(c, v(1.32 * s, 0.779, 2.35))
	_pendant(c, v(0, 4.58, 2.35), 2.062)
	c.light(v(0, 2.326, 2.386), AMBER, 0.687, 3.943)


func _plate_stack(g, p, n, r = 0.151):
	for j in n:
		var y = p + v(0, 0.014 + 0.026 * j, 0)
		g.cyl(y, r * 0.8, 0.028, "ivory", false, 24, r)
		g.cyl(y + v(0, 0.015, 0), r * 0.777, 0.004, "plaster", false, 24)


func _stockpot(g, p, h):
	var m = g.group(p)
	m.cyl(v(0, h / 2, 0), 0.148, h, "chrome", false, 32, 0.164)
	m.ring(v(0, h, 0), 0.163, 0.009, "bronze")
	m.cyl(v(0, h + 0.014, 0), 0.157, 0.02, "chrome", false, 32, 0.091)
	m.cyl(v(0, h + 0.031, 0), 0.045, 0.024, "ink", false, 16, 0.051)
	for s in SIDES:
		m.box(v(0.193 * s, h * 0.742, 0), v(0.087, 0.029, 0.079), "ink", 0, false, 0.013)


func _hot_line(g, steel):
	# Burners, griddle and paired ovens share one continuous cooking suite.
	g.box(v(0, 0.422, 0.721), v(4.038, 0.773, 1.101), steel, 0, true, 0.023)
	g.box(v(0, 0.853, 0.734), v(4.084, 0.106, 1.136), "chrome", 0, false, 0.028)
	g.box(v(0, 0.732, 1.281), v(4.081, 0.159, 0.051), "ink")
	g.box(v(0, 0.145, 1.273), v(4.014, 0.14, 0.053), "bronze")
	g.box(v(0, 1.488, 0.101), v(4.374, 1.884, 0.166), steel)
	for i in 8:
		var x = (i - 3.5) * 0.497
		g.beam(v(x, 0.733, 1.303), v(x, 0.733, 1.328), 0.056, "chrome")
		g.beam(v(x, 0.733, 1.321), v(x, 0.733, 1.367), 0.045, "bronze")
		g.box(v(x, 0.75, 1.369), v(0.008, 0.036, 0.012), "ivory")
		g.beam(v(x + 0.109, 0.739, 1.303), v(x + 0.109, 0.739, 1.315), 0.014, "#d19a6b")
	for i in 4:
		var x = (i - 1.5) * 0.996
		g.box(v(x, 0.43, 1.281), v(0.967, 0.401, 0.047), "chrome", 0, false, 0.012)
		g.box(v(x, 0.383, 1.305), v(0.796, 0.227, 0.016), "ink")
		g.beam(v(x - 0.398, 0.566, 1.384), v(x + 0.398, 0.566, 1.384), 0.022, "bronze")
		for s in SIDES:
			g.beam(v(x + s * 0.373, 0.566, 1.299), v(x + s * 0.373, 0.566, 1.384), 0.021, "chrome")
	for i in 6:
		for j in 2:
			var p = v((i - 2.5) * 0.496, 0.913, 0.492 + j * 0.497)
			g.box(p, v(0.487, 0.025, 0.487), "ink")
			g.cyl(p + v(0, 0.021, 0), 0.124, 0.025, "bronze", false, 24)
			g.ring(p + v(0, 0.034, 0), 0.127, 0.013, "black")
			for k in range(4):
				var grate = g.group(p, k * HALF)
				grate.box(v(0.168, 0.051, 0), v(0.154, 0.032, 0.024), "black")
			if i == 1 and j == 1 or i == 3 and j == 0:
				_stockpot(g, p + v(0, 0.067, 0), 0.267 if i == 3 else 0.129)
	for s in SIDES:
		g.box(v(s * 1.747, 0.922, 0.743), v(0.47, 0.045, 1.006), "bronze")
		for i in 8:
			g.box(v(s * 1.747 + (i - 3.5) * 0.05, 0.951, 0.743), v(0.011, 0.018, 0.986), "ink")
	# Freestanding extract plenum with two flues, inclined grease baffles,
	# warm task luminaires and a lower drip rail.
	for s in SIDES:
		g.box(v(s * 1.027, 3.522, 0.682), v(1.318, 2.155, 0.789), steel, 0, false, 0.065)
		for y in [2.733, 4.005, 4.415]:
			g.box(v(s * 1.027, y, 0.684), v(1.341, 0.034, 0.819), "chrome", 0, false, 0.014)
	g.box(v(0, 2.504, 0.834), v(4.533, 0.163, 1.609), steel, 0, false, 0.021)
	g.box(v(0, 2.323, 1.519), v(4.563, 0.453, 0.246), "chrome", 0, false, 0.034)
	g.box(v(0, 2.141, 1.637), v(4.538, 0.031, 0.038), "bronze")
	g.box(v(0, 2.214, 1.644), v(4.516, 0.031, 0.014), "ink")
	for s in SIDES:
		g.box(v(s * 2.245, 2.307, 0.808), v(0.065, 0.407, 1.479), steel)
		g.box(v(s * 1.056, 2.093, 1.49), v(1.957, 0.039, 0.123), "glow")
		g.spot(v(s * 1.055, 2.041, 1.253), v(s * 0.989, 0.936, 0.758), WARM, 0.692, 2.206, 47)
	var grille = g.group(v(0, 2.148, 0.693))
	grille.rotation.x = 0.559
	grille.xf = g.xf * grille.transform
	grille.box(Vector3.ZERO, v(4.441, 0.084, 1.167), "ink")
	for i in 49:
		grille.box(v((i - 24) * 0.089, 0, 0), v(0.057, 0.127, 1.161), steel, 0, false, 0.014)
	grille.box(v(0, -0.028, 0.598), v(4.42, 0.095, 0.043), "chrome")
	# Utensil rail with alternating ladles and frying pans.
	g.beam(v(-1.974, 1.711, 0.316), v(1.974, 1.711, 0.316), 0.024, "chrome")
	for s in SIDES:
		g.beam(v(s * 1.898, 1.709, 0.158), v(s * 1.898, 1.709, 0.316), 0.024, "chrome")
		for k in 3:
			var x = s * (0.736 + 0.413 * k)
			g.ring(v(x, 1.711, 0.316), 0.046, 0.009, "bronze", v(0, 0, HALF))
			g.beam(v(x, 1.67, 0.316), v(x, 1.364, 0.316), 0.016, "ink")
			if k == 1:
				g.beam(v(x, 1.339, 0.284), v(x, 1.339, 0.389), 0.158, "bronze")
				g.beam(v(x, 1.339, 0.388), v(x, 1.339, 0.402), 0.131, "chrome")
			else:
				g.ball(v(x, 1.323, 0.318), v(0.137, 0.138, 0.099), "chrome")


func _wash_line(g, steel):
	# Sunk steel basins, drained board and high arch taps.
	g.box(v(0, 0.347, 0.686), v(3.964, 0.564, 1.021), steel, 0, true, 0.024)
	g.box(v(0, 0.431, 1.218), v(3.983, 0.708, 0.053), "chrome", 0, true)
	for i in 5:
		g.box(v((i - 2) * 0.791, 0.43, 1.246), v(0.771, 0.669, 0.031), steel)
		g.box(v((i - 2) * 0.791, 0.701, 1.294), v(0.311, 0.023, 0.057), "chrome")
	g.box(v(0, 0.856, 1.208), v(4.006, 0.121, 0.145), "chrome", 0, true, 0.011)
	g.box(v(0, 0.856, 0.263), v(4.006, 0.121, 0.318), "chrome", 0, false, 0.011)
	g.box(v(0, 0.866, 0.779), v(0.086, 0.101, 0.719), "chrome")
	for s in SIDES:
		var x = 0.564 * s
		g.box(v(x, 0.641, 0.776), v(1.042, 0.054, 0.725), "bronze")
		g.cyl(v(x, 0.669, 0.689), 0.069, 0.006, "ink", false, 20)
		for j in SIDES:
			g.box(v(x + j * 0.518, 0.751, 0.778), v(0.041, 0.26, 0.731), steel)
			g.box(v(x, 0.75, 0.78 + 0.349 * j), v(1.04, 0.258, 0.026), steel)
		g.box(v(s * 1.544, 0.856, 0.777), v(0.917, 0.121, 0.714), "chrome")
		for n in 8:
			g.box(v(s * 1.544, 0.921, 0.778 + (n - 3.5) * 0.077), v(0.786, 0.009, 0.018), "bronze")
		g.cyl(v(x, 1.114, 0.308), 0.023, 0.394, "chrome", false, 16)
		for n in 12:
			var a = n * PI / 12.0
			var q = (n + 1) * PI / 12.0
			g.beam(v(x, 1.308 + 0.171 * sin(a), 0.479 - 0.171 * cos(a)),
					v(x, 1.308 + 0.171 * sin(q), 0.479 - 0.171 * cos(q)), 0.023, "chrome")
		g.cyl(v(x, 1.269, 0.651), 0.032, 0.091, "bronze", false, 16)
		g.cyl(v(x + s * 0.163, 0.957, 0.311), 0.033, 0.081, "ink", false, 16)
		g.beam(v(x + s * 0.163, 0.982, 0.311), v(x + s * 0.167, 1.068, 0.493), 0.015, "chrome")
	for j in 2:
		var y = 1.817 + j * 0.437
		g.box(v(0, y, 0.39), v(3.841, 0.057, 0.559), "chrome", 0, false, 0.016)
		g.box(v(0, y - 0.035, 0.575), v(3.618, 0.016, 0.045), "glow")
		for t in SIDES:
			g.box(v(t * 1.639, y + 0.105, 0.185), v(0.035, 0.214, 0.122), "bronze")
			g.beam(v(t * 1.641, y + 0.191, 0.186), v(t * 1.641, y, 0.611), 0.014, "chrome")
		for i in 8:
			_plate_stack(g, v((i - 3.5) * 0.433, y + 0.029, 0.428), 3 + ((i + j) % 4))
	for j in range(2):
		_plate_stack(g, v(1.327 + 0.384 * j, 0.926, 0.727), 5 + j, 0.136)


func _combi_ovens(g, steel):
	# Two pairs of stacked restaurant ovens next to the cold store.
	for j in 2:
		var bay = g.group(v(0.989 + j * 1.189, 0, 0.509))
		bay.box(v(0, 1.136, 0), v(1.161, 2.06, 0.914), steel, 0, true, 0.042)
		for s in SIDES:
			bay.cyl(v(s * 0.459, 0.09, 0.359), 0.042, 0.148, "bronze", false, 12)
		for i in 2:
			var y = 0.649 + i * 0.988
			bay.box(v(0, y, 0.468), v(1.115, 0.967, 0.079), "chrome", 0, false, 0.021)
			bay.box(v(-0.076, y, 0.508), v(0.903, 0.83, 0.047), "ink", 0, false, 0.019)
			for n in 5:
				bay.box(v(-0.076, y + (n - 2) * 0.136, 0.537), v(0.831, 0.018, 0.016), "bronze")
			bay.box(v(-0.076, y, 0.56), v(0.862, 0.714, 0.019), "glass")
			bay.box(v(0.468, y, 0.51), v(0.147, 0.744, 0.041), "black")
			bay.box(v(0.467, y + 0.24, 0.534), v(0.107, 0.147, 0.019), "teal")
			for s in SIDES:
				bay.beam(v(s * 0.338 - 0.069, y + 0.288, 0.572), v(s * 0.338 - 0.069, y + 0.288, 0.658), 0.022, "chrome")
				bay.beam(v(0.47, y + s * 0.109, 0.513), v(0.47, y + s * 0.109, 0.552), 0.035, "chrome")
			bay.beam(v(-0.471, y + 0.288, 0.653), v(0.325, y + 0.288, 0.653), 0.021, "bronze")
	g.box(v(-0.953, 1.186, 0.581), v(2.189, 2.34, 1.011), steel, 0, true, 0.033)
	for j in 3:
		var x = -0.953 + (j - 1) * 0.721
		g.box(v(x, 1.063, 1.108), v(0.701, 1.87, 0.067), "chrome", 0, false, 0.019)
		g.box(v(x - 0.264, 1.183, 1.159), v(0.052, 0.692, 0.078), "ink", 0, false, 0.021)
		g.box(v(x, 2.173, 1.093), v(0.703, 0.277, 0.067), "bronze")
		for i in 6:
			g.box(v(x + 0.081, 2.174 + (i - 2.5) * 0.037, 1.131), v(0.457, 0.019, 0.016), "ink")
		g.box(v(x - 0.217, 2.175, 1.132), v(0.131, 0.084, 0.021), "ink")
		g.box(v(x - 0.217, 2.175, 1.144), v(0.078, 0.016, 0.009), "!a7cbc5")


func _pass(g, steel):
	# Under-counter shelving, a plated pass with heat lamps and separate
	# garnish stations. The front edge stays clear for waiting staff.
	g.collider(v(0, 0.458, 0), v(6.474, 0.91, 1.146))
	for i in 5:
		for s in SIDES:
			g.cyl(v((i - 2) * 1.543, 0.462, s * 0.497), 0.046, 0.874, "chrome", false, 12)
			g.cyl(v((i - 2) * 1.543, 0.061, s * 0.497), 0.049, 0.077, "ink", false, 12)
	for j in 2:
		var y = 0.161 + j * 0.36
		g.box(v(0, y, 0), v(6.327, 0.056, 1.025), steel, 0, false, 0.018)
		for i in 4:
			var x = (i - 1.5) * 1.542
			if (i + j) % 2 == 0:
				for n in 3:
					_plate_stack(g, v(x + (n - 1) * 0.388, y + 0.032, 0.204), 5 + n)
			else:
				for s in SIDES:
					g.box(v(x + s * 0.342, y + 0.139, 0.083), v(0.613, 0.214, 0.706), "ivory", 0, false, 0.027)
					g.box(v(x + s * 0.342, y + 0.247, 0.083), v(0.644, 0.043, 0.727), steel, 0, false, 0.019)
					g.box(v(x + s * 0.342, y + 0.134, 0.44), v(0.147, 0.03, 0.015), "bronze")
	g.box(v(0, 0.845, 0), v(6.493, 0.115, 1.144), "chrome", 0, false, 0.026)
	g.box(v(0, 1.567, -0.053), v(3.629, 0.071, 0.573), "chrome", 0, false, 0.021)
	g.box(v(0, 1.508, 0.034), v(3.562, 0.068, 0.224), "bronze")
	g.box(v(0, 1.47, 0.064), v(3.412, 0.019, 0.086), HONEY)
	for s in SIDES:
		for t in SIDES:
			g.cyl(v(s * 1.677, 1.224, -0.053 + t * 0.188), 0.024, 0.657, "bronze", false, 12)
		g.spot(v(s * 0.74, 1.425, -0.03), v(s * 0.74, 0.917, 0.136), AMBER, 0.306, 1.223, 59)
		g.box(v(s * 2.492, 0.921, 0.117), v(1.009, 0.038, 0.597), "oak", 0, false, 0.015)
		for i in 4:
			var x = s * (2.096 + i * 0.263)
			g.box(v(x, 0.942, -0.339), v(0.251, 0.076, 0.281), steel, 0, false, 0.016)
			for k in 4:
				g.box(v(x, 0.977, -0.339 + (k - 1.5) * 0.063), v(0.223, 0.019, 0.061), "ink")
				for t in 4:
					var scatter = 0.008 * sin(2.471 * k + 9.137 * t)
					var garnishes = [["#a39b5b", "#88833d"], ["#748559", "#9cad5a"], ["#b48364", "#864f39"], ["#6f9952", "#56783e"]]
					g.ball(v(x + (t - 1.5) * 0.046, 0.995 + scatter, -0.339 + (k - 1.5) * 0.053), v(0.059, 0.045, 0.067), garnishes[i][(k + t) % 2])
		for j in range(4):
			var x = s * (2.136 + j * 0.147)
			var z = 0.118 + 0.106 * sin(j * 2.051)
			var h = 0.114 + sin(j * 1.287) * 0.015
			g.ball(v(x, 0.938 + h / 2, z), v(0.136, h, 0.129), "#99ac6b" if s > 0 else "#b25d45")
			g.beam(v(x, 0.928 + h, z), v(x + 0.012, 0.965 + h, z - 0.007), 0.006, "#647232")
			for i in 3:
				g.box(v(x, 0.935 + h, z), v(0.073, 0.007, 0.013), "#557138", i * 1.091)
		g.box(v(s * 2.831, 0.947, 0.049), v(0.061, 0.008, 0.223), "chrome")
		g.box(v(s * 2.839, 0.955, 0.234), v(0.028, 0.029, 0.156), "ink", 0, false, 0.011)
		_plate_stack(g, v(1.118 * s, 1.603, 0), 4)
	for i in 5:
		var x = (i - 2) * 0.56
		_plate_stack(g, v(x, 0.907, 0.083), 1)
		g.box(v(x, 1.518, 0.189), v(0.124, 0.047, 0.024), "ink")
		if i % 2:
			g.block(v(x, 1.43, 0.212), v(0.116, 0.167, 0.007), "ivory", v(-0.172, 0, 0))
	# Bell at the centre of the pass.
	g.cyl(v(0, 1.625, 0.039), 0.096, 0.044, "ink", false, 24)
	g.ball(v(0, 1.663, 0.039), v(0.154, 0.134, 0.154), "chrome")
	g.cyl(v(0, 1.742, 0.039), 0.026, 0.026, "ink", false, 16)


func _sheet_pans(g, steel):
	# Open wheeled rack and separate landing bench for trays.
	for s in SIDES:
		for t in SIDES:
			g.beam(v(s * 0.505 - 0.028, 0.077, t * 0.304), v(s * 0.505 + 0.028, 0.077, t * 0.304), 0.068, "ink")
			g.box(v(s * 0.505, 1.056, t * 0.307), v(0.048, 1.908, 0.048), "chrome")
		g.box(v(0, 1.997, s * 0.307), v(1.023, 0.049, 0.049), "chrome")
		g.box(v(0, 0.201, s * 0.307), v(1.023, 0.049, 0.049), "chrome")
	for j in 13:
		var y = 0.337 + j * 0.123
		for s in SIDES:
			g.box(v(s * 0.477, y, 0), v(0.095, 0.023, 0.633), "chrome")
		if j % 5 < 3:
			g.box(v(0, y + 0.026, 0), v(0.928, 0.026, 0.651), steel, 0, false, 0.011)
	g.collider(v(0, 1.02, 0), v(1.073, 1.993, 0.682))


func _pantry(b):
	var k = b.group(v(-6, 0, -14))
	var steel = k.mat("chrome").duplicate()
	steel.roughness = 0.354
	steel.albedo_color = Color("#abb3b6")
	# The porcelain floor turns the corner around the recessed fountain.
	k.box(v(-0.048, 0.008, 2.784), v(11.903, 0.014, 5.568), "tile")
	k.box(v(-1.913, 0.008, 6.134), v(8.174, 0.014, 1.132), "tile")
	k.box(v(0.1, 0.012, 6.685), v(2.481, 0.021, 0.168), "chrome")
	k.box(v(0, 1.95, 0.086), v(11.968, 3.88, 0.095), "plaster")
	for i in 19:
		k.box(v((i - 9) * 0.614, 1.914, 0.138), v(0.008, 3.797, 0.008), "bronze")
	k.box(v(0, 0.937, 0.155), v(11.969, 0.185, 0.066), "chrome")
	_hot_line(k.group(v(-0.699, 0, 0)), steel)
	_wash_line(k.group(v(3.623, 0, 0)), steel)
	_combi_ovens(k.group(v(-5.962, 0, 4.18), HALF), steel)
	_pass(k.group(v(-0.52, 0, 3.267)), steel)
	_sheet_pans(k.group(v(5.201, 0, 2.083), -HALF), steel)
	_sheet_pans(k.group(v(5.138, 0, 3.489), -HALF + 0.089), steel)
	# A cool-side bench and ingredient bins beside the hot line.
	k.box(v(-4.293, 0.458, 0.692), v(2.614, 0.813, 1.027), steel, 0, true, 0.023)
	k.box(v(-4.293, 0.867, 0.699), v(2.661, 0.097, 1.119), "chrome", 0, false, 0.028)
	for i in 4:
		var x = -4.299 + (i - 1.5) * 0.63
		k.box(v(x, 0.446, 1.207), v(0.613, 0.651, 0.044), "chrome", 0, false, 0.022)
		k.box(v(x, 0.707, 1.234), v(0.227, 0.03, 0.041), "bronze")
	for n in 2:
		var y = 1.646 + n * 0.631
		k.box(v(-4.328, y, 0.364), v(2.453, 0.063, 0.465), "chrome", 0, false, 0.019)
		for i in 6:
			var x = -4.326 + (i - 2.5) * 0.377
			var h = 0.216 + 0.043 * ((n + i) % 4)
			k.cyl(v(x, y + 0.031 + h / 2, 0.391), 0.123, h, "ivory" if i % 2 else "bronze", false, 16)
			k.cyl(v(x, y + 0.052 + h, 0.391), 0.129, 0.042, "chrome", false, 16)
			k.box(v(x, y + 0.03 + h / 2, 0.512), v(0.123, 0.059, 0.018), "ink")
		_stockpot(k, v(-4.985 + n * 0.559, 0.916, 0.752), 0.286)
	# Continuous extraction slot and two working light banks.
	for z in [1.849, 4.55]:
		for x in [-2.494, 2.396]:
			k.box(v(x, 4.537, z), v(4.167, 0.142, 0.346), steel, 0, false, 0.041)
			k.box(v(x, 4.466, z), v(4.056, 0.036, 0.265), "glow", 0, false, 0.016)
			k.light(v(x, 3.621, z), PEARL, 1.248, 5.015)
	k.box(v(-0.471, 4.532, 3.201), v(6.541, 0.142, 0.609), steel)
	for i in 10:
		k.box(v(-0.471, 4.453, 3.201 + (i - 4.5) * 0.052), v(6.454, 0.019, 0.027), "ink")
	for s in SIDES:
		k.cyl(v(-0.471 + s * 1.799, 3.751, 3.236), 0.017, 1.429, "chrome", false, 12)
	k.box(v(-0.471, 3.018, 3.236), v(4.713, 0.165, 0.236), steel, 0, false, 0.033)
	k.box(v(-0.471, 2.933, 3.236), v(4.616, 0.024, 0.153), "glow")
	k.light(v(-0.411, 2.531, 3.421), WARM, 0.907, 4.195)
	# A check station faces the working line, clear of the pocket door.
	var checks = k.group(v(-3.123, 0, 6.533), PI)
	_cred(checks, v(0, 0, 0.394), 2.871, 0, "ivory", "chrome")
	_screen(checks, v(0, 1.985, -0.066), 2.371, 1.314, 1)
	_paper(checks, v(-0.774, 0.864, 0.351), 0.093)
	_folio(checks, v(0.841, 0.863, 0.418), 2)


func _private_dining(b):
	var table = b.group(v(6.396, 0, -10.989))
	_rug(table, 0, 0, 8.693, 4.601)
	table.box(v(0, 0.718, 0), v(6.228, 0.117, 1.418), "ivory", 0, true, 0.057)
	table.box(v(0, 0.649, 0), v(6.138, 0.027, 1.397), "veneer")
	for s in SIDES:
		table.cyl(v(s * 1.921, 0.087, 0), 0.557, 0.102, "bronze")
		table.cyl(v(s * 1.921, 0.391, 0), 0.315, 0.522, "stone", false, 40, 0.376)
		for i in 5:
			var x = (i - 2) * 1.255
			_dining_chair(table, v(x, 0, 1.115 * s), PI if s > 0 else 0)
			_place_setting(table, x, 0.47 * s, 0 if s > 0 else PI)
		_dining_chair(table, v(3.548 * s, 0, 0), -HALF * s)
		_place_setting(table, s * 2.909, 0, s * HALF)
		_double_spot(table, s * 2.613, -1.551, 4.113, v(s * 2.714, 0.901, -1.119), 1.51)
	for i in 3:
		_candle(table, v((i - 1) * 1.814, 0.781, 0))
		_umbrella_light(table, v((i - 1) * 2.071, 4.135, 0), 1.617)
	_canopy(table, 0, 0, 8.074, 3.722, 4.129)
	_cred(table, v(4.986, 0, 0), 4.652, -HALF, "ivory", "veneer")
	table.art(v(5.598, 2.149, 0), 3.968, 1.53, -HALF, 4)
	table.light(v(0, 2.942, 0), AMBER, 1.34, 5.371)


func _chess(b, p):
	var c = b.group(p)
	c.cyl(v(0, 0.044, 0), 0.382, 0.069, "chrome")
	c.cyl(v(0, 0.361, 0), 0.182, 0.613, "bronze", false, 32, 0.112)
	c.box(v(0, 0.711, 0), v(0.951, 0.115, 0.951), "veneer", 0, true, 0.052)
	c.box(v(0, 0.768, 0), v(0.849, 0.017, 0.849), "brass")
	for i in 8:
		for j in 8:
			var x = (i - 3.5) * 0.1
			var z = (j - 3.5) * 0.1
			c.box(v(x, 0.778, z), v(0.1, 0.011, 0.1), "ivory" if (i + j) % 2 else "bronze")
			if j not in [0, 1, 6, 7]:continue
			# A queen's pawn opening.
			if j in [1, 6] and i == 3:z *= 0.2
			var m = "plaster" if j > 4 else "ink"
			var h = 0.068 if j in [1, 6] else [0.089, 0.105, 0.117, 0.124, 0.131, 0.117, 0.105, 0.089][i]
			c.cyl(v(x, 0.793, z), 0.036, 0.019, m, false, 14, 0.029)
			c.cyl(v(x, 0.797 + 0.377 * h, z), 0.025, h * 0.748, m, false, 14, 0.012)
			if i in [0, 7] and j in [0, 7]:
				c.cyl(v(x, 0.8 + h * 0.78, z), 0.03, 0.036, m, false, 14)
			elif i in [1, 6] and j in [0, 7]:
				c.block(v(x, 0.8 + h * 0.78, z), v(0.036, 0.053, 0.058), m, v(-sign(z) * 0.568, 0, 0))
			else:
				c.ball(v(x, 0.8 + h * 0.874, z), v(0.046, 0.052, 0.046), m)
	for s in SIDES:
		_club(c, v(0, 0, s * 1.084), PI if s > 0 else 0)
	_umbrella_light(c, v(0, 4.109, 0), 1.523)


func _dining_sky(b):
	# A high slit in the suspended ceiling gives the dining room a genuine
	# change in volume after the low salon. Every cove terminates on masonry.
	var roof = b.group(v(0, 0, -1.414))
	var a = 1.846
	var c = 3.211
	var delta = 1.321
	for s in SIDES:
		b.box(v(s * (12 + a) / 2, 4.68, 0), v(12 - a, 0.16, 28), "plaster", 0, true)
		roof.box(v(s * (a + 0.06), 4.6 + delta / 2, 0), v(0.12, delta, c * 2), "ivory")
		roof.box(v(0, 4.6 + delta / 2, s * (c + 0.06)), v(a * 2 + 0.24, delta, 0.12), "ivory")
		for detail in [[4.606, 0.093, 0.051, "chrome"], [4.673, 0.058, 0.053, HONEY],
				[4.722, 0.043, 0.071, "brass"], [4.94, 0.015, 0.015, "brass"]]:
			var d = detail[2]
			roof.box(v(s * (a - d / 2), detail[0], 0), v(d, detail[1], c * 2), detail[3])
			roof.box(v(0, detail[0], s * (c - d / 2)), v(a * 2 - d * 2, detail[1], d), detail[3])
	for span in [[-14.0, -1.414 - c], [-1.414 + c, 14.0]]:
		b.box(v(0, 4.68, (span[0] + span[1]) / 2), v(2 * a, 0.16, span[1] - span[0]), "plaster", 0, true)
	roof.box(v(0, 4.68 + delta, 0), v(a * 2 + 0.24, 0.16, c * 2 + 0.24), "plaster", 0, true)
	_cove(roof, 0, 0, a * 2, c * 2, 0.084, 0.426, "plaster", 4.6 + delta)
	_canopy(roof, 0, 0, 2.87, 5.03, 5.161)
	roof.box(v(0, 5.713, 0), v(1.33, 0.496, 3.338), "ivory", 0, false, 0.11)
	_lustre(roof)


func _cut_glass():
	# Faceted blanks are instanced with differing lengths and facet angles.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var course = [[0.833, 0.0], [1.0, -0.046], [1.0, -0.853], [0.252, -1.0]]
	for j in 8:
		var a = j * TAU / 8.0
		var ray = v(sin(a), 0, cos(a))
		var other = v(sin(a + PI / 4), 0, cos(a + PI / 4))
		for k in 3:
			var upper = course[k]
			var lower = course[k + 1]
			var pts = [ray * upper[0] + Vector3.UP * upper[1], other * upper[0] + Vector3.UP * upper[1],
				ray * lower[0] + Vector3.UP * lower[1], other * lower[0] + Vector3.UP * lower[1]]
			var norm = (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized()
			for n in [0, 1, 2, 2, 1, 3]:
				st.set_normal(norm)
				st.add_vertex(pts[n])
	st.index()
	return st.commit()


func _lustre(g):
	# A single suspended centrepiece. Three undulating elliptical ribbons
	# carry lamp rods and cut drops on fine vertical suspension wires.
	var blank = _cut_glass()
	for tier in 3:
		var rx = 1.23 - tier * 0.353
		var rz = 2.29 - tier * 0.429
		var count = 80 - tier * 19
		var y = 4.437 - tier * 0.324
		for i in count:
			var a = TAU * i / count
			var q = TAU * (i + 1) / count
			var offset = 1.069 * tier
			var p0 = v(rx * sin(a), y + 0.112 * sin(a * 3 + offset), rz * cos(a))
			var p1 = v(rx * sin(q), y + 0.112 * sin(q * 3 + offset), rz * cos(q))
			g.beam(p0, p1, 0.034, "brass")
			g.beam(p0 + v(0, 0.029, 0), p1 + v(0, 0.029, 0), 0.013, HONEY)
			if i % 5 == 0:
				g.beam(v(p0.x, 5.16, p0.z), p0, 0.006, "bronze")
			var h = 0.469 + 0.091 * tier + 0.153 * cos(a * 3 + offset) + 0.044 * sin(a * 9)
			g.cyl(p0 - v(0, 0.047, 0), 0.045, 0.089, "chrome", false, 12)
			var finish = ["!fff5e2", "chrome", "!f7dfbf", "ivory"][i % 4]
			var cut = Basis(Vector3.UP, a * 1.39).scaled_local(v(0.041, h, 0.041))
			g._place(blank, finish, cut, p0 - v(0, 0.081, 0))
			g.ball(p0 - v(0, 0.081 + h, 0), v(0.04, 0.034, 0.04), "brass")
	for s in SIDES:
		g.light(v(s * 0.3, 3.369, s * 1.1), AMBER, 0.871, 4.66)


func _salon_sky(b):
	_cove(b, 0, 8.611, 10.566, 10.778, 0.191, 0.292)
	_cove(b, 0, -2.039, 24.0, 10.522, 0.193, 0.286)
	for s in SIDES:
		_cove(b, s * 8.6415, 8.611, 6.717, 10.778, 0.202, 0.349)
	# The ceiling steps up towards supper. The circular light cuts above
	# the crescent seats are set into the lower field, without pendants.
	b.set_meta("soffit", 3.764)
	b.box(v(0, 4.377, 11.098), v(8.725, 0.459, 3.586), "plaster", 0, false, 0.173)
	_canopy(b, 0, 11.098, 9.531, 4.688, 3.764)
	for i in 3:
		for s in SIDES:
			b.downlight(v(s * 0.391, 3.762, 9.926 + i * 1.167), 0.057)
	_canopy(b, 0, 6.193, 8.723, 3.953, 4.169)
	for j in range(3):
		b.box(v(0, 4.143, 5.381 + j * 0.809), v(2.081, 0.052, 0.114), "brass", 0, false, 0.025)
		b.box(v(0, 4.119, 5.381 + j * 0.809), v(1.988, 0.032, 0.073), "glow", 0, false, 0.014)
	for s in SIDES:
		_canopy(b, 4.071 * s, -1.346, 3.978, 8.079, 4.093)
		for k in range(4):
			b.downlight(v(7.747 * s, 4.598, 1.305 - k * 2.145), 0.092)
	_dining_sky(b)


func _lounge(b):
	# Members' salon, paired side rooms, dining hall, kitchen and private dining.
	_salon_sky(b)
	b.set_meta("doors", [[v(5.9, 0, -7.3), 0.0, 2.4, 3.1, "Private dining", true],
			[v(-5.9, 0, -7.3), 0.0, 2.4, 3.1, "Service kitchen", true]])
	_portal(b, 0, 3.222, 5.317, 3.621)
	for s in SIDES:
		_wall(b, s * 7.329, 3.222, 9.342, 0, "stone", true)
		_wall(b, s * 5.283, 4.932, 3.421, HALF)
		_wall(b, s * 5.283, 11.882, 4.233, HALF)
		_portal(b, s * 5.283, 8.205, 3.123, 3.323, "Reading club" if s < 0 else "Tea bar", -s * HALF)
		_pier(b, s * 5.283, 3.222)
		for z in [5.04, 11.784]:
			var wall = b.group(v(s * 5.131, 0, z), -s * HALF)
			wall.art(v(0, 2.293, -0.053), 2.191, 1.377, 0, (1 + s if z < 7 else 4 + s))
			_double_spot(wall, 0, 1.07, 4.156 if z < 7 else 3.751, v(0, 2.201, 0.135), 1.84)
		# Facing the dining room is a pair of curved conversation bays.
		_crescent(b.group(v(2.64 * s, 0, 11.098), s * 0.713))
		b.plant(v(s * 4.627, 0, 3.989), 1.984)
		b.box(v(0, 0.011, 3.222 + 0.046 * s), v(5.317, 0.014, 0.031), "brass")
		b.light(v(8.661 * s, 3.114, 8.816), AMBER, 1.394, 6.337)
	# A host desk with a reservations terminal and hand-bound menus.
	_service_counter(b, 2.986, 5.609, 2.266, 1)
	_pendant(b, v(2.987, 4.156, 5.626), 1.569)
	_club(b, v(-3.482, 0, 4.371), 0.58)
	_club(b, v(-2.325, 0, 5.152), -0.789, "ivory")
	_low_table(b, v(-3.651, 0, 5.812), 0.441, "ivory")
	_folio(b, v(-3.656, 0.445, 5.795), 1)
	# Reading club with a catalogue terminal and an opening game of chess.
	var club = b.group(v(-11.842, 0, 8.481), HALF)
	for s in SIDES:
		club.books(v(s * 2.755, 0, 0.238), 3.999, 2.986)
		_lamp(club, v(s * 0.919, 0, 0.943))
	_canopy(b, -8.582, 8.677, 5.776, 9.496)
	_chess(b, v(-8.977, 0, 6.331))
	_turnaround(b, v(-8.711, 0, 13.818), 4.998, PI, 0, 4.121, -0.18)
	_cred(club, v(0, 0, 0.454), 1.31, 0, "ivory", "veneer")
	club.monitor(v(0, 0.864, 0.394), 0, 1)
	b.set_meta("bar", v(7.878, 0, 8.732))
	_espresso(b.group(v(11.876, 0, 8.732), -HALF))
	for z in [5.431, 8.732, 12.029]:
		b.downlight(v(10.214, 4.598, z), 0.097)
	for z in [4.689, 12.311]:
		_round_meeting(b, v(6.893, 0, z), 0.683, 0, "ivory")
		for s in SIDES:
			_dining_chair(b, v(6.893 + s * 0.979, 0, z), -s * HALF)
			_cup(b, v(6.893 + s * 0.383, 0.779, z))
	# Dining gallery. Four linen tables, four high-backed banquettes, warm
	# pendant pools and three backlit spillways opposite the entrance.
	for s in SIDES:
		for z in [-3.479, 0.737]:
			_restaurant_table(b, s * 4.071, z)
			if z>0:_booth(b, 11.843 * s, z, -s * HALF)
			else:b.letters(v(11.993*s,3.647,z),"Winter garden" if s==1 else "Listening room",.119,2.435,"sign",-s*HALF)
		var x = 6.943 * s
		b.cyl(v(x, 2.28, -1.391), 0.282, 4.553, "stone", true, 48)
		b.cyl(v(x, 4.102, -1.391), 0.29, 0.885, "stone", false, 48, 0.775)
		b.cyl(v(x, 0.321, -1.391), 0.434, 0.632, "stone", false, 48, 0.29)
		for y in [0.572, 3.761]:
			b.ring(v(x, y, -1.391), 0.342, 0.031, "brass")
			b.ring(v(x, y + 0.048, -1.391), 0.343, 0.019, HONEY)
		_wall(b, s * 9.548, -7.3, 4.898)
		_wall(b, s * 4.263, -7.3, 0.874)
		# Full-height pocket returns hide the sliding leaves beside the fountain.
		b.box(v(s * 3.692, 2.295, -7.301), v(0.536, 4.582, 0.313), "stone", 0, true, 0.101)
		b.box(v(s * 3.602, 2.207, -7.143), v(0.046, 4.357, 0.024), "brass")
		_wall(b, s * 3.826, -7.866, 1.133, HALF, "stone")
		_portal(b, s * 5.9, -7.3, 2.4, 3.1, "Service kitchen" if s < 0 else "Private dining", 0, true)
		for t in SIDES:
			for j in SIDES:
				b.box(v(5.9 * s + j * 1.815, 1.613, t * 0.118 - 7.3), v(1.232, 3.226, 0.041), "stone")
				b.box(v(5.9 * s + j * 1.815, 0.081, t * 0.139 - 7.3), v(1.232, 0.162, 0.026), "bronze")
		b.art(v(s * 9.492, 2.178, -7.201), 3.692, 1.541, 0, 1 if s < 0 else 3)
		_cred(b, v(s * 9.526, 0, -6.751), 3.879, 0, "ivory", "veneer")
		b.spot(v(s * 2.415, 4.295, -6.551), v(s * 2.137, 1.539, -7.873), PEARL, 1.77, 5.055, 33)
		b.light(v(s * 4.026, 3.045, -1.445), AMBER, 1.109, 5.445)
	_wall(b, 0, -8.432, 7.664)
	_wall(b, 0, -11.253, 5.495, HALF)
	_water_wall(b.group(v(0, 0, -8.298)))
	_pantry(b)
	_private_dining(b)


func _vault_profile(x):
	# The wide centre crown rolls down into a tighter spring at each edge.
	var ax = absf(x)
	if ax <= 6.48:
		return 4.452 - 0.718 * pow(ax / 6.48, 2)
	var t = (ax - 6.48) / 1.17
	return 3.734 - 0.25 * t - 0.574 * (1.0 - sqrt(maxf(0.0, 1.0 - t * t)))


func _vault_strip(b, z, depth, lower, thickness, finish, inner = 0.0, outer = 7.65):
	for s in SIDES:
		for i in 28:
			var a = lerpf(inner, outer, sin(i * HALF / 28))
			var next = lerpf(inner, outer, sin((i + 1) * HALF / 28))
			var x = (a + next) * 0.5
			var y = (_vault_profile(a) + _vault_profile(next)) * 0.5
			var incline = atan2(_vault_profile(next) - _vault_profile(a), next - a)
			var length = Vector2(next - a, _vault_profile(next) - _vault_profile(a)).length()
			b.block(v(x * s, y - lower, z), v(length + 0.003, thickness, depth), finish, v(0, 0, s * incline))


func _training(b):
	# Staff briefing hall. The entry aisle and the passage in front of the first
	# row remain clear, and each seating bank has a second route along the wall.
	b.set_meta("soffit", 3.988)
	_vault_strip(b, 0, 15.67, 0.0, 0.103, "plaster")
	b.box(v(0, 4.199, 0), v(3.542, 0.423, 15.721), "ivory", 0, false, 0.198)
	for j in 7:
		var z = (j - 3) * 2.25
		_vault_strip(b, z, 0.127, 0.064, 0.038, "chrome", 1.752)
		_vault_strip(b, z, 0.081, 0.091, 0.027, "!ffedce", 1.862, 6.559)
		for s in SIDES:
			b.box(v(s * 7.576, 1.569, z), v(0.268, 3.075, 0.216), "stone", 0, false, 0.094)
			b.box(v(s * 7.418, 1.627, z), v(0.038, 2.979, 0.079), "veneer")
			b.box(v(s * 7.392, 1.627, z), v(0.021, 2.673, 0.029), HONEY)
		if j % 2:
			b.cyl(v(0, 3.978, z), 0.736, 0.066, "chrome", false, 52)
			b.cyl(v(0, 3.925, z), 0.698, 0.065, "glow", false, 52)
			b.ring(v(0, 3.903, z), 0.692, 0.021, "brass")
			b.light(v(0, 3.219, z), PEARL, 1.345, 5.51)
	for s in SIDES:
		for j in 6:
			var z = (j - 2.5) * 2.25
			if s==-1 and j==1:
				# Door and lettering share the lower lintel below this vault.
				continue
			var bay = b.group(v(s * 7.725, 0, z), -s * HALF)
			bay.box(v(0, 3.025, 0.083), v(2.173, 0.435, 0.327), "stone", 0, false, 0.097)
			bay.box(v(0, 2.811, 0.204), v(1.911, 0.028, 0.087), "glow")
			_lining(bay, 0, 0.123, 1.905, 0.802, 2.183, "plaster")
			if j not in [1, 4]:
				bay.box(v(0, 1.767, 0.216), v(0.203, 1.179, 0.164), "chrome", 0, false, 0.059)
				bay.box(v(0, 1.767, 0.302), v(0.133, 1.072, 0.064), HONEY, 0, false, 0.028)
			_slats(bay, 0, 0.17, 0.179, 1.943, 0.637)
			if j in [1, 4]:
				bay.art(v(0, 1.767, 0.197), 1.546, 1.294, 0, (j + 1 + s) % 6)
		b.box(v(s * 1.776, 4.048, 0), v(0.056, 0.1, 15.552), "glow")
		for k in 4:
			var z = -2.388 + k * 2.36
			var table = b.group(v(s * 3.466, 0, z))
			table.desk(Vector3.ZERO, 4.831, 0.793, 0, "ivory")
			table.box(v(0, 0.663, 0), v(4.792, 0.058, 0.771), "veneer", 0, false, 0.012)
			table.box(v(0, 0.453, 0.243), v(4.427, 0.397, 0.092), "ivory")
			table.box(v(0, 0.252, 0.297), v(4.427, 0.035, 0.039), "chrome")
			for n in 4:
				var x = (n - 1.5) * 1.137
				table.chair(v(x, 0, 0.853), PI)
				_paper(table, v(x, 0.761, 0.102), 0.026 * (k - n), "fabric")
			if k in [0, 3]:
				table.cyl(v(0, 0.807, -0.083), 0.117, 0.083, "chrome")
				table.cyl(v(0, 0.851, -0.083), 0.104, 0.012, "fabric")
		_lining(b, s * 4.911, -7.818, 3.521, 0.028, 3.469, "stone")
		_cred(b, v(s * 4.924, 0, -7.245), 3.492, 0, "ivory", "veneer")
		_slats(b, s * 4.911, 1.003, -7.646, 3.131, 2.166)
		_folio(b, v(s * 5.802, 0.864, -7.226), s + 1)
		b.plant(v(s * 6.706, 0, -6.401), 1.932)
		b.spot(v(s * 4.742, 3.609, -5.786), v(s * 4.94, 1.737, -7.367), PEARL, 1.522, 4.491, 37)
		var rear = b.group(v(s * 4.734, 0, 7.781), PI)
		_cred(rear, v(0, 0, 0.513), 4.277, 0, "ivory", "veneer")
		_whiteboard(rear, v(0, 2.089, -0.152), 4.255, 2.114)
		_folio(rear, v(0, 0.864, 0.526))
	_lining(b, 0, -7.795, 5.923, 0.117, 3.706, "stone")
	_screen(b, v(0, 2.208, -7.716), 5.006, 2.816, 0)
	# Freestanding rostrum with a subtly angled reading surface, paper stop,
	# twin gooseneck microphones and a small return monitor for the speaker.
	var stand = b.group(v(0, 0, -5.519))
	stand.shade(Vector3.ZERO, 1.613, 1.162)
	stand.box(v(0, 0.069, 0), v(1.194, 0.128, 0.82), "bronze", 0, true, 0.061)
	stand.box(v(0, 0.148, 0), v(1.053, 0.047, 0.673), "veneer", 0, false, 0.022)
	stand.box(v(0, 0.633, 0), v(0.883, 0.946, 0.497), "stone", 0, true, 0.085)
	stand.box(v(0, 0.661, 0.223), v(0.749, 0.878, 0.093), "ivory", 0, false, 0.037)
	for i in 4:
		stand.box(v(0, 0.268 + 0.042 * i, 0.279), v(0.707, 0.019, 0.049), "bronze")
	for s in SIDES:
		stand.box(v(0.424 * s, 0.657, -0.021), v(0.124, 1.038, 0.563), "veneer", 0, false, 0.053)
		stand.box(v(0.396 * s, 0.639, 0.263), v(0.037, 0.961, 0.046), "chrome")
		var x = 0.458 * s
		stand.cyl(v(x, 1.308, 0.287), 0.047, 0.046, "chrome")
		stand.beam(v(x, 1.31, 0.287), v(x, 1.474, 0.256), 0.009, "ink")
		stand.beam(v(x, 1.474, 0.256), v(x * 0.551, 1.516, -0.099), 0.009, "ink")
		stand.beam(v(x * 0.551, 1.516, -0.099), v(x * 0.469, 1.522, -0.152), 0.019, "bronze")
		stand.ball(v(x * 0.469, 1.522, -0.153), v(0.053, 0.05, 0.081), "ink")
	var tray = stand.group(v(0, 1.152, 0))
	tray.rotation.x = -0.219
	tray.xf = stand.xf * tray.transform
	tray.box(Vector3.ZERO, v(1.366, 0.164, 0.821), "bronze", 0, true, 0.068)
	tray.box(v(0, 0.082, 0), v(1.394, 0.066, 0.861), "ivory", 0, false, 0.032)
	tray.box(v(0, 0.123, -0.367), v(1.17, 0.044, 0.039), "brass", 0, false, 0.014)
	tray.box(v(0, 0.014, 0.418), v(1.252, 0.028, 0.022), HONEY)
	_paper(tray, v(-0.271, 0.117, -0.086), PI)
	var display = tray.group(v(0.241, 0.118, -0.079))
	display.rotation = v(-HALF, PI, 0)
	display.xf = tray.xf * display.transform
	display.box(Vector3.ZERO, v(0.412, 0.251, 0.029), "ink", 0, false, 0.013)
	display.picture(v(0, 0, 0.016), 0.379, 0.217, "res://art/lcd_2.png", 0, true)
	display.root.terminals.append([display.xf.translated_local(v(0, 0, 0.016)), 2, "desk",Vector2(0.379,0.217)])
	b.spot(v(0, 3.878, -4.376), v(0, 0.969, -5.492), AMBER, 2.116, 5.473, 23)
