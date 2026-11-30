extends Node
## Luci del deposito, con la stessa idea della torre (Fase 1): pozze di luce e zone buie, ombre vere,
## poche sorgenti forti invece di tante deboli.
##
## PRIMA  le 05:58 del giorno del trasferimento: il capannone è in servizio, le plafoniere della sala
##        sono accese (luce fredda, ombre) e uffici e locali tecnici hanno le loro lampade.
## DOPO   anni dopo: una plafoniera della sala su quattro è ancora viva, fioca e calda, e alcune
##        sfarfallano; la luce vera entra dai crolli del tetto. Restano le luci d'emergenza rosse sopra
##        le uscite. Senza torcia si vede poco.
## Le plafoniere le crea ambiente_deposito.fixture() (meta "plafoniera", "energia", "sala",
## "viva_dopo"); qui si regolano e si accendono e spengono al cambio d'epoca.

## Plafoniere comuni alle due epoche: [luce, energia del Prima, energia del Dopo (0 = morta)].
var _comuni: Array = []
## Luci che sfarfallano nel Dopo: [luce, energia, fase, ritmo].
var _sfarfallio: Array = []
var _epoca := 1
var _t := 0.0
var L: Node3D


func _init(livello: Node3D) -> void:
	L = livello
	name = "LuciDeposito"


func allestisci() -> void:
	L.add_child(self)
	var caso := RandomNumberGenerator.new()
	caso.seed = 2207
	for n in L.get_children():
		var luce := n as Light3D
		if luce == null or not luce.has_meta("plafoniera"):
			continue
		var ep: int = luce.get_meta("plafoniera")
		var base: float = luce.get_meta("energia")
		var sala: bool = luce.get_meta("sala")
		var viva: bool = luce.get_meta("viva_dopo")
		if luce is OmniLight3D:
			(luce as OmniLight3D).omni_attenuation = 1.15
			# Ombre a cubo: quelle a due emisferi disegnano onde sui soffitti e sulle lamiere.
			(luce as OmniLight3D).omni_shadow_mode = OmniLight3D.SHADOW_CUBE
		luce.shadow_enabled = true
		luce.shadow_bias = .06
		luce.shadow_normal_bias = 1.5
		luce.distance_fade_enabled = true
		luce.distance_fade_begin = 26.0 if sala else 16.0
		luce.distance_fade_shadow = 18.0 if sala else 11.0
		luce.distance_fade_length = 6.0
		var prima := base * (3.4 if sala else 1.9)
		var dopo := base * (.75 if sala else .9) if viva else 0.0
		if ep == L.PRIMA:
			luce.light_energy = prima
		elif ep == L.DOPO:
			luce.light_energy = dopo
			luce.light_color = luce.light_color.lerp(Color("#ffc995"), .5)
			if viva and caso.randf() < .4:
				_sfarfallio.append([luce, dopo, caso.randf() * 10.0, caso.randf_range(.7, 1.6)])
		else:
			_comuni.append([luce, prima, dopo, luce.light_color])
			if viva and caso.randf() < .35:
				_sfarfallio.append([luce, dopo, caso.randf() * 10.0, caso.randf_range(.7, 1.6)])
	_emergenze()
	imposta_epoca(L.epoca_iniziale)


## Luci rosse d'emergenza sopra le uscite e i passaggi, nel Dopo (a batteria, come nella torre).
func _emergenze() -> void:
	for p: Vector3 in [Vector3(0, 2.75, -49.9), Vector3(33.0, 2.62, -6.95), Vector3(-8.55, 2.3, -6.95),
			Vector3(18.4, 3.0, -32.05), Vector3(0, 3.45, 4.7), Vector3(-12.9, 2.5, -20.7)]:
		var rossa := OmniLight3D.new()
		rossa.position = p
		rossa.light_color = Color("#ff3a24")
		rossa.light_energy = .9
		rossa.omni_range = 4.2
		rossa.omni_attenuation = 1.6
		rossa.layers = L._bit(L.DOPO)
		rossa.light_cull_mask = L.L_COMUNE | L._bit(L.DOPO)
		rossa.light_volumetric_fog_energy = 1.5
		L.add_child(rossa)
		var spia := MeshInstance3D.new()
		var scatola := BoxMesh.new()
		scatola.size = Vector3(.22, .1, .06)
		spia.mesh = scatola
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#5a0d08")
		m.emission_enabled = true
		m.emission = Color("#ff2a18")
		m.emission_energy_multiplier = 2.6
		spia.material_override = m
		spia.position = p + Vector3(0, .12, 0)
		spia.layers = L._bit(L.DOPO)
		spia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		L.add_child(spia)
		_sfarfallio.append([rossa, .9, randf() * 10.0, .35])


func imposta_epoca(e: int) -> void:
	_epoca = e
	for c: Array in _comuni:
		var luce: Light3D = c[0]
		var energia: float = c[1] if e == L.PRIMA else c[2]
		luce.visible = energia > 0.0
		luce.light_energy = energia
		luce.light_color = c[3] if e == L.PRIMA else (c[3] as Color).lerp(Color("#ffc995"), .5)


## Sfarfallio delle lampade rimaste nel Dopo: quasi sempre accese, ogni tanto un buco o un tremolio.
func _process(dt: float) -> void:
	if _epoca != L.DOPO:
		return
	_t += dt
	for s: Array in _sfarfallio:
		var luce: Light3D = s[0]
		if not luce.visible:
			continue
		var fase: float = _t * s[3] + s[2]
		var onda := sin(fase * 1.7) * sin(fase * 4.3 + 1.1)
		var buco := 0.0 if fmod(fase, 7.3) < 6.9 else 1.0
		var tremolio := .12 * sin(_t * 47.0 + s[2]) if onda > .6 else 0.0
		luce.light_energy = maxf(0.0, s[1] * (1.0 - buco * .92 - tremolio))
