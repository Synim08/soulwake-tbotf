shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Marcas del suelo en la maqueta (D35): avisos, anillos y destellos que arena.gd dibuja en 2D,
// pintados como acuarela. Los bordes ondulan como pigmento que se extiende, el interior tiene
// grano de papel y el pigmento se acumula oscuro en el filo, como una línea de tinta.
uniform sampler2D marcas : source_color, filter_linear;
const vec2 TAM = vec2(1152.0, 768.0);  // píxeles de la arena

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * TAM;
	vec2 onda = vec2(ruido(px * 0.06), ruido(px * 0.06 + 17.3)) - 0.5;
	vec2 uv = UV + onda * 6.0 / TAM;
	vec4 m = texture(marcas, uv);
	if (m.a < 0.015) {
		discard;
	}
	vec2 d = 4.0 / TAM;
	float alrededor = min(min(texture(marcas, uv + vec2(d.x, 0.0)).a, texture(marcas, uv - vec2(d.x, 0.0)).a),
		min(texture(marcas, uv + vec2(0.0, d.y)).a, texture(marcas, uv - vec2(0.0, d.y)).a));
	float filo = clamp((m.a - alrededor) * 3.0, 0.0, 1.0);  // donde la mancha se acaba, el pigmento se acumula
	float grano = mix(0.72, 1.08, ruido(px * 0.45) * 0.6 + ruido(px * 0.11) * 0.4);
	vec3 color = mix(m.rgb * grano * 0.9, m.rgb * vec3(0.5, 0.4, 0.46), filo * 0.6);
	ALBEDO = color;
	ALPHA = clamp(pow(m.a, 0.6) * mix(grano, 1.3, filo), 0.0, 1.0);  // la aguada pesa más que el trazo fino
}
