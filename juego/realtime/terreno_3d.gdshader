shader_type spatial;
render_mode cull_disabled;
// Suelo del diorama (D35) como acuarela sobre papel: manchas de verde que no llenan del todo,
// con el pigmento acumulado en sus bordes, el grano del papel y los senderos calculados por
// terreno_3d.gd pintados con un borde más oscuro. Todo se muestrea en la rejilla de 32 píxeles
// por metro para que el suelo siga siendo pixel art.
uniform sampler2D hierba : source_color, filter_nearest, repeat_enable;
uniform sampler2D caminos : filter_nearest;
uniform sampler2D ruido : repeat_enable;
uniform float k = 0.024;  // metros por píxel de arena
uniform vec2 centro = vec2(576.0, 328.0);
uniform vec3 verde_claro : source_color = vec3(0.20, 0.35, 0.28);
uniform vec3 verde_oscuro : source_color = vec3(0.086, 0.188, 0.20);
uniform vec3 papel : source_color = vec3(0.33, 0.37, 0.31);
uniform vec3 tierra_oscura : source_color = vec3(0.23, 0.16, 0.16);
uniform vec3 tierra_clara : source_color = vec3(0.55, 0.43, 0.33);

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Una capa de acuarela: valor de la mancha y el oscurecimiento donde se seca su borde.
vec2 aguada(vec2 p, float escala, vec2 desfase) {
	float n = texture(ruido, p * escala + desfase).r;
	float borde = 1.0 - smoothstep(0.0, 0.035, abs(n - 0.5));
	return vec2(smoothstep(0.45, 0.55, n), borde);
}

void fragment() {
	vec2 px = floor(mundo.xz * 32.0) / 32.0;  // un píxel de textura = 1/32 m
	float grano = texture(ruido, px * 1.7 + vec2(0.13, 0.57)).r;
	float detalle = texture(ruido, px * 0.23 + vec2(0.37, 0.71)).r;
	vec2 capa1 = aguada(px, 0.03, vec2(0.0));
	vec2 capa2 = aguada(px, 0.07, vec2(0.41, 0.19));
	// dos pasadas de verde; donde ninguna cubre, asoma algo del papel
	vec3 c = mix(mix(papel, verde_claro, 0.82), verde_claro, capa1.x);
	c = mix(c, verde_oscuro, capa2.x * 0.65);
	c *= 1.0 - 0.22 * max(capa1.y, capa2.y * 0.8);  // pigmento acumulado en los bordes
	c = mix(c, c * texture(hierba, px * 0.5).rgb * 2.2, 0.18);  // la textura de la hierba solo como trazo, sin su verde
	if (mundo.y > 0.15) {
		c *= mix(1.0, 0.84, smoothstep(0.15, 0.9, mundo.y));  // el montículo, algo más oscuro bajo los árboles
	}
	vec2 uv = (px / k + centro) / vec2(1152.0, 768.0);
	float m = (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) ? texture(caminos, uv).r : 0.0;
	m += (detalle - 0.5) * 0.45;  // borde deshilachado
	if (m > 0.42 && mundo.y < 0.05) {
		c = mix(tierra_oscura, tierra_clara, smoothstep(0.42, 0.9, m) * (0.8 + 0.2 * capa1.x));
		c *= 1.0 - 0.3 * (1.0 - smoothstep(0.42, 0.52, m));  // el pigmento se acumula en el borde del camino
	}
	c *= 0.94 + 0.1 * grano;  // grano del papel
	// luz moteada (prueba/postpro-diorama): sol entre las copas, dos capas que se mecen despacio
	float sol_a = texture(ruido, px * 0.11 + TIME * vec2(0.004, 0.0025)).r;
	float sol_b = texture(ruido, px * 0.15 + vec2(0.5, 0.3) + TIME * vec2(-0.003, 0.0035)).r;
	float mota = smoothstep(0.56, 0.6, (sol_a + sol_b) * 0.5);
	// sombras de nubes: manchas grandes que cruzan la sala en ~30 s y apagan el sol moteado a su paso
	float nube = smoothstep(0.48, 0.62, texture(ruido, px * 0.012 + TIME * vec2(0.012, 0.005)).r);
	mota *= 1.0 - nube;
	c = mix(c * 0.9, c * vec3(1.6, 1.45, 1.1), mota);
	c *= mix(vec3(1.0), vec3(0.68, 0.74, 0.82), nube);  // la sombra, algo fría
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
