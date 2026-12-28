extends RefCounted
## A fitted bookcase. The existing painted jackets are UV atlases, not a flat
## facade. Build just four instanced rows with spines, covers and fore edges.
## Each pair is the left edge and head of the next volume in atlas pixels.
const CUTS = [
	[[0,63],[40,75],[68,74],[95,70],[139,30],[166,29],[193,31],[220,28],
	 [260,18],[293,61],[338,47],[365,26],[405,28],[445,29],[486,16],
	 [519,17],[551,17],[583,18],[617,23],[647,23],[677,40],[707,73],
	 [737,42],[776,33],[815,32],[854,45],[898,72],[931,75],[964,71],[997,65],[1024,0]],
	[[0,60],[22,58],[44,59],[66,60],[96,48],[113,72],[130,70],[147,72],[164,69],
	 [181,34],[219,32],[246,32],[273,32],[300,39],[317,40],[334,40],[351,44],
	 [368,34],[395,34],[422,34],[449,34],[476,32],[509,72],[549,20],[587,23],
	 [625,21],[663,22],[701,21],[739,55],[779,51],[819,52],[859,67],[897,41],
	 [925,47],[969,47],[1014,0]],
	[[0,57],[33,57],[66,59],[99,59],[132,57],[165,73],[192,74],[219,73],[246,75],
	 [273,77],[300,53],[317,53],[334,51],[351,54],[368,43],[408,30],[435,54],
	 [465,42],[510,39],[555,39],[600,39],[645,25],[683,39],[723,39],[763,37],
	 [803,36],[843,48],[873,38],[900,41],[927,40],[954,39],[981,41],[1008,30],[1024,0]],
	[[0,57],[45,24],[62,23],[84,18],[117,19],[150,19],[183,70],[200,26],[217,18],
	 [247,20],[277,19],[307,20],[337,15],[377,17],[417,17],[457,15],[497,38],
	 [537,37],[577,50],[617,53],[657,52],[697,51],[737,47],[767,47],[797,61],
	 [837,61],[877,60],[917,35],[957,38],[997,46],[1024,0]]
]


static func _spine(surface, start, end, height, left, right, top):
	var up = Vector3.UP * height
	var pts = [start, start + up, end + up, end]
	var tangent = end - start
	# The normalized strip is four times wider than it is deep in the cabinet.
	var normal = Vector3(-0.065 * tangent.z, 0, tangent.x).normalized()
	for i in [0, 1, 2, 2, 3, 0]:
		surface.set_normal(normal)
		surface.set_uv(Vector2(left if i < 2 else right, top if i == 1 or i == 2 else 0.994))
		surface.add_vertex(pts[i])


static func _row(b, index):
	var key = "fitted-spines-" + str(index)
	if b.shapes.has(key):
		return key
	var pts = CUTS[index]
	var wrap = SurfaceTool.new()
	wrap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edges = SurfaceTool.new()
	edges.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in pts.size() - 1:
		var l = (pts[j][0] + 0.68) / 1024.0
		var r = (pts[j + 1][0] - 0.68) / 1024.0
		var t = (pts[j][1] + 0.71) / 256.0
		var x = l - 0.5
		var y = 1.0 - t
		var z = 0.846 + 0.127 * y + 0.033 * sin(5 * j + index)
		var width = r - l
		var heel = Vector3(x, 0, 0.032)
		var left = Vector3(x, 0, z - 0.033)
		var ridge = Vector3(x + width * 0.5, 0, z)
		var right = Vector3(x + width, 0, z - 0.033)
		var end = heel + Vector3.RIGHT * width
		var u = (l + r) * 0.5
		_spine(wrap, heel, left, y, l + 0.004, l, t)
		_spine(wrap, left, ridge, y, l, u, t)
		_spine(wrap, ridge, right, y, u, r, t)
		_spine(wrap, right, end, y, r, r - 0.004, t)
		var h = Vector3.UP * y
		b._quad(edges, heel + h, end + h, right + h, left + h, Vector3.UP, Vector3.UP)
		for p in [left, right, ridge]:
			edges.set_normal(Vector3.UP)
			edges.add_vertex(p + h)
	wrap.index()
	edges.index()
	var jacket = StandardMaterial3D.new()
	jacket.albedo_texture = b.texture("res://art/collection_spines_%d.png" % index)
	jacket.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	jacket.roughness = 0.57
	jacket.albedo_color = Color(1.091, 1.081, 1.079)
	b.palette[key] = jacket
	b.shapes[key] = wrap.commit()
	b.shapes[key + "-paper"] = edges.commit()
	return key


static func fit(b, p: Vector3, width: float, height: float, yaw: float = 0.0):
	var g = b.group(p, yaw)
	var columns = maxi(1, roundi(width / 1.336))
	var rows = maxi(1, roundi((height - 0.161) / 0.351))
	var span = (width - 0.044) / columns
	var rise = (height - 0.167) / rows
	g.collider(Vector3(0, height * 0.5, 0), Vector3(width, height, 0.389))
	g.box(Vector3(0, height * 0.5, -0.161), Vector3(width, height, 0.063), "#857968")
	g.box(Vector3(0, 0.043, -0.009), Vector3(width - 0.038, 0.086, 0.337), "bronze")
	g.box(Vector3(0, height - 0.033, 0), Vector3(width, 0.066, 0.399), "ivory", 0, false, 0.015)
	for j in rows + 1:
		var y = 0.089 + j * rise
		g.box(Vector3(0, y, 0.028), Vector3(width - 0.055, 0.034, 0.327), "ivory")
		g.box(Vector3(0, y, 0.192), Vector3(width - 0.063, 0.009, 0.005), "brass")
	for k in columns + 1:
		var x = (k - columns * 0.5) * span
		g.box(Vector3(x, height * 0.5 - 0.001, 0.017), Vector3(0.043, height - 0.023, 0.367), "ivory")
		if k == columns:
			break
		for j in rows:
			var variation = posmod(j + 3 * k + roundi(p.x * 5.3 + p.z * 7.3), 4)
			var key = _row(b, variation)
			var place = Vector3(x + span * 0.5, 0.106 + j * rise, -0.137)
			var basis = Basis.from_scale(Vector3(span - 0.052, rise - 0.038, 0.285))
			g._place(b.shapes[key], b.palette[key], basis, place)
			g._place(b.shapes[key + "-paper"], "#d8cbb3", basis, place)
