extends RefCounted
## The station arrives at the south edge of the formal garden, facing north.
## The garden's origin is at the landing, not at the centre of the site.

const SIDES = [-1, 1]
const HALF = PI * 0.5
# Explicit dependencies keep the export scanner and the editor on the same
# resource graph. The station's walkable geometry is independent of the art.
const NURSERY = {
	"linden": preload("res://art/collection_linden.res"),
	"olive": preload("res://art/collection_olive.res"),
	"dogwood": preload("res://art/collection_dogwood.res"),
	"cypress": preload("res://art/collection_cypress.res"),
	"azalea": preload("res://art/collection_azalea.res"),
	"snowbell": preload("res://art/collection_snowbell.res"),
	"wisteria": preload("res://art/collection_wisteria.res"),
	"jasmine": preload("res://art/collection_jasmine.res"),
	"hedge": preload("res://art/collection_hedge.res"),
	"grass": preload("res://art/collection_grass.res"),
	"thicket": preload("res://art/collection_thicket.res"),
	"copse": preload("res://art/collection_copse.res")
}
const CROWN = preload("res://art/collection_crown.png")
const SHADERS = {
	"foliage": preload("res://rooms/collection_foliage.gdshader"),
	"crown": preload("res://rooms/collection_crown.gdshader"),
	"lawn": preload("res://rooms/collection_lawn.gdshader"),
	"water": preload("res://rooms/collection_water.gdshader"),
	"spray": preload("res://rooms/collection_spray.gdshader")
}
const SPECIES = ["linden", "olive", "dogwood", "cypress"]
const COURT = Vector3(0, 0, -19.3)
const PAVILION = Vector3(0, 0, -34.62)
const LAMP = Color(1.0, 0.856, 0.651)
static var vegetation: ShaderMaterial
static var copse: ShaderMaterial
var lawn: ShaderMaterial
var water: ShaderMaterial
var spray: ShaderMaterial
var rill_jets = {}
var rng = RandomNumberGenerator.new()


func v(x, y, z) -> Vector3:
	return Vector3(x, y, z)


func radial(a) -> Vector3:
	return v(sin(a), 0, cos(a))


func _material(name):
	var result = ShaderMaterial.new()
	result.shader = SHADERS[name]
	return result


func _foliage(b, species: String, pos: Vector3, scale: Vector3, angle: float):
	if not vegetation:
		vegetation = _material("foliage")
	b._place(NURSERY[species], vegetation, Basis(Vector3.UP, angle).scaled_local(scale), pos)
	if species == "thicket":
		if not copse:
			copse = _material("crown")
			copse.set_shader_parameter("sprig", CROWN)
		b._place(NURSERY["copse"], copse, Basis(Vector3.UP, angle).scaled_local(scale), pos)


func tree(b, pos: Vector3, height: float, index: int, spread: float = 1.):
	# Used by the atrium and the formal garden. Tree origins are at grade.
	var species = SPECIES[posmod(index, SPECIES.size())]
	_foliage(b, species, pos, Vector3(spread, 1., spread) * height, index * 2.39996)
	b.shade(pos, height * 0.37, height * 0.37)
	b.collider(pos + v(0, height * 0.176, 0), v(height * 0.056, height * 0.352, height * 0.056))


func build(b):
	rng.seed = 24463
	_enclosure(b)
	lawn = _material("lawn")
	water = _material("water")
	spray = _material("spray")
	_ground(b)
	_edge(b)
	_fountain(b.group(COURT))
	_pavilion(b.group(PAVILION))
	_borders(b)
	for side in SIDES:
		_sculpture(b.group(v(side * 9.814, 0.018, -29.861), -side * 0.853), side > 0)


func _enclosure(b):
	# Continuous structural slab and deep retaining walls. The only aperture
	# is the station stair, clear from x = -2.5 through +2.5. The short wing
	# walls overlap the stair cheeks so there is no diagonal gap at a return.
	b.box(v(0, -0.322, -21.5), v(42.18, 0.644, 43), "stone", 0, true)
	b.collider(v(0, 1.863, -42.783), v(42.28, 5.68, 0.583))
	for s in SIDES:
		b.collider(v(s * 20.732, 1.863, -21.5), v(0.582, 5.68, 43.26))
		b.collider(v(s * 11.816, 1.863, -0.247), v(18.542, 5.68, 0.542))
		b.collider(v(s * 2.658, 1.863, 0.184), v(0.306, 5.68, 1.248))


func _ground(b):
	# The paving and lawns are coplanar to within a few millimetres. The
	# central circular terrace is inlaid over the four rectangular lawns.
	b.box(v(0, 0.003, -21.5), v(5.46, 0.006, 42.988), "tile")
	for s in SIDES:
		for x in [2.441, 2.507, 12.478, 15.331]:
			b.box(v(s * x, 0.007, -21.5), v(0.027, 0.006, 42.981), "bronze")
		b.box(v(s * 7.561, 0.008, -10.112), v(9.477, 0.017, 14.984), lawn)
		b.box(v(s * 7.561, 0.008, -30.27), v(9.477, 0.017, 18.474), lawn)
		b.box(v(s * 17.657, 0.009, -21.249), v(4.077, 0.018, 37.546), lawn)
		for x in [2.821, 12.301]:
			for data in [[-10.112, 14.984], [-30.27, 18.474]]:
				b.box(v(s * x, 0.014, data[0]), v(0.138, 0.021, data[1]), "tile")
		for z in [-2.622, -17.601, -21.042, -39.507]:
			b.box(v(s * 7.563, 0.013, z), v(9.474, 0.017, 0.143), "tile")
		for z in [-17.922, -20.665]:
			b.box(v(s * 9.112, 0.009, z), v(12.48, 0.009, 0.032), "bronze")
	for j in 32:
		b.box(v(0, 0.008, -0.194 - 1.357 * j), v(5.44, 0.004, 0.012), "#b9b4a8")
	b.cyl(COURT + v(0, 0.013, 0), 7.151, 0.029, "tile", false, 96)
	b.arc(COURT + v(0, 0.033, 0), 6.855, 7.029, 0.009, 0, TAU, "stone")
	for r in [6.804, 7.081, 3.632]:
		b.ring(COURT + v(0, 0.031, 0), r, 0.012, "bronze")
	for j in 24:
		var a = TAU * j / 24
		b.box(COURT + radial(a) * 5.207 + v(0, 0.029, 0), v(0.014, 0.004, 3.113), "#c1b9ab", a)


func _edge(b):
	# Perimeter walls return to the stair cheeks. The opening in the southern
	# grade stays clear over the whole length of the station stair.
	for s in SIDES:
		b.box(v(s * 20.712, 1.086, -21.5), v(0.543, 2.172, 43), "stone")
		b.box(v(s * 20.711, 2.184, -21.5), v(0.645, 0.106, 43), "tile")
		b.box(v(s * 11.791, 1.087, -0.257), v(18.411, 2.173, 0.518), "stone")
		b.box(v(s * 11.791, 2.184, -0.277), v(18.414, 0.106, 0.619), "tile")
		b.box(v(s * 17.332, -0.274, 14.61), v(29.324, 0.412, 29.329), lawn)
		b.box(v(s * 26.421, -0.274, -25.103), v(11.123, 0.412, 50.276), lawn)
		b.collider(v(s * 19.799, 0.544, -21.501), v(0.786, 1.087, 42.679))
		for j in 9:
			var z = -2.259 - j * 4.806
			b.box(v(s * 20.328, 1.182, z), v(0.51, 2.363, 0.688), "tile")
			b.box(v(s * 20.281, 2.414, z), v(0.674, 0.141, 0.827), "stone")
			b.box(v(s * 20.041, 1.644, z), v(0.078, 0.636, 0.133), "glow")
			_foliage(b, "hedge", v(s * 19.693, 0.01, z), v(0.733, 1.169, 4.992), 0)
		for j in 16:
			var z = -48.292 + j * 5.321
			var h = rng.randf_range(8.821, 13.514)
			var pos = v(s * rng.randf_range(24.794, 28.434), -0.12, z)
			_foliage(b, "thicket", pos, v(h * 0.848, h, h), j * 0.922)
			_foliage(b, "cypress", pos + v(-s * 2.28, 0, 1.416), v(8.64, h * 0.82, 8.68), j * 0.927)
		for j in 4:
			_foliage(b, "thicket", v(s * (6.987 + j * 4.461), -0.1, 6.573 + j), v(8.441, rng.randf_range(7.27, 10.173), 9.58), j * 1.8)
			_foliage(b, "cypress", v(s * (7.293 + j * 3.697), -0.1, 2.863), v(7.288, 6.612, 7.288), j)
	b.box(v(0, 1.086, -42.742), v(42, 2.172, 0.522), "stone")
	b.collider(v(0, 0.608, -41.797), v(40.218, 1.217, 1.081))
	b.box(v(0, 2.184, -42.753), v(42, 0.107, 0.638), "tile")
	b.box(v(0, -0.282, -46.561), v(42.039, 0.412, 7.21), lawn)
	b.box(v(0, -0.282, 33.141), v(64, 0.412, 7.829), lawn)
	for j in 12:
		var x = (j - 5.5) * 4.043
		var h = rng.randf_range(8.614, 12.27)
		_foliage(b, "thicket", v(x, -0.23, -46.182), v(10.642, h, 10.024), 2.399 * j)
		_foliage(b, "thicket", v(x, -0.23, 33.471), v(9.866, h * 0.85, 8.144), 1.345 * j)
		if j in [0, 11]:
			continue
		_foliage(b, "hedge", v(x, 0.009, -41.745), v(4.126, 1.307, 1.27), 0)


func _jet(b, spout_height = 0.0):
	# A parabolic stream narrows as it drops, with independently lit faces.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev = []
	var normals = []
	for j in 21:
		var t = j * 0.05
		var center = v(0, 0.392 + 3.343 * t * (1.0 - t), 2.535 - 1.443 * t)
		var tangent = v(0, 3.343 * (1.0 - t * 2.0), -1.443).normalized()
		var radius = 0.021 + 0.007 * sin(t * PI)
		if spout_height > 0.0:
			center = v(0, spout_height - t * t * (spout_height - 0.351), 0.557 + t * 0.457)
			tangent = v(0, -2.0 * t * (spout_height - 0.351), 0.457).normalized()
			radius = 0.041 - t * 0.017
		var up = Vector3.RIGHT.cross(tangent)
		var points = []
		var n = []
		for k in 7:
			var a = TAU * k / 7
			var normal = Vector3.RIGHT * cos(a) + up * sin(a)
			n.append(normal)
			points.append(center + normal * radius)
		if j > 0:
			for k in 7:
				var m = (k + 1) % 7
				b._quad(st, prev[k], points[k], points[m], prev[m], normals[k], n[m])
		prev = points
		normals = n
	st.index()
	return st.commit()


func _fountain(c):
	# Shallow reflecting pool, with a walkable submerged floor if jumped into.
	c.cyl(v(0, 0.104, 0), 3.293, 0.16, "stone", true, 96)
	c.arc(v(0, 0.324, 0), 3.005, 3.25, 0.285, 0, TAU, "stone", true)
	c.ring(v(0, 0.404, 0), 3.246, 0.027, "bronze")
	c.arc(v(0, 0.483, 0), 2.954, 3.316, 0.095, 0, TAU, "tile")
	c.ring(v(0, 0.484, 0), 3.301, 0.047, "tile")
	c.ring(v(0, 0.211, 0), 3.25, 0.015, "glow")
	c.cyl(v(0, 0.391, 0), 3.036, 0.018, water, false, 96)
	c.cyl(v(0, 0.749, 0), 0.428, 1.076, "stone", true, 48, 0.217)
	c.cyl(v(0, 1.134, 0), 0.221, 0.359, "tile", false, 64, 0.997)
	c.cyl(v(0, 1.327, 0), 1.002, 0.062, "bronze", false, 64)
	c.cyl(v(0, 1.361, 0), 1.019, 0.031, water, false, 64)
	c.cyl(v(0, 0.887, 0), 1.118, 0.943, spray, false, 64, 1.016)
	c.ring(v(0, 0.404, 0), 1.11, 0.042, spray)
	var stream = _jet(c)
	for j in 10:
		var a = TAU * j / 10
		c._place(stream, spray, Basis(Vector3.UP, a), Vector3.ZERO)
		c.cyl(radial(a) * 2.535 + v(0, 0.392, 0), 0.059, 0.048, "bronze", false, 18)
	for s in SIDES:
		c.light(v(s * 1.54, 0.635, 0), Color(0.54, 0.875, 1.0), 1.378, 4.473)


func _bench(b, pos, yaw):
	var c = b.group(pos, yaw)
	c.shade(Vector3.ZERO, 2.58, 0.984)
	for s in SIDES:
		c.box(v(s * 0.893, 0.215, 0), v(0.191, 0.429, 0.652), "stone", 0, false, 0.051)
		c.beam(v(s * 1.138, 0.398, 0.191), v(s * 1.138, 0.656, 0.191), 0.023, "chrome")
		c.beam(v(s * 1.138, 0.656, 0.191), v(s * 1.138, 0.656, -0.357), 0.023, "chrome")
		c.beam(v(s * 1.138, 0.381, -0.268), v(s * 1.138, 0.924, -0.424), 0.027, "chrome")
		c.beam(v(s * 1.138, 0.407, -0.269), v(s * 1.138, 0.407, 0.269), 0.027, "chrome")
	c.box(v(0, 0.394, 0), v(2.332, 0.061, 0.554), "bronze", 0, true, 0.025)
	for j in 6:
		c.box(v(0, 0.448, (j - 2.5) * 0.098), v(2.366, 0.059, 0.087), "oak", 0, false, 0.019)
	for j in 4:
		c.block(v(0, 0.581 + j * 0.098, -0.281 - j * 0.028), v(2.274, 0.087, 0.062), "oak", v(-0.273, 0, 0))
	for j in [-1, 0, 1]:
		c.seat(v(j * 0.702, 0, 0.051))


func _pavilion(c):
	# Ribbed annular canopy, open oculus and flared travertine columns.
	c.cyl(v(0, 0.017, 0), 6.111, 0.046, "tile", false, 112)
	c.arc(v(0, 0.047, 0), 5.737, 5.961, 0.009, 0, TAU, "stone")
	c.ring(v(0, 0.049, 0), 5.709, 0.012, "bronze")
	c.ring(v(0, 0.049, 0), 1.633, 0.015, "bronze")
	c.arc(v(0, 4.514, 0), 4.214, 6.193, 0.286, 0, TAU, "plaster")
	c.arc(v(0, 4.696, 0), 4.193, 6.26, 0.096, 0, TAU, "stone")
	c.ring(v(0, 4.397, 0), 6.149, 0.046, "chrome")
	c.ring(v(0, 4.368, 0), 5.791, 0.051, "glow")
	c.arc(v(0, 5.243, 0), 1.641, 2.024, 0.299, 0, TAU, "plaster")
	c.ring(v(0, 5.105, 0), 1.842, 0.049, "glow")
	c.ring(v(0, 5.378, 0), 1.667, 0.038, "chrome")
	for k in 60:
		var a = TAU * k / 60
		c.block(radial(a) * 3.256 + v(0, 4.894, 0), v(0.114, 0.176, 2.783), "plaster", v(0.282, a, 0))
	for j in 8:
		var a = (j + 0.5) * TAU / 8
		var p = radial(a) * 4.779
		c.cyl(p + v(0, 0.203, 0), 0.487, 0.358, "stone", true, 44, 0.398)
		c.cyl(p + v(0, 1.856, 0), 0.384, 2.978, "stone", true, 44, 0.26)
		c.cyl(p + v(0, 3.562, 0), 0.261, 0.459, "stone", false, 44, 0.345)
		c.cyl(p + v(0, 3.971, 0), 0.343, 0.367, "stone", false, 44, 0.552)
		c.cyl(p + v(0, 4.268, 0), 0.552, 0.226, "plaster", false, 44, 0.902)
		c.ring(p + v(0, 0.386, 0), 0.382, 0.021, "chrome")
		c.ring(p + v(0, 4.137, 0), 0.543, 0.022, "glow")
		if j not in [0, 3, 4, 7]:
			_bench(c, radial(a) * 3.364 + v(0, 0.039, 0), PI + a)
	for s in SIDES:
		c.light(v(s * 2.631, 3.61, 0), LAMP, 3.04, 7.236)
		var kiosk = c.group(v(s * 1.483, 0.048, -3.016), -s * 0.174)
		kiosk.cyl(v(0, 0.074, 0), 0.273, 0.149, "bronze", true)
		kiosk.cyl(v(0, 0.573, 0), 0.164, 0.968, "stone", true, 28, 0.105)
		kiosk.box(v(0, 1.038, 0), v(0.697, 0.062, 0.404), "tile", 0, true, 0.026)
		kiosk.panel(v(0, 1.262, -0.044), 0.638, 0.365, 0, 1 if s > 0 else 0)


func _bollard(b, p):
	b.cyl(p + v(0, 0.039, 0), 0.148, 0.078, "bronze", true, 20)
	b.cyl(p + v(0, 0.374, 0), 0.109, 0.607, "stone", true, 20, 0.093)
	b.cyl(p + v(0, 0.708, 0), 0.104, 0.147, "glow", false, 20)
	b.cyl(p + v(0, 0.784, 0), 0.124, 0.038, "chrome", false, 20)


func _spine(t: float, crossed: bool) -> Vector3:
	if crossed:
		return v(0.741 * sin(2.0 * t), 1.19 + 1.046 * cos(t), 0.398 * sin(t))
	return v(0.713 * sin(t) * (1.0 + 0.11 * cos(t)), 1.254 + 1.089 * cos(t), 0.331 * sin(2.0 * t))


func _sculpture(b, crossed: bool):
	# A continuous burnished ribbon with an asymmetric, twisting lenticular
	# section. One casts a simple oval shadow, the other folds back on itself.
	const ROWS = 84
	const SIDES_PER_ROW = 16
	var points = PackedVector3Array()
	for j in ROWS:
		var t = TAU * j / ROWS
		var center = _spine(t, crossed)
		var tangent = (_spine(t + 0.001, crossed) - _spine(t - 0.001, crossed)).normalized()
		var axis = tangent.cross(Vector3.BACK).normalized().rotated(tangent, t + 0.51 * sin(t))
		var side = tangent.cross(axis)
		var width = 0.211 + 0.046 * sin(2.0 * t) if crossed else 0.271 + 0.071 * sin(2.0 * t)
		var depth = (0.094 if crossed else 0.141) + 0.036 * cos(t)
		for k in SIDES_PER_ROW:
			var a = TAU * k / SIDES_PER_ROW
			points.append(center + axis * (width * cos(a)) + side * (depth * sin(a)))
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ROWS:
		var j0 = posmod(j - 1, ROWS) * SIDES_PER_ROW
		var offset = j * SIDES_PER_ROW
		var j1 = (j + 1) % ROWS * SIDES_PER_ROW
		for k in SIDES_PER_ROW:
			var k0 = posmod(k - 1, SIDES_PER_ROW)
			var k1 = (k + 1) % SIDES_PER_ROW
			var a = points[offset + k1] - points[offset + k0]
			var d = points[j1 + k] - points[j0 + k]
			st.set_normal(a.cross(d).normalized())
			st.add_vertex(points[offset + k])
			for i in [offset + k, j1 + k, j1 + k1, j1 + k1, offset + k1, offset + k]:
				st.add_index(i)
	b.cyl(v(0, 0.057, 0), 1.232, 0.113, "tile", false, 56)
	b.cyl(v(0, 0.158, 0), 0.817, 0.093, "bronze", false, 48)
	b.cyl(v(0, 0.421, 0), 0.863, 0.478, "stone", true, 48)
	b.ring(v(0, 0.192, 0), 0.836, 0.024, "glow")
	b.ring(v(0, 0.654, 0), 0.851, 0.014, "bronze")
	b._place(st.commit(), "chrome" if crossed else "brass", Basis.IDENTITY, v(0, 0.657, 0))
	b.collider(v(0, 1.767, 0), v(1.621, 2.234, 0.717))
	b.light(v(0.109, 0.793, 0.917), LAMP, 0.834, 3.687)


func _pergola(b, side: int):
	# Open fins preserve the light in the side walk. The scented climbers
	# hang at the planted edge, clear of both the bench and the through path.
	var plant = "jasmine" if side > 0 else "wisteria"
	for s in SIDES:
		var x = s * 1.713
		b.box(v(x, 2.924, 0), v(0.198, 0.234, 6.309), "stone", 0, false, 0.017)
		b.box(v(x, 2.802, 0), v(0.168, 0.014, 6.262), "bronze")
		b.box(v(x, 2.79, 0), v(0.061, 0.012, 4.434), "glow")
		b.box(v(0, 2.931, s * 2.519), v(3.26, 0.209, 0.156), "tile")
		for end in SIDES:
			var p = v(x, 0, end * 2.519)
			b.cyl(p + v(0, 0.082, 0), 0.247, 0.164, "stone", false, 24, 0.227)
			b.cyl(p + v(0, 0.188, 0), 0.203, 0.048, "bronze", false, 24)
			b.cyl(p + v(0, 1.363, 0), 0.181, 2.34, "tile", false, 24, 0.136)
			b.cyl(p + v(0, 2.541, 0), 0.153, 0.042, "bronze", false, 24)
			b.cyl(p + v(0, 2.68, 0), 0.142, 0.249, "stone", false, 24, 0.23)
			b.collider(p + v(0, 1.408, 0), v(0.327, 2.817, 0.327))
			b.shade(p, 0.828, 0.827)
			if s == side:
				_foliage(b, plant, p + v(-s * 0.653, 3.132, 0), v(1.133, 1.039, 1.463), HALF)
	for k in 21:
		b.block(v(0, 3.124, (k - 10) * 0.298), v(3.961, 0.192, 0.087), "ivory", v(-0.325, 0, 0))
	for k in 6:
		var h = 1.144 + 0.12 * cos(k * 2.161)
		_foliage(b, plant, v(side * 1.808, 3.089, (k - 2.5) * 0.998), v(1.227, h, 1.109), k * PI)
	b.light(v(0, 2.648, 0), LAMP, 0.905, 4.065)


func _rill(b):
	# A low, three-spout reflecting pool terminates the transverse path.
	# Each short free stream starts level and accelerates into the water.
	b.box(v(0, 0.021, 1.285), v(3.358, 0.042, 2.721), "tile", 0, false, 0.018)
	b.box(v(0, 1.358, -0.143), v(3.117, 2.718, 0.454), "stone", 0, true, 0.063)
	b.box(v(0, 2.724, -0.141), v(3.146, 0.041, 0.492), "bronze", 0, false, 0.015)
	b.box(v(0, 2.789, -0.144), v(3.265, 0.117, 0.613), "tile", 0, false, 0.034)
	b.box(v(0, 1.53, 0.103), v(2.699, 2.153, 0.112), "#415859", 0, false, 0.031)
	for k in 47:
		b.box(v((k - 23) * 0.056, 1.501, 0.158), v(0.027, 2.058, 0.061), "#51706e")
	b.box(v(0, 2.588, 0.185), v(2.687, 0.027, 0.059), "glow")
	b.box(v(0, 0.119, 0.815), v(3.141, 0.149, 1.583), "stone", 0, false, 0.043)
	b.collider(v(0, 0.251, 0.806), v(3.145, 0.497, 1.568))
	b.box(v(0, 0.364, 0.816), v(2.902, 0.023, 1.283), water)
	for s in SIDES:
		b.box(v(s * 1.482, 0.342, 0.763), v(0.172, 0.383, 1.389), "tile", 0, false, 0.026)
		b.box(v(s * 1.428, 1.574, 0.113), v(0.119, 2.112, 0.124), "bronze", 0, false, 0.013)
	b.box(v(0, 0.344, 1.504), v(3.133, 0.393, 0.206), "tile", 0, false, 0.026)
	b.box(v(0, 0.214, 1.611), v(3.059, 0.014, 0.024), "glow")
	for k in [-1, 0, 1]:
		var x = k * 0.861
		var y = 1.594 if k != 0 else 1.932
		for fit in [[0.193, 0.107, 0.184, "brass"], [0.148, 0.06, 0.233, "bronze"],
				[0.072, 0.302, 0.372, "brass"], [0.084, 0.042, 0.541, "bronze"]]:
			var xf = Basis(Vector3.RIGHT, HALF).scaled_local(v(fit[0], fit[1], fit[0]))
			b._place(b._tube(32, 1.0), fit[3], xf, v(x, y, fit[2]))
		if not rill_jets.has(y):
			rill_jets[y] = _jet(b, y)
		b._place(rill_jets[y], spray, Basis.IDENTITY, v(x, 0, 0))
		b.ring(v(x, 0.379, 1.017), 0.092, 0.014, spray)
		b.ring(v(x, 0.378, 1.017), 0.147, 0.008, spray)
	b.light(v(0, 0.616, 1.072), Color(0.739, 0.908, 1.0), 1.119, 3.221)


func _borders(b):
	for side in SIDES:
		for j in 4:
			var p = v(side * [6.882, 9.733, 9.551, 10.235][j], 0.017, [-6.106, -13.815, -25.013, -34.992][j])
			var h = [6.831, 6.143, 4.577, 7.471][j]
			var variant = [0, 1, 2, 0][j] + (4 if side < 0 else 8)
			tree(b, p, h, variant)
			b.cyl(p + v(0, 0.012, 0), 0.964, 0.022, "#685946", false, 32)
			b.ring(p + v(0, 0.031, 0), 0.952, 0.026, "stone")
			for k in 7:
				var q = p + radial(TAU * k / 7) * 0.656
				_foliage(b, "grass", q, v(0.734, rng.randf_range(0.313,0.573), 0.631), k * 1.871)
		for j in 5:
			var z = -4.061 - j * 8.045
			if j == 2:
				_rill(b.group(v(side * 18.259, 0, COURT.z), -side * HALF))
			else:
				tree(b, v(side * 17.661, 0.018, z), 6.531 + sin(j * 1.18) * 0.605, 3 + j * 4)
				_foliage(b, "hedge", v(side * 17.643, 0.018, z), v(1.931, 0.916, 2.439), j * PI)
				b.collider(v(side * 17.643, 0.417, z), v(1.706, 0.834, 2.181))
			if j == 0 or j == 3:
				_pergola(b.group(v(side * 14.12, 0, z - 3.618)), side)
			if j < 4:
				_bench(b, v(side * 15.051, 0, z - 3.618), -side * HALF)
				_bollard(b, v(side * 15.127, 0, z - 5.693))
				for k in 6:
					var q = v(side * rng.randf_range(16.318, 17.535), 0.025, z - 1.819 - k * 0.826)
					var h = rng.randf_range(0.804, 1.241)
					if absf(q.z - COURT.z) > 1.959:
						_foliage(b, "grass" if k % 3 == 0 else "snowbell", q, v(1.2, h, 1.2), k * 0.93)
		for z in [-3.358, -10.731, -27.454, -40.082]:
			_bollard(b, v(side * 2.712, 0.019, z))
			b.light(v(side * 2.712, 0.754, z), LAMP, 1.394, 5.891)
		for k in SIDES:
			# The paired low borders follow the curve of the fountain terrace.
			for j in 8:
				var a = (0.417 + j * 0.106) * side
				var dir = radial(a)
				dir.z *= k
				var q = COURT + dir * 7.64 + v(0, 0.021, 0)
				_foliage(b, "azalea" if j % 3 else "snowbell", q, v(1.04, 0.839, 1.01), j * 1.609)
			var angle = 0.804 * side + (PI if k < 0 else 0.0)
			_bench(b, COURT + radial(angle) * 5.945 + v(0, 0.035, 0), PI + angle)
		for z in [-7.334, -28.853]:
			b.box(v(side * 3.413, 0.054, z), v(0.92, 0.107, 5.737), "stone", 0, false, 0.035)
			b.collider(v(side * 3.413, 0.266, z), v(0.791, 0.53, 5.603))
			for k in 7:
				_foliage(b, "hedge", v(side * 3.413, 0.103, z + (k - 3) * 0.798), v(0.794, 0.489, 0.867), 0)
			for j in 8:
				var q = v(side * 4.194, 0.017, z + (j - 3.5) * 0.671)
				_foliage(b, "snowbell" if j % 2 else "grass", q, v(1.0, 0.82, 0.84), j * 0.753)
