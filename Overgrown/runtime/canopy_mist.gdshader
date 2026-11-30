shader_type fog;

uniform float density = 0.0;
uniform vec3 fog_color : source_color = vec3(0.78, 0.85, 0.89);

float cloud_hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud_noise(vec2 p) {
    vec2 f = fract(p);
    vec2 i = floor(p);
    vec2 w = f * f * (3.0 - 2.0 * f);
    return mix(mix(cloud_hash(i), cloud_hash(i + vec2(1, 0)), w.x),
               mix(cloud_hash(i + vec2(0, 1)), cloud_hash(i + vec2(1, 1)), w.x), w.y);
}

void fog() {
    vec2 p = WORLD_POSITION.xz * 0.049 + vec2(TIME * 0.009, 0.0);
    float billow = cloud_noise(p) * 0.72 + cloud_noise(p * 2.7) * 0.28;
    float upper = 38.0 + 18.0 * billow;
    float profile = 1.0 - smoothstep(upper - 24.0, upper + 11.0, WORLD_POSITION.y);
    vec2 edge = smoothstep(vec2(0), vec2(0.11), UVW.xz)
                * (1.0 - smoothstep(vec2(0.89), vec2(1), UVW.xz));
    DENSITY = density * profile * (0.53 + 0.65 * billow) * edge.x * edge.y;
    ALBEDO = fog_color;
    EMISSION = vec3(0.17, 0.23, 0.25) * profile * (0.45 + 0.55 * billow);
}
