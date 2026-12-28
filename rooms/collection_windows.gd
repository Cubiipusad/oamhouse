extends RefCounted
## Finish a true opening in the shell. Each pane is a single two-sided sheet.
## The shell creates the matching collision plane at the glazing centreline.

static func fit(b, cuts):
	for cut in cuts:
		var axis: float = cut[1]
		var centre: float = cut[2]
		var width: float = cut[3]
		var height: float = cut[4]
		var position = Vector3(axis, centre, -b.d * 0.5)
		var yaw = 0.0
		if cut[0] != "rear":
			var side = 1.0 if cut[0] == "right" else -1.0
			position = Vector3(side * b.w * 0.5, centre, axis)
			yaw = -side * PI * 0.5
		var group = b.group(position, yaw)
		group.quad(Vector3(0, 0, -0.105), width, height, "glass")
		var bays = maxi(2, roundi(width / 1.683))
		# Flush jambs, chamfered reveal, deep sill and narrow transom.
		for side in [-1.0, 1.0]:
			var edge = side * (width * 0.5 - 0.029)
			group.box(Vector3(edge, 0, -0.088), Vector3(0.062, height, 0.253), "chrome")
			group.box(Vector3(edge, 0, 0.043), Vector3(0.114, height + 0.063, 0.032), "ivory", 0, false, 0.007)
			group.box(Vector3(edge - side * 0.048, 0, 0.061), Vector3(0.013, height, 0.009), "bronze")
			group.box(Vector3(0, side * (height * 0.5 - 0.034), -0.083), Vector3(width - 0.118, 0.071, 0.247), "chrome")
		for j in range(1, bays):
			var x = (float(j) / bays - 0.5) * (width - 0.113)
			group.box(Vector3(x, 0, -0.096), Vector3(0.052, height - 0.125, 0.131), "chrome")
			group.box(Vector3(x, 0, -0.029), Vector3(0.031, height - 0.128, 0.008), "ivory")
		group.box(Vector3(0, -height * 0.5 - 0.004, 0.057), Vector3(width + 0.223, 0.072, 0.267), "ivory", 0, false, 0.015)
		group.box(Vector3(0, -height * 0.5 - 0.047, 0.078), Vector3(width + 0.146, 0.017, 0.105), "bronze")
		group.box(Vector3(0, height * 0.5 + 0.012, 0.083), Vector3(width + 0.151, 0.131, 0.177), "ivory", 0, false, 0.012)
		for j in 4:
			group.block(Vector3(0, height * 0.5 - 0.075 - j * 0.039, 0.086), Vector3(width - 0.195, 0.009, 0.083), "ivory", Vector3(0.311, 0, 0))
