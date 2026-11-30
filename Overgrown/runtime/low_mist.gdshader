shader_type fog;

uniform float density = 0.045;
uniform vec3 fog_color : source_color = vec3(0.46, 0.55, 0.52);

void fog() {
    vec3 edge = smoothstep(vec3(0.0), vec3(0.19, 0.43, 0.16), UVW)
        * (1.0 - smoothstep(vec3(0.81, 0.35, 0.84), vec3(1.0), UVW));
    float wave = sin(WORLD_POSITION.x * 0.16 + WORLD_POSITION.z * 0.11 + TIME * 0.27);
    DENSITY = density * edge.x * edge.y * edge.z * (0.70 + 0.30 * wave);
    ALBEDO = fog_color;
}
