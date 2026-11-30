extends RefCounted
## Macerie vere al posto delle scatole: forme generate una volta e riusate.
##   blocco(seme)               pezzo di calcestruzzo frastagliato (scatola deformata dal rumore, facce piatte)
##   lastra(misura, seme)       lastra di solaio spezzata: contorno irregolare sui lati rotti, spessore pieno
##   cumulo(raggio, alto, seme) il nucleo di un mucchio: una cupola bassa e grumosa che affonda nel pavimento
## Chi le usa le fonde in una sola mesh per materiale (`Unione`), così un mucchio è una chiamata di disegno.

static var _blocchi: Array[ArrayMesh] = []


## Uno dei 10 pezzi frastagliati (misura 1×1×1, centrato).
static func blocco(seme: int) -> ArrayMesh:
	if _blocchi.is_empty():
		for k in 10:
			_blocchi.append(_crea_blocco(7100 + k * 37))
	return _blocchi[absi(seme) % _blocchi.size()]


static func _crea_blocco(seme: int) -> ArrayMesh:
	var rumore := FastNoiseLite.new()
	rumore.seed = seme
	rumore.frequency = 2.2
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.subdivide_width = 2
	box.subdivide_height = 1
	box.subdivide_depth = 2
	var arr := box.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	# Spigoli tagliati: ogni vertice spinto verso il centro di una quantità diversa (rumore), più una
	# smussatura casuale di uno o due angoli, così nessun pezzo è un parallelepipedo.
	var taglio := Vector3(rng.randf_range(-1, 1), rng.randf_range(-.3, 1), rng.randf_range(-1, 1)).normalized()
	for i in v.size():
		var p := v[i]
		var n := rumore.get_noise_3dv(p * 1.7)
		p *= 1.0 + n * .38
		var sporgenza := p.normalized().dot(taglio)
		if sporgenza > .55:
			p -= taglio * (sporgenza - .55) * .6
		v[i] = p
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var indici: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in indici:
		st.add_vertex(v[i])
	st.generate_normals()
	return st.commit()


## Lastra spezzata di `misura` (x larghezza, y spessore, z lunghezza): i lati corti sono rotti a zig zag.
static func lastra(misura: Vector3, seme: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var mx := misura.x * .5
	var mz := misura.z * .5
	var contorno := PackedVector2Array()
	# Lato a -z (rotto), lato a +x (dritto), lato a +z (rotto), lato a -x (dritto, con una scheggiatura).
	var punti := 7
	for i in punti:
		var t := float(i) / (punti - 1)
		contorno.append(Vector2(lerpf(-mx, mx, t), -mz + rng.randf_range(0, misura.z * .16)))
	for i in range(1, punti - 1):
		var t := float(i) / (punti - 1)
		contorno.append(Vector2(mx - rng.randf_range(0, .05), lerpf(-mz, mz, t)))
	for i in punti:
		var t := float(i) / (punti - 1)
		contorno.append(Vector2(lerpf(mx, -mx, t), mz - rng.randf_range(0, misura.z * .2)))
	for i in range(1, punti - 1):
		var t := float(i) / (punti - 1)
		contorno.append(Vector2(-mx + rng.randf_range(0, .05 if i != 3 else .25), lerpf(mz, -mz, t)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var h := misura.y * .5
	var tri := Geometry2D.triangulate_polygon(contorno)
	# Facce sopra e sotto (sopra un poco ondulata: la lastra si è incurvata cadendo).
	for k in range(0, tri.size(), 3):
		for faccia in [1.0, -1.0]:
			var ordine := [tri[k], tri[k + 2], tri[k + 1]] if faccia < 0.0 else [tri[k], tri[k + 1], tri[k + 2]]
			for j in ordine:
				var q: Vector2 = contorno[j]
				st.add_vertex(Vector3(q.x, faccia * h + (sin(q.x * 2.3 + q.y * 1.7) * .02 if faccia > 0.0 else 0.0), q.y))
	# Fianchi: i bordi rotti hanno lo spessore che si sbriciola (alto e basso sfalsati).
	for i in contorno.size():
		var a: Vector2 = contorno[i]
		var b: Vector2 = contorno[(i + 1) % contorno.size()]
		var sa := rng.randf_range(-.03, .03)
		var quad := [Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(b.x, -h + sa, b.y), Vector3(a.x, -h + sa, a.y)]
		for j in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(quad[j])
	st.generate_normals()
	return st.commit()


## Cupola bassa e grumosa (raggio, alto), che scende di 15 cm sotto il pavimento ai bordi.
static func cumulo(raggio: float, alto: float, seme: int) -> ArrayMesh:
	var rumore := FastNoiseLite.new()
	rumore.seed = seme
	rumore.frequency = 1.6
	var anelli := 7
	var spicchi := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(i: int, j: int) -> Vector3:
		var r := raggio * float(i) / anelli
		var a := TAU * float(j % spicchi) / spicchi
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var k := float(i) / anelli
		var quota := alto * (1.0 - pow(k, 1.6)) - .15 * k * k
		quota += rumore.get_noise_2d(p.x * 1.3, p.z * 1.3) * alto * .35 * (1.0 - k * .5)
		p.y = quota
		return p
	for i in anelli:
		for j in spicchi:
			var a: Vector3 = punto.call(i, j)
			var b: Vector3 = punto.call(i + 1, j)
			var c: Vector3 = punto.call(i + 1, j + 1)
			var d: Vector3 = punto.call(i, j + 1)
			for p in [a, b, c, a, c, d]:
				st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## Fonde i pezzi [mesh, Transform3D] in una sola ArrayMesh.
static func fondi(pezzi: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pezzi:
		st.append_from(p[0], 0, p[1])
	return st.commit()
