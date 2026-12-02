shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled;
// Llama de tinta (D35): tres lenguas con contorno de ciruela, cuerpo de color y alma de hueso,
// mirando siempre a la cámara. Brota, ondea subiendo y se apaga encogiéndose; suelta ascuas de tinta.
uniform float vida = 0.0;  // 0 al prender, 1 al apagarse
uniform float semilla = 0.0;
uniform vec4 tinta : source_color = vec4(0.157, 0.094, 0.125, 1.0);
uniform vec4 fuego : source_color = vec4(0.91, 0.39, 0.165, 1.0);  // más hondo que el naranja de las gotas: la vista lo aclara
uniform vec4 papel : source_color = vec4(0.851, 0.796, 0.690, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float azar(float x) {
	return fract(sin(x * 91.17 + semilla) * 43758.5453);
}

// Una lengua: bulbo redondo abajo y punta afilada arriba, de alto h.
bool lengua(vec2 p, float h) {
	if (length(p) < 0.36) {
		return true;
	}
	if (p.y <= 0.0 || p.y >= h) {
		return false;
	}
	return abs(p.x) < 0.36 * pow(1.0 - p.y / h, 1.6);
}

const vec2 BASE = vec2(0.0, -0.45);

bool llama(vec2 p, float alto) {
	float onda = sin(p.y * 7.0 - vida * 26.0 + semilla) * 0.07 * (p.y + 0.6);  // ondea subiendo
	p.x += onda;
	vec2 base = BASE;
	return lengua(p - base, alto)
		|| lengua((p - base - vec2(-0.26, 0.02)) * mat2(vec2(0.95, 0.31), vec2(-0.31, 0.95)) * 1.35, alto * 0.75)
		|| lengua((p - base - vec2(0.26, 0.02)) * mat2(vec2(0.95, -0.31), vec2(0.31, 0.95)) * 1.35, alto * 0.65);
}

void fragment() {
	vec2 c = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);  // y hacia arriba
	float crece = smoothstep(0.0, 0.18, vida);
	float mengua = 1.0 - smoothstep(0.55, 1.0, vida);
	float escala = max(crece * mengua, 0.001);
	vec2 p = c / escala;
	float alto = 1.05 + 0.25 * sin(vida * 18.0 + semilla);  // las lenguas laten
	vec3 color;
	bool dentro = false;
	if (llama(p, alto)) {
		dentro = true;
		color = tinta.rgb;
		if (llama((p - BASE) / 0.8 + BASE, alto * 0.9)) {
			color = fuego.rgb;
			float alma = 1.0 - smoothstep(0.2, 0.6, vida);  // el centro de hueso del primer golpe
			if (alma > 0.05 && llama((p - BASE) / (0.45 * alma) + BASE, alto * 0.8)) {
				color = papel.rgb;
			}
		}
	}
	// ascuas de tinta que suben y se encogen
	for (int i = 0; i < 6; i++) {
		float x = (azar(float(i)) - 0.5) * 1.2;
		float y = -0.3 + (0.5 + 1.2 * azar(float(i) + 3.0)) * vida;
		float r = 0.065 * (1.0 - vida) * crece;
		float d = length(c - vec2(x + sin(vida * 9.0 + float(i)) * 0.06, y));
		if (d < r) {
			dentro = true;
			color = d < r * 0.55 ? fuego.rgb : tinta.rgb;
		}
	}
	if (!dentro) {
		discard;
	}
	ALBEDO = color;  // source_color ya los pasa a lineal
}
