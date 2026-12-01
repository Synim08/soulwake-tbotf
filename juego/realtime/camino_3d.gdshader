shader_type spatial;
render_mode cull_disabled;
// Suelo 3D de todas las salas (D35): del dibujo 2D de la sala solo se conservan los caminos de tierra,
// recoloreados con la paleta de día del diorama. Hierba, sombras y rocas pintadas se descartan, así
// que cada sala usa la misma hierba 3D debajo, venga del generador que venga.
uniform sampler2D suelo_2d : filter_nearest;
uniform vec3 tierra_oscura : source_color = vec3(0.55, 0.42, 0.28);
uniform vec3 tierra_clara : source_color = vec3(0.78, 0.64, 0.44);

void fragment() {
	vec4 c = texture(suelo_2d, UV);
	// Los caminos 2D son marrones (rojo > verde > azul); la hierba es verde y la roca, gris.
	bool tierra = c.a > 0.5 && c.r > c.g + 0.015 && c.g > c.b + 0.04;
	if (!tierra) {
		discard;
	}
	float luz = clamp((dot(c.rgb, vec3(0.3, 0.59, 0.11)) - 0.33) * 5.0, 0.0, 1.0);
	ALBEDO = mix(tierra_oscura, tierra_clara, luz);
	ROUGHNESS = 1.0;
}
