shader_type spatial;

uniform sampler2D base_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D moss_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D base_roughness : hint_default_white, filter_linear_mipmap;
uniform sampler2D moss_roughness : hint_default_white, filter_linear_mipmap;
uniform sampler2D base_ao : hint_default_white, filter_linear_mipmap;
uniform sampler2D moss_ao : hint_default_white, filter_linear_mipmap;
uniform float base_metallic : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    float growing = smoothstep(0.12, 0.93, COLOR.r);
    float damp = COLOR.g;
    ALBEDO = mix(texture(base_color, UV).rgb, texture(moss_color, UV).rgb, growing)
             * mix(1.0, 0.61, damp);
    NORMAL_MAP = mix(texture(base_normal, UV).rgb, texture(moss_normal, UV).rgb, growing);
    ROUGHNESS = clamp(mix(texture(base_roughness, UV).r, texture(moss_roughness, UV).r,
                         growing) - damp * 0.32, 0.08, 1.0);
    AO = mix(texture(base_ao, UV).r, texture(moss_ao, UV).r, growing);
    METALLIC = base_metallic * (1.0 - growing);
}
