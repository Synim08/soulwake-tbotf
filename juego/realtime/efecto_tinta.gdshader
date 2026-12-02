shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled;
// Efectos de elemento en tinta (D35), mirando siempre a la cámara: color con contorno de ciruela.
// forma 0: corona de gotas de agua que salta y cae. forma 2: cristales de hielo que brotan del suelo.
uniform int forma = 0;
uniform float vida = 0.0;  // 0 al empezar, 1 al terminar (los cristales se quedan en 1 mientras dura el hielo)
uniform float semilla = 0.0;
uniform vec4 color : source_color = vec4(0.569, 0.847, 0.98, 1.0);
uniform vec4 ciruela : source_color = vec4(0.157, 0.094, 0.125, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float azar(float x) {
	return fract(sin(x * 91.17 + semilla) * 43758.5453);
}

// 0 fuera, 1 contorno, 2 color
int corona(vec2 c) {
	int dentro = 0;
	for (int i = 0; i < 9; i++) {
		float ang = mix(0.4, 2.74, (float(i) + 0.5) / 9.0) + (azar(float(i)) - 0.5) * 0.2;
		float rapidez = 1.3 + 0.6 * azar(float(i) + 4.0);
		vec2 en = vec2(0.0, -0.55) + vec2(cos(ang) * 0.75, sin(ang)) * rapidez * vida - vec2(0.0, 2.6 * vida * vida);
		float r = (0.075 + 0.035 * azar(float(i) + 9.0)) * (1.0 - 0.55 * vida) * smoothstep(0.0, 0.06, vida);
		float d = length(c - en);
		if (d < r * 0.62) {
			return 2;
		}
		if (d < r) {
			dentro = 1;
		}
	}
	return dentro;
}

int cristales(vec2 c) {
	float crece = smoothstep(0.0, 1.0, vida);
	int dentro = 0;
	for (int i = 0; i < 5; i++) {
		float x = -0.6 + 0.3 * float(i) + (azar(float(i)) - 0.5) * 0.12;
		float alto = (0.75 + 0.6 * azar(float(i) + 5.0)) * crece * (1.0 - 0.35 * abs(x));
		float ancho = 0.12 + 0.05 * azar(float(i) + 9.0);
		float y = c.y + 0.85;
		float px = c.x - x - x * 0.45 * y;  // las de los lados se abren hacia fuera
		if (y > 0.0 && y < alto && abs(px) < ancho * (1.0 - y / alto)) {
			return 2;
		}
		float fuera = alto + 0.09;
		if (y > -0.05 && y < fuera && abs(px) < (ancho + 0.05) * (1.0 - y / fuera)) {
			dentro = 1;
		}
	}
	return dentro;
}

void fragment() {
	vec2 c = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);  // y hacia arriba
	int d = forma == 2 ? cristales(c) : corona(c);
	if (d == 0) {
		discard;
	}
	ALBEDO = d == 2 ? color.rgb : ciruela.rgb;
}
