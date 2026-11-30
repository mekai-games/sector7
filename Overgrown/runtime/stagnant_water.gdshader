shader_type spatial;

uniform vec3 clear_color : source_color = vec3(.115, .17, .129);
uniform vec3 silt_color : source_color = vec3(.31, .26, .139);
varying vec3 world_pos;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 p = world_pos.xz;
    float track = sin(p.x * 5.1 + p.y * 2.3 + sin(p.y * 4.2) - TIME * 1.25);
    float ripple = sin(p.x * 10.5 - p.y * 6.2 + TIME * 1.17);
    float sediment = sin(p.x * .91 + sin(p.y * .72)) * sin(p.y * 1.59)
        + .28 * sin(p.x * 4.53 + p.y * 1.83);
    float grit = smoothstep(.11,.84,sediment + .24);
    ALBEDO = mix(clear_color, silt_color, grit);
    NORMAL_MAP = vec3(.5 + .008 * ripple, .5 + .011 * track, 1.0);
    ROUGHNESS = mix(.105,.27,grit);
    SPECULAR = .40;
}
