shader_type spatial;
// Pelle della creatura che si rovina con i colpi (Game/Fase1/mostri/ferite.gd).
// Stessi canali del materiale glTF di partenza (albedo, normale, rugosità in G, metallo in B).
// `ferite` 0..1 (per istanza): chiazze di sangue lucido e poi di carne viva a vista, in UV, che si
// allargano man mano che la vita scende. Le ferite vere dei colpi sono decalcomanie sulle ossa.
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D mr_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
instance uniform float ferite = 0.0;
instance uniform float seme = 0.0;

void fragment() {
	vec4 a = texture(albedo_tex, UV);
	vec4 mr = texture(mr_tex, UV);
	float n1 = texture(rumore, UV * 2.3 + vec2(seme, seme * .37)).r;
	float n2 = texture(rumore, UV * 7.1 + vec2(seme * 1.7, -seme)).r;
	float n = n1 * .72 + n2 * .28;
	// Al massimo metà del corpo insanguinata e un quinto a carne viva: resta leggibile la pelle.
	float soglia = 1.0 - ferite * .5;
	float sangue = smoothstep(soglia, soglia + .06, n);
	float carne = smoothstep(soglia + .2, soglia + .26, n) * step(.45, ferite);
	// Sangue scuro (quasi nero dove è spesso) e carne rosso cupo: niente arancione sotto le luci.
	vec3 secco = mix(vec3(.03, .003, .002), vec3(.012, .001, .0008), n2);
	vec3 vivo = mix(vec3(.065, .006, .004), vec3(.025, .002, .0015), n2);
	// Anche la texture di partenza: il rosso vivo dipinto (gengive, ferite) diventa sangue scuro, la carne
	// rosa e chiara (i muscoli a vista) rosso cupo e bagnata. Denti e artigli (avorio, poco saturi) restano.
	vec3 c0 = a.rgb;
	float mx = max(c0.r, max(c0.g, c0.b));
	float sat = (mx - min(c0.r, min(c0.g, c0.b))) / max(mx, .001);
	float rosso = smoothstep(.1, .26, c0.r - c0.g) * step(c0.b, c0.g + .05);
	float rosa = step(c0.b, c0.r) * step(c0.g, c0.r) * smoothstep(.28, .42, mx) * smoothstep(.12, .24, sat) * (1.0 - rosso);
	vec3 base = mix(c0, vec3(.045, .004, .003) * (.7 + .6 * n2), rosso * .92);
	base = mix(base, mix(vec3(.085, .008, .006), vec3(.028, .002, .0015), n2), rosa * .88);
	float umido = max(rosso, rosa);
	// Pelle più scura e fredda, non rosa chiaro sotto la torcia; denti e artigli (avorio) restano chiari.
	float avorio = (1.0 - smoothstep(.08, .16, sat)) * smoothstep(.5, .7, mx);
	base = mix(base * vec3(.5, .5, .5) * mix(vec3(1.0), vec3(.85, .95, .95), 1.0 - umido), base, max(avorio, umido));
	vec3 c = mix(base, secco, sangue * .92);
	ALBEDO = mix(c, vivo, carne);
	// Pelle opaca (con la torcia sulla camera una pelle lucida tornava indietro bianca, pallida e rosata);
	// lucido resta il sangue.
	float pelle = max(mr.g, .62);
	ROUGHNESS = mix(mix(pelle, .24, umido * .8), .2, sangue * (1.0 - carne * .5));
	// Pelle, non cromo: il metallo della texture faceva specchiare la pelle scura nelle luci calde e la
	// creatura sembrava rosa chiaro.
	METALLIC = mr.b * .25 * (1.0 - sangue);
	SPECULAR = .45 + sangue * .1;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 + carne * 1.6;
}
