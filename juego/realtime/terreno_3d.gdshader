shader_type spatial;
render_mode cull_disabled;
// Suelo del diorama (D35): una sola hierba para todas las salas, con manchas de trébol y musgo,
// y los senderos calculados por terreno_3d.gd con el borde deshilachado. Todo se muestrea en la
// rejilla de 32 píxeles por metro para que el suelo siga siendo pixel art.
uniform sampler2D hierba : source_color, filter_nearest, repeat_enable;
uniform sampler2D caminos : filter_nearest;
uniform sampler2D ruido : repeat_enable;
uniform float k = 0.024;  // metros por píxel de arena
uniform vec2 centro = vec2(576.0, 328.0);
uniform vec3 tierra_oscura : source_color = vec3(0.55, 0.42, 0.28);
uniform vec3 tierra_clara : source_color = vec3(0.78, 0.64, 0.44);

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 px = floor(mundo.xz * 32.0) / 32.0;  // un píxel de textura = 1/32 m
	vec3 c = texture(hierba, px * 0.5).rgb;
	float manchas = texture(ruido, px * 0.018).r;
	float detalle = texture(ruido, px * 0.23 + vec2(0.37, 0.71)).r;
	c *= mix(vec3(0.93, 0.98, 0.9), vec3(1.04, 1.03, 0.95), smoothstep(0.3, 0.7, manchas));
	if (detalle > 0.74) {
		c = mix(c, vec3(0.42, 0.68, 0.33), 0.2);  // trébol
	}
	if (mundo.y > 0.15) {
		c *= mix(1.0, 0.82, smoothstep(0.15, 0.9, mundo.y));  // el montículo, algo más oscuro bajo los árboles
	}
	vec2 uv = (px / k + centro) / vec2(1152.0, 768.0);
	float m = (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) ? texture(caminos, uv).r : 0.0;
	m += (detalle - 0.5) * 0.45;  // borde deshilachado
	if (m > 0.42 && mundo.y < 0.05) {
		c = mix(tierra_oscura, tierra_clara, smoothstep(0.42, 0.9, m) * (0.75 + 0.25 * manchas));
		if (detalle > 0.8) {
			c = vec3(0.62, 0.6, 0.55);  // guijarros
		}
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
