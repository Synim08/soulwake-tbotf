shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, blend_mix;
// Contorno de tinta de toda la maqueta (D35): una línea oscura allí donde la profundidad salta
// (la silueta de cada pieza, figura, roca o el canto de la base). Se calcula en pantalla, así que
// tiene el mismo grosor de cerca y de lejos y no la borran los mipmaps de las texturas.
uniform sampler2D profundidad : hint_depth_texture, filter_nearest;
uniform vec4 tinta : source_color = vec4(0.10, 0.06, 0.09, 1.0);  // sepia hacia ciruela
uniform float grosor = 2.5;  // píxeles de pantalla
uniform float umbral = 0.012;  // salto de profundidad relativo que cuenta como borde
uniform float intensidad = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);  // un cuadro que cubre la pantalla
}

float distancia(vec2 uv, mat4 inversa) {
	vec4 v = inversa * vec4(uv * 2.0 - 1.0, texture(profundidad, uv).r, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 paso = grosor / VIEWPORT_SIZE;
	float centro = distancia(SCREEN_UV, INV_PROJECTION_MATRIX);
	float salto = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 dir = vec2(float(i == 0) - float(i == 1), float(i == 2) - float(i == 3));
		float otro = distancia(SCREEN_UV + dir * paso, INV_PROJECTION_MATRIX);
		salto = max(salto, (otro - centro) / centro);  // solo el lado más cercano lleva la línea
	}
	float linea = smoothstep(umbral, umbral * 2.0, salto) * intensidad;
	// solo la línea, encima de todo: copiar la pantalla borraba lo transparente (agua, partículas)
	ALBEDO = tinta.rgb;
	ALPHA = linea;
}
