extends RefCounted
## Reading rooms, teaching spaces and the operational floor.
## All fixture dimensions are in metres. Zero is the centre of the finished floor.

const HALF = PI * 0.5
const SIDES = [-1, 1]
const SUN = Color(1.0, 0.85, 0.65)
const PEARL = Color(1.0, 0.95, 0.85)
const ICE = Color(0.66, 0.87, 1.0)
const ART = "res://art/collection_"
const FRONT = Vector3(HALF, 0, 0)
const JACKETS = ["#425966", "#a29277", "#526577", "#715a54", "#4b6763", "#847970"]
const BINDINGS = ["#235568", "#a34228", "#43568b", "#603f60", "#245a4d", "#65293a"]
const Shelves = preload("res://rooms/collection_books.gd")
const Joinery = preload("res://rooms/suites.gd")
const Archive = preload("res://rooms/collection_archive.gd")
const FOLDERS = [
	preload("res://art/collection_files_0.png"), preload("res://art/collection_files_1.png"),
	preload("res://art/collection_files_2.png"), preload("res://art/collection_files_3.png")
]


func finishes(id: String) -> Array:
	match id:
		"library":
			return ["stone", "tile", "plaster"]
		"bookshop", "waiting1", "waiting2":
			return ["stone", "tile", "plaster"]
		"press":
			return ["stone", "carpet", "ink"]
		"class", "class1", "class2", "study":
			return ["stone", "carpet", "plaster"]
		"files":
			return ["stone", "tile", "plaster"]
		"data", "plant", "storage":
			return ["plaster", "tile", "plaster"]
		_:
			return ["plaster", "carpet", "plaster"]


## Corresponding wall, clear width and glazing centreline are shared by the shell.
static func windows(id: String) -> Array:
	match id:
		"study":
			return [["rear", 0.0, 2.273, 6.592, 2.589]]
		"class", "class1":
			return [["rear", -5.02, 2.488, 3.446, 1.994], ["rear", 5.02, 2.488, 3.446, 1.994]]
		"waiting1", "waiting2":
			return [["rear", -3.956, 2.291, 4.167, 2.329]]
	return []


func build(b, id: String):
	preload("res://rooms/collection_windows.gd").fit(b, windows(id))
	match id:
		"library": _library(b)
		"study": _study(b)
		"bookshop": _bookshop(b)
		"waiting1", "waiting2": _salon(b, id == "waiting2")
		"class": _lecture(b)
		"class1": _seminar(b)
		"class2": _demonstration_room(b)
		"press": _press(b)
		"files": _archive(b)
		"data": _data(b)
		"plant": _plant(b)
		"storage": _storage(b)


func v(x, y, z) -> Vector3:
	return Vector3(x, y, z)


func _rug(b, x, z, width, length, mat = "carpet", edge = "bronze"):
	b.box(v(x, 0.007, z), v(width, 0.014, length), mat)
	for s in SIDES:
		b.box(v(x, 0.016, z + s * (length / 2 - 0.12)), v(width - 0.24, 0.004, 0.018), edge)
		b.box(v(x + s * (width / 2 - 0.12), 0.016, z), v(0.018, 0.004, length - 0.22), edge)


func _screen(b, pos, width, name, yaw = 0.0):
	var height = width * 9.0 / 16.0
	var axis = v(sin(yaw), 0, cos(yaw))
	b.box(pos + axis * 0.033, v(width + 0.093, height + 0.093, 0.065), "chrome", yaw)
	b.box(pos + axis * 0.067, v(width + 0.061, height + 0.061, 0.019), "ink", yaw)
	b.picture(pos + axis * 0.08, width, height, ART + name + ".png", yaw, true)
	b.box(pos + axis * 0.079 - v(0, height / 2.0 + 0.017, 0), v(0.038, 0.005, 0.006), "cyan", yaw)
	b.root.terminals.append([b.xf * Transform3D(Basis(Vector3.UP, yaw), pos + axis * .08), 1, "wall",Vector2(width,height)])


func _light_panel(b, p, w, h, finish = "#d4dddb"):
	b.box(p, v(w, h, 0.046), "chrome")
	b.box(p + v(0, 0, 0.035), v(w - 0.042, h - 0.04, 0.039), finish)
	b.box(p + v(0, 0, 0.061), v(w - 0.055, h - 0.055, 0.011), "glass")
	for s in SIDES:
		b.box(p + v(0, s * (h * 0.5 - 0.061), 0.078), v(w - 0.093, 0.019, 0.016), "glow")


# Real separate jacket, linen spine and paper block. The printed face is
# the only front surface so no overprinted planes compete at a distance.
func _book(b, pos, idx, height = 0.325, yaw = 0.0):
	var front = v(sin(yaw), 0, cos(yaw))
	var side = v(cos(yaw), 0, -sin(yaw))
	var w = height * 2.0 / 3.0
	var p = pos + Vector3.UP * (height * 0.5)
	b.box(p - front * 0.003, v(w - 0.011, height - 0.008, 0.039), "#eee1ca", yaw)
	b.box(p - front * 0.024, v(w, height, 0.005), JACKETS[idx], yaw)
	b.box(p - side * (w * 0.5 - 0.004), v(0.008, height, 0.048), JACKETS[idx], yaw)
	b.box(p + front * 0.019, v(w, height, 0.005), JACKETS[idx], yaw)
	b.picture(p + front * 0.026, w + 0.0002, height, ART + "cover_%d.png" % idx, yaw)


func _notebook(b, pos, idx = 0, yaw = 0.0):
	var axis = v(cos(yaw), 0, -sin(yaw))
	var across = v(sin(yaw), 0, cos(yaw))
	b.box(pos + v(0, 0.014, 0), v(0.198, 0.028, 0.27), BINDINGS[idx % 6], yaw)
	b.box(pos + axis * 0.003 + v(0, 0.014, 0), v(0.195, 0.021, 0.266), "ivory", yaw)
	b.box(pos + axis * 0.074 + v(0, 0.029, 0), v(0.008, 0.003, 0.272), "brass", yaw)
	var pen = pos + axis * 0.13 + v(0, 0.008, 0)
	b.beam(pen - across * 0.074, pen + across * 0.074, 0.006, "ink")
	b.beam(pen + across * 0.045, pen + across * 0.068, 0.007, "brass")


# Flush ribbed panels, with a shadow gap between each pair of battens.
func _ribs(b, p, width, height, finish = "stone", pitch = 0.083):
	var n = maxi(2, roundi(height / pitch))
	b.box(p, v(width, height, 0.06), finish)
	for j in n:
		b.box(p + v(0, ((j + 0.5) / n - 0.5) * height, 0.044), v(width, height / n * 0.7, 0.03), finish)


func _pane(b, p, width, height, finish = "walnut", division = 1.07):
	b.box(p, v(width, height, 0.068), finish)
	var count = maxi(roundi(width / division), 1)
	for j in count - 1:
		b.box(p + v(((j + 1.0) / count - 0.5) * width, 0, 0.036), v(0.009, height, 0.006), "bronze")
	for side in SIDES:
		b.box(p + v(side * (width / 2 - 0.016), 0, 0.048), v(0.029, height, 0.039), "brass")


func _ceiling_ring(b, pos, radius = 0.92, metal = "brass"):
	b.cyl(v(pos.x, b.h - 0.046, pos.z), radius + 0.19, 0.078, "plaster", false, 64)
	b.ring(v(pos.x, b.h - 0.084, pos.z), radius + 0.14, 0.026, metal)
	for j in 3:
		var p = pos + v(sin(TAU * j / 3) * radius, 0, cos(TAU * j / 3) * radius)
		b.beam(p, v(p.x, b.h - 0.03, p.z), 0.009, metal)
	b.ring(pos + v(0, 0.055, 0), radius, 0.072, metal)
	b.ring(pos, radius, 0.063, "glow")


func _wash(b, pos, target, power = 4.2, tint = SUN):
	b.downlight(pos, 0.087)
	b.spot(pos - v(0, 0.085, 0), target, tint, power * 0.817, 5.94, 32)


func _luminous_bar(b, p, length, yaw = 0.0, finish = "bronze", lit = "glow"):
	b.box(p, v(length, 0.065, 0.135), finish, yaw)
	b.box(p - v(0, 0.033, 0), v(length - 0.057, 0.015, 0.092), lit, yaw)


func _sideboard(b, center, width, finish = "walnut"):
	b.box(center + v(0, 0.078, 0), v(width - 0.14, 0.155, 0.46), "veneer")
	b.box(center + v(0, 0.469, 0), v(width, 0.712, 0.545), "ink", 0, true)
	b.box(center + v(0, 0.839, 0), v(width + 0.06, 0.054, 0.65), "tile", 0, false, 0.015)
	var n = maxi(roundi(width / 0.53), 1)
	for j in n:
		var x = ((j + 0.5) / n - 0.5) * width
		b.box(center + v(x, 0.467, 0.289), v(width / n - 0.012, 0.683, 0.05), finish)
		b.box(center + v(x, 0.698, 0.326), v(0.133, 0.015, 0.022), "brass")


# A circular service counter. The rear opening is walkable from either side.
func _service_desk(b, pos, radius, walnut = true):
	var c = b.group(pos)
	var a = 1.13
	for i in 7:
		var theta = -0.987 + i * 0.329
		c.shade(v(sin(theta), 0, cos(theta)) * (radius - 0.158), radius * 0.617, 0.758, theta)
	c.arc(v(0, 0.082, 0), radius - 0.36, radius - 0.019, 0.164, -a, a, "bronze")
	c.arc(v(0, 0.549, 0), radius - 0.35, radius, 0.895, -a, a, "ivory", true)
	c.arc(v(0, 0.151, 0), radius - 0.04, radius + 0.007, 0.031, -a, a, "glow")
	c.arc(v(0, 0.827, 0), radius - 0.85, radius - 0.27, 0.066, -a, a, "veneer")
	c.arc(v(0, 1.002, 0), radius - 0.42, radius + 0.067, 0.055, -a, a, "brass")
	c.arc(v(0, 1.058, 0), radius - 0.43, radius + 0.08, 0.078, -a, a, "tile")
	if walnut:
		for side in SIDES:
			var start = 0.61 if side > 0 else -a
			c.arc(v(0, 0.55, 0), radius - 0.01, radius + 0.02, 0.88, start, start + 0.52, "veneer")
			for row in 9:
				c.arc(v(0, 0.178 + row * 0.095, 0), radius, radius + 0.051, 0.065, start, start + 0.52, "veneer")
	c.monitor(v(0.47, 0.86, radius - 0.504), PI + 0.21, 1)
	c.chair(v(-0.04, 0, radius - 1.23), 0, "leather")
	var reader = c.group(v(-0.717, 1.097, sqrt(pow(radius - 0.157, 2) - 0.514)), -0.323)
	_touchscreen(reader, Vector3.ZERO, 1)


func _tea_table(b, pos, radius = 0.48, idx = 0):
	b.shade(pos, radius * 1.752, radius * 1.752)
	b.cyl(pos + v(0, 0.046, 0), radius * 0.64, 0.061, "bronze")
	b.cyl(pos + v(0, 0.228, 0), radius * 0.21, 0.37, "veneer", true, 36, radius * 0.37)
	b.cyl(pos + v(0, 0.418, 0), radius, 0.04, "brass")
	b.cyl(pos + v(0, 0.447, 0), radius + 0.008, 0.05, "tile", true)
	_notebook(b, pos + v(-0.118, 0.472, 0.089), idx, -0.26)
	var p = pos + v(0.136, 0.472, -0.117)
	b.cyl(p + v(0, 0.009, 0), 0.089, 0.018, "white")
	b.cyl(p + v(0, 0.055, 0), 0.037, 0.084, "white", false, 24, 0.053)
	b.cyl(p + v(0, 0.098, 0), 0.045, 0.002, "#49271a")
	b.ring(p + v(0.051, 0.066, 0), 0.026, 0.007, "white", FRONT)


# Curved returns are made from a single swept profile. The two reveal strips
# follow the inner face continuously, from the floor to the ceiling.
func _cove_profile(b, points, normals, width, depth):
	var frame = SurfaceTool.new()
	var channel = SurfaceTool.new()
	var trim = SurfaceTool.new()
	for st in [frame, channel, trim]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dz = Vector3.BACK * depth * 0.5
	for j in points.size() - 1:
		var a = points[j]
		var c = points[j + 1]
		var n = normals[j]
		var m = normals[j + 1]
		var d = a + n * width
		var e = c + m * width
		b._quad(frame, a - dz, a + dz, c + dz, c - dz, -n, -m)
		b._quad(frame, d - dz, d + dz, e + dz, e - dz, n, m)
		for s in SIDES:
			var end = dz * s
			b._quad(frame, a + end, d + end, e + end, c + end, Vector3.BACK * s, Vector3.BACK * s)
			var middle = dz * s * 0.663
			var edge = dz * 0.128
			var c0 = a - n * 0.006 + middle
			var c1 = c - m * 0.006 + middle
			b._quad(trim, c0 - edge, c0 + edge, c1 + edge, c1 - edge, -n, -m)
			c0 -= n * 0.003
			c1 -= m * 0.003
			edge *= 0.833
			b._quad(channel, c0 - edge, c0 + edge, c1 + edge, c1 - edge, -n, -m)
	var result = []
	for st in [frame, trim, channel]:
		st.index()
		result.append(st.commit())
	return result


func _gallery_returns(b):
	# Span the gallery overhead. Land the light on the casework cornice,
	# leaving the space between the tables and the shelves entirely open.
	var points=[]
	var normals=[]
	for j in 17:
		var t=HALF*j/16.
		var n=v(cos(t),sin(t),0)
		points.append(v(6.425,3.704,0)+n*.631)
		normals.append(n)
	points.append(v(0,4.335,0))
	normals.append(Vector3.UP)
	var pieces=_cove_profile(b,points,normals,.267,.263)
	for z in [-4.929,0.,4.929]:
		for s in SIDES:
			for j in 3:
				b._place(pieces[j],["plaster","chrome","glow"][j],Basis(Vector3.UP,0 if s>0 else PI),v(0,0,z))
			b.box(v(7.306*s,3.677,z),v(.616,.079,.289),"ivory",0,false,.024)
			b.box(v(7.303*s,3.711,z),v(.617,.019,.293),"chrome")


func _touchscreen(b, pos, name, angle = -0.624):
	# Short plinth and a tilting 15-inch touch panel.
	b.box(pos + v(0, 0.009, 0), v(0.264, 0.018, 0.167), "chrome", 0, false, 0.008)
	b.box(pos + v(0, 0.072, -0.022), v(0.094, 0.126, 0.064), "bronze")
	var p = pos + v(0, 0.171, 0)
	var rot = v(angle, 0, 0)
	var axis = v(0, -sin(angle), cos(angle))
	b.block(p, v(0.416, 0.249, 0.031), "chrome", rot)
	b.block(p + axis * 0.017, v(0.397, 0.229, 0.005), "ink", rot)
	var path = "res://art/lcd_%d.png" % name
	if not b.palette.has(path + "_angled"):
		var m = b.mat("white").duplicate()
		m.albedo_texture = b.texture(path)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.palette[path + "_angled"] = m
	b.quad(p + axis * 0.022, 0.384, 0.216, b.palette[path + "_angled"], rot)
	b.root.terminals.append([b.xf * Transform3D(Basis.from_euler(rot), p+axis*.022), name, "desk",Vector2(.384,.216)])


func _worktable(b, p, phase):
	var c = b.group(p)
	c.shade(Vector3.ZERO, 3.472, 1.639)
	c.box(v(0, 0.725, 0), v(3.473, 0.076, 1.369), "tile", 0, true, 0.034)
	c.box(v(0, 0.665, 0), v(3.37, 0.058, 1.256), "stone", 0, false, 0.028)
	for s in SIDES:
		var x = 1.537 * s
		c.box(v(x, 0.354, 0), v(0.144, 0.619, 1.088), "plaster", 0, false, 0.061)
		c.box(v(x, 0.592, 0), v(0.18, 0.119, 1.193), "plaster", 0, false, 0.054)
		c.box(v(x, 0.045, 0), v(0.244, 0.09, 1.144), "chrome", 0, false, 0.041)
		for j in [-1, 0, 1]:
			c.chair(v(j * 1.027, 0, s * 1.114), PI if s > 0 else 0)
			if (phase + j + s) % 3 == 0:
				_notebook(c, v(1.027 * j, 0.763, s * 0.446), 0, s * 0.107)
	c.box(v(0, 0.778, 0), v(2.972, 0.028, 0.093), "chrome", 0, false, 0.012)
	c.box(v(0, 0.883, 0), v(2.861, 0.189, 0.023), "glass", 0, false, 0.009)
	c.box(v(0, 0.972, 0), v(2.89, 0.017, 0.026), "#a7c0c4")
	for s in SIDES:
		_touchscreen(c.group(v(s * 1.023, 0.765, s * 0.187), 0 if s > 0 else PI), Vector3.ZERO, posmod(phase + s, 4))


func _catalogue_column(b):
	var c = b.group(v(0, 0, -6.138))
	c.shade(Vector3.ZERO, 3.77, 3.77)
	c.cyl(v(0, 0.081, 0), 1.644, 0.162, "chrome", true, 64)
	c.cyl(v(0, 0.524, 0), 1.716, 0.774, "plaster", true, 64)
	c.cyl(v(0, 0.366, 0), 1.723, 0.384, "stone", false, 64)
	c.ring(v(0, 0.56, 0), 1.726, 0.016, "brass")
	c.ring(v(0, 0.155, 0), 1.708, 0.023, "glow")
	c.ring(v(0, 0.836, 0), 1.711, 0.016, "chrome")
	c.cyl(v(0, 0.928, 0), 1.798, 0.081, "tile", false, 64)
	c.ring(v(0, 0.914, 0), 1.789, 0.02, "chrome")
	c.cyl(v(0, 2.364, 0), 1.174, 2.819, "stone", true, 64)
	for row in 17:
		c.cyl(v(0, 1.591 + row * 0.088, 0), 1.199, 0.056, "plaster", false, 64)
	# A single sculpted shelf carries the metal name, tangent to the column.
	c.box(v(0, 2.402, 1.085), v(1.537, 0.423, 0.294), "stone", 0, false, 0.061)
	c.letters(v(0, 2.399, 1.232), "Library", 0.123, 1.284, "sign", 0, 0.23)
	c.cyl(v(0, 3.887, 0), 1.175, 0.369, "plaster", false, 64, 1.298)
	c.cyl(v(0, 4.284, 0), 1.299, 0.437, "glow", false, 64, 1.687)
	c.ring(v(0, 4.502, 0), 1.688, 0.039, "chrome")
	for j in 5:
		var a = (j - 2) * 0.637
		var axis = v(sin(a), 0, cos(a))
		_touchscreen(c.group(axis * 1.488 + v(0, 0.97, 0), a), Vector3.ZERO, (j + 1) % 4)
	c.light(v(0, 3.572, 1.546), PEARL, 0.533, 3.571)


func _library(b):
	# The counter and reading stations share a continuous ceiling.
	Joinery.new()._cove(b, 0, 0, b.w, b.d, 0.278, 0.313)
	_gallery_returns(b)
	_catalogue_column(b)
	for s in SIDES:
		var wall = b.group(v(s * 7.511, 0, 0), -s * HALF)
		for k in SIDES:
			var center = k * 2.465
			Shelves.fit(wall, v(center, 0, 0), 4.527, 1.137)
			wall.box(v(center, 0.074, 0.202), v(4.552, 0.134, 0.063), "stone", 0, false, 0.021)
			wall.box(v(center, 1.187, 0.134), v(4.58, 0.082, 0.759), "tile", 0, false, 0.034)
			wall.box(v(center, 1.131, 0.469), v(4.432, 0.023, 0.024), "glow")
			wall.box(v(center, 2.431, -0.211), v(4.917, 2.378, 0.354), "stone")
			for f in SIDES:
				wall.box(v(center + f * 1.826, 2.414, -0.018), v(0.024, 2.369, 0.04), "chrome")
			wall.panel(v(center, 2.406, -0.023), 3.353, 1.888, 0, 0 if s == k else 1)
			wall.box(v(center, 3.66, 0.062), v(4.911, 0.111, 0.763), "plaster")
			wall.box(v(center, 3.59, 0.288), v(4.824, 0.022, 0.072), "glow")
			for f in SIDES:
				_touchscreen(wall, v(center + f * 1.058, 1.231, 0.296), 0 if f == k else 1)
			_worktable(b, v(s * 3.36, 0, center), 2 + s + k)
			_wash(b, v(s * 6.273, 4.561, center), v(s * 7.234, 1.203, center), 2.763, ICE)
			Shelves.fit(b, v(s * 4.883, 0, k * 7.531), 4.043, 3.041, PI if k > 0 else 0)
			b.box(v(s * 4.883, 0.067, k * 7.316), v(4.06, 0.128, 0.061), "stone", 0, false, 0.021)
			for f in SIDES:
				b.box(v(s * 4.883 + f * 2.05, 1.53, k * 7.52), v(0.079, 3.06, 0.465), "stone", 0, false, 0.03)
			b.box(v(s * 4.883, 3.131, k * 7.499), v(4.118, 0.122, 0.79), "plaster")
			b.box(v(s * 4.883, 3.053, k * 7.227), v(3.988, 0.021, 0.058), "glow")
			Shelves.fit(wall, v(k * 6.296, 0, 0), 2.314, 3.041)
			wall.box(v(k * 6.296, 3.131, 0.088), v(2.366, 0.121, 0.747), "plaster")
			wall.box(v(k * 6.296, 3.056, 0.374), v(2.308, 0.014, 0.054), "glow")
		for z in [-6.233, 6.233]:
			b.downlight(v(s * 5.981, 4.581, z), 0.129)
		b.plant(v(s * 2.594, 0, -6.585), 1.719)
		_wash(b, v(s * 4.284, 4.566, -6.501), v(s * 4.554, 1.759, -7.517), 3.29)
		_luminous_bar(b, v(s * 4.811, 4.533, 0), 14.429, HALF, "plaster")
	for z in [-2.465, 2.465]:
		b.cyl(v(0, 4.519, z), 1.379, 0.136, "plaster", false, 64)
		b.ring(v(0, 4.437, z), 1.248, 0.023, "chrome")
		b.cyl(v(0, 4.438, z), 1.218, 0.028, "glow", false, 64)
		b.cyl(v(0, 4.399, z), 1.002, 0.062, "plaster", false, 64)
		b.light(v(0, 4.12, z), PEARL, 1.23, 6.82)


func _open_volume(b, p, yaw):
	# A bound spread with a raised fore edge and a crease at the spine.
	var c = b.group(p, yaw)
	var key = "collection_open_book"
	if not b.shapes.has(key):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 24:
			for h in [0,2,1,1,2,3]:
				var t = (j + h % 2) / 24.0
				var u = absf(t * 2.0 - 1.0)
				var rise = 0.019 + sin(PI * u) * 0.014 + 0.006 * u
				var slope = (0.014 * PI * cos(PI * u) + 0.006) / 0.209
				st.set_normal(v(slope if t < 0.5 else -slope, 1.0, 0).normalized())
				st.set_uv(Vector2(t, 0.0 if h > 1 else 1.0))
				st.add_vertex(v((t - 0.5) * 0.418, rise, -0.144 if h > 1 else 0.144))
		st.index()
		b.shapes[key] = st.commit()
		var paper = StandardMaterial3D.new()
		paper.albedo_texture = b.texture(ART + "notes.png")
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		paper.roughness = 0.893
		b.palette[key] = paper
	c.box(v(0, 0.003, 0), v(0.437, 0.006, 0.299), "#526869")
	for s in SIDES:
		c.box(v(s * 0.104, 0.014, 0), v(0.209, 0.017, 0.288), "#ebddc3")
		for k in 8:
			var x = (k + 0.5) / 8.0
			var h = sin(PI * x) * 0.014 + 0.006 * x
			c.box(v(s * 0.209 * x, 0.011 + h * 0.5, 0), v(0.026, 0.014 + h, 0.286), "#f2e5cf")
	c._place(b.shapes[key], b.palette[key], Basis.IDENTITY, Vector3.ZERO)
	c.box(v(-0.009, 0.011, 0.173), v(0.013, 0.003, 0.072), "#862f3e")


func _laid_volume(c, p, yaw, index):
	var book = c.group(p, yaw)
	book.box(v(0, 0.022, 0), v(0.231, 0.043, 0.347), JACKETS[index])
	book.box(v(0.003, 0.022, 0), v(0.229, 0.037, 0.344), "#ecdfc9")
	var key = ART + "cover_%d.png" % index
	if not c.palette.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_texture = c.texture(key)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		c.palette[key] = m
	book.quad(v(0, 0.044, 0), 0.231, 0.347, c.palette[key], v(-HALF, 0, 0))


func _book_lamp(c, p):
	# Articulated brass stem with a warm, shielded pool of light on the page.
	c.cyl(p + v(0, 0.014, 0), 0.114, 0.028, "brass", false, 32, 0.092)
	c.cyl(p + v(0, 0.209, 0), 0.012, 0.381, "brass", false, 14)
	c.ball(p + v(0, 0.386, 0), v(0.042, 0.043, 0.043), "bronze")
	c.beam(p + v(0, 0.386, 0), p + v(0, 0.434, 0.143), 0.012, "brass")
	for s in SIDES:
		c.beam(p + v(0, 0.434, 0.143), p + v(s * 0.168, 0.433, 0.143), 0.009, "brass")
		c.beam(p + v(s * 0.168, 0.433, 0.143), p + v(s * 0.168, 0.366, 0.187), 0.009, "brass")
	c.box(p + v(0, 0.359, 0.197), v(0.329, 0.098, 0.149), "#315d5e", 0, false, 0.046)
	c.box(p + v(0, 0.322, 0.197), v(0.326, 0.027, 0.136), "brass", 0, false, 0.012)
	c.box(p + v(0, 0.304, 0.197), v(0.302, 0.014, 0.118), "goldlight", 0, false, 0.006)
	c.spot(p + v(0, 0.286, 0.197), p + v(0, 0.006, 0.366), SUN, 0.309, 0.973, 48.0)


func _reader_chair(c, p, angle, cover, footrest):
	var base = c.group(p, angle)
	base.seat(Vector3.ZERO)
	base.shade(Vector3.ZERO, 1.31, 1.163)
	base.cyl(v(0, 0.079, 0), 0.356, 0.123, "bronze", false, 36, 0.193)
	base.cyl(v(0, 0.141, 0), 0.117, 0.148, "chrome", false, 20)
	base.collider(v(0,0.321,0),v(0.937,0.623,0.949))
	var g = c.get_script().new()
	base.add_child(g)
	g.init(1.02,1.04,1.33)
	g.name="Swivel"
	c.root.seats[-1].append(g)
	g.box(v(0, 0.239, 0), v(0.914, 0.179, 0.92), "bronze", 0, false, 0.078)
	g.cushion(v(0, 0.269, -0.014), v(0.963, 0.161, 0.956), cover)
	g.cushion(v(0, 0.4, 0.053), v(0.796, 0.198, 0.857), cover, v(-0.049, 0, 0))
	g.cushion(v(0, 0.754, -0.447), v(0.902, 1.081, 0.218), cover, v(-0.212, 0, 0))
	g.cushion(v(0, 0.779, -0.303), v(0.725, 0.627, 0.209), cover, v(-0.238, 0, 0))
	g.cushion(v(0, 1.129, -0.361), v(0.714, 0.257, 0.235), cover, v(-0.117, 0, 0))
	for s in SIDES:
		g.cushion(v(s * 0.441, 0.448, -0.022), v(0.179, 0.421, 0.938), cover)
		g.cushion(v(s * 0.451, 0.61, -0.005), v(0.181, 0.13, 0.872), cover, v(0.041, 0, 0))
		g.cushion(v(s * 0.41, 0.929, -0.306), v(0.126, 0.641, 0.37), cover, v(-0.273, 0.169 * s, 0.04 * s))
	g.finish()
	if footrest:
		base.shade(v(0, 0, 1.071), 0.793, 0.566)
		base.box(v(0, 0.177, 1.071), v(0.648, 0.275, 0.439), "veneer", 0, true, 0.089)
		base.cushion(v(0, 0.321, 1.071), v(0.706, 0.166, 0.49), cover)


func _reading_group(b, center, yaw, cover):
	var c = b.group(center, yaw)
	c.cyl(v(0, 0.009, 0), 1.887, 0.017, "carpet", false, 60)
	c.ring(v(0, 0.021, 0), 1.833, 0.012, "bronze")
	c.ring(v(0, 0.019, 0), 1.797, 0.008, "brass")
	for s in SIDES:
		_reader_chair(c, v(s * 1.071, 0.024, -0.53), -s * 0.27, cover, s < 0)
	var table = c.group(v(0, 0.018, 0.228))
	table.shade(Vector3.ZERO, 1.02, 0.946)
	table.cyl(v(0, 0.041, 0), 0.316, 0.066, "bronze")
	table.cyl(v(0, 0.298, 0), 0.123, 0.461, "veneer", true, 28, 0.18)
	table.cyl(v(0, 0.541, 0), 0.518, 0.031, "brass")
	table.cyl(v(0, 0.576, 0), 0.534, 0.046, "tile", true, 36)
	_open_volume(table, v(-0.066, 0.599, 0.11), 0.238)
	_book_lamp(table, v(0, 0.599, -0.251))
	var p = v(0.292, 0.599, 0.068)
	for i in 2:
		table.box(p + v(0, 0.017 + i * 0.034, 0), v(0.166, 0.034, 0.217), BINDINGS[i + 1], 0.21 * i)
		table.box(p + v(0.003, 0.017 + i * 0.034, 0), v(0.163, 0.026, 0.216), "ivory", 0.21 * i)


func _study(b):
	Joinery.new()._cove(b, 0, 0, b.w, b.d, 0.314, 0.409)
	# A quiet reading lounge. Two pairs of sheltered chairs on each side sit
	# between full book walls, a window seat and the round periodical table.
	for side in SIDES:
		var c = b.group(v(side * 7.438, 0, 0), -side * HALF)
		for j in 5:
			var x = (j - 2) * 2.705
			if j == 2:
				_pane(c, v(0, 1.666, -0.094), 2.748, 3.319, "stone")
				c.art(v(0, 2.144, -0.056), 2.291, 1.56, 0, 0 if side > 0 else 2)
				c.sofa(v(0, 0, 0.586), 2.507, 0, "ivory")
			else:
				Shelves.fit(c, v(x, 0, 0), 2.65, 2.938)
				c.box(v(x, 0.092, 0.206), v(2.718, 0.163, 0.085), "veneer")
				c.box(v(x, 2.972, 0.024), v(2.759, 0.077, 0.508), "brass")
				c.box(v(x, 2.929, 0.252), v(2.605, 0.027, 0.037), "goldlight")
				c.box(v(x, 3.181, -0.028), v(2.732, 0.394, 0.511), "stone")
			for s in SIDES:
				c.box(v(x + s * 1.321, 1.537, 0.197), v(0.061, 3.073, 0.154), "stone", 0, false, 0.022)
		c.box(v(0, 3.443, -0.003), v(13.79, 0.171, 0.812), "plaster", 0, false, 0.055)
		c.box(v(0, 3.551, 0.193), v(13.673, 0.045, 0.247), "goldlight")
		for j in [-1,0,1]:
			_wash(c, v(j * 4.61, 4.502, 1.177), v(j * 4.61, 1.757, 0.043), 3.709, SUN)
		for j in 2:
			var near = j == 1
			var chair = b.textile("7b9391" if (near == (side < 0)) else "b49e89")
			_reading_group(b, v(side * 4.357, 0, -3.037 + j * 6.067), -side * (0.488 if near else 0.186), chair)
		# A pair of small catalogue desks are tucked into the entry wall.
		var shelf = b.group(v(side * 4.431, 0, 7.473), PI)
		Shelves.fit(shelf, Vector3.ZERO, 4.249, 1.036)
		shelf.box(v(0, 1.092, 0.063), v(4.29, 0.081, 0.678), "tile", 0, false, 0.035)
		for j in 4:
			_book(shelf, v(-1.451 + j * 0.429, 1.132, 0.071), j + (1 if side > 0 else 0))
		_touchscreen(shelf, v(1.306, 1.133, 0.138), 0)
		shelf.art(v(0, 2.547, -0.525), 3.481, 1.191, 0, 1 if side > 0 else 5)
		Shelves.fit(b, v(side * 5.518, 0, -7.492), 3.433, 2.868)
		b.box(v(side * 5.499, 2.918, -7.478), v(3.541, 0.111, 0.615), "veneer", 0, false, 0.029)
		b.box(v(side * 5.499, 2.859, -7.211), v(3.416, 0.025, 0.041), "glow")
		b.plant(v(side * 3.218, 0, -6.594), 1.881)
		b.box(v(side * 3.613, 2.061, -7.62), v(0.286, 4.116, 0.583), "stone", 0, true, 0.097)
		_wash(b, v(side * 3.774, 4.561, -6.352), v(side * 3.539, 1.558, -7.82), 2.866, PEARL)
		b.box(v(side * 4.668, 4.404, 0), v(4.796, 0.271, 13.74), "plaster", 0, false, 0.127)
		b.box(v(side * 2.309, 4.46, 0), v(0.132, 0.033, 13.419), "glow")
		b.box(v(side * 2.337, 4.288, 0), v(0.144, 0.017, 13.563), "brass")
		for k in [-4.854, -1.564, 1.564, 4.854]:
			b.downlight(v(side * 4.864, 4.249, k), 0.074)
	b.sofa(v(0, 0, -6.861), 4.111, 0, "ivory")
	_tea_table(b, v(-0.917, 0, -5.391), 0.503, 4)
	_tea_table(b, v(0.917, 0, -5.391), 0.503, 1)
	var stand = b.group(v(0, 0, -0.89))
	stand.cyl(v(0, 0.08, 0), 0.956, 0.16, "bronze", false, 48)
	stand.cyl(v(0, 0.427, 0), 0.772, 0.584, "veneer", true, 48)
	stand.cyl(v(0, 0.416, 0), 1.073, 0.067, "tile", true, 56)
	stand.cyl(v(0, 0.728, 0), 1.088, 0.036, "brass", false, 56)
	stand.cyl(v(0, 0.767, 0), 1.107, 0.055, "tile", true, 56)
	for j in 15:
		var t = j * TAU / 15
		_book(stand, v(sin(t) * 0.897, 0.45, cos(t) * 0.897), j % 6, 0.246, t)
	_open_volume(stand, v(-0.117, 0.795, 0.71), 0.099)
	for j in 6:
		var t = (j + 1) * TAU / 7
		var p = v(sin(t) * 0.739, 0.795, cos(t) * 0.739)
		_laid_volume(stand, p, t, j)
		if j % 3 == 2:
			_laid_volume(stand, p + v(0.02,0.044,-0.013), t + 0.18, (j + 2) % 6)
	stand.cyl(v(0, 1.006, 0), 0.023, 0.437, "brass")
	stand.cyl(v(0, 1.238, 0), 0.393, 0.052, "goldlight", false, 40)
	stand.cyl(v(0, 1.302, 0), 0.409, 0.095, "brass", false, 40, 0.146)
	stand.cyl(v(0, 1.353, 0), 0.146, 0.021, "bronze")
	_ceiling_ring(b, v(0, 3.892, -0.89), 1.707)
	stand.light(v(0, 1.146, 0), SUN, 0.402, 1.803)
	for z in [-3.329, 2.746]:
		b.light(v(0, 3.532, z), PEARL, 1.363, 5.948)


func _display_stand(b, p, idx):
	b.collider(p + v(0, 1.124, 0.099), v(1.751, 2.248, 0.497))
	b.box(p + v(0, 1.122, -0.055), v(1.742, 2.244, 0.178), "#d1c6b1")
	for side in SIDES:
		b.box(p + v(side * 0.853, 1.128, 0.0915), v(0.043, 2.255, 0.445), "plaster")
	b.box(p + v(0, 0.127, 0.076), v(1.709, 0.251, 0.452), "stone")
	for j in 5:
		var y = j * 0.471 + 0.265
		b.box(p + v(0, y, 0.099), v(1.701, 0.048, 0.484), "plaster")
		b.box(p + v(0, y + 0.019, 0.346), v(1.663, 0.024, 0.018), "brass")
		b.box(p + v(0, y - 0.029, 0.255), v(1.632, 0.014, 0.025), "glow")
		if j == 4:
			break
		for k in 6:
			var title = posmod(idx + j * 2 + (k >> 1), 6)
			var x = (k - 2.5) * 0.269
			var h = [0.327, 0.362, 0.347, 0.33, 0.357, 0.339][title]
			_book(b, p + v(x, y + 0.024, 0.158), title, h)
			_book(b, p + v(x, y + 0.024, 0.221), title, h)


func _carousel(b, p):
	var c = b.group(p)
	c.shade(v(0, 0, 0), 2.76, 2.76)
	c.cyl(v(0, 0.113, 0), 1.041, 0.226, "bronze", true, 64)
	c.cyl(v(0, 0.696, 0), 0.863, 0.921, "ivory", false, 64)
	for j in 3:
		var y = 0.242 + j * 0.465
		c.cyl(v(0, y, 0), 1.257, 0.054, "ivory", j != 1, 64)
		c.ring(v(0, y - 0.017, 0), 1.242, 0.021, "brass")
		c.ring(v(0, y - 0.033, 0), 1.17, 0.012, "glow")
		var n = 22 if j < 2 else 17
		for k in n:
			var a = TAU * k / n
			var axis = v(sin(a), 0, cos(a))
			var h = 0.337 if j < 2 else 0.383
			var r = 1.081 if j < 2 else 0.963
			var idx = posmod(floori(k / 3.0) + j * 2, 6)
			# The spare copy has its own jacket and stands clear of the centre drum.
			_book(c, axis * (r - 0.061) + v(0, y + 0.027, 0), idx, h, a)
			_book(c, axis * r + v(0, y + 0.027, 0), idx, h, a)
	# A flared milk-glass lantern floats over the concentric display shelves.
	c.cyl(v(0, 2.05, 0), 0.416, 1.725, "ivory", false, 48, 0.455)
	c.cyl(v(0, 3.269, 0), 0.454, 0.742, "glow", false, 48, 0.641)
	c.cyl(v(0, 3.96, 0), 0.641, 0.641, "glow", false, 48, 1.041)
	c.ring(v(0, 4.284, 0), 1.041, 0.038, "brass")
	c.cyl(v(0, 4.372, 0), 1.276, 0.149, "plaster", false, 64)
	c.ring(v(0, 4.427, 0), 1.294, 0.047, "chrome")
	c.cyl(v(0, 4.551, 0), 1.468, 0.094, "glow", false, 64)
	for j in 12:
		var a = TAU * j / 12
		var axis = v(sin(a), 0, cos(a))
		c.beam(axis * 0.455 + v(0, 2.891, 0), axis * 0.646 + v(0, 3.64, 0), 0.005, "ivory")
		c.beam(axis * 0.646 + v(0, 3.64, 0), axis * 1.041 + v(0, 4.274, 0), 0.005, "ivory")
	c.light(v(0, 3.551, 0), PEARL, 2.173, 5.042)


func _bookshop(b):
	Joinery.new()._cove(b, 0, 0, b.w, b.d, 0.177, 0.354)
	_carousel(b, v(2.365, 0, 0.741))
	_pane(b, v(-2.633, 2.15, -5.771), 5.921, 4.265, "stone", 1.46)
	b.letters(v(-2.61, 3.518, -5.731), "Bookshop", 0.178, 3.172, "sign", 0, 0.303)
	b.art(v(-2.601, 2.108, -5.73), 4.993, 1.789, 0, 4)
	for j in 3:
		var x = -4.414 + j * 1.784
		_wash(b, v(x, 4.575, -4.61), v(x, 2.762, -5.817), 3.925)
		_display_stand(b, v(1.207 + j * 1.764, 0, -5.611), j)
	b.box(v(2.942, 2.307, -5.598), v(5.368, 0.116, 0.736), "plaster", 0, false, 0.023)
	b.box(v(2.942, 2.241, -5.268), v(5.225, 0.031, 0.048), "glow")
	for x in [0.93, 2.95, 4.97]:
		_wash(b, v(x, 4.575, -4.198), v(x, 1.452, -5.572), 4.814)
	# Stepped countertop, protected display recess and two sales terminals.
	_sideboard(b, v(-2.727, 0, -5.301), 5.153, "plaster")
	var p = v(-2.956, 0, -2.586)
	b.shade(p, 4.93, 1.11)
	b.box(p + v(0, 0.052, 0), v(4.541, 0.103, 0.774), "veneer", 0, false, 0.042)
	b.box(p + v(0, 0.425, 0), v(4.705, 0.695, 0.962), "#cad3c4", 0, true, 0.099)
	b.box(p + v(0, 0.794, 0), v(4.772, 0.064, 1.028), "tile", 0, false, 0.029)
	b.box(p + v(0, 0.402, 0.481), v(4.483, 0.441, 0.037), "glass", 0, false, 0.018)
	b.box(p + v(0, 0.186, 0.489), v(4.486, 0.014, 0.036), "glow")
	for s in SIDES:
		b.box(p + v(s * 1.648, 0.939, 0.311), v(1.42, 0.271, 0.371), "#cad3c4", 0, false, 0.022)
		b.box(p + v(s * 1.648, 1.086, 0.311), v(1.471, 0.049, 0.428), "oak", 0, false, 0.013)
		b.monitor(p + v(s * 1.403, 0.826, -0.031), PI, 2 if s < 0 else 1)
	b.flowers(p + v(-1.991, 1.111, 0.315))
	for j in 5:
		_book(b, p + v((j - 2) * 0.327, 0.827, 0.064), j, 0.315, 0.08 * (2 - j))
	_ceiling_ring(b, v(-2.83, 3.75, -2.667), 1.312, "chrome")
	b.light(v(-2.83, 3.556, -2.667), PEARL, 1.782, 5.935)
	for s in SIDES:
		var side = b.group(v(s * 5.706, 0, 0), -s * HALF)
		for j in 4:
			if s<0 and j==3:
				side.letters(v(-3.011,3.656,-.291),"Course library",.108,2.172)
				continue
			var x = s * (-3.949 + j * 2.32)
			if s == -1 and j < 2:
				Joinery.new()._relief(side, x, -0.29, 2.247, 0.741, 2.772)
			else:
				Shelves.fit(side, v(x, 0, 0), 2.279, 2.46)
				side.box(v(x, 2.532, 0.061), v(2.306, 0.124, 0.536), "plaster")
				side.box(v(x, 2.459, 0.275), v(2.208, 0.021, 0.031), "glow")
		_luminous_bar(b, v(s * 4.423, 4.533, 0), 9.739, HALF, "plaster")
		if s>0:b.plant(v(s * 4.579, 0, 4.861), 1.741)
	# Double-sided island with readable faces in both directions.
	for s in SIDES:
		_display_stand(b.group(v(-2.87, 0, 1.389 + s * 0.155), 0 if s > 0 else PI), Vector3.ZERO, 3 + s)
	b.shade(v(-2.87, 0, 1.389), 2.056, 1.143)
	b.box(v(-2.87, 2.274, 1.389), v(1.765, 0.046, 0.946), "ivory", 0, false, 0.019)
	b.box(v(-2.87, 1.101, 1.389), v(1.702, 2.202, 0.034), "stone")
	for sign_ in SIDES:
		b.box(v(-2.87 + sign_ * 0.851, 1.126, 1.389), v(0.049, 2.25, 0.048), "brass")
	_luminous_bar(b, v(-2.883, 4.544, 2.017), 2.946, 0, "plaster")
	for x in [-2.84, -0.02, 2.84]:
		b.downlight(v(x, 4.586, 4.451), 0.106)


class WaitingCall extends Node3D:
	var names = []
	var lamps = []
	var called = -1
	var waiting = -1
	var elapsed = 0.0

	func _switch(lane):
		called = lane
		for i in lamps.size():
			var color = Color("57e9ac") if i == called else Color("f7e9d2")
			lamps[i].albedo_color = color
			lamps[i].emission = color
			lamps[i].emission_energy_multiplier = 2.36 if i == called else 0.76

	func _process(delta):
		var home = get_tree().current_scene
		if not home or not "loaded" in home or not home.loaded or not "player" in home or not home.player:
			return
		var player = home.player
		var p = to_local(player.resting if player.seated else player.global_position)
		if absf(p.x) > 7.92 or absf(p.y) > 1.4 or p.z > 9.12 or p.z < -2.92:
			if called != -1:
				_switch(-1)
			waiting = -1
			elapsed = 0.0
			return
		if not player.seated or absf(p.x) < 3.58 or p.z < 2.31:
			waiting = -1
			elapsed = 0.0
			return
		var lane = 0 if p.x < 0 else 1
		if waiting != lane:
			waiting = lane
			elapsed = 0.0
			_switch(-1)
		if called == lane:
			return
		elapsed += delta
		if elapsed >= 3.0:
			_switch(lane)
			if "ui" in home and home.ui:
				home.ui.alert(names[lane] + "    ·    Follow the green lights", 5.5)
			if "audio" in home and home.audio:
				home.audio.play("verify", 0.92, -14.0)


func _salon(b, east):
	# Both salons have the same orientation and visitor flow. The registration
	# suites at the end of the passages are furnished for different services.
	var queue = WaitingCall.new()
	queue.name = "Reception call"
	b.add_child(queue)
	queue.names = ["Admissions", "Registration"] if east else ["Visitor services", "Consultation"]
	var doors = []
	var joinery = Joinery.new()
	joinery._cove(b, 0, 5.051, 15.8, 7.898, 0.143, 0.205)
	b.box(v(0, 2.3, -0.776), v(6.241, 4.6, 3.703), "stone", 0, true, 0.187)
	_pane(b, v(0, 2.11, 1.101), 3.619, 4.201, "veneer", 1.206)
	b.logo(v(0, 2.427, 1.125), 1.016)
	b.cyl(v(0, 0.009, 3.452), 2.986, 0.018, "tile", false, 72)
	b.ring(v(0, 0.021, 3.452), 2.971, 0.016, "brass")
	_service_desk(b, v(0, 0.018, 2.679), 2.161)
	_ceiling_ring(b, v(0, 3.793, 3.542), 1.489)
	b.cyl(v(0, 4.545, 3.542), 2.343, 0.113, "plaster", false, 80)
	b.ring(v(0, 4.483, 3.542), 2.327, 0.027, "bronze")
	b.ring(v(0, 4.483, 3.542), 2.219, 0.013, "glow")
	b.light(v(0, 3.431, 3.581), SUN, 1.469, 5.77)
	b.box(v(0, 2.3, -5.878), v(0.187, 4.6, 6.254), "stone", 0, true)
	b.box(v(0, 2.3, -2.74), v(7.3, 4.6, 0.244), "stone", 0, true)
	for s in SIDES:
		var name = queue.names[0 if s < 0 else 1]
		var lamp = b.mat("glow").duplicate()
		queue.lamps.append(lamp)
		doors.append([v(s * 4.7, 0, -2.74), 0.0, 2.1, 2.88, name])
		# A continuous recessed reveal carries the call light to the doorway.
		_passage(b, s, lamp, name)
		b.box(v(s * 1.849, 2.147, 1.118), v(0.067, 4.275, 0.124), "chrome")
		b.box(v(s * 1.916, 2.133, 1.089), v(0.037, 4.246, 0.037), "glow")
		b.box(v(s * 2.453, 2.094, 1.071), v(0.024, 4.156, 0.022), "brass")
		_wash(b, v(s * 1.162, 4.536, 2.197), v(s * 0.587, 1.78, 1.14), 4.736, PEARL)
		# Low lounge groups keep an unobstructed path either side of the desk.
		_rug(b, s * 5.672, 5.241, 3.711, 4.926)
		b.sofa(v(s * 6.948, 0.015, 5.252), 2.896, -s * HALF, "ivory")
		b.sofa(v(s * 4.823, 0.015, 3.379), 1.56, -s * 0.129, "fabric")
		b.sofa(v(s * 4.823, 0.015, 7.104), 1.56, PI + s * 0.129, "fabric")
		_tea_table(b, v(s * 5.166, 0.017, 5.25), 0.499, 2 if east else 5)
		var side = b.group(v(s * 7.766, 0, 5.197), -s * HALF)
		_pane(side, v(0, 2.106, 0), 6.516, 4.151, "plaster", 1.634)
		side.art(v(0, 2.284, 0.038), 3.96, 1.59, 0, (2 if east else 1) + s)
		b.plant(v(s * 6.925, 0, 2.088), 1.581 if east else 1.726)
		joinery._canopy(b, s * 5.591, 5.087, 3.308, 5.948, 4.234)
		for z in [3.679, 6.692]:
			_wash(b, v(s * 6.458, 4.204, z), v(s * 7.744, 1.731, z), 3.831, PEARL)
		_suite(b.group(v(s * 3.956, 0, -5.877)), s, east)
	b.set_meta("doors", doors)
	queue._switch(-1)


func _passage(b, s, lamp, title):
	# Pockets for the two manual panels are buried inside the thicker jambs.
	b.box(v(s * 6.827, 2.3, -2.74), v(2.154, 4.6, 0.244), "stone", 0, true)
	b.box(v(s * 4.7, 3.74, -2.74), v(2.1, 1.72, 0.244), "stone", 0, true)
	b.box(v(s * 7.112, 2.3, -0.779), v(1.577, 4.6, 3.706), "stone", 0, true, 0.167)
	b.box(v(s * 4.702, 4.028, -0.806), v(3.37, 1.151, 3.807), "plaster", 0, true, 0.101)
	b.box(v(s * 4.701, 3.44, -0.741), v(0.591, 0.061, 3.631), "glow", 0, false, 0.027)
	b.box(v(s * 4.7, 3.898, 1.153), v(3.173, 0.756, 0.138), "stone", 0, false, 0.054)
	b.letters(v(s * 4.7, 3.906, 1.222), title, 0.141, 2.668, "sign", 0, 0.202)
	for f in SIDES:
		var x = s * 4.7 + f * 1.106
		b.box(v(x, 1.449, -2.739), v(0.112, 2.898, 0.317), "bronze")
		b.box(v(x - f * 0.047, 1.429, -2.575), v(0.013, 2.811, 0.016), "brass")
		var edge = s * 4.7 + f * 1.498
		b.box(v(edge, 1.735, 1.084), v(0.165, 3.463, 0.157), "tile", 0, false, 0.061)
		b.box(v(edge - f * 0.036, 1.723, 1.162), v(0.047, 3.297, 0.02), lamp)
		b.box(v(edge + f * 0.067, 1.864, -0.784), v(0.167, 3.156, 3.668), "stone")
		b.box(v(edge, 0.172, -0.748), v(0.19, 0.342, 3.704), "tile")
		b.box(v(edge - f * 0.092, 0.252, -0.754), v(0.019, 0.039, 3.665), lamp)
		b.box(v(s * 4.7 + f * 1.225, 0.005, -0.753), v(0.021, 0.009, 3.703), "bronze")
		b.box(v(edge - f * 0.021, 3.312, -0.774), v(0.089, 0.053, 3.674), "chrome")
		b.box(v(edge - f * 0.079, 3.31, -0.773), v(0.041, 0.025, 3.653), lamp)
		b.box(v(s * 4.7, 0.005, -0.753 + f * 1.8515), v(2.428, 0.009, 0.021), "bronze")
		for j in 3:
			b.box(v(edge - f * 0.014, 1.834, -2.004 + j * 1.233), v(0.043, 2.953, 0.033), "chrome")
	b.box(v(4.7 * s, 2.938, -2.739), v(2.323, 0.116, 0.317), "bronze")
	b.box(v(4.7 * s, 2.949, -2.574), v(2.138, 0.027, 0.014), lamp)
	b.box(v(4.7 * s, 3.468, 1.094), v(3.184, 0.127, 0.142), "ivory", 0, false, 0.025)
	b.box(v(4.7 * s, 3.452, 1.167), v(3.129, 0.042, 0.023), lamp)


func _suite(c, s, east):
	# Visitor services and admissions have individual interview desks. The
	# other two rooms are an informal consultation and a registration counter.
	_rug(c, 0, 0.012, 6.493, 4.892)
	var kit = Joinery.new()
	kit._cove(c, s * 0.041, -0.054, 7.806, 6.138, 0.184, 0.344)
	kit._canopy(c, 0, -0.064, 5.013, 3.649, 4.109)
	for f in SIDES:
		kit._double_spot(c, f * 1.454, -1.363, 4.081, v(f * 1.834, 1.248, -2.718), 1.892)
		c.downlight(v(f * 1.637, 4.086, 1.012), 0.073)
		c.box(v(0.744 * s + 1.109 * f, 1.438, 3.001), v(0.14, 2.876, 0.089), "chrome")
	c.box(v(0.744 * s, 2.94, 3.001), v(2.368, 0.128, 0.089), "chrome")
	c.box(v(0.744 * s, 2.919, 2.947), v(2.177, 0.026, 0.023), "glow")
	c.light(v(0, 3.307, 0), PEARL, 1.361, 5.029)
	var side = c.group(v(3.839, 0, 0), -HALF)
	_pane(side, v(0, 2.104, 0.038), 4.584, 3.493, "stone", 1.402)
	for sign_ in SIDES:
		var x = 2.178 * sign_
		side.box(v(x, 2.025, 0.135), v(0.138, 3.362, 0.136), "chrome", 0, false, 0.036)
		side.box(v(x, 2.027, 0.214), v(0.056, 2.553, 0.039), "glow", 0, false, 0.018)
	if s < 0 or east:
		_sideboard(side, v(0, 0, 0.412), 3.868, "ivory")
		kit._lamp(side, v(-1.371, 0.867, 0.441), 0.799)
		kit._folio(side, v(1.25, 0.866, 0.449), 1 if east else 3)
		if s < 0:
			side.art(v(0, 2.283, 0.084), 3.197, 1.378, 0, 4 if east else 1)
		else:
			kit._whiteboard(side, v(0, 2.214, 0.141), 3.105, 1.613)
	else:
		kit._lamp(c, v(2.95, 0, 1.159), 1.769)
		c.light(v(2.95, 1.525, 1.159), SUN, 0.607, 3.46)
	if s < 0:
		_sideboard(c, v(0, 0, -2.582), 5.083, "ivory")
		c.desk(v(0.38, 0.013, -0.418), 2.896, 1.043, 0, "ivory")
		c.box(v(0.38, 0.463, -0.789), v(2.653, 0.404, 0.062), "veneer")
		c.box(v(0.38, 0.594, 0.065), v(2.672, 0.184, 0.044), "stone")
		c.box(v(0.38, 0.512, 0.085), v(2.664, 0.022, 0.023), "brass")
		c.chair(v(0.421, 0.014, -1.424), 0, "leather")
		c.monitor(v(1.235, 0.774, -0.197), PI, 1 if east else 0)
		_notebook(c, v(0.03, 0.774, -0.355), 3 if east else 1)
		c.sofa(v(-0.217, 0.014, 1.029), 1.046, PI + 0.084, "fabric")
		c.sofa(v(1.084, 0.014, 1.027), 1.046, PI - 0.084, "fabric")
		Shelves.fit(c, v(-3.663, 0, -0.036), 3.47, 1.395, HALF)
		c.box(v(-3.658, 1.419, -0.036), v(0.476, 0.057, 3.548), "ivory", 0, false, 0.019)
		if east:
			c.panel(v(-3.932, 2.497, -0.038), 2.268, 1.276, HALF, 2)
		else:
			c.lamp(v(-2.168, 0.866, -2.567))
			_laid_volume(c, v(-3.592, 1.45, -0.439), HALF, 2)
			_laid_volume(c, v(-3.592, 1.45, 0.233), HALF, 5)
	else:
		_pane(c, v(0, 1.943, -2.923), 5.749, 3.843, "stone", 1.444)
		c.box(v(0, 3.899, -2.944), v(5.823, 0.106, 0.371), "ivory", 0, false, 0.021)
		c.box(v(0, 3.841, -2.81), v(5.721, 0.018, 0.034), "glow")
		if east:
			_sideboard(c, v(0, 0, -2.548), 5.433, "ivory")
			_screen(c, v(0, 2.301, -2.885), 2.77, "visits")
			c.box(v(0, 0.497, -0.845), v(4.512, 0.966, 0.747), "stone", 0, true, 0.068)
			c.box(v(0, 0.133, -0.475), v(4.277, 0.086, 0.058), "veneer")
			c.box(v(0, 1.009, -0.845), v(4.577, 0.081, 0.836), "tile", 0, false, 0.038)
			for f in SIDES:
				c.monitor(v(f * 1.148, 1.052, -0.718), PI, 0 if f < 0 else 2)
				_touchscreen(c, v(f * 0.631, 1.052, -0.642), 1)
			c.sofa(v(-3.107, 0, 0.514), 2.365, HALF, "ivory")
		else:
			c.art(v(0, 2.33, -2.883), 3.877, 1.669, 0, 5)
			c.sofa(v(0, 0.015, -1.734), 3.186, 0, "ivory")
			for f in SIDES:
				c.sofa(v(f * 1.932, 0.015, -0.042), 1.239, -f * (HALF + 0.288), "fabric")
			_tea_table(c, v(0, 0.015, -0.307), 0.663, 2)
			Shelves.fit(c, v(-3.469, 0, -0.054), 3.865, 2.228, HALF)
			c.plant(v(2.752, 0, -2.026), 1.706)


func _barrel_height(t):
	return 4.494 - t * t * 1.033


func _barrel_vault(b):
	# Each half is a continuous, gently curved soffit. Light slots follow the
	# same curve to the capitals along both long walls of the classroom.
	var soffit = SurfaceTool.new()
	var strip = SurfaceTool.new()
	soffit.begin(Mesh.PRIMITIVE_TRIANGLES)
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 20:
		var t0 = j / 20.0
		var t1 = (j + 1) / 20.0
		var p = v(1.632 + t0 * 6.251, _barrel_height(t0), 0)
		var q = v(1.632 + t1 * 6.251, _barrel_height(t1), 0)
		var n0 = v(-2.066 * t0, -6.251, 0).normalized()
		var n1 = v(-2.066 * t1, -6.251, 0).normalized()
		var axis = v(0, 0, 7.994)
		b._quad(soffit, p - axis, p + axis, q + axis, q - axis, n0, n1)
		if j > 0 and j < 19:
			for z in [-6.38, -4.253, -2.126, 0.0, 2.126, 4.253, 6.38]:
				var dz = v(0, 0, 0.071)
				var offset = v(0, -0.015, z)
				b._quad(strip, p + offset - dz, p + offset + dz, q + offset + dz, q + offset - dz, n0, n1)
	soffit.index()
	strip.index()
	var ceiling = soffit.commit()
	var lights = strip.commit()
	for side in SIDES:
		var axis = Basis(Vector3.UP, 0 if side > 0 else PI)
		b._place(ceiling, "plaster", axis, Vector3.ZERO)
		b._place(lights, "glow", axis, Vector3.ZERO)
		b.box(v(side * 1.628, 4.378, 0), v(0.075, 0.31, 15.974), "stone")
		b.box(v(side * 1.669, 4.265, 0), v(0.021, 0.082, 15.982), "goldlight")
		b.box(v(side * 7.647, 3.363, 0), v(0.499, 0.657, 15.978), "plaster", 0, false, 0.126)
		b.box(v(side * 7.517, 3.054, 0), v(0.303, 0.054, 15.967), "glow")
		b.box(v(side * 7.416, 3.207, 0), v(0.067, 0.046, 15.999), "brass")
		b.box(v(side * 1.58, 4.218, 0), v(0.036, 0.029, 15.988), "chrome")
	b.box(v(0, 4.372, 0), v(3.265, 0.282, 15.985), "plaster")
	for z in [-5.172, -1.724, 1.724, 5.172]:
		b.cyl(v(0, 4.196, z), 0.919, 0.062, "brass", false, 48)
		b.cyl(v(0, 4.127, z), 0.721, 0.125, "glow", false, 48, 0.899)
		b.cyl(v(0, 4.054, z), 0.119, 0.037, "bronze")
		b.light(v(0, 3.891, z), PEARL, 1.165, 6.659)


func _study_chair(b, p, yaw):
	# Polished continuous side frames spring up from two floor runners.
	# Separate eased cushions and narrow arms echo the waiting salons.
	var c = b.group(p, yaw)
	var warm_cloth = b.textile("9d9186")
	c.shade(Vector3.ZERO, 0.721, 0.737)
	c.seat(Vector3.ZERO)
	c.collider(v(0, 0.425, 0), v(0.564, 0.119, 0.547))
	c.box(v(0, 0.391, -0.008), v(0.533, 0.043, 0.509), "bronze", 0, false, 0.019)
	c.cushion(v(0, 0.458, 0.013), v(0.566, 0.137, 0.574), warm_cloth)
	c.cushion(v(0, 0.731, -0.267), v(0.554, 0.515, 0.122), warm_cloth, v(-0.143, 0, 0))
	c.cushion(v(0, 0.719, -0.211), v(0.495, 0.444, 0.071), warm_cloth, v(-0.143, 0, 0))
	for s in SIDES:
		var x = 0.291 * s
		var line = [v(x, 0.033, -0.282), v(x, 0.033, 0.207), v(x, 0.049, 0.257),
				v(x, 0.091, 0.271), v(x, 0.582, 0.174), v(x, 0.626, 0.146),
				v(x, 0.638, 0.114), v(x, 0.638, -0.19), v(x, 0.681, -0.258),
				v(x, 0.884, -0.311), v(x * 0.88, 0.889, -0.301)]
		for k in line.size() - 1:
			c.beam(line[k], line[k + 1], 0.014, "chrome")
			c.ball(line[k], Vector3.ONE * 0.028, "chrome")
		c.box(v(x, 0.656, -0.053), v(0.061, 0.037, 0.324), "bronze", 0, false, 0.018)
		c.cushion(v(x, 0.678, -0.053), v(0.067, 0.039, 0.328), warm_cloth)
		c.beam(v(x, 0.374, 0.211), v(x, 0.374, -0.223), 0.016, "chrome")
		c.beam(v(x, 0.374, -0.221), v(x, 0.677, -0.252), 0.014, "chrome")
		for f in SIDES:
			c.box(v(x, 0.017, 0.211 * f), v(0.048, 0.033, 0.073), "bronze", 0, false, 0.012)
			c.beam(v(x * 0.787, 0.387, f * 0.173), v(x, 0.373, f * 0.173), 0.016, "chrome")


func _lecture(b):
	_barrel_vault(b)
	_pane(b, v(0, 2.116, -7.777), 5.92, 4.152, "stone", 1.436)
	_ribs(b, v(0, 2.256, -7.679), 5.791, 3.262, "stone", 0.098)
	_screen(b, v(0, 2.27, -7.616), 4.453, "lecture_4")
	b.desk(v(0, 0, -5.115), 4.105, 0.878, 0, "ivory")
	b.box(v(0, 0.677, -5.115), v(4.078, 0.027, 0.861), "veneer", 0, false, 0.011)
	b.chair(v(-0.621, 0, -6.011), 0, "leather")
	b.monitor(v(-0.991, 0.76, -4.945), PI, 0)
	b.lamp(v(1.607, 0.76, -5.186))
	_notebook(b, v(0.44, 0.762, -5.244), 4)
	b.box(v(0, 0.398, -4.721), v(3.846, 0.571, 0.091), "stone", 0, false, 0.023)
	b.box(v(0, 0.132, -4.673), v(3.799, 0.029, 0.021), "brass")
	for s in SIDES:
		Shelves.fit(b, v(s * 5.003, 0, -7.458), 3.627, 1.178)
		b.box(v(s * 5.003, 1.196, -7.46), v(3.689, 0.051, 0.527), "ivory", 0, false, 0.021)
		_wash(b, v(s * 3.086, 4.338, -6.839), v(s * 2.886, 1.763, -7.73), 2.807)
		b.plant(v(s * 6.517, 0, -6.336), 1.86)
		var side = b.group(v(s * 7.644, 0, 0), -s * HALF)
		_pane(side, v(0, 1.536, -0.071), 15.231, 3.025, "stone", 1.62)
		for j in 5:
			var x = (j - 2) * 3.223
			side.box(v(x, 1.572, 0.149), v(0.536, 3.147, 0.499), "plaster", 0, true, 0.114)
			side.box(v(x, 0.139, 0.17), v(0.59, 0.277, 0.532), "stone")
			for m in [-1, 0, 1]:
				side.box(v(x + m * 0.091, 1.614, 0.399), v(0.028, 2.405, 0.027), "glow")
			side.box(v(x, 3.114, 0.194), v(0.621, 0.414, 0.636), "plaster", 0, false, 0.081)
		for j in 4:
			var x = (j - 1.5) * 3.223
			Shelves.fit(side, v(x, 0, 0.186), 2.475, 0.878)
			side.box(v(x, 0.921, 0.189), v(2.513, 0.086, 0.515), "ivory", 0, false, 0.033)
			side.box(v(x, 0.878, 0.414), v(2.481, 0.009, 0.031), "bronze")
			if j == 1:
				side.panel(v(x, 1.923, -0.035), 2.138, 1.2, 0, 0)
			elif j == 3:
				side.art(v(x, 1.882, -0.035), 2.199, 1.056, 0, 5 if s > 0 else 1)
			else:
				_ribs(side, v(x, 1.927, -0.012), 2.415, 1.91, "plaster", 0.072)
			if j % 2 == 0:
				_wash(b, v(s * 6.623, 3.835, x * s), v(s * 7.62, 1.527, x * s), 2.942)
		# Leave a full metre behind each chair for crossing the row on foot.
		for j in 4:
			var p = v(s * 3.573, 0, -2.827 + 2.471 * j)
			b.shade(p, 4.792, 0.891)
			b.box(p + v(0, 0.729, 0), v(4.749, 0.064, 0.847), "ivory", 0, true, 0.031)
			b.box(p + v(0, 0.691, 0), v(4.728, 0.015, 0.818), "brass", 0, false, 0.006)
			b.box(p + v(0, 0.661, 0), v(4.641, 0.046, 0.775), "bronze", 0, false, 0.019)
			for f in SIDES:
				b.box(p + v(f * 2.252, 0.369, 0), v(0.131, 0.613, 0.677), "stone", 0, false, 0.014)
				b.box(p + v(f * 2.253, 0.048, 0), v(0.157, 0.079, 0.693), "chrome", 0, false, 0.015)
			for k in 4:
				var x = (k - 1.5) * 1.105
				_study_chair(b, p + v(x, 0, 0.799), PI)
				if (k + j + s) % 3 != 0:
					_notebook(b, p + v(x - 0.08, 0.761, 0.102), 4 if k % 2 else 0, 0.057 * s)
			b.box(p + v(0, 0.412, -0.327), v(4.391, 0.481, 0.044), "stone")
			b.box(p + v(0, 0.768, -0.307), v(4.394, 0.014, 0.061), "bronze")
			b.box(p + v(0, 0.776, -0.307), v(4.349, 0.005, 0.018), "chrome")
			for f in SIDES:
				b.box(p + v(f * 2.252, 0.381, -0.342), v(0.021, 0.557, 0.021), "brass")
		var back = b.group(v(s * 4.671, 0, 7.989), PI)
		_pane(back, v(0, 1.859, 0.052), 4.681, 3.492, "stone", 1.487)
		back.art(v(0, 2.003, 0.087), 3.996, 1.624, 0, 2 if s < 0 else 4)


func _demonstration_room(b):
	# Built-in storage and acoustic linings narrow the room to ten metres.
	# A shallow vestibule holds the materials for the next group.
	var edge = 5.498
	var finish = b.textile("858e8e")
	var metal = "brass"
	b.box(v(0, 2.282, -7.171), v(b.w, 4.564, 1.627), "stone", 0, true)
	b.box(v(0, 4.219, -0.571), v(b.w - 0.017, 0.735, 12.571), "plaster")
	b.box(v(0, 3.792, -0.562), v(edge * 2.0 - 1.25, 0.19, 10.857), "plaster", 0, false, 0.083)
	b.box(v(0, 3.696, -6.102), v(edge * 2.0, 0.18, 0.507), "stone", 0, false, 0.053)
	b.box(v(0, 3.742, -5.854), v(edge * 2.0 - 0.64, 0.037, 0.074), "glow")
	b.box(v(0, 3.61, 5.452), v(b.w - 0.02, 0.474, 0.563), "stone", 0, false, 0.097)
	b.box(v(0, 3.458, 5.739), v(edge * 2.0 - 0.18, 0.027, 0.017), metal)
	for s in SIDES:
		var width = b.w * 0.5 - edge
		b.box(v(s * (edge + width * 0.5), 2.094, -0.472), v(width, 4.188, 11.961), "stone", 0, true, 0.119)
		# Flush cabinets, a narrow rail for drawings, and fabric absorbers.
		var side = b.group(v(s * edge, 0, -0.476), -s * HALF)
		side.box(v(0, 3.661, 0.21), v(11.63, 0.35, 0.496), "plaster", 0, false, 0.067)
		side.box(v(0, 3.762, 0.47), v(11.492, 0.048, 0.043), "glow")
		side.box(v(0, 3.485, 0.32), v(11.475, 0.019, 0.033), metal)
		for j in 5:
			var x = (j - 2) * 2.19
			side.box(v(x, 2.187, 0.051), v(2.124, 2.478, 0.107), finish, 0, false, 0.042)
			if j % 2 == 0:
				side.box(v(x, 2.188, 0.119), v(1.958, 2.311, 0.108), "plaster", 0, false, 0.046)
				for f in SIDES:
					side.box(v(x + f * 0.849, 2.198, 0.178), v(0.017, 2.036, 0.014), metal)
			if j in [1,3]:
				_wash(side, v(x, 3.639, 0.916), v(x, 1.598, 0.055), 2.274, PEARL)
		_sideboard(side, v(0, 0, 0.327), 6.633, "ivory")
		for f in SIDES:
			Shelves.fit(side, v(f * 4.365, 0, 0.272), 2.062, 0.919)
			side.box(v(f * 4.365, 0.946, 0.273), v(2.108, 0.053, 0.592), "tile", 0, false, 0.025)
		side.box(v(0, 0.899, 0.205), v(6.571, 0.03, 0.277), "veneer")
		_laid_volume(side, v(1.772, 0.869, 0.392), -0.06, 3)
		_laid_volume(side, v(1.799, 0.913, 0.353), 0.164, 2)
		# Materials shelf in the entry recess behind the acoustic wall.
		b.box(v(s * 5.629, 1.69, 5.397), v(3.622, 3.379, 0.329), "stone", 0, true, 0.075)
		var shelf = b.group(v(s * 5.629, 0, 5.733))
		_sideboard(shelf, v(0, 0, 0.214), 3.287, "stone")
		shelf.art(v(0, 2.12, -0.171), 2.711, 1.248, 0, 4 if s > 0 else 0)
		_touchscreen(shelf, v(0.952 * -s, 0.871, 0.252), 0)
		for k in 3:
			_laid_volume(shelf, v(0.746 * s, 0.867 + 0.044 * k, 0.197), 0.088 * (k-1), k)
		_wash(b, v(s * 5.617, 4.513, 6.693), v(s * 5.618, 2.056, 5.524), 2.993)
		b.box(v(s * (edge - 0.052), 1.7, 5.09), v(0.364, 3.387, 0.386), "stone", 0, true, 0.108)
		b.box(v(s * (edge - 0.153), 1.735, 5.286), v(0.023, 3.131, 0.02), metal)
		b.box(v(s * (edge - 0.101), 1.735, 5.284), v(0.043, 3.131, 0.02), "glow")
	# Central teaching wall. Writing surfaces have a ledge, magnetic eraser
	# and pens. Everything is fixed directly to the base panel behind it.
	_pane(b, v(0, 1.811, -6.327), 4.742, 3.588, "stone", 1.58)
	_screen(b, v(0, 2.029, -6.295), 4.161, "lecture_2")
	for s in SIDES:
		var x = 3.368 * s
		_light_panel(b, v(x, 2.014, -6.336), 1.877, 1.947, "#f1f1e9")
		b.box(v(x, 1.019, -6.25), v(1.876, 0.026, 0.207), "chrome", 0, false, 0.011)
		for k in 3:
			var p = v(x + k * 0.175 - 0.664, 1.049, -6.224)
			b.beam(p,p + v(0.122,0,0),0.014,"ivory")
			b.beam(p,p + v(0.036,0,0),0.015,BINDINGS[k])
		b.box(v(x + 0.663, 1.059, -6.245), v(0.188, 0.059, 0.062), "navy", 0, false, 0.019)
		b.box(v(2.363*s, 1.828, -6.277),v(0.027, 3.551, 0.056),metal)
		_wash(b, v(s * 3.3, 3.659, -5.184), v(x, 1.821, -6.309), 2.462, PEARL)
	_demonstration(b)


func _drafting_desk(b, p, yaw, count, row):
	var c = b.group(p, yaw)
	var pitch = 1.192
	var width = pitch * count
	c.shade(Vector3.ZERO, width + 0.061, 0.904)
	c.box(v(0, 0.744, 0), v(width, 0.057, 0.914), "ivory", 0, true, 0.027)
	c.box(v(0, 0.707, 0), v(width - 0.033, 0.021, 0.898), "brass", 0, false, 0.009)
	c.box(v(0, 0.672, 0), v(width - 0.167, 0.053, 0.773), "chrome", 0, false, 0.023)
	c.box(v(0, 0.463, -0.356), v(width - 0.293, 0.383, 0.027), "stone")
	c.box(v(0, 0.777, -0.362), v(width - 0.128, 0.012, 0.081), "bronze")
	for s in SIDES:
		var x = s * (width * 0.5 - 0.173)
		c.box(v(x, 0.043, 0), v(0.158, 0.083, 0.861), "chrome", 0, false, 0.035)
		c.box(v(x, 0.373, 0), v(0.087, 0.585, 0.594), "ivory", 0, false, 0.023)
		c.box(v(x + s * 0.041, 0.358, -0.143), v(0.027, 0.543, 0.038), "bronze")
	for j in count:
		var x = (j - (count - 1) * 0.5) * pitch
		var n = posmod(j * 5 + row, 6)
		# A matte work surface keeps the page readable under the ribs.
		c.chair(v(x, 0, 0.867), PI + 0.057 * sin(j + row), b.textile("6d675f"))
		c.box(v(x, 0.776, 0.018), v(0.922, 0.005, 0.622), "#736961")
		if n == 0:
			_open_volume(c, v(x - 0.073, 0.779, 0.053), 0.07)
		else:
			c.box(v(x - 0.083, 0.781, 0.036), v(0.546, 0.004, 0.379), "#efe9dc", 0.05 * sin(n))
			c.box(v(x - 0.082, 0.785, 0.087), v(0.53, 0.004, 0.016), "chrome", -0.18)
		_notebook(c, v(x + 0.292, 0.779, -0.066), n, -0.047)
		c.box(v(x, 0.787, -0.361), v(0.097, 0.012, 0.057), "ink")


func _contours(c):
	# The scale model on the tutor's table is built in successive horizontal
	# slices, corresponding to the contour lines on the lesson screen.
	c.box(v(0, 0.027, 0), v(1.438, 0.054, 0.719), "chrome", 0, false, 0.018)
	c.box(v(0, 0.062, 0), v(1.387, 0.018, 0.684), "#7d989f")
	for j in 10:
		var lift = 0.069 + j * 0.032
		var radius = 1.0 - 0.092 * j
		var center = v(0.071 - 0.022 * j, lift, -0.004)
		var vertices = []
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 40:
			var a = TAU * k / 40.0
			var taper = 0.94 + 0.098 * sin(3 * a) + 0.063 * cos(5 * a + j * 0.054)
			vertices.append(center + v(0.551 * cos(a), 0, 0.272 * sin(a)) * taper * radius)
		var step = Vector3.UP * 0.032
		for k in vertices.size():
			var p = vertices[k]
			var q = vertices[(k + 1) % vertices.size()]
			var normal = Vector3.UP.cross(q - p).normalized()
			c._quad(st, p, q, q + step, p + step, normal, normal)
			for pt in [center, p, q]:
				st.set_normal(Vector3.UP)
				st.add_vertex(pt + step)
		st.index()
		c._place(st.commit(), ["#93a38a", "#b3b79b", "#cec1a4", "#dacebb", "#eee6cc"][j >> 1], Basis.IDENTITY, Vector3.ZERO)


func _seminar_vault(b, kit):
	# The lit ribs turn onto a shared cornice over both writing walls.
	# Their inner ends disappear into the lighting spine over the aisle.
	kit._cove(b, 0, 0, b.w, b.d, 0.229, 0.45)
	var points = []
	var normals = []
	for j in 17:
		var t = HALF * j / 16.0
		var n = v(cos(t), sin(t), 0)
		points.append(v(6.563, 3.594, 0) + n * 0.691)
		normals.append(n)
	points.append(v(1.225, 4.285, 0))
	normals.append(Vector3.UP)
	var pieces = _cove_profile(b, points, normals, 0.281, 0.434)
	kit._canopy(b, 0, 0, 2.819, 14.366, 4.099)
	for s in SIDES:
		var axis = Basis(Vector3.UP, 0 if s > 0 else PI)
		b.box(v(s * 7.53, 3.777, 0), v(0.693, 0.429, 14.739), "plaster", 0, false, 0.106)
		b.box(v(s * 7.457, 3.553, 0), v(0.367, 0.031, 14.593), "chrome")
		b.box(v(s * 7.429, 3.535, 0), v(0.151, 0.013, 14.498), "glow")
		for z in [-5.4, -1.8, 1.8, 5.4]:
			for j in 3:
				b._place(pieces[j], ["plaster", "chrome", "glow"][j], axis, v(0, 0, z))
		for z in [-3.6, 0.0, 3.6]:
			for x in [2.157, 5.995]:
				b.downlight(v(s * x, 4.596, z), 0.082)
		for k in SIDES:
			kit._double_spot(b, s * 4.909, k * 6.392, 4.558, v(s * 4.683, 1.384, k * 7.371), 1.53)
	for z in [-3.6, 0.0, 3.6]:
		b.cyl(v(0, 4.082, z), 0.757, 0.044, "chrome", false, 64)
		b.cyl(v(0, 4.044, z), 0.683, 0.049, "glow", false, 64, 0.716)
		b.ring(v(0, 4.024, z), 0.627, 0.009, "brass")
		b.cyl(v(0, 4.017, z), 0.12, 0.023, "bronze")
		b.light(v(0, 3.739, z), PEARL, 0.788, 6.345)


func _seminar(b):
	# Both banks face the demonstrator. Leave the centre, both sides and
	# the spaces between rows open for circulating during practical work.
	var kit = Joinery.new()
	_seminar_vault(b, kit)
	b.box(v(0, 2.049, -7.865), v(5.974, 4.047, 0.259), "stone")
	b.box(v(0, 2.347, -7.721), v(5.686, 3.317, 0.067), "#615d56", 0, false, 0.032)
	_screen(b, v(0, 2.354, -7.693), 5.091, "lecture_1")
	b.box(v(0, 3.933, -7.709), v(6.073, 0.156, 0.289), "ivory", 0, false, 0.047)
	b.box(v(0, 3.849, -7.636), v(5.694, 0.039, 0.062), "glow")
	for s in SIDES:
		b.box(v(s * 3.007, 2.03, -7.796), v(0.174, 4.016, 0.319), "chrome", 0, false, 0.043)
		b.box(v(s * 3.001, 2.031, -7.636), v(0.039, 3.463, 0.022), "glow")
		var side = b.group(v(s * 7.889, 0, -0.096), -s * HALF)
		_pane(side, v(0, 2.041, 0.051), 9.437, 4.016, "stone", 1.533)
		kit._whiteboard(side, v(0, 2.311, 0.139), 5.772, 2.241)
		for k in SIDES:
			kit._relief(side, k * 3.94, 0.096, 1.324, 0.718, 2.772)
			kit._double_spot(side, k * 1.321, 1.374, 4.559, v(k * 1.245, 1.881, 0.218), 1.781)
		var files = b.group(v(s * 4.986, 0, -7.473))
		_sideboard(files, Vector3.ZERO, 3.565, "ivory")
		_ribs(files, v(0, 1.106, -0.327), 3.493, 0.421, "plaster", 0.067)
		for j in 3:
			_laid_volume(files, v(-s * 1.206, 0.867 + 0.044 * j, 0.033), 0.09 * (j - 1), j)
		b.plant(v(s * 7.047, 0, -6.641), 1.541)
		for row in 3:
			var center = v(s * (2.884 + row * 0.165), 0, -1.864 + 2.777 * row)
			_drafting_desk(b, center, s * (0.321 - 0.052 * row), 3, row * 2 + s)
		# Handouts and two standing catalogue readers are behind the seats,
		# leaving the room's focal wall free for live instruction.
		var back = b.group(v(4.632 * s, 0, 7.606), PI)
		Shelves.fit(back, Vector3.ZERO, 4.106, 1.039)
		back.box(v(0, 1.068, 0.039), v(4.186, 0.063, 0.623), "ivory", 0, false, 0.018)
		_touchscreen(back, v(s * 1.306, 1.1, 0.086), 0)
		_laid_volume(back, v(-s * 1.203, 1.1, 0.032), 0.061, 1)
		back.art(v(0, 2.46, -0.386), 3.623, 1.481, 0, 4 if s > 0 else 2)
	b.box(v(0, 0.039, -4.93), v(3.239, 0.077, 0.886), "bronze", 0, false, 0.033)
	b.box(v(0, 0.476, -4.93), v(3.105, 0.811, 0.736), "stone", 0, true, 0.124)
	b.box(v(0, 0.913, -4.93), v(3.464, 0.085, 1.003), "ivory", 0, true, 0.041)
	b.box(v(0, 0.868, -4.93), v(3.281, 0.022, 0.887), "brass", 0, false, 0.01)
	b.box(v(0, 0.844, -4.93), v(3.252, 0.027, 0.824), "glow", 0, false, 0.012)
	_ribs(b, v(0, 0.446, -4.565), 2.708, 0.659, "chrome", 0.049)
	for s in SIDES:
		b.box(v(s * 1.366, 0.446, -4.55), v(0.039, 0.659, 0.093), "brass", 0, false, 0.013)
	_contours(b.group(v(0.484, 0.956, -4.931)))
	_touchscreen(b.group(v(-1.168, 0.956, -5.123), PI), Vector3.ZERO, 0)
	_open_volume(b, v(-0.636, 0.956, -4.884), PI)
	kit._double_spot(b, 0.418, -4.959, 4.077, v(0.484, 1.167, -4.93), 2.649)


func _demonstration(b):
	# Two shallow crescents around a standing demonstration island. Gaps on
	# the centreline and sides let every row be approached from either end.
	var center = v(0,0,-3.751)
	for s in SIDES:
		for row in 2:
			var r = 3.66 + row * 2.478
			var a = asin(0.997/r)
			var span = 3.716/r
			var first = a if s > 0 else -a - span
			for layer in [[0.691,0.081,0.391,"veneer"], [0.731,0.021,0.394,"brass"], [0.774,0.061,0.411,"stone"]]:
				b.arc(center + v(0,layer[0],0), r-layer[2], r+layer[2], layer[1], first, first+span, layer[3], layer[3]=="stone")
			b.arc(center + v(0,0.406,0), r-0.273, r-0.206, 0.487, first, first+span, "ivory")
			for k in 3:
				var angle = (a + span * (k+0.5) / 3.0) * s
				var axis = v(sin(angle),0,cos(angle))
				b.chair(center + axis * (r+0.827), PI + angle)
				_notebook(b, center + axis * (r+0.106) + v(0,0.805,0), (k + 2 * row) % 6, angle)
			for k in [0.06,0.94]:
				var angle = first + span * k
				var point = center + v(sin(angle),0,cos(angle))*r
				b.box(point + v(0,0.348,0), v(0.084,0.621,0.691),"stone",angle,false,0.027)
				b.box(point + v(0,0.033,0), v(0.143,0.061,0.733),"chrome",angle,false,0.023)
		for z in [-3.788,-1.086,1.533,4.147]:
			b.downlight(v(s * 3.486,3.667,z),0.071)
	# A physical exercise in colour and composition at the centre of the lesson.
	var island = b.group(center)
	island.cyl(v(0,0.07,0),0.786,0.137,"bronze",true,48)
	island.cyl(v(0,0.437,0),0.609,0.751,"stone",true,48,0.439)
	island.cyl(v(0,0.814,0),0.966,0.041,"brass",false,48)
	island.cyl(v(0,0.856,0),0.987,0.061,"tile",true,48)
	_touchscreen(island.group(v(0.329,0.886,-0.41),PI+0.3),Vector3.ZERO,0)
	island.box(v(-0.279,0.947,0.062),v(0.753,0.119,0.424),"ivory",0,false,0.032)
	island.box(v(-0.448,1.263,0.037),v(0.321,0.519,0.256),"navy")
	island.cyl(v(-0.176,1.159,0.011),0.142,0.31,"plaster")
	island.ball(v(0.028,1.122,0.094),v(0.237,0.237,0.237),"brass")
	_ceiling_ring(b,v(0,3.083,-2.631),1.134,"brass")
	_ceiling_ring(b,v(0,3.277,1.823),1.661,"brass")
	b.light(v(0,2.987,-2.57),PEARL,1.224,5.389)
	b.light(v(0,3.024,1.718),PEARL,0.987,5.79)


func _oval(c, center, rx, rz, height, top_scale, material):
	c._place(c._tube(48,top_scale),material,Basis.from_scale(v(rx,height,rz)),center)


func _lectern_shell(b):
	# A folded, flaring lectern shell. Every polished seam and return follows
	# the same section, so the shoulder and the foot meet without a visible gap.
	var bands = [
		[-1.001, -0.117], [-1.001, 0.143], [-0.949, 0.194], [-0.863, 0.217],
		[-0.826, 0.213], [-0.798, 0.197], [-0.768, 0.195], [-0.733, 0.219],
		[-0.473, 0.254], [0.0, 0.274], [0.473, 0.254], [0.733, 0.219],
		[0.768, 0.195], [0.798, 0.197], [0.826, 0.213], [0.863, 0.217],
		[0.949, 0.194], [1.001, 0.143], [1.001, -0.117], [0.942, -0.154],
		[-0.942, -0.154], [-1.001, -0.117]
	]
	var keys = ["chrome", "brass", "ivory", "bronze", "glow", "bronze", "chrome",
		"stone", "stone", "stone", "stone", "chrome", "bronze", "glow", "bronze",
		"ivory", "brass", "chrome", "bronze", "ivory", "bronze"]
	var surfaces = {}
	var previous = []
	for j in 25:
		var t = float(j) / 24.0
		var x = 0.387 + 0.127 * pow(1.0 - t, 4) + 0.25 * pow(t, 5)
		var row = []
		for pair in bands:
			row.append(v(pair[0] * x, 0.123 + 0.869 * t, pair[1] + (0.071 + 0.037 * pair[1]) * cos(t * TAU)))
		if j > 0:
			for k in keys.size():
				var mat = keys[k]
				if not surfaces.has(mat):
					var st = SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					surfaces[mat] = st
				var n = (row[k + 1] - row[k]).cross(row[k] - previous[k]).normalized()
				var m = (row[k + 1] - row[k]).cross(row[k + 1] - previous[k + 1]).normalized()
				b._quad(surfaces[mat], previous[k], row[k], row[k + 1], previous[k + 1], n, m)
		previous = row
	for mat in surfaces:
		surfaces[mat].index()
		b._place(surfaces[mat].commit(), mat, Basis.IDENTITY, Vector3.ZERO)


func _lectern(c):
	c.shade(Vector3.ZERO, 1.662, 1.137)
	c.collider(v(0, 0.574, 0), v(1.294, 1.148, 0.743))
	_oval(c, v(0, 0.041, 0), 0.701, 0.447, 0.082, 0.919, "bronze")
	_oval(c, v(0, 0.089, 0), 0.641, 0.411, 0.017, 0.974, "goldlight")
	_oval(c, v(0, 0.117, 0), 0.647, 0.409, 0.046, 0.93, "chrome")
	_lectern_shell(c)
	# A bowed writing surface, extended reading lip and embedded notes monitor.
	for part in [[0.979,0.035,2.79,0.246,"chrome"],[1.002,0.018,2.807,0.25,"glow"],
			[1.039,0.061,2.83,0.255,"veneer"],[1.083,0.027,2.841,0.258,"brass"],
			[1.119,0.051,2.853,0.26,"ivory"]]:
		c.arc(v(0, part[0], -2.414), 2.06, part[2], part[1], -part[3], part[3], part[4])
	var screen = c.group(v(0, 1.158, -0.069), PI)
	screen.rotation.x = -1.392
	screen.xf = c.xf * screen.transform
	screen.box(Vector3.ZERO, v(0.692, 0.403, 0.047), "chrome", 0, false, 0.018)
	screen.box(v(0, 0, 0.026), v(0.684, 0.396, 0.013), "ink", 0, false, 0.005)
	screen.picture(v(0, 0, 0.036), 0.648, 0.3645, ART + "notes.png")
	screen.root.terminals.append([screen.xf * Transform3D(Basis.IDENTITY, v(0, 0, 0.036)), 0, "desk", Vector2(0.648, 0.3645)])
	for s in SIDES:
		var mic = c.group(v(s * 0.452, 1.145, 0.191))
		mic.cyl(v(0, 0.018, 0), 0.049, 0.036, "bronze")
		mic.cyl(v(0, 0.043, 0), 0.033, 0.019, "ink")
		var pts = [v(0, 0.046, 0), v(0, 0.187, 0), v(-s * 0.031, 0.226, -0.024),
				v(-s * 0.176, 0.326, -0.265), v(-s * 0.229, 0.318, -0.339)]
		for k in pts.size() - 1:
			mic.beam(pts[k], pts[k + 1], 0.009, "ink")
			mic.ball(pts[k + 1], Vector3.ONE * 0.019, "black")
		mic.beam(pts[4], v(-s * 0.236, 0.317, -0.353), 0.016, "red")
		mic.beam(v(-s * 0.236, 0.317, -0.353), v(-s * 0.272, 0.313, -0.417), 0.024, "black")
		mic.ball(v(-s * 0.272, 0.313, -0.417), Vector3.ONE * 0.048, "black")
		for j in 3:
			c.box(v(s * 0.45, 1.15, -0.16 + 0.064 * j), v(0.074, 0.012, 0.047), "ink", 0, false, 0.005)
			c.box(v(s * 0.45, 1.158, -0.16 + 0.064 * j), v(0.049, 0.005, 0.009), "cyan" if j == 1 else "chrome")
		# Angled see-through prompting glass on paired telescopic masts.
		var post = c.group(v(s * 0.984, 0, 0.218), s * 0.581)
		post.collider(v(0, 0.687, 0), v(0.213, 1.374, 0.181))
		post.box(v(0, 0.024, 0), v(0.326, 0.048, 0.392), "bronze", 0, false, 0.019)
		post.box(v(0, 0.061, -0.071), v(0.298, 0.031, 0.209), "ink", 0, false, 0.014)
		post.box(v(0, 0.079, -0.071), v(0.251, 0.007, 0.158), "#263445")
		post.cyl(v(0, 0.492, 0.09), 0.018, 0.923, "bronze")
		post.cyl(v(0, 1.099, 0.09), 0.011, 0.339, "chrome")
		post.box(v(0, 1.264, 0.09), v(0.243, 0.044, 0.039), "bronze", 0, false, 0.011)
		post.quad(v(0, 1.374, 0.005), 0.349, 0.292, "glass", v(-0.664, 0, 0))
		for f in SIDES:
			post.beam(v(f * 0.174, 1.259, 0.095), v(f * 0.174, 1.489, -0.085), 0.003, "chrome")


func _camera(b, p, target, field):
	var from = p + v(0, 1.449, 0)
	var axis = from - target
	var yaw = atan2(axis.x, axis.z)
	var tripod = b.group(p, yaw)
	tripod.shade(Vector3.ZERO, 1.018, 0.987)
	tripod.collider(v(0, 0.756, 0.006), v(0.571, 1.511, 0.671))
	for j in 3:
		var theta = TAU * j / 3 + PI
		var ray = v(sin(theta), 0, cos(theta))
		var foot = ray * 0.483 + v(0, 0.04, 0)
		var mid = ray * 0.302 + v(0, 0.576, 0)
		tripod.beam(foot, mid, 0.021, "chrome")
		tripod.beam(mid, v(0, 1.253, 0), 0.029, "ink")
		tripod.beam(mid, v(0, 0.486, 0), 0.012, "black")
		tripod.cyl(foot, 0.046, 0.081, "black", false, 12)
	tripod.cyl(v(0, 1.232, 0), 0.101, 0.102, "ink")
	tripod.cyl(v(0, 1.291, 0), 0.085, 0.047, "bronze")
	var c = tripod.group(v(0, 1.449, 0))
	c.rotation.x = -asin(axis.normalized().y)
	c.xf = tripod.xf * c.transform
	c.box(Vector3.ZERO, v(0.365, 0.296, 0.476), "black", 0, false, 0.047)
	c.box(v(0, 0.018, 0.251), v(0.402, 0.252, 0.067), "ink", 0, false, 0.023)
	c.beam(v(0, 0, -0.219), v(0, 0, -0.483), 0.112, "ink")
	for z in [-0.278, -0.372, -0.445]:
		c.ring(v(0, 0, z), 0.109, 0.012, "black", FRONT)
	c.beam(v(0, 0, -0.481), v(0, 0, -0.496), 0.087, "#1e313a")
	c.beam(v(0.148, -0.106, 0.145), v(0.266, -0.279, 0.425), 0.014, "chrome")
	c.beam(v(0.266, -0.279, 0.425), v(0.302, -0.353, 0.51), 0.025, "black")
	preload("res://rooms/collection_viewfinder.gd").new().mount(c, field)


func _press_stage(b):
	# A continuous ramp and brass nosing carry through the whole stage.
	b.box(v(0, 0.089, -6.074), v(14.26, 0.178, 3.469), "stone", 0, true)
	b.block(v(0, 0.053, -3.962), v(14.252, 0.079, 0.786), "stone", v(0.224, 0, 0), true)
	b.box(v(0, 0.179, -4.352), v(14.177, 0.009, 0.046), "brass")
	b.box(v(0, 0.181, -4.488), v(14.177, 0.007, 0.016), "bronze")
	var center = v(0, 0, 0.168)
	var radius = 7.597
	var span = 0.351
	# An uninterrupted bowed backing keeps the speaker in front of a quiet
	# field. Satin channels and speaker lighting follow the curve above it.
	b.arc(center + v(0, 2.386, 0), radius, radius + 0.302, 4.424, PI - span, PI + span, "#51636b", true)
	for row in [[0.308,0.251,0.096,"bronze"], [0.447,0.028,0.079,"goldlight"],
			[3.979,0.056,0.073,"brass"], [4.096,0.174,0.185,"ivory"],
			[4.197,0.028,0.146,"glow"], [4.395,0.366,0.406,"stone"]]:
		b.arc(center + v(0, row[0], 0), radius - row[2], radius + 0.039, row[1], PI - span, PI + span, row[3])
	b.logo(v(0, 2.842, -7.429), 1.156)
	_lectern(b.group(v(0, 0.179, -5.267)))
	for s in SIDES:
		var end = center + v(s * sin(span), 0, -cos(span)) * radius
		var pier = b.group(end, -s * span)
		pier.box(v(0, 2.391, 0.042), v(0.498, 4.414, 0.539), "stone", 0, true, 0.118)
		for k in range(-1, 2):
			pier.box(v(k * 0.095, 2.276, 0.319), v(0.07, 4.18, 0.071), "chrome", 0, false, 0.031)
		pier.box(v(-s * 0.202, 2.207, 0.268), v(0.036, 3.988, 0.074), "goldlight", 0, false, 0.014)
		pier.box(v(0, 0.301, 0.046), v(0.531, 0.239, 0.571), "bronze", 0, false, 0.066)
		# Both confidence screens turn toward the centre of the seating bank.
		var wing = b.group(v(s * 5.067, 0, -6.874), -s * 0.171)
		wing.box(v(0, 2.379, -0.242), v(4.976, 4.432, 0.489), "stone", 0, true)
		wing.box(v(0, 2.294, 0.092), v(4.346, 2.64, 0.209), "bronze", 0, false, 0.083)
		wing.box(v(0, 2.294, 0.194), v(4.278, 2.551, 0.041), "ivory", 0, false, 0.014)
		_screen(wing, v(0, 2.294, 0.214), 4.087, "press")
		for i in 6:
			wing.box(v(0, 0.322 + i * 0.079, 0.029), v(4.689, 0.053, 0.082), "ivory")
		wing.box(v(0, 0.831, 0.048), v(4.621, 0.03, 0.127), "glow")
		wing.box(v(0, 3.98, 0.062), v(4.962, 0.089, 0.183), "brass")
		wing.box(v(0, 4.293, 0.091), v(4.976, 0.573, 0.232), "stone")
		wing.box(v(0, 4.034, 0.224), v(4.89, 0.047, 0.066), "goldlight")
		wing.box(v(2.419 * s, 2.378, 0.021), v(0.256, 4.443, 0.352), "bronze", 0, true, 0.057)
		# Wash fixtures illuminate the house mark. Focused lens barrels light
		# the lectern from above, avoiding the direct field of both cameras.
		_wash(b, v(s * 1.139, 4.566, -5.631), v(0, 2.614, -7.349), 3.156, PEARL)
		var pivot = v(s * 2.653, 4.065, -2.816)
		var aim = v(0, 1.296, -5.301)
		var n = (aim - pivot).normalized()
		b.cyl(v(pivot.x, 4.379, pivot.z), 0.037, 0.377, "bronze")
		b.box(v(pivot.x, 4.193, pivot.z), v(0.424, 0.071, 0.124), "ink")
		b.beam(pivot - n * 0.195, pivot + n * 0.112, 0.129, "ink")
		b.beam(pivot + n * 0.094, pivot + n * 0.193, 0.154, "bronze")
		b.beam(pivot + n * 0.192, pivot + n * 0.197, 0.123, "glow")
		b.spot(pivot + n * 0.206, aim, PEARL, 4.569, 7.027, 25)


# A vision switcher has its own keys and fader bank. Use only the display
# head here so the normal desktop peripherals stay off the control surface.
func _mix_monitor(desk, x, yaw, style):
	var m = desk.group(v(x, 0.777, -0.166), yaw)
	m.box(v(0, 0.012, 0), v(0.263, 0.024, 0.172), "chrome", 0, false, 0.009)
	m.box(v(0, 0.159, -0.039), v(0.088, 0.299, 0.036), "chrome")
	m.box(v(0, 0.294, 0), v(0.626, 0.383, 0.047), "chrome", 0, false, 0.018)
	m.box(v(0, 0.302, 0.023), v(0.621, 0.355, 0.007), "black")
	var centre = v(0, 0.302, 0.027)
	m.picture(centre, 0.595, 0.332, "res://art/lcd_%d.png" % style, 0, true)
	m.root.terminals.append([m.xf.translated_local(centre), style, "desk", Vector2(0.595, 0.332)])


func _press(b):
	_press_stage(b)
	for s in SIDES:
		var side = b.group(v(s * 7.629, 0, 0.54), -s * HALF)
		for j in 6:
			var x = (j - 2.5) * 2.296
			side.box(v(x, 2.371, -0.092), v(2.26, 3.015, 0.213), "#464149", 0, false, 0.026)
			side.box(v(x, 2.365, 0.014), v(0.021, 3.003, 0.021), "bronze")
			side.beam(v(x, 2.469, 0.014), v(x, 2.469, 0.087), 0.201, "brass")
			side.beam(v(x, 2.469, 0.085), v(x, 2.469, 0.118), 0.162, "glow")
			side.ring(v(x, 2.469, 0.117), 0.164, 0.014, "chrome", FRONT)
		side.box(v(0, 3.996, 0.046), v(13.897, 0.08, 0.155), "goldlight")
		side.box(v(0, 0.868, 0.038), v(13.897, 0.076, 0.163), "veneer")
		_ribs(side, v(0, 0.486, -0.006), 13.875, 0.696, "veneer", 0.094)
		for j in 4:
			var p = v(s * 3.462, 0, -2.532 + j * 2.069)
			b.desk(p, 4.368, 0.589, 0, "walnut")
			b.box(p + v(0, 0.77, -0.215), v(4.116, 0.021, 0.031), "brass")
			for k in [-1, 0, 1]:
				var x = k * 1.374
				b.chair(p + v(x, 0, 0.658), PI, "fabric")
				if (j + k + s) % 3 == 0:
					_notebook(b, p + v(x, 0.763, 0.015), 2, s * 0.147)
		_camera(b, v(s * 2.479, 0, 5.852), v(0, 1.647, -5.267), 16.25 if s > 0 else 23.0)
		# Leave a full metre outboard of each vision mix desk. Both rear
		# displays can be approached without climbing over the operator.
		var controls = b.group(v(s * 5.342, 0, 6.212))
		controls.desk(Vector3.ZERO, 3.116, 0.824, 0, "ivory")
		controls.box(v(0, 0.768, 0.014), v(2.751, 0.017, 0.722), "ink", 0, false, 0.007)
		_mix_monitor(controls, -s * 0.557, s * 0.119, 3 if s > 0 else 0)
		_mix_monitor(controls, s * 0.533, -s * 0.119, 1 if s > 0 else 2)
		for x in [-0.337, 0.441]:
			controls.box(v(x, 0.78, 0.186), v(0.742, 0.009, 0.285), "black", 0, false, 0.004)
			controls.box(v(x, 0.785, 0.048), v(0.735, 0.003, 0.005), "chrome")
		controls.chair(v(0, 0, 0.857), PI, "leather")
		for k in 8:
			var key = (k - 3.5) * 0.092
			controls.box(v(key - 0.337, 0.793, 0.166), v(0.069, 0.039, 0.059), "cyan" if k == 2 else "bronze")
			controls.box(v(key - 0.337, 0.793, 0.254), v(0.069, 0.039, 0.059), "green" if k == 0 else "ivory")
			controls.box(v(key + 0.441, 0.787, 0.191), v(0.006, 0.007, 0.227), "chrome")
			controls.box(v(key + 0.441, 0.807, 0.187 + 0.069 * sin(k + s)), v(0.057, 0.041, 0.031), "ivory", 0, false, 0.007)
		_luminous_bar(b, v(s * 4.792, 4.51, 0), 13.92, HALF, "bronze", "goldlight")
		_wash(b, v(s * 5.717, 4.563, 0.468), v(s * 7.584, 1.578, 0.217), 2.684)
		for z in [-1.121, 1.762, 4.645]:
			b.downlight(v(s * 1.539, 4.583, z))
	for j in 4:
		var z = -2.001 + 2.374 * j
		b.box(v(0, 4.536, z), v(6.968, 0.127, 1.616), "#403c3e", 0, false, 0.043)
		b.box(v(0, 4.469, z + 0.721), v(6.937, 0.02, 0.037), "bronze")


func _wheel(b, p, radius, mat):
	b.beam(p - v(0, 0, 0.112), p + v(0, 0, 0.035), radius * 0.219, "chrome")
	b.ring(p, radius, radius * 0.071, mat, FRONT)
	for k in 3:
		var a = k * TAU / 3 + 0.462
		var q = v(cos(a), sin(a), 0) * radius
		b.beam(p, p + q, radius * 0.054, mat)
		if k == 2:
			b.beam(p + q, p + q + v(0, 0, 0.106), radius * 0.076, "ink")


func _folder_set(variant, atlas):
	# Ten individually extruded cases, each a little way out from the shelf.
	# The faces share an atlas. Shadows in the gaps come from real geometry.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 10:
		var x = (k - 4.5) * 0.1492
		var depth = 0.019 * sin(variant * 2.38 + k * 1.64)
		var height = 0.358 + 0.007 * cos(k * 3.156 + variant * 0.527)
		var profile = [
			v(-0.073, 0, -0.082),v(-0.073, 0, depth - 0.006),
			v(-0.069, 0, depth),v(0.069, 0, depth),
			v(0.073, 0, depth - 0.006),v(0.073, 0, -0.082)
		]
		var uv = [0.012, 0.013, 0.043, 0.957, 0.987, 0.988]
		for j in 5:
			var normal = (profile[j+1] - profile[j]).cross(Vector3.UP).normalized()
			for h in [0,2,1,1,2,3]:
				var point = j + h % 2
				var up = h > 1
				st.set_normal(normal)
				st.set_uv(Vector2((k + uv[point]) / 10.0, 0.001 if up else 0.999))
				st.add_vertex(v(x, height if up else 0.0, 0) + profile[point])
		for h in [0,2,1,1,2,3]:
			var right = h % 2 == 1
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2((k + (0.92 if right else 0.08)) / 10.0, 0.041))
			st.add_vertex(v(x + (0.071 if right else -0.071), height, -0.082 if h > 1 else depth))
	st.index()
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = atlas
	mat.roughness = 0.402
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return [st.commit(), mat]


func _file_carriage(b, controller, bank, index, folders):
	# Each carriage has its own physics body. The track and the floor stay put.
	var s = bank.sign
	var moving = AnimatableBody3D.new()
	moving.sync_to_physics = false
	controller.add_child(moving)
	moving.position.x = 4.263 * s
	var shape = CollisionShape3D.new()
	var hull = BoxShape3D.new()
	hull.size = v(5.044, 2.802, 0.973)
	shape.shape = hull
	shape.position.y = 1.406
	moving.add_child(shape)
	var c = b.get_script().new()
	moving.add_child(c)
	c.init(5.04, 0.97, 2.83)
	var w = 4.901
	c.shade(Vector3.ZERO, 5.204, 1.303)
	c.box(v(0, 0.113, 0), v(w + 0.048, 0.146, 0.958), "bronze", 0, false, 0.019)
	c.box(v(0, 1.4, 0), v(w, 2.446, 0.712), "#64727c")
	for j in 4:
		var x = (j - 1.5) * 1.568
		c.box(v(x, 1.446, 0), v(0.069, 2.521, 0.924), "plaster")
	for row in 7:
		c.box(v(0, 0.226 + row * 0.411, 0), v(w, 0.034, 0.898), "#dbdad4")
		if row == 6:
			break
		for j in 3:
			var x = (j - 1) * 1.568
			var y = 0.243 + row * 0.411
			for side in SIDES:
				var code = posmod(j + 3 * index + row + side, 4)
				c._place(folders[code][0], folders[code][1], Basis(Vector3.UP, 0 if side > 0 else PI), v(x, y, side * 0.412))
	c.box(v(0, 2.753, 0), v(w + 0.041, 0.103, 0.971), "plaster", 0, false, 0.031)
	for f in SIDES:
		c.box(v(f * 2.437, 1.49, 0), v(0.141, 2.613, 0.973), "stone", 0, false, 0.028)
		c.box(v(0, 2.691, f * 0.454), v(w - 0.293, 0.023, 0.021), "glow")
	var g = c.group(v(-s * 2.512, 0, 0), -s * HALF)
	g.box(v(0, 1.369, 0.019), v(0.481, 2.297, 0.048), "plaster", 0, false, 0.023)
	g.box(v(0, 2.211, 0.053), v(0.466, 0.324, 0.037), "navy", 0, false, 0.011)
	g.label(v(0, 2.22, 0.078), ("A" if s < 0 else "B") + " 0%d" % (index + 1), 0.113, "white")
	var bearing = Node3D.new()
	moving.add_child(bearing)
	bearing.transform = g.xf.translated_local(v(0, 1.186, 0.129))
	var wheel = b.get_script().new()
	bearing.add_child(wheel)
	wheel.init(0.5, 0.2, 0.5)
	_wheel(wheel, Vector3.ZERO, 0.241, "bronze")
	wheel.finish()
	g.box(v(0, 1.645, 0.069), v(0.318, 0.089, 0.047), "chrome")
	var status = c.mat("green").duplicate()
	g.box(v(0, 1.646, 0.096), v(0.263, 0.024, 0.019), status)
	c.finish()
	controller.register(bank, moving, wheel, status)


func _map_case(b, p):
	b.box(p + v(0, 0.681, 0), v(1.577, 1.331, 0.773), "#969a9c", 0, true)
	b.box(p + v(0, 1.363, 0), v(1.612, 0.065, 0.893), "oak", 0, false, 0.017)
	for j in 9:
		var q = p + v(0, 0.133 + j * 0.141, 0.417)
		b.box(q, v(1.494, 0.132, 0.102), "plaster")
		b.box(q + v(0, 0, 0.059), v(0.225, 0.061, 0.019), "chrome")
		b.box(q + v(0, 0, 0.07), v(0.197, 0.049, 0.009), "ivory")
		for s in SIDES:
			b.box(q + v(s * 0.442, 0.021, 0.075), v(0.184, 0.021, 0.047), "bronze")


func _cart(b, p, yaw):
	var c = b.group(p, yaw)
	c.shade(Vector3.ZERO, 1.32, 0.818)
	c.box(v(0, 0.163, 0), v(1.247, 0.071, 0.763), "chrome", 0, true, 0.024)
	c.box(v(0, 0.801, 0), v(1.218, 0.052, 0.752), "plaster", 0, true, 0.018)
	for s in SIDES:
		var x = s * 0.553
		var height = 1.009 if s < 0 else 0.865
		c.beam(v(x, height, -0.328), v(x, height, 0.328), 0.022, "chrome")
		for f in SIDES:
			c.cyl(v(x, height * 0.5 + 0.047, f * 0.328), 0.022, height - 0.084, "chrome")
			c.beam(v(x, 0.069, f * 0.297), v(x, 0.069, f * 0.346), 0.068, "ink")
	c.box(v(0.212, 0.992, -0.013), v(0.549, 0.328, 0.439), "#c6bca3", 0, false, 0.011)
	c.box(v(0.212, 1.132, -0.013), v(0.571, 0.071, 0.461), "#e0d3b7", 0, false, 0.014)
	c.box(v(0.212, 0.998, 0.208), v(0.224, 0.094, 0.006), "white")
	c.label(v(0.212, 1.003, 0.213), "0426", 0.049, "ink")
	_notebook(c, v(-0.291, 0.827, 0.066), 0, 0.25)


func _archive(b):
	# Rail-mounted file carriages, oversized flat files and a digitisation bay.
	var controller = Archive.new()
	controller.name = "Archive tracks"
	b.add_child(controller)
	b.set_meta("archive", controller)
	var folders = []
	for j in FOLDERS.size():
		folders.append(_folder_set(j, FOLDERS[j]))
	for s in SIDES:
		var bank = controller.add_bank(s, 2 if s < 0 else 4)
		for j in Archive.COUNT:
			_file_carriage(b, controller, bank, j, folders)
		for j in 4:
			var z = 4.567 - j * 2.511
			_luminous_bar(b, v(s * 4.337, 4.539, z + 1.108), 5.526, 0, "chrome")
			b.downlight(v(s * 1.311, 4.547, z), 0.084)
		for x in [2.268, 4.203, 6.186]:
			b.box(v(x * s, 0.005, 0.797), v(0.067, 0.009, 9.346), "chrome")
			b.box(v(x * s, 0.011, 0.797), v(0.016, 0.007, 9.331), "bronze")
		for j in 3:
			_map_case(b, v(s * (2.991 + j * 1.633), 0, -7.405))
		_ribs(b, v(s * 4.631, 2.538, -7.768), 4.822, 1.62, "stone", 0.106)
		for z in [-4.825, 0.856, 5.943]:
			_wash(b, v(s * 4.097, 4.534, z), v(s * 4.067, 1.29, z - 1.109), 3.735, PEARL)
		_luminous_bar(b, v(s * 0.893, 4.533, 0), 13.692, HALF, "plaster")
		b.light(v(s * 1.211, 3.684, -5.544), PEARL, 1.161, 5.044)
		b.books(v(s * 4.811, 0, 7.492), 4.19, 2.056, PI)
	_pane(b, v(0, 2.221, -7.754), 4.242, 4.396, "stone")
	_screen(b, v(0, 2.488, -7.717), 3.381, "archive")
	b.desk(v(0, 0, -5.152), 3.371, 1.132, 0, "tile")
	b.box(v(0, 0.648, -5.155), v(3.348, 0.071, 1.093), "veneer", 0, false, 0.034)
	b.chair(v(-0.224, 0, -6.142), 0)
	b.monitor(v(-0.68, 0.762, -4.939), PI, 1)
	_notebook(b, v(0.096, 0.762, -5.238), 3)
	# Flatbed scanner with perimeter bezel, document bed and a raised glass lid.
	b.box(v(0.989, 0.852, -5.197), v(0.845, 0.177, 0.601), "plaster", 0, false, 0.036)
	b.box(v(0.989, 0.949, -5.197), v(0.733, 0.022, 0.489), "#7299a4")
	b.block(v(0.989, 1.167, -5.075), v(0.836, 0.037, 0.572), "glass", v(0.888, 0, 0))
	b.block(v(0.989, 1.166, -5.075), v(0.104, 0.047, 0.58), "chrome", v(0.888, 0, 0))
	b.box(v(1.268, 0.857, -4.893), v(0.124, 0.024, 0.012), "green")
	_cart(b, v(3.828, 0, 5.974), -0.227)
	# The catalogue is directly accessible from the door without entering a bank.
	var end = b.group(v(-1.756, 0, 6.367), 1.812)
	b.set_meta("catalogue",v(-1.756,0,6.367))
	end.box(v(0,.042,0),v(1.008,.084,.551),"chrome",0,true,.039)
	end.box(v(0,.607,-.041),v(.689,1.113,.337),"stone",0,true,.123)
	end.box(v(0,.578,.137),v(.531,.94,.05),"ivory",0,false,.022)
	end.box(v(0,.202,.165),v(.423,.024,.025),"glow")
	end.box(v(0,1.13,0),v(1.025,.08,.53),"chrome",0,false,.03)
	var console=end.group(v(0,1.467,-.038))
	console.basis=Basis(Vector3.RIGHT,-.233)
	console.xf=end.xf*console.transform
	console.box(Vector3.ZERO,v(1.052,.684,.13),"bronze",0,false,.061)
	console.box(v(0,0,.068),v(1.012,.646,.028),"#182f35",0,false,.012)
	console.label(v(0,.163,.087),"FILE INDEX",.089,"ivory")
	console.box(v(0,.044,.091),v(.777,.006,.012),"brass")
	console.label(v(0,-.091,.087),"E     /     SELECT FILES",.041,"ivory")
	console.label(v(0,-.217,.087),"A   01 – 07         B   01 – 07",.036,"goldlight")


func _activity_lights():
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;
varying float phase;
void vertex() {
	phase = dot(MODEL_MATRIX[3].xyz, vec3(2.16, 145.8, 1.765));
}
void fragment() {
	float activity = smoothstep(0.30, 0.88,
		sin(TIME * 3.1 + phase) * cos(TIME * 1.8 - phase * 0.67));
	ALBEDO = mix(vec3(0.019,0.13,0.19),vec3(0.25,1.1,1.27),activity);
}"""
	var m = ShaderMaterial.new()
	m.shader = shader
	return m


func _server(b, pos, yaw, index, diodes):
	var c = b.group(pos, yaw)
	c.box(v(0, 1.194, 0), v(0.973, 2.384, 1.083), "#354451", 0, true, 0.027)
	c.box(v(0, 0.082, 0), v(0.991, 0.136, 1.121), "bronze")
	c.box(v(0, 2.343, 0), v(0.981, 0.133, 1.136), "#dbe2e4", 0, false, 0.017)
	c.box(v(0, 2.265, 0.548), v(0.778, 0.021, 0.028), "cyan")
	c.picture(v(0, 1.202, 0.547), 0.798, 2.058, ART + "rack_%d.png" % (index % 2), 0, true)
	for s in SIDES:
		c.box(v(s * 0.446, 1.19, 0.546), v(0.078, 2.159, 0.052), "#bfcdd4")
		c.box(v(s * 0.446, 1.19, -0.548), v(0.056, 2.148, 0.042), "#6f8390")
	for j in 16:
		c.box(v(-0.271, 2.157 - j * 0.1285, 0.553), v(0.023, 0.016, 0.012), diodes)
		if j % 4 == 0:
			c.box(v(0, 2.236 - j * 0.1285, 0.558), v(0.807, 0.013, 0.019), "ink")
	c.box(v(0, 1.201, 0.589), v(0.814, 2.083, 0.019), "glass")
	c.box(v(0.42, 1.197, 0.639), v(0.029, 0.311, 0.049), "chrome", 0, false, 0.011)
	for j in 13:
		c.box(v(0, 0.391 + j * 0.136, -0.556), v(0.701, 0.059, 0.045), "#1e3038")


func _data(b):
	# Two cold aisles and a pair of narrower maintenance runs. A break in
	# each bank at mid-room lets the player cross between all four rows.
	var diodes = _activity_lights()
	for s in SIDES:
		for row in 2:
			var x = s * (2.375 + row * 3.184)
			for f in SIDES:
				var zc = f * 2.774
				b.shade(v(x, 0, zc), 1.371, 4.135)
				for j in 4:
					var z = f * (1.283 + j * 0.994)
					_server(b, v(x, 0, z), -s * HALF, row + j, diodes)
				var plate = b.group(v(x, 0, zc + 1.99))
				plate.box(v(0, 1.233, 0.012), v(1.059, 2.127, 0.053), "plaster", 0, false, 0.023)
				plate.box(v(0, 2.01, 0.048), v(1.018, 0.245, 0.021), "#426780")
				var bank = ("A" if s < 0 else "B") + "   0%d" % (row + (1 if f > 0 else 3))
				plate.label(v(0, 2.015, 0.069), bank, 0.131, "white")
				_ribs(plate, v(0, 0.536, 0.051), 0.763, 0.451, "plaster", 0.052)
				plate.box(v(0, 1.422, 0.06), v(0.351, 0.214, 0.047), "#20394e")
				plate.picture(v(0, 1.429, 0.091), 0.32, 0.18, ART + "racks.png", 0, true)
				for v_z in [zc - 1.24, zc + 1.24]:
					b.box(v(x, 2.956, v_z), v(0.357, 1.116, 0.239), "#b8c9d2")
					b.box(v(x, 3.994, v_z), v(0.038, 1.119, 0.052), "chrome")
					for k in 3:
						b.beam(v(x - s * 0.22, 2.419, v_z + (k - 1) * 0.067), v(x - s * 0.22, 3.346, v_z + (k - 1) * 0.067), 0.022, "#4286a6")
			for dx in SIDES:
				b.box(v(x + dx * 0.335, 3.452, 0), v(0.061, 0.168, 10.154), "chrome")
			b.box(v(x, 3.515, 0), v(0.636, 0.127, 10.042), "teal")
			for j in 22:
				b.box(v(x, 3.376, (j - 10.5) * 0.46), v(0.698, 0.039, 0.051), "#98a7ae")
			_luminous_bar(b, v(x - s * 1.328, 4.531, 0), 12.988, HALF, "chrome")
			var vent_x = x - s * 0.929
			b.box(v(vent_x, 0.008, 0), v(0.357, 0.014, 9.692), "#596e77")
			for j in 5:
				b.box(v(vent_x + (j - 2) * 0.063, 0.016, 0), v(0.032, 0.011, 9.669), "#b2bcc2")
			for j in 11:
				b.box(v(vent_x, 0.02, (j - 5) * 0.951), v(0.355, 0.011, 0.031), "chrome")
		for z in [-4.922, 0.0, 4.922]:
			_wash(b, v(s * 4.134, 4.563, z), v(s * 5.299, 1.176, z * 0.694), 3.62, ICE)
		for z in [-2.774, 2.774]:
			b.light(v(s * 1.27, 2.197, z), ICE, 0.65, 3.913)
		b.box(v(s * 1.757, 0.011, 0), v(0.022, 0.012, 9.588), "cyan")
		_light_panel(b, v(s * 4.971, 2.051, -7.781), 3.725, 3.482)
		_ribs(b, v(s * 4.971, 2.063, -7.665), 3.314, 2.613, "plaster", 0.117)
		b.box(v(s * 4.971, 0.303, -7.422), v(3.736, 0.606, 0.62), "plaster", 0, true)
		_luminous_bar(b, v(s * 6.833, 4.529, 0), 13.983, HALF, "plaster")
	_pane(b, v(0, 2.19, -7.721), 5.78, 4.251, "stone")
	_screen(b, v(0, 2.498, -7.619), 4.114, "racks")
	b.desk(v(0, 0, -7.002), 3.841, 1.086, 0, "tile")
	for s in SIDES:
		b.monitor(v(s * 0.653, 0.763, -7.117), -s * 0.141, 1 if s < 0 else 2)
	b.chair(v(0, 0, -5.989), PI)


class ClimateDial extends Node3D:
	var needle: Node3D
	var value: Label3D
	var indicated = 21.0
	var target = -1.0

	func _process(delta):
		if not is_visible_in_tree() or not get_tree().current_scene:
			return
		var setting = float(get_tree().current_scene.get_meta("temperature", 21.0))
		if not is_equal_approx(setting, target):
			target = setting
			value.text = "%.1f °C" % setting
		indicated = move_toward(indicated, target, delta * 9.5)
		needle.rotation.z = clampf((22.0 - indicated) * 0.19, -1.69, 1.69)


class Blower extends MeshInstance3D:
	var multiplier = 1.0
	var speed = 0.62

	func _process(delta):
		if not is_visible_in_tree() or not get_tree().current_scene:
			return
		var setting = float(get_tree().current_scene.get_meta("temperature", 21.0))
		speed = move_toward(speed, clampf((27.0 - setting) * 0.152, 0.22, 2.51), delta * 0.84)
		rotation.z += delta * speed * multiplier


func _console(b):
	# The console face is centred at (0, 1.2, -6.36), the control hotspot.
	var c = b.group(v(0, 0, -6.791))
	c.shade(Vector3.ZERO, 3.144, 1.299)
	c.box(v(0, 0.084, 0), v(2.684, 0.169, 0.862), "bronze", 0, true, 0.035)
	c.box(v(0, 0.548, 0), v(2.553, 0.842, 0.634), "stone", 0, true, 0.052)
	c.box(v(0, 1.221, 0), v(2.816, 0.694, 0.725), "plaster", 0, true, 0.086)
	c.box(v(0, 1.216, 0.372), v(2.612, 0.577, 0.045), "chrome", 0, false, 0.02)
	c.box(v(0, 1.217, 0.398), v(2.561, 0.526, 0.034), "#203342", 0, false, 0.016)
	var center = v(-0.824, 1.196, 0.431)
	c.ring(center, 0.186, 0.012, "chrome", FRONT)
	for k in 17:
		var angle = (k - 8) * 0.19
		var point = center + v(sin(angle), cos(angle), 0) * 0.154
		c.block(point, v(0.004, 0.026 if k % 4 == 0 else 0.015, 0.004), "cyan", v(0, 0, -angle))
	for j in [-1, 0, 1]:
		var angle = j * 1.52
		c.label(center + v(sin(angle), cos(angle), 0) * 0.234, str(22 + j * 8), 0.031, "white")
	c.beam(center, center + v(0, 0, 0.029), 0.019, "chrome")
	c.label(v(0, 1.35, 0.423), "SET TEMPERATURE", 0.048, "white")
	var dial = ClimateDial.new()
	dial.name = "RoomThermostat"
	c.add_child(dial)
	dial.value = Label3D.new()
	dial.value.font = b.font()
	dial.value.font_size = 96
	dial.value.pixel_size = 0.0019
	dial.value.outline_size = 0
	dial.value.modulate = Color("ccf0ff")
	dial.value.position = v(0, 1.172, 0.428)
	dial.add_child(dial.value)
	dial.needle = Node3D.new()
	dial.add_child(dial.needle)
	dial.needle.position = center + v(0, 0, 0.008)
	var pointer = MeshInstance3D.new()
	var needle_mesh = BoxMesh.new()
	needle_mesh.size = v(0.009, 0.134, 0.006)
	pointer.mesh = needle_mesh
	pointer.material_override = c.mat("goldlight")
	pointer.position = v(0, 0.068, 0)
	dial.needle.add_child(pointer)
	for j in 3:
		var y = 1.344 - j * 0.13
		c.box(v(0.624, y, 0.423), v(0.042, 0.028, 0.012), "green")
		c.label(v(0.916, y, 0.426), ["AIR FLOW", "POWER", "RESERVE"][j], 0.045, "white")
	_ribs(c, v(0, 0.403, 0.339), 1.934, 0.293, "plaster", 0.049)


func _fan_mesh(b):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		var a = k * TAU / 8
		var forward = v(cos(a), sin(a), 0)
		var right = v(-sin(a), cos(a), 0)
		var n = (Vector3.BACK + right * 0.305).normalized()
		var m = (Vector3.BACK + right * 0.47).normalized()
		var p = forward * 0.076 - right * 0.037
		var q = forward * 0.478 + right * 0.067
		b._quad(st, p, p + right * 0.109 - v(0, 0, 0.031), q + right * 0.092 - v(0, 0, 0.052), q - right * 0.133 + v(0, 0, 0.052), n, m)
	st.index()
	return st.commit()


func _air_handler(b, p, yaw, rotor):
	var c = b.group(p, yaw)
	c.shade(Vector3.ZERO, 3.634, 1.371)
	c.box(v(0, 0.134, 0), v(3.61, 0.271, 1.299), "bronze", 0, true, 0.059)
	c.box(v(0, 1.461, 0), v(3.596, 2.503, 1.291), "plaster", 0, true, 0.122)
	c.box(v(0, 1.532, 0.651), v(3.324, 1.567, 0.049), "#78909b", 0, false, 0.021)
	c.box(v(0, 2.515, 0.654), v(2.761, 0.034, 0.031), "cyan")
	for s in SIDES:
		var q = v(s * 0.861, 1.527, 0.686)
		c.beam(q, q + v(0, 0, 0.036), 0.581, "#233441")
		c.ring(q + v(0, 0, 0.062), 0.554, 0.044, "chrome", FRONT)
		var motor = Blower.new()
		motor.mesh = rotor
		motor.material_override = b.mat("#cbdbdd")
		motor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		motor.multiplier = s * 1.083
		motor.position = q + v(0, 0, 0.092)
		c.add_child(motor)
		c.beam(q + v(0, 0, 0.054), q + v(0, 0, 0.173), 0.114, "chrome")
		for r in [0.197, 0.342, 0.474]:
			c.ring(q + v(0, 0, 0.169), r, 0.006, "#697e89", FRONT)
		for j in 4:
			var a = j * PI * 0.25
			var d = v(cos(a), sin(a), 0) * 0.551
			c.beam(q + v(0, 0, 0.181) - d, q + v(0, 0, 0.181) + d, 0.009, "bronze")
		_ribs(c, v(s * 0.819, 0.526, 0.672), 1.411, 0.297, "plaster", 0.053)
		c.box(v(s * 0.839, 3.633, -0.064), v(0.912, 2.031, 0.814), "#aab8bd", 0, false, 0.076)
		for y in [2.816, 3.689, 4.381]:
			c.box(v(s * 0.839, y, -0.064), v(0.978, 0.094, 0.882), "chrome", 0, false, 0.04)


func _switchgear(b, pos, width, index = 0):
	var c = b.group(pos)
	c.box(v(0, 1.207, 0), v(width, 2.41, 0.75), "#9eacb2", 0, true, 0.025)
	c.box(v(0, 1.251, 0.394), v(width - 0.036, 2.282, 0.066), "plaster", 0, false, 0.021)
	_ribs(c, v(0, 0.487, 0.444), width - 0.197, 0.413, "#d6dbdb", 0.054)
	c.box(v(0, 1.878, 0.437), v(width - 0.198, 0.379, 0.041), "#475c6c")
	c.box(v(-0.088, 1.913, 0.461), v(0.237, 0.116, 0.017), "#193750")
	c.label(v(-0.088, 1.914, 0.471), str(229 + index % 3) + " V", 0.043, "cyan")
	for j in 3:
		c.box(v(0.12 + j * 0.055, 1.906, 0.469), v(0.031, 0.028, 0.011), "green" if j < 2 else "goldlight")
	c.box(v(-width * 0.342, 1.328, 0.466), v(0.045, 0.259, 0.08), "chrome", 0, false, 0.019)
	c.beam(v(0, 1.336, 0.429), v(0, 1.336, 0.478), 0.077, "bronze")
	c.block(v(0, 1.336, 0.487), v(0.029, 0.134, 0.045), "ink", v(0, 0, 0.431))


func _pipe_run(b, p, q, radius, finish):
	b.beam(p, q, radius, finish)
	var d = (q - p).normalized()
	for t in [0.084, 0.516, 0.919]:
		var r = p.lerp(q, t)
		b.beam(r - d * 0.045, r + d * 0.045, radius * 1.18, "chrome")


func _gauge(c, p, angle):
	c.beam(p-v(0,0,0.113),p,0.166,"chrome")
	c.beam(p,p+v(0,0,0.009),0.144,"ivory")
	c.ring(p+v(0,0,0.013),0.151,0.016,"bronze",FRONT)
	for j in 13:
		var a = (j - 6) * 0.328
		c.block(p + v(sin(a)*0.117,cos(a)*0.117,0.013),v(0.006,0.024,0.004),"ink" if j<10 else "#9e5337",v(0,0,-a))
	c.beam(p+v(0,0,0.02),p+v(sin(angle)*0.103,cos(angle)*0.103,0.02),0.006,"ink")
	c.beam(p+v(0,0,0.013),p+v(0,0,0.031),0.014,"bronze")


func _pump(c, color):
	# Split casing, ribbed motor, shaft coupling and a valved discharge loop.
	c.shade(Vector3.ZERO,3.269,1.537)
	c.box(v(0,0.121,0),v(3.39,0.242,1.491),"stone",0,true,0.041)
	c.box(v(0,0.263,0),v(3.197,0.066,1.298),"bronze",0,false,0.024)
	c.collider(v(0,0.912,0),v(2.958,1.281,1.096))
	for j in [-1,1]:
		c.box(v(0.602 + 0.416*j,0.391,0),v(0.177,0.211,0.826),"ink")
		c.box(v(-0.921,0.385,0.291*j),v(0.618,0.207,0.157),"ink")
	c.beam(v(-0.014,0.813,0),v(1.319,0.813,0),0.411,"#677e88")
	for j in 12:
		var x = 0.129 + j * 0.083
		c.beam(v(x,0.813,0),v(x+0.037,0.813,0),0.442,"#899eaa")
	c.beam(v(1.284,0.813,0),v(1.422,0.813,0),0.387,"chrome")
	c.beam(v(-0.692,0.813,0),v(0.039,0.813,0),0.123,"chrome")
	c.beam(v(-0.463,0.813,0),v(-0.128,0.813,0),0.215,"#ac8153")
	c.beam(v(-0.943,0.846,-0.341),v(-0.943,0.846,0.342),0.483,color)
	c.ring(v(-0.943,0.846,0.342),0.417,0.038,"chrome",FRONT)
	c.beam(v(-0.943,0.846,0.342),v(-0.943,0.846,0.453),0.238,color)
	c.beam(v(-0.943,0.846,0.453),v(-0.943,0.846,0.492),0.126,"chrome")
	for j in 12:
		var a = TAU*j/12
		var q = v(-0.943+cos(a)*0.348,0.846+sin(a)*0.348,0.341)
		c.beam(q,q+v(0,0,0.029),0.022,"bronze")
	_pipe_run(c,v(-0.949,1.263,0),v(-0.949,1.828,0),0.158,color)
	_pipe_run(c,v(-0.949,1.828,0),v(-0.949,1.828,-0.517),0.158,color)
	_pipe_run(c,v(-0.949,1.828,-0.517),v(-0.949,4.604,-0.517),0.144,color)
	c.cyl(v(-0.949,4.565,-0.517),0.218,0.067,"chrome")
	for q in [v(-0.949,1.828,0),v(-0.949,1.828,-0.517)]:
		c.ball(q,v(0.321,0.321,0.321),color)
	_wheel(c,v(-0.949,1.56,0.253),0.131,"bronze")
	_gauge(c,v(-0.949,1.977,0.179),0.484)
	c.box(v(0.433,1.246,0.046),v(0.413,0.244,0.336),"#c0cbd0",0,false,0.038)
	c.box(v(0.433,1.267,0.218),v(0.312,0.108,0.019),"navy")
	c.box(v(0.326,1.265,0.232),v(0.065,0.034,0.012),"green")


func _exchanger(c):
	# Gasketed plate stack, with tie rods and alternating supply headers.
	c.shade(Vector3.ZERO,3.407,1.912)
	c.box(v(0,0.109,0),v(3.146,0.214,1.619),"stone",0,true,0.053)
	c.collider(v(0,1.174,0),v(2.737,2.191,1.278))
	for j in 32:
		var x = (j - 15.5)*0.071
		c.box(v(x,1.304,0),v(0.06,1.955,1.024),"#8998a0",0,false,0.021)
		c.box(v(x+0.032,1.304,0),v(0.011,1.894,0.969),"#3e5160")
	for s in SIDES:
		var x = s*1.214
		c.box(v(x,1.276,0),v(0.184,2.123,1.268),"#516f81",0,false,0.067)
		for y in [0.368,1.232,2.139]:
			c.beam(v(-1.354,y,s*0.573),v(1.354,y,s*0.573),0.031,"chrome")
		var color = "#b87d57" if s > 0 else "#5b8aa6"
		var a = v(x,1.919,0.365)
		var q = v(x,3.741,0.365)
		_pipe_run(c,a,q,0.113,color)
		var joint = q+v(0,0,-2.278)
		_pipe_run(c,q,joint,0.113,color)
		c.ball(joint,v(0.241,0.241,0.241),color)
		_pipe_run(c,joint,joint+v(0,0.862,0),0.113,color)
		c.ball(q,v(0.241,0.241,0.241),color)
		_gauge(c,v(x,2.721,0.56),0.404*s)
		c.beam(v(x,2.611,0.395),v(x,2.717,0.505),0.038,"chrome")
	c.box(v(0,1.342,0.557),v(1.029,0.413,0.062),"chrome",0,false,0.031)
	c.box(v(0,1.342,0.594),v(0.976,0.353,0.023),"navy")
	c.label(v(0,1.351,0.609),"HX   01",0.131,"white")


func _standby(c):
	c.shade(Vector3.ZERO,3.842,1.812)
	c.box(v(0,0.153,0),v(3.727,0.306,1.651),"bronze",0,true,0.052)
	c.box(v(0,1.227,0),v(3.691,1.923,1.548),"plaster",0,true,0.113)
	c.box(v(-0.767,1.264,0.768),v(1.864,1.471,0.067),"#4c6270",0,false,0.031)
	for j in 17:
		c.block(v(-0.766,0.608+j*0.077,0.839),v(1.748,0.043,0.114),"#8397a4",v(0.384,0,0))
	for side in SIDES:
		c.box(v(side*1.849,1.259,0),v(0.02,1.649,1.267),"#5c707a")
		for j in 11:
			c.box(v(side*1.863,1.259,(j-5)*0.101),v(0.018,1.528,0.062),"#92a1aa")
	c.box(v(0.934,1.259,0.779),v(1.409,1.558,0.069),"#d7dad8",0,false,0.026)
	c.box(v(0.934,1.598,0.828),v(1.228,0.557,0.055),"#253c48",0,false,0.018)
	for j in 3:
		var x = 0.566 + j*0.367
		c.box(v(x,1.704,0.86),v(0.299,0.174,0.043),"#182633")
		c.label(v(x,1.704,0.888),["230 V","50 Hz","98 %"][j],0.053,"cyan")
		c.box(v(x,1.443,0.876),v(0.089,0.042,0.031),"green")
	c.box(v(0.93,0.912,0.836),v(0.663,0.175,0.053),"chrome")
	c.label(v(0.931,0.917,0.866),"STANDBY",0.069,"ink")
	for j in SIDES:
		c.box(v(j*0.947,3.404,0),v(0.809,2.514,0.769),"#90a2ac",0,false,0.071)
		for y in [2.269,3.212,4.303]:
			c.box(v(j*0.947,y,0),v(0.881,0.079,0.826),"chrome",0,false,0.027)


func _plant(b):
	# Air handling along the centre walk, power to the east and a hydronic
	# loop to the west. The control console links the two service routes.
	_console(b)
	_pane(b,v(0,2.221,-11.78),6.171,4.358,"stone",1.521)
	_screen(b,v(0,2.478,-11.746),5.379,"thermal")
	b.box(v(0,0.564,-11.415),v(5.442,0.83,0.711),"stone",0,true,0.047)
	_ribs(b,v(0,0.594,-11.018),4.832,0.527,"plaster",0.074)
	var rotor = _fan_mesh(b)
	for s in SIDES:
		for j in 2:
			var z = -2.172 + j*4.726
			_air_handler(b,v(s * 4.612,0,z),-s * (HALF-0.152*j),rotor)
			b.box(v(s*4.656,3.841,z),v(2.411,0.451,0.522),"#b3bdc4",0,false,0.051)
		var side = b.group(v(s * 10.278,0,0),-s * HALF)
		if s > 0:
			for j in 13:
				_switchgear(side,v((j-6)*1.097,0,0),1.076,j)
			side.box(v(0,3.061,-0.145),v(13.898,1.363,0.516),"#92a3ae")
			_standby(b.group(v(5.623,0,7.657),-0.594))
			_standby(b.group(v(6.43,0,-6.638),-0.166))
		else:
			_pump(b.group(v(-5.37,0,7.583),0.472),"#54899e")
			_exchanger(b.group(v(-5.894,0,-6.672),0.112))
			for j in 3:
				_pump(side.group(v((j-1)*4.061,0,0.64)),"#568598" if j!=1 else "#ad7456")
		for j in 3:
			var p = v((4.012+j*1.919)*s,0,-9.844-0.317*j)
			var color = "#588095" if j!=1 else "#b38364"
			b.cyl(p+v(0,0.146,0),0.783,0.291,"bronze",true,44)
			b.cyl(p+v(0,1.647,0),0.701,2.919,"plaster",true,44)
			b.ball(p+v(0,3.118,0),v(1.399,0.595,1.399),"plaster")
			for y in [0.398,2.148,2.973]:
				b.cyl(p+v(0,y,0),0.716,0.109,"chrome" if y!=2.148 else color,false,40)
			_wheel(b,p+v(0,1.326,0.81),0.192,color)
			_gauge(b,p+v(0,1.82,0.804),-0.337+0.432*j)
			var corner = v((3.261-j*0.422)*s,4.056,p.z)
			var end = v(corner.x,corner.y,12.006)
			var q = p+v(0,4.056,0)
			_pipe_run(b,p+v(0,3.371,0),q,0.112,color)
			_pipe_run(b,q,corner,0.112,color)
			_pipe_run(b,corner,end,0.112,color)
			for k in [corner,q]:
				b.ball(k,v(0.233,0.233,0.233),color)
		for z in [-8.302,-4.652,0.056,5.158,9.497]:
			b.box(v(s*2.84,3.888,z),v(1.433,0.061,0.084),"chrome")
			for x in [2.185,3.513]:
				b.box(v(s*x,4.243,z),v(0.035,0.709,0.063),"chrome")
			if z < 0 or z > 8:
				_wash(b,v(s*1.88,4.502,z),v(s*4.126,1.578,z-0.467),3.572,ICE)
		for x in [1.39,6.472,8.614]:
			_luminous_bar(b,v(s*x,4.523,0),21.756,HALF,"plaster" if x<2 else "chrome")
		b.light(v(s*2.168,3.242,-7.851),ICE,1.363,6.542)
		b.light(v(s*5.927,3.197,7.112),PEARL,1.213,6.836)
		for j in 5:
			b.box(v(s*(2.227+0.046*j),0.005,0),v(0.026,0.011,18.174),"chrome")
			b.box(v(s*(7.434+0.046*j),0.005,0),v(0.026,0.011,10.798),"chrome")
		for z in [-9.068,-4.783,0.142,5.141,9.068]:
			b.box(v(s*2.319,0.012,z),v(0.276,0.008,0.032),"bronze")
		for j in 2:
			var q = v(s*(8.731+j*0.394),4.045,-12.01)
			_pipe_run(b,q,q+v(0,0,24.02),0.091,"#a7afb4")


func _road_case(b, p, width, height, finish):
	var c = b.group(p)
	c.box(v(0, height * 0.5, 0), v(width, height, 0.665), finish, 0, true, 0.022)
	for s in SIDES:
		c.box(v(0, height * 0.5 + s * (height * 0.5 - 0.02), 0), v(width + 0.035, 0.054, 0.702), "chrome")
		for f in SIDES:
			c.box(v(s * width * 0.5, height * 0.5, f * 0.334), v(0.041, height - 0.034, 0.036), "chrome")
		c.box(v(s * width * 0.373, height * 0.724, 0.349), v(0.064, 0.113, 0.028), "chrome")
	c.box(v(0, height * 0.72, 0), v(width + 0.036, 0.022, 0.696), "bronze")
	c.box(v(0, height * 0.432, 0.343), v(0.246, 0.112, 0.019), "ink")
	c.box(v(0, height * 0.455, 0.36), v(0.184, 0.027, 0.033), "chrome")


func _crate(b, p, width, height, depth, code):
	b.box(p + v(0, height * 0.5, 0), v(width, height, depth), "#c7ad85", 0, true, 0.012)
	b.box(p + v(0, height * 0.5, 0), v(0.069, height + 0.006, depth + 0.009), "#e3ceae")
	b.box(p + v(-width * 0.23, height * 0.647, depth * 0.5 + 0.005), v(0.213, 0.103, 0.007), "#f0ebdf")
	for j in 11:
		var x = -width * 0.23 + (j - 5) * 0.014
		b.box(p + v(x, height * 0.654, depth * 0.5 + 0.009), v(0.003 + posmod(j + code, 3) * 0.003, 0.063, 0.003), "#4c4b4a")


func _storage_bay(b, p, index):
	var c = b.group(p)
	c.shade(Vector3.ZERO, 2.653, 1.437)
	for s in SIDES:
		for f in SIDES:
			var x = s * 1.172
			var z = f * 0.469
			c.box(v(x, 1.699, z), v(0.075, 3.398, 0.076), "#718790", 0, true)
			c.box(v(x, 0.038, z), v(0.183, 0.076, 0.196), "chrome")
			if f > 0:
				for j in 15:
					c.box(v(x, 0.164 + j * 0.226, z + 0.041), v(0.024, 0.047, 0.009), "#435963")
		c.beam(v(s * 1.116, 0.121, -0.456), v(-s * 1.116, 3.249, -0.456), 0.018, "chrome")
	for j in 4:
		var y = 0.192 + j * 1.043
		c.box(v(0, y, 0), v(2.296, 0.078, 0.919), "#d4dfdf", 0, true)
		c.box(v(0, y - 0.041, 0.466), v(2.293, 0.114, 0.065), "plaster")
		if j == 3:
			break
		var code = posmod(index * 3 + j, 7)
		if code in [0, 5]:
			continue
		if code in [1, 2, 4]:
			for k in 3:
				var x = (k - 1) * 0.71
				var h = 0.32 + 0.049 * posmod(k + code, 3)
				_crate(c, v(x, y + 0.04, 0.015), 0.608, h, 0.608, k)
				if (k + j + index) % 2 == 0:
					_crate(c, v(x + 0.035, y + 0.043 + h, -0.012), 0.59, h, 0.557, k + 2)
		else:
			for k in SIDES:
				_road_case(c, v(k * 0.543, y + 0.053, -0.009), 0.941, 0.652, "#526573" if code == 3 else "#809291")


func _storage(b):
	# The centre of the room deliberately stays clear for future equipment.
	for s in SIDES:
		var wall = b.group(v(s * 6.874, 0, 0), -s * HALF)
		for j in 5:
			_storage_bay(wall, v((j - 2) * 2.578, 0, 0), j + s)
		_storage_bay(b, v(s * 4.383, 0, -7.032), s + 3)
		_luminous_bar(b, v(s * 5.371, 4.542, 0), 14.183, HALF, "chrome")
		_luminous_bar(b, v(s * 1.837, 4.542, 0), 14.183, HALF, "chrome")
		for z in [-4.994, 0.0, 4.994]:
			_wash(b, v(s * 4.923, 4.566, z), v(s * 6.648, 1.467, z), 4.503, PEARL)
		b.box(v(s * 2.614, 1.863, -7.738), v(0.231, 3.727, 0.289), "chrome", 0, true, 0.029)
		b.box(v(s * 2.5, 1.826, -7.719), v(0.044, 3.562, 0.286), "bronze")
		b.box(v(s * 1.821, 1.236, -7.582), v(0.317, 0.239, 0.054), "#64707b")
		b.box(v(s * 1.821, 1.226, -7.525), v(0.246, 0.03, 0.067), "chrome")
	b.box(v(0, 1.8, -7.767), v(4.995, 3.599, 0.127), "#94a2a9")
	for j in 29:
		b.box(v(0, 0.131 + j * 0.119, -7.663), v(4.968, 0.109, 0.092), "#dde1e0", 0, false, 0.017)
	b.box(v(0, 3.721, -7.641), v(5.539, 0.469, 0.572), "plaster", 0, false, 0.122)
	b.box(v(0, 3.591, -7.347), v(4.989, 0.041, 0.022), "glow")
	b.box(v(0, 0.077, -7.657), v(4.997, 0.133, 0.128), "bronze")
	b.desk(v(-3.739, 0, -1.424), 3.655, 1.065, HALF, "tile")
	b.monitor(v(-3.891, 0.761, -1.986), HALF, 1)
	b.chair(v(-2.769, 0, -1.859), -HALF)
	_notebook(b, v(-3.47, 0.764, -1.292), 2, HALF)
	_crate(b, v(-3.761, 0.763, -0.356), 0.697, 0.424, 0.596, 1)
	_cart(b, v(-3.498, 0, 1.627), -0.232)
	var rack = b.group(v(3.634, 0, 3.203), -HALF)
	for z in [-0.931, 0.931]:
		_road_case(rack, v(z, 0.008, 0), 1.34, 0.926, "#5e707a")
		_road_case(rack, v(z, 0.956, 0), 1.133, 0.501, "#a3acaf")
	for j in 2:
		var post = Marker3D.new()
		post.name = "EquipmentBay%02d" % (j + 1)
		post.position = v(3.361 if j == 0 else -3.361, 0, -2.65 if j == 0 else 4.451)
		b.add_child(post)
		for s in SIDES:
			for f in SIDES:
				var p = post.position + v(s * 1.563, 0.007, f * 1.702)
				b.box(p - v(s * 0.131, 0, 0), v(0.296, 0.007, 0.034), "bronze")
				b.box(p - v(0, 0, f * 0.147), v(0.034, 0.007, 0.26), "bronze")
