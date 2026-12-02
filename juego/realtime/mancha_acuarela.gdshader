shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Mancha de acuarela sobre el suelo de la maqueta (D35): se abre desde el centro con un borde
// irregular, más oscuro donde el pigmento se acumula, y un filo fino de tinta.
uniform float progreso = 1.0;  // 0 nada, 1 mancha completa
uniform float semilla = 0.0;
uniform vec4 aguada : source_color = vec4(0.33, 0.81, 0.75, 1.0);  // Vórtice
uniform vec4 pigmento : source_color = vec4(0.62, 0.22, 0.48, 1.0);  // magenta ciruela, en el borde
uniform vec4 tinta : source_color = vec4(0.165, 0.110, 0.133, 1.0);

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float a = atan(c.y, c.x);
	float borde = progreso * 0.92 * (1.0 + 0.10 * sin(a * 5.0 + semilla) + 0.06 * sin(a * 11.0 + semilla * 2.3) + 0.04 * sin(a * 19.0 - semilla));
	if (r > borde) {
		discard;
	}
	float hacia_borde = smoothstep(borde * 0.45, borde, r);
	vec3 color = mix(aguada.rgb, pigmento.rgb, hacia_borde * 0.85);
	float alfa = mix(0.22, 0.62, hacia_borde * hacia_borde);
	if (r > borde - 0.06) {
		color = tinta.rgb;  // el filo de tinta
		alfa = 0.9;
	}
	ALBEDO = color;
	ALPHA = alfa;
	ROUGHNESS = 1.0;
}
