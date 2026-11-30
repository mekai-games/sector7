extends "res://Game/Metro/vissuto_metro.gd"
## Il Service Annex nel Dopo, macabro e al buio come Halden Cross (vissuto_metro.gd, di cui usa gli strumenti):
##   - un nido con le uova in fondo alla banchina (dove gira la seconda Eco) e uno nell'angolo dell'atrio
##     laterale; carne sui muri della banchina, fili dalla volta, il resto segnato;
##   - i corpi: chi era del convoglio NT-065 accanto al suo bagaglio, la scorta T.O. all'atrio e al piede della
##     scala, uno portato al nido; scie, mani sui muri, la scritta dei tentativi;
##   - bottiglie e mattoni per le Eco, materiali del banco.
## Coordinate da Produzione/Metro/DIRETTIVE_SCENARIO.md (A1 banchina x −8,8..2,6 z 0..−54, A2 atrio x −22..−8,5
## z −14..−38, A3 scala x −18,4..−14,4 z −38..−56, posto di blocco in cima a y 8).


func costruisci() -> void:
	for area: Node in L.find_children("*", "Area3D", false, false):
		_aree.append((area as Node3D).global_position)
	_infestazione()
	_corpi_e_sangue()
	_scritte()
	_lanciabili_e_materiali()


func _infestazione() -> void:
	var o: Vector3 = L.to_global(Vector3.ZERO)
	var inf := INFEZIONE.new(L, L, DOPO, 5113)
	infezione = inf
	var pulito: Array = [[L.to_global(L.get_node("Ingresso").position), 3.0]]
	for ep in [PRIMA, DOPO]:
		for nome: String in L.st.nomi("R_", ep):
			pulito.append([L.to_global(L.st.punto(nome, ep)), .9])
	# 1. Il nido in fondo alla banchina, dove finisce la ronda della seconda Eco.
	var nido: Vector3 = L.to_global(Vector3(-6.6, 0, -51.4))
	pulito.append([nido, 1.5])
	inf.nido(nido, .9, 7, [], inf.soffitto(nido + Vector3(0, .5, 0)))
	_uova(inf, Vector3(-7.6, 0, -47.6), 4, .55)
	inf.tana(L.to_global(Vector3(-5.6, 0, -45.5)), Vector3.UP, 1.7)
	for zf in [-30.0, -38.0, -44.0, -50.0]:
		var sopra: Vector3 = L.to_global(Vector3(-5.5, 2.0, zf))
		var y_volta: float = inf.soffitto(sopra)
		if y_volta != INF:
			inf.filamenti(sopra, y_volta, 5, 1.4)
	var muro_n := _muro(Vector3(-6.0, 1.3, -46.0), Vector3.LEFT)
	if not muro_n.is_empty():
		_carne_sul_muro(inf, L.to_local(muro_n[0]), muro_n[1], 7.0, 3)
	inf.diffondi(AABB(o + Vector3(-8.8, -.2, -54.0), Vector3(8.0, 5.0, 24.0)), .14, pulito)
	inf.diffondi(AABB(o + Vector3(-8.8, -.2, -30.0), Vector3(8.0, 5.0, 30.0)), .05, pulito, false)
	# 2. L'atrio laterale: un nido nell'angolo nord-ovest, carne sul muro ovest.
	_uova(inf, Vector3(-20.6, 0, -15.8), 5, .6)
	inf.tana(L.to_global(Vector3(-19.8, 0, -17.2)), Vector3.UP, 1.3)
	var muro_o := _muro(Vector3(-19.0, 1.3, -20.0), Vector3.LEFT)
	if not muro_o.is_empty():
		_carne_sul_muro(inf, L.to_local(muro_o[0]), muro_o[1], 5.0, 2)
	inf.diffondi(AABB(o + Vector3(-22.0, -.2, -38.3), Vector3(13.8, 4.0, 24.3)), .07, pulito, false)
	# 3. Il piede della scala e il posto di blocco: segnati.
	inf.diffondi(AABB(o + Vector3(-21.0, -.2, -46.0), Vector3(10.0, 4.5, 8.0)), .05, pulito, false)
	inf.diffondi(AABB(o + Vector3(-21.0, 7.8, -64.0), Vector3(10.0, 3.5, 8.2)), .04, pulito, false)
	print("INFEZIONE annex: %d pezzi, %d uova" % [inf.pezzi, inf.uova.size()])


func _corpi_e_sangue() -> void:
	var cadaveri := CADAVERI.new(null, null)
	cadaveri.rng.seed = 6071
	var decalca := func(tipo: String, centro: Vector3, normale: Vector3, lato: float, alto: float, giro: float, forza: float) -> void:
		decal(tipo, centro, normale, lato, alto, giro, forza)
	for c: Array in [
		# Accanto al bagaglio di NT-065: chi lo doveva sorvegliare.
		["Military_Male_01", Vector3(-6.2, 0, -23.6), Vector3(0, 0, 1), "supino", {"brandelli": 4}],
		# Portato al nido in fondo alla banchina: senza un braccio.
		["Male_Adult_17", Vector3(-7.4, 0, -49.6), Vector3(1, 0, .2), "fianco",
				{"senza": ["Bip01 L Forearm"], "brandelli": 7}],
		# L'atrio laterale, davanti al banco della reception: la scorta.
		["Military_Male_03", Vector3(-15.4, 0, -28.6), Vector3(-1, 0, .3), "prono", {"trascinato": 2.5}],
		# Al piede della scala: scappava verso l'uscita.
		["Female_Adult_04", Vector3(-15.9, 0, -37.2), Vector3(0, 0, -1), "prono", {"trascinato": 3.0}],
		# In cima, al posto di blocco: seduto contro il muro, la gola aperta.
		["Military_Male_04", Vector3(-12.6, 8.0, -61.8), Vector3(-.3, 0, -1), "prono",
				{"ferite": [["Bip01 Neck", .14, 1.0], ["Bip01 Spine2", .18, .8]], "brandelli": 3}],
	]:
		var t := _terra(c[1])
		if t.is_empty() or _vicino_a_un_uso(t[0], 1.0):
			continue
		var corpo: Node3D = cadaveri.corpo_in(L, (t[0] as Vector3).y, c[0], t[0], c[2], c[3], c[4], decalca)
		L._strato(corpo, DOPO)
	# Dal bagaglio al nido: la scia di chi è stato trascinato lungo la banchina.
	_scia(Vector3(-6.0, 0, -27.0), Vector3(-6.8, 0, -48.0))
	for i in 8:
		_macchia("sangue" if i % 3 == 0 else "sangue_schizzo",
				Vector3(rng.randf_range(-8.0, -4.5), 0, rng.randf_range(-53.0, -45.0)), rng.randf_range(1.0, 2.2))
	_macchia("sangue", Vector3(-15.6, 0, -27.8), 1.6)
	_macchia("sangue_schizzo", Vector3(-16.0, 0, -42.0), 1.3)
	# Mani sui muri della banchina e dell'atrio: chi cercava l'uscita al buio.
	for m: Array in [[Vector3(-6.0, 1.3, -36.0), Vector3.LEFT], [Vector3(-6.0, 1.1, -36.5), Vector3.LEFT],
			[Vector3(-12.0, 1.3, -33.0), Vector3.LEFT], [Vector3(-17.0, 1.25, -37.0), Vector3.BACK]]:
		var w := _muro(m[0], m[1])
		if not w.is_empty():
			decal("impronta", w[0], w[1], .42, .42, rng.randf_range(-20, 20), .9)


func _scritte() -> void:
	var w := _muro(Vector3(-6.0, 1.9, -31.0), Vector3.LEFT)
	if not w.is_empty():
		decal("scritta_sentono", w[0], w[1], 2.2, 2.2, 0.0, .95)
	var w2 := _muro(Vector3(-15.0, 1.7, -20.0), Vector3.FORWARD)
	if not w2.is_empty():
		decal("scritta_aiuto", w2[0], w2[1], 2.0, 2.0, 0.0, .9)


func _lanciabili_e_materiali() -> void:
	var lanciabili: Node = L.lanciabili
	if lanciabili:
		for voce in [["bottiglia", Vector3(-6.8, 0, -14.0)], ["mattone", Vector3(-7.0, 0, -32.0)],
				["bottiglia", Vector3(-16.0, 0, -32.0)], ["mattone", Vector3(-12.0, 0, -18.0)],
				["mattone", Vector3(-15.6, 0, -43.5)]]:
			lanciabili.semina(voce[0], L.to_global(voce[1]), 1.2, null, DOPO)
		lanciabili.posa_tutti()
	for voce in [["ax_alcol_1", "alcol", Vector3(-19.5, 0, -30.0), DOPO],
			["ax_straccio_1", "straccio", Vector3(-7.4, 0, -20.0), DOPO],
			["ax_nastro_1", "nastro", Vector3(-12.5, 0, -36.0), PRIMA]]:
		L.semina_materiale(voce[0], voce[1], L.to_global(voce[2]), 1.2, voce[3])
