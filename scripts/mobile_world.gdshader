shader_type spatial;
render_mode diffuse_burley, cull_back;

// Material leve para o perfil Android: uma única cor por objeto e um leve
// gradiente por normal. Evita o shader de cena pesado que estoura os uniforms
// do fragmento em drivers GLES Compatibility.
uniform vec4 tint : source_color = vec4(0.36, 0.44, 0.34, 1.0);

void fragment() {
    float face_light = 0.78 + 0.22 * clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
    ALBEDO = tint.rgb * face_light;
    ROUGHNESS = 0.92;
}
