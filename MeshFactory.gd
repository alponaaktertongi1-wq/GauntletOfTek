class_name MeshFactory
extends RefCounted
## Procedural organic mesh generation (smooth lofted shapes) used to build
## characters without any external art files. Mesh data is generated once and
## cached, so it is cheap on mobile.

## Loft an elliptical tube along local -Y (top at y=0, bottom at y=-length).
## profile: Array of Vector3(t, rx, rz) where t in [0,1] (0 = top, 1 = bottom),
## rx / rz are the ellipse radii at that point. Both ends are capped.
static func loft(profile: Array, length: float, sides: int = 12, offset: Vector3 = Vector3.ZERO, xz_scale: Vector2 = Vector2.ONE) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rings := profile.size()
	for r in rings:
		var p: Vector3 = profile[r]
		var y := -p.x * length
		# approximate slope for smooth normals
		var dr := 0.0
		if r < rings - 1:
			var q: Vector3 = profile[r + 1]
			dr = ((q.y + q.z) - (p.y + p.z)) * 0.5 / maxf(0.0001, (q.x - p.x) * length)
		elif r > 0:
			var q2: Vector3 = profile[r - 1]
			dr = ((p.y + p.z) - (q2.y + q2.z)) * 0.5 / maxf(0.0001, (p.x - q2.x) * length)
		for s in sides + 1:
			var a := TAU * float(s) / float(sides)
			var ca := cos(a)
			var sa := sin(a)
			verts.append(Vector3(ca * p.y * xz_scale.x, y, sa * p.z * xz_scale.y) + offset)
			norms.append(Vector3(ca / xz_scale.x, -dr, sa / xz_scale.y).normalized())
			uvs.append(Vector2(float(s) / sides, p.x))
	for r in rings - 1:
		for s in sides:
			var i0 := r * (sides + 1) + s
			var i1 := i0 + 1
			var i2 := i0 + sides + 1
			var i3 := i2 + 1
			idx.append_array([i0, i1, i2, i1, i3, i2])
	# caps
	for cap in 2:
		var ring := 0 if cap == 0 else rings - 1
		var p2: Vector3 = profile[ring]
		var cy := -p2.x * length
		var center := verts.size()
		verts.append(Vector3(0, cy, 0) + offset)
		norms.append(Vector3(0, 1 if cap == 0 else -1, 0))
		uvs.append(Vector2(0.5, p2.x))
		var base := ring * (sides + 1)
		for s in sides:
			if cap == 0:
				idx.append_array([center, base + s + 1, base + s])
			else:
				idx.append_array([center, base + s, base + s + 1])
	return _build(verts, norms, uvs, idx)

## Smooth ellipsoid (head, hands, shoes, hair cap).
static func ellipsoid(rx: float, ry: float, rz: float, rings: int = 10, sides: int = 14, offset: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for r in rings + 1:
		var v := float(r) / rings
		var phi := PI * v
		for s in sides + 1:
			var u := float(s) / sides
			var th := TAU * u
			var x := sin(phi) * cos(th)
			var y := cos(phi)
			var z := sin(phi) * sin(th)
			verts.append(Vector3(x * rx, y * ry, z * rz) + offset)
			norms.append(Vector3(x / rx, y / ry, z / rz).normalized())
			uvs.append(Vector2(u, v))
	for r in rings:
		for s in sides:
			var i0 := r * (sides + 1) + s
			var i1 := i0 + 1
			var i2 := i0 + sides + 1
			var i3 := i2 + 1
			idx.append_array([i0, i1, i2, i1, i3, i2])
	return _build(verts, norms, uvs, idx)

## Rounded slab (shoes soles, number patch, belt). Superellipse extrusion.
static func rounded_slab(w: float, h: float, d: float, sides: int = 16, offset: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var prof := [Vector3(0.0, 0.8, 0.8), Vector3(0.1, 1.0, 1.0), Vector3(0.9, 1.0, 1.0), Vector3(1.0, 0.8, 0.8)]
	return loft(prof, h, sides, offset, Vector2(w * 0.5, d * 0.5))

static func _build(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
