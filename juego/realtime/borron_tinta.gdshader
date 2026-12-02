shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled;
// Borrón de tinta de un golpe (D35): una estrella de tinta con gotas, mirando siempre a la cámara.
// Al principio el centro es papel (el destello); luego la tinta lo cubre y se encoge.
uniform float vida = 0.0;  // 0 al golpear, 1 al desaparecer
uniform float semilla = 0.0;
uniform float rayos = 7.0;
uniform vec4 tinta : source_color = vec4(0.165, 0.110, 0.133, 1.0);
uniform vec4 papel : source_color = vec4(0.851, 0.796, 0.690, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float azar(float x) {
	return fract(sin(x * 91.17 + semilla) * 43758.5453);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float a = atan(c.y, c.x);
	float crece = smoothstep(0.0, 0.12, vida);  // salpica de golpe
	float mengua = 1.0 - smoothstep(0.45, 1.0, vida);  // y se seca encogiéndose
	float puntas = pow(abs(sin(a * rayos * 0.5 + semilla)), 10.0);
	float borde = (0.42 + 0.5 * puntas * (0.6 + 0.4 * azar(floor((a + 3.1416) * rayos / 6.2832)))) * crece * mengua;
	bool dentro = r < borde;
	// gotas sueltas más allá de las puntas
	for (int i = 0; i < 5; i++) {
		float ang = azar(float(i)) * 6.2832;
		float dist = (0.6 + 0.3 * azar(float(i) + 7.0)) * crece;
		vec2 g = vec2(cos(ang), sin(ang)) * dist;
		dentro = dentro || length(c - g) < 0.07 * mengua;
	}
	if (!dentro) {
		discard;
	}
	float destello = 1.0 - smoothstep(0.1, 0.35, vida);  // el centro de papel del primer instante
	vec3 color = (r < borde * 0.55 * destello) ? papel.rgb : tinta.rgb;
	ALBEDO = pow(color, vec3(2.2));
}
