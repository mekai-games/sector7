shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D leaf_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_roughness : hint_default_white, filter_linear_mipmap;
uniform sampler2D leaf_ao : hint_default_white, filter_linear_mipmap;
uniform float wind_amplitude = 0.19;
uniform vec3 tint : source_color = vec3(0.85, 0.94, 0.75);

void vertex() {
    vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float response = UV2.x;
    float sway = sin(TIME * 1.7 + dot(world.xz, vec2(0.47, 0.32)));
    float gust = sin(TIME * 0.69 + world.x * 0.18 + world.y * 0.23);
    VERTEX += vec3(sway + 0.6 * gust, 0.18 * sway, 0.55 * gust)
             * response * wind_amplitude;
}

void fragment() {
    vec4 leaf = texture(leaf_albedo, UV);
    ALBEDO = leaf.rgb * tint;
    ALPHA = leaf.a;
    ALPHA_SCISSOR_THRESHOLD = 0.46;
    NORMAL_MAP = texture(leaf_normal, UV).rgb;
    NORMAL_MAP_DEPTH = 0.48;
    ROUGHNESS = texture(leaf_roughness, UV).r;
    AO = texture(leaf_ao, UV).r;
    BACKLIGHT = leaf.rgb * 0.26;
}
