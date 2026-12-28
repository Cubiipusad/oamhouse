extends SceneTree
## Authoring tool, run once with --headless --script tools/collection_foliage.gd.
## Generates the reusable, vertex-painted botanical meshes in art/. Plants in
## the playable area have individual leaves. Distant crowns use the procedural
## sprig cutout on fixed branches beyond the garden walls.

var rng = RandomNumberGenerator.new()
var verts = PackedVector3Array()
var normals = PackedVector3Array()
var colors = PackedColorArray()
var indices = PackedInt32Array()
const Y = Vector3.UP
const BARK = Color("776450")
const BARK2 = Color("928470")
const LEAF = Color("537439")
const LIGHT_LEAF = Color("87a447")


func _initialize():
	for n in 3:
		rng.seed = 1703 + n * 434
		_broadleaf(n)
		_save(["linden", "olive", "dogwood"][n])
	rng.seed = 43103
	_cypress()
	_save("cypress")
	_thicket()
	_save("thicket")
	_hedge()
	_save("hedge")
	_grass()
	_save("grass")
	_azalea(false)
	_save("azalea")
	_azalea(true)
	_save("snowbell")
	_climber(false)
	_save("wisteria")
	_climber(true)
	_save("jasmine")
	quit()


func _save(which):
	# Clockwise winding on the sunlit face keeps the painted vertex normals
	# consistent on both sides of the double-sided leaves and twig meshes.
	for j in range(0, indices.size(), 3):
		var a = indices[j]
		var b = indices[j + 1]
		var c = indices[j + 2]
		var face = (verts[b] - verts[a]).cross(verts[c] - verts[a])
		if face.dot(normals[a] + normals[b] + normals[c]) > 0.0:
			indices[j + 1] = c
			indices[j + 2] = b
	var mesh = ArrayMesh.new()
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.resource_name = which
	var status = ResourceSaver.save(mesh, "res://art/collection_" + which + ".res", ResourceSaver.FLAG_COMPRESS)
	print(which, "  triangles ", indices.size() / 3, "  saved ", error_string(status))
	verts = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()


func _r(lo, hi):
	return rng.randf_range(lo, hi)


func _axis(a):
	return Vector3(sin(a), 0, cos(a))


func _col(c, k, flex):
	return Color(c.r * k, c.g * k, c.b * k, flex)


func _point(p, n, c):
	verts.push_back(p)
	normals.push_back(n)
	colors.push_back(c)


func _tri(i, j, k):
	indices.push_back(i)
	indices.push_back(j)
	indices.push_back(k)


func _quad(i, j, k, l):
	_tri(i, j, k)
	_tri(i, k, l)


func _tube(a, b, r1, r2, c, sides = 5, weight = 0.0):
	var d = (b - a).normalized()
	var u = d.cross(Vector3.RIGHT if absf(d.x) < 0.93 else Vector3.BACK).normalized()
	var w = d.cross(u)
	var start = verts.size()
	for i in sides:
		var angle = TAU * i / sides
		var n = u * cos(angle) + w * sin(angle)
		var shade = _r(0.78, 1.23)
		_point(a + n * r1, n, _col(c, shade * 0.9, weight))
		_point(b + n * r2, n, _col(c, shade, weight))
		var t = start + i * 2
		var t1 = start + ((i + 1) % sides) * 2
		_quad(t, t + 1, t1 + 1, t1)


func _leaf(base, axis, width, normal, col, bend = 0.85):
	var side = axis.cross(normal).normalized()
	if side.length_squared() < 0.0001:
		return
	var n = normal.normalized()
	var mid = base + axis * 0.467
	var tip = base + axis
	var start = verts.size()
	_point(base, n, _col(col, 0.71, bend))
	_point(mid + side * width, (n + side * 0.238).normalized(), _col(col, 0.97, bend))
	_point(tip, n, _col(col, 1.09, bend))
	_point(mid - side * width, (n - side * 0.211).normalized(), _col(col, 0.94, bend))
	_quad(start, start + 1, start + 2, start + 3)


func _broadleaf_blade(base, axis, width, normal, col):
	# Tight, rounded shoulders and a long pointed tip, curled slightly down.
	# A pigmented midrib helps the crown read in silhouette from underneath.
	var side = axis.cross(normal).normalized()
	if side.length_squared() < 0.0001:
		return
	var n = normal.normalized()
	var shoulder = base + axis * 0.221
	var edge = base + axis * 0.591 + n * width * 0.137
	var i = verts.size()
	_point(base, n, _col(col, 0.73, 0.96))
	_point(shoulder + side * width * 0.811, (n + side * 0.31).normalized(), _col(col, 0.87, 0.96))
	_point(edge + side * width, (n + side * 0.357).normalized(), _col(col, 1.07, 0.96))
	_point(base + axis - n * width * 0.34, n, _col(col, 1.173, 0.96))
	_point(edge - side * width * 0.881, (n - side * 0.237).normalized(), _col(col, 0.913, 0.96))
	_point(shoulder - side * width * 0.842, (n - side * 0.316).normalized(), _col(col, 0.792, 0.96))
	_quad(i, i + 1, i + 2, i + 3)
	_quad(i, i + 3, i + 4, i + 5)


func _petals(p, r, normal, col, petals = 5):
	var n = normal.normalized()
	var u = n.cross(Vector3.RIGHT if absf(n.x) < 0.96 else Vector3.BACK).normalized()
	var w = n.cross(u)
	var start_angle = _r(0, TAU)
	for i in petals:
		var a = start_angle + i * TAU / petals
		var f = (u * cos(a) + w * sin(a))
		var s = n.cross(f)
		var k = verts.size()
		_point(p, n, Color(0.94, 0.702, 0.354, 0.92))
		_point(p + (f * 0.763 + s * 0.52 + n * 0.157) * r, n, col)
		_point(p + (f + n * 0.318) * r, n, col)
		_point(p + (f * 0.763 - s * 0.52 + n * 0.157) * r, n, col)
		_quad(k, k + 1, k + 2, k + 3)


func _cluster(p, radial, species, base_color, scale):
	var mixed = (radial * 0.67 + Y * _r(0.09, 0.89)).normalized()
	var count = 7 if species == 0 else 6
	for j in count:
		var a = TAU * (j + _r(-0.4, 0.4)) / count
		var u = _axis(a)
		var side = u.cross(Y)
		var shoot = (u * _r(0.058, 0.112) + Y * _r(-0.053, 0.101) + radial * 0.024) * scale
		var end = p + shoot
		_tube(p, end, 0.00132, 0.00039, Color("655933"), 3, 0.88)
		var normal = (mixed + u * 0.64 + Y * 0.39).normalized()
		var shade = _r(0.82, 1.204) * clampf(0.31 + p.y * 0.942, 0.58, 1.137)
		for k in 8:
			var t = (k + 1) / 8.0
			var leaf_pos = p.lerp(end, t)
			var facing = 1 if k % 2 else -1
			var stem = (side * facing * _r(0.61, 1.14) + u * _r(0.223, 0.91) + Y * _r(-0.73, 0.79)).normalized()
			var len_leaf = _r(0.024, 0.048) * (1.16 - t * 0.24)
			var leaf_col = _col(base_color.lerp(LIGHT_LEAF, _r(0.05, 0.43)), shade * _r(0.74, 1.18), 0.96)
			var width = len_leaf * _r(0.152, 0.214) if species == 1 else len_leaf * _r(0.231, 0.329)
			_broadleaf_blade(leaf_pos, stem * len_leaf, width, normal + side * (0.237 * facing), leaf_col)
		if species == 2 and rng.randf() < 0.88:
			for k in 3:
				var flower = end + _axis(k * 2.09) * 0.015
				_petals(flower, _r(0.012, 0.021), normal + u * _r(0.42, 1.0), Color("fff8ea").lerp(Color("eab8bb"), rng.randf()), 4)


func _broadleaf(species):
	var bark = BARK if species != 1 else BARK2
	var tr = [0.026, 0.033, 0.021][species]
	var bark_start = Vector3.ZERO
	for i in 6:
		var ray = _axis(i * TAU / 6)
		_tube(ray * tr * _r(1.74, 2.46) - Y * 0.005, Y * 0.078, tr * 0.39, tr * 0.61, bark, 6)
	var lean = _axis(_r(0, TAU))
	for j in 7:
		var p = Y * (0.052 * (j + 1)) + lean * sin(j * 0.72) * 0.008
		_tube(bark_start, p, tr * (1.1 - j * 0.039), tr * (1.0 - j * 0.039), bark, 11)
		bark_start = p - Y * 0.003
	var spread = [1.03, 1.189, 0.958][species]
	var base_color = [Color("416332"), Color("657255"), Color("527541")][species]
	for j in 10:
		var a = j * 2.39996 + _r(-0.171, 0.171)
		var arm = _axis(a)
		var side = arm.cross(Y)
		var t = j / 9.0
		var start = bark_start - Y * _r(0.029, 0.137)
		var reach = _r(0.171, 0.241) * (1.27 - t * 0.844) * spread
		var elbow = start + arm * reach * 0.469 + Y * _r(0.076, 0.193)
		var tip = arm * reach + Y * (0.486 + t * 0.256 + _r(-0.026, 0.029))
		_tube(start, elbow, tr * 0.588, tr * 0.377, bark, 8)
		_tube(elbow, tip, tr * 0.39, tr * 0.193, bark, 7)
		for k in [-1, 0, 1]:
			var branch = arm * _r(0.002, 0.062) + side * k * _r(0.062, 0.113)
			var end = tip + branch + Y * _r(0.037, 0.112)
			_tube(tip, end, 0.0057, 0.00297, bark, 5, 0.14)
			for n in 3:
				var u = _axis(a + n * 2.09)
				var twig = end + u * _r(0.063, 0.099) + Y * _r(-0.082, 0.073)
				_tube(end, twig, 0.0033, 0.0009, bark, 4, 0.438)
				_cluster(twig, (u + arm * 0.29).normalized(), species, base_color, _r(0.82, 1.223))


func _mound(p, size, color, detail = 10):
	var rings = maxi(4, detail / 2)
	var start = verts.size()
	for j in rings + 1:
		var a = PI * j / rings
		for k in detail:
			var u = _axis(TAU * k / detail)
			var n = u * sin(a) + Y * cos(a)
			var shade = _r(0.801, 1.116) * (1.0 + n.y * 0.305)
			var vertex = n * size * (_r(0.856, 1.122) if j > 0 and j < rings else 1.0)
			_point(p + vertex, (n + Y * 0.273).normalized(), _col(color, shade, 0.641))
			if j < rings:
				var first = start + j * detail
				var next = first + (k + 1) % detail
				_quad(first + k, first + k + detail, next + detail, next)


func _thicket():
	var brown = Color("51483c")
	_tube(Vector3.ZERO, Y * 0.558, 0.032, 0.017, brown, 7)
	var leaves = SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 13:
		var a = 2.39996 * k
		var u = _axis(a)
		var t = k / 12.0
		var end = u * _r(0.19, 0.393) * (1.31 - t) + Y * (0.353 + 0.46 * t)
		_tube(Y * (0.168 + t * 0.271), end, 0.017, 0.002, brown, 4)
		for j in 3:
			var d = (_axis(a + j * 2.39996) + Y * _r(-0.517, 0.843)).normalized()
			var center = end + d * _r(0.022, 0.092)
			var right = d.cross(Y).normalized() * _r(0.174, 0.283)
			var up = d.cross(right).normalized() * _r(0.166, 0.237)
			var tint = _r(0.736, 1.019) * (0.88 + t * 0.151)
			for f in [0, 1, 2, 0, 2, 3]:
				var x = 1.0 if f in [1, 2] else -1.0
				var y = 1.0 if f > 1 else -1.0
				leaves.set_normal((d + Y * 0.473 + right * x * 1.87 + up * y * 2.0).normalized())
				leaves.set_color(Color(tint,tint,tint,1.0))
				leaves.set_uv(Vector2(0.5 + x * 0.5, 0.5 + y * 0.5))
				leaves.add_vertex(center + right * x + up * y)
	leaves.index()
	ResourceSaver.save(leaves.commit(), "res://art/collection_copse.res", ResourceSaver.FLAG_COMPRESS)


func _cypress():
	_tube(Vector3.ZERO, Y * 0.886, 0.021, 0.008, BARK, 8)
	for j in 12:
		var t = j / 11.0
		var r = (1.0 - pow(t, 2.2)) * 0.074 + 0.011
		var p = Y * (0.153 + 0.813 * t) + _axis(j * 1.253) * 0.005
		var color = Color("244531").lerp(LEAF, _r(0.08, 0.62))
		_mound(p, Vector3(r, r * 1.982, r), color, 8)
		for k in 28:
			var axis = _axis(k * 2.39996)
			var q = p + axis * r * _r(0.631, 0.976)
			var point = q + axis * r * 0.302 + Y * _r(0.017, 0.039)
			_leaf(q - Y * 0.024, point - q + Y * 0.024, 0.017 * (1.108 - t * 0.654), axis, _col(color, _r(0.829, 1.269), 0.57))


func _hedge():
	var col = Color("41653a")
	var n = 6
	for j in 5:
		var roof = j == 4
		var d = Y if roof else _axis(PI * j / 2.0)
		var along = Vector3.RIGHT if roof else d.cross(Y)
		var across = Vector3.BACK if roof else Y
		var start = verts.size()
		for k in n + 1:
			for f in n + 1:
				var u = k / float(n) - 0.5
				var t = f / float(n) - 0.5
				var q = d * 0.5 + along * u + across * t
				var p = q.clamp(Vector3.ONE * -0.42, Vector3.ONE * 0.42)
				var normal = (q - p).normalized()
				var pos = p + normal * _r(0.057, 0.09) + Y * 0.5
				_point(pos, normal, _col(col, _r(0.81, 1.149) * (0.691 + pos.y * 0.41), 0.186))
				if k < n and f < n:
					var i = start + k * (n + 1) + f
					_quad(i, i + 1, i + n + 2, i + n + 1)
		for k in 52:
			var q = Y * 0.5 + d * 0.48 + along * _r(-0.482, 0.482) + across * _r(-0.486, 0.486)
			var color = _col(col, _r(0.877, 1.329) * (0.712 + q.y * 0.48), 0.52)
			_leaf(q, along * _r(-0.061, 0.073) + across * _r(0.041, 0.093) + d * _r(0.021, 0.066), _r(0.017, 0.038), d + Y * 0.15, color, 0.371)


func _grass():
	for j in 27:
		var a = j * 2.39996
		var direction = _axis(a)
		var side = direction.cross(Y)
		var t = j / 26.0
		var height = _r(0.496, 0.744) * (1.347 - t)
		var spread = _r(0.346, 0.563) * t
		var col = Color("47663b").lerp(Color("b4b562"), _r(0.18, 0.863))
		var start = verts.size()
		for k in 5:
			var f = k / 4.0
			var p = direction * (0.104 * t + spread * f * f) + Y * height * (sin(f * (1.48 + t * 1.079)) + 0.137 * f)
			var width = _r(0.026, 0.043) * (1.01 - f * f)
			var normal = (direction * (1.163 - f) + Y * f).normalized()
			_point(p - side * width, normal, _col(col, 0.58 + f * 0.534, f))
			_point(p + side * width, normal, _col(col, 0.64 + f * 0.643, f))
			var i = start + k * 2
			if k < 4:
				_quad(i, i + 1, i + 3, i + 2)


func _azalea(white):
	var base = Color("ffdfe1") if white else Color("c55775")
	for j in 35:
		var axis = _axis(j * 2.39996)
		var side = axis.cross(Y)
		var t = j / 34.0
		var p = axis * 0.127 * t
		var q = axis * (0.396 * t + 0.092) + Y * _r(0.61, 0.832) * (1.05 - t * 0.572)
		_tube(p, q, 0.009, 0.006, LEAF, 3, 0.347)
		for j_leaf in 6:
			var vec = axis * 0.087 + Y * _r(0.072, 0.117) + side * (0.119 if j_leaf % 2 else -0.118)
			_leaf(p.lerp(q, 0.127 + 0.139 * j_leaf), vec, 0.043, (axis + Y * 0.764).normalized(), LEAF.lerp(Color("224c33"), rng.randf()))
		if rng.randf() > 0.362:
			for k in 3:
				var color = base.lerp(Color("fffdf3") if white else Color("e694ac"), rng.randf())
				_petals(q + _axis(k * 2.094) * 0.034, _r(0.042, 0.069), axis * _r(0.638, 1.186) + Y, color)


func _climber(white):
	# One branch trained along the edge of a pergola. Several pendent racemes
	# emerge from each secondary shoot, growing smaller towards the tip.
	var base = Color("fff9d8") if white else Color("9680c7")
	var stem = Color("637337")
	for j in 6:
		var p = Vector3(_r(-0.063,0.067),0,(j - 2.5) * 0.156)
		var dir = _axis(j * 2.399)
		var q = p + dir * _r(0.193,0.32) - Y * _r(0.029,0.196)
		_tube(p,q,0.014,0.007,stem,4,0.215)
		for k in 8:
			var u = _axis(k*2.399+j)
			var d = u * _r(0.129,0.259) + Y * _r(-0.156,0.126)
			_leaf(p.lerp(q,k/8.0),d,_r(0.038,0.079),Y + u*0.61,LEAF.lerp(LIGHT_LEAF, rng.randf() * 0.628),0.736)
		var reach = _r(0.304,0.637)
		var tip = q - Y * reach + dir * 0.106
		_tube(q,tip,0.007,0.002,stem,3,0.769)
		for k in 13:
			var u = _axis(k*2.399+j)
			var t = (k+0.5)/13.0
			var point = q.lerp(tip,t) + u * 0.073 * (1.233 - t)
			var col = base.lerp(Color("fff7fb"),_r(0.063,0.768))
			_petals(point,0.065*(1.173-0.668*t),u-Y*0.922,col,4)
